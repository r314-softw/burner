// Emulator tests for firestore.rules and storage.rules: drop size per plan,
// plan fields, Dropmail, the trial, orders and Storage limits. Needs Java
// (the Firestore and Storage emulators). From the repo root:
//   (cd test/rules && npm install)
//   firebase emulators:exec --only firestore,storage --project demo-peteca "npm --prefix test/rules test"
const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');
const {
  initializeTestEnvironment, assertSucceeds, assertFails,
} = require('@firebase/rules-unit-testing');
const {
  doc, getDoc, setDoc, writeBatch, serverTimestamp, increment, Timestamp, updateDoc,
} = require('firebase/firestore');
const {ref, uploadBytes} = require('firebase/storage');

const REPO = path.join(__dirname, '..', '..');
const MB = 1024 * 1024;
let env;

const future = () => Timestamp.fromMillis(Date.now() + 90 * 86400e3);
const past = () => Timestamp.fromMillis(Date.now() - 60e3);

test.before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-peteca',
    firestore: {rules: fs.readFileSync(path.join(REPO, 'firestore.rules'), 'utf8'), host: '127.0.0.1', port: 8080},
    storage: {rules: fs.readFileSync(path.join(REPO, 'storage.rules'), 'utf8'), host: '127.0.0.1', port: 9199},
  });
});
test.after(() => env.cleanup());
test.beforeEach(async () => {
  await env.clearFirestore();
});

/** Seeds users/{uid} with accepted terms plus [extra]. */
async function profile(uid, extra = {}) {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), `users/${uid}`), {termsVersion: 1, termsAcceptedAt: Timestamp.now(), ...extra});
  });
}

function user(uid, email = `${uid}@x.com`) {
  return env.authenticatedContext(uid, {email, firebase: {sign_in_provider: 'password'}});
}
function trialUser(uid) {
  return env.authenticatedContext(uid, {firebase: {sign_in_provider: 'anonymous'}});
}

let codeN = 0;
function code() {
  const a = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  codeN++;
  return 'AB' + a[codeN % 32] + a[(codeN >> 5) % 32] + 'C' + a[(codeN >> 10) % 32];
}

/** The app's create commit: drop + usage counters (+ trial counter). */
function createDrop(ctx, uid, {sizes = [], text = 'hi', extra = {}, trialId, id = code()} = {}) {
  const db = ctx.firestore();
  const b = writeBatch(db);
  b.set(doc(db, `drops/${id}`), {
    ownerUid: uid,
    text,
    files: sizes.map((s, i) => ({name: `f${i}`, size: s, contentType: 'x', path: `drops/${uid}/aaaaaaaaaaaaaaaaaaaa/${i}_f`})),
    createdAt: serverTimestamp(),
    expiresAt: Timestamp.fromMillis(Date.now() + 3600e3),
    burnAfterRead: false,
    public: false,
    burned: false,
    downloads: 0,
    ...(trialId ? {trialId} : {}),
    ...extra,
  });
  b.set(doc(db, `users/${uid}`), {dropsCreated: increment(1), bytesUploaded: increment(sizes.reduce((a, c) => a + c, 0)), lastActiveAt: serverTimestamp()}, {merge: true});
  if (trialId) {
    b.set(doc(db, `trials/${trialId}`), {uses: increment(1), updatedAt: serverTimestamp()}, {merge: true});
  }
  return b.commit();
}

// ---- Drop size per plan -------------------------------------------------

test('free: 25 MB per drop, all files together', async () => {
  await profile('u1');
  await assertSucceeds(createDrop(user('u1'), 'u1', {sizes: [10 * MB, 15 * MB]}));
  await assertFails(createDrop(user('u1'), 'u1', {sizes: [13 * MB, 13 * MB]}));
  await assertSucceeds(createDrop(user('u1'), 'u1', {text: 'only text'}));
});

test('premium: its plan size while active, free size once expired', async () => {
  await profile('u2', {tier: 'clientPaid', planMb: 150, planUntil: future()});
  await assertSucceeds(createDrop(user('u2'), 'u2', {sizes: [100 * MB, 49 * MB]}));
  await assertFails(createDrop(user('u2'), 'u2', {sizes: [100 * MB, 51 * MB]}));
  await profile('u3', {tier: 'clientPaid', planMb: 250, planUntil: past()});
  await assertFails(createDrop(user('u3'), 'u3', {sizes: [30 * MB]}));
  await profile('u4', {tier: 'clientPaid'}); // set by hand: no end, 250 MB
  await assertSucceeds(createDrop(user('u4'), 'u4', {sizes: [240 * MB]}));
  await profile('u5', {tier: 'dev'});
  await assertSucceeds(createDrop(user('u5'), 'u5', {sizes: [250 * MB]}));
  await assertFails(createDrop(user('u5'), 'u5', {sizes: [251 * MB]}));
});

test('users keep sending after a purchase wrote the plan fields', async () => {
  await profile('u6', {tier: 'clientPaid', planMb: 80, planUntil: future(), dropsCreated: 2});
  await assertSucceeds(createDrop(user('u6'), 'u6', {sizes: [1 * MB]}));
});

test('users cannot write their own plan', async () => {
  await profile('u7');
  const db = user('u7').firestore();
  await assertFails(setDoc(doc(db, 'users/u7'), {planMb: 250}, {merge: true}));
  await assertFails(setDoc(doc(db, 'users/u7'), {planUntil: future()}, {merge: true}));
  await assertFails(setDoc(doc(db, 'users/u7'), {tier: 'clientPaid'}, {merge: true}));
  // A brand-new profile can't start with a plan either.
  await assertFails(setDoc(doc(user('u8').firestore(), 'users/u8'), {planMb: 250}));
  // Ordinary updates still work.
  await assertSucceeds(setDoc(doc(db, 'users/u7'), {dropsCreated: increment(1)}, {merge: true}));
});

test('consent to how files are handled: version 1 at server time, then fixed', async () => {
  await profile('c1');
  const db = user('c1').firestore();
  await assertFails(setDoc(doc(db, 'users/c1'), {filesConsentVersion: 1, filesConsentAt: Timestamp.now()}, {merge: true}));
  await assertFails(setDoc(doc(db, 'users/c1'), {filesConsentVersion: 2, filesConsentAt: serverTimestamp()}, {merge: true}));
  await assertSucceeds(setDoc(doc(db, 'users/c1'), {filesConsentVersion: 1, filesConsentAt: serverTimestamp()}, {merge: true}));
  // Counters still update without touching it; it can't be rewritten to another time.
  await assertSucceeds(setDoc(doc(db, 'users/c1'), {dropsCreated: increment(1)}, {merge: true}));
  await assertFails(setDoc(doc(db, 'users/c1'), {filesConsentAt: Timestamp.fromMillis(0)}, {merge: true}));
  // A new profile may start with it.
  await assertSucceeds(setDoc(doc(user('c2').firestore(), 'users/c2'),
      {filesConsentVersion: 1, filesConsentAt: serverTimestamp()}));
});

// ---- Dropmail -----------------------------------------------------------

test('dropmail: premium only, owner only', async () => {
  const mail = {mailbox: true, fromDevice: "Ana's laptop", expiresAt: Timestamp.fromMillis(Date.now() + 7 * 86400e3)};
  await profile('free');
  await assertFails(createDrop(user('free'), 'free', {extra: mail}));
  await profile('pro', {tier: 'clientPaid', planMb: 80, planUntil: future()});
  await assertSucceeds(createDrop(user('pro'), 'pro', {extra: mail, id: 'MAXL22'}));
  // Not public, not burned, short device name.
  await assertFails(createDrop(user('pro'), 'pro', {extra: {...mail, public: true}}));
  await assertFails(createDrop(user('pro'), 'pro', {extra: {...mail, burnAfterRead: true}}));
  await assertFails(createDrop(user('pro'), 'pro', {extra: {...mail, fromDevice: 'x'.repeat(41)}}));
  await assertFails(createDrop(user('pro'), 'pro', {extra: {fromDevice: 'no mailbox flag'}}));

  await assertSucceeds(getDoc(doc(user('pro').firestore(), 'drops/MAXL22')));
  await assertFails(getDoc(doc(user('other').firestore(), 'drops/MAXL22')));
  await assertFails(updateDoc(doc(user('other').firestore(), 'drops/MAXL22'), {downloads: 1}));
});

test('ordinary drops still open for any signed-in user', async () => {
  await profile('u9');
  await assertSucceeds(createDrop(user('u9'), 'u9', {id: 'QPEN22'}));
  await assertSucceeds(getDoc(doc(user('someone').firestore(), 'drops/QPEN22')));
});

// ---- Trial --------------------------------------------------------------

const DEVICE = 'a'.repeat(64);

test('trial: three drops per account, counted per device', async () => {
  await profile('t1');
  const t = trialUser('t1');
  for (let i = 0; i < 3; i++) {
    await assertSucceeds(createDrop(t, 't1', {trialId: DEVICE}));
  }
  await assertFails(createDrop(t, 't1', {trialId: DEVICE}));

  // A new trial account on the same device: the device is used up.
  await profile('t2');
  await assertFails(createDrop(trialUser('t2'), 't2', {trialId: DEVICE}));
  // On another device it can send.
  await assertSucceeds(createDrop(trialUser('t2'), 't2', {trialId: 'b'.repeat(64)}));
});

test('trial: must name the device, private only; accounts never do', async () => {
  await profile('t3');
  await assertFails(createDrop(trialUser('t3'), 't3', {}));
  await assertFails(createDrop(trialUser('t3'), 't3', {trialId: 'zz'}));
  // Without bumping the counter.
  const db = trialUser('t3').firestore();
  const b = writeBatch(db);
  b.set(doc(db, 'drops/NOBUMP'), {
    ownerUid: 't3', text: 'x', files: [], createdAt: serverTimestamp(),
    expiresAt: Timestamp.fromMillis(Date.now() + 3600e3), burnAfterRead: false,
    public: false, burned: false, downloads: 0, trialId: 'c'.repeat(64),
  });
  await assertFails(b.commit());
  await profile('acct');
  await assertFails(createDrop(user('acct'), 'acct', {trialId: 'd'.repeat(64)}));
});

test('trial counters only go up by one and cannot be deleted', async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), `trials/${'e'.repeat(64)}`), {uses: 2, updatedAt: Timestamp.now()});
  });
  const db = trialUser('t4').firestore();
  const ref1 = doc(db, `trials/${'e'.repeat(64)}`);
  await assertFails(setDoc(ref1, {uses: 0, updatedAt: serverTimestamp()}));
  await assertFails(setDoc(ref1, {uses: 5, updatedAt: serverTimestamp()}));
  const {deleteDoc} = require('firebase/firestore');
  await assertFails(deleteDoc(ref1));
  await assertFails(setDoc(doc(user('acct').firestore(), `trials/${'f'.repeat(64)}`), {uses: 1, updatedAt: serverTimestamp()}));
});

// ---- Orders -------------------------------------------------------------

test('orders: the buyer reads their own, nobody writes', async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'orders/o1'), {uid: 'buyer', status: 'paid'});
    await setDoc(doc(ctx.firestore(), 'billing/settings'), {sandboxTesters: ['a@b.c']});
  });
  await assertSucceeds(getDoc(doc(user('buyer').firestore(), 'orders/o1')));
  await assertFails(getDoc(doc(user('other').firestore(), 'orders/o1')));
  await assertFails(setDoc(doc(user('buyer').firestore(), 'orders/o2'), {uid: 'buyer', status: 'paid'}));
  await assertFails(updateDoc(doc(user('buyer').firestore(), 'orders/o1'), {status: 'pending'}));
  await assertFails(getDoc(doc(user('buyer').firestore(), 'billing/settings')));
});

// ---- Storage ------------------------------------------------------------

test('storage: a file can be as big as the plan allows a drop', async () => {
  await profile('s1');
  const free = user('s1').storage();
  await assertSucceeds(uploadBytes(ref(free, 'drops/s1/aaaaaaaaaaaaaaaaaaaa/0_a'), new Uint8Array(24 * MB)));
  await assertFails(uploadBytes(ref(free, 'drops/s1/aaaaaaaaaaaaaaaaaaaa/1_b'), new Uint8Array(26 * MB)));
  await profile('s2', {tier: 'clientPaid', planMb: 80, planUntil: future()});
  const pro = user('s2').storage();
  await assertSucceeds(uploadBytes(ref(pro, 'drops/s2/aaaaaaaaaaaaaaaaaaaa/0_a'), new Uint8Array(60 * MB)));
  await assertFails(uploadBytes(ref(pro, 'drops/s2/aaaaaaaaaaaaaaaaaaaa/1_b'), new Uint8Array(81 * MB)));
});
