// node --test (npm test). Pure parts of the payment functions; the Firestore
// transactions need the emulator and aren't covered here.
const test = require('node:test');
const assert = require('node:assert');
const crypto = require('node:crypto');
const fs = require('node:fs');
const path = require('node:path');

const {PLANS, planById, addMonths} = require('../catalog');
const {_test: t} = require('../billing');

test('the catalog matches the app (lib/billing/premium_catalog.dart)', () => {
  const dart = fs.readFileSync(
      path.join(__dirname, '..', '..', 'lib', 'billing', 'premium_catalog.dart'), 'utf8');
  const re = /PremiumPlan\(dropMb: (\d+), months: (\d+), cents: (\d+)\)/g;
  const fromDart = {};
  for (const m of dart.matchAll(re)) {
    fromDart[`premium_${m[1]}_${m[2]}m`] = Number(m[3]);
  }
  const fromJs = Object.fromEntries(Object.values(PLANS).map((p) => [p.id, p.cents]));
  assert.deepStrictEqual(fromJs, fromDart);
  assert.strictEqual(Object.keys(fromJs).length, 9);
});

test('planById only knows catalog ids', () => {
  assert.strictEqual(planById('premium_150_6m').cents, 3490);
  assert.strictEqual(planById('premium_150_6m').months, 6);
  assert.strictEqual(planById('toString'), null);
  assert.strictEqual(planById(undefined), null);
});

test('addMonths uses calendar months', () => {
  const jan31 = Date.UTC(2027, 0, 15);
  assert.strictEqual(new Date(addMonths(jan31, 3)).toISOString(), '2027-04-15T00:00:00.000Z');
  assert.strictEqual(new Date(addMonths(jan31, 12)).toISOString(), '2028-01-15T00:00:00.000Z');
});

test('webhook signatures are checked against the raw body', () => {
  const body = Buffer.from('{"event":"checkout.completed"}');
  const sig = crypto.createHmac('sha256', t.ABACATEPAY_SIGNING_KEY).update(body).digest('base64');
  assert.ok(t.validSignature(body, sig));
  assert.ok(!t.validSignature(Buffer.from('{"event":"checkout.refunded"}'), sig));
  assert.ok(!t.validSignature(body, ''));
  assert.ok(!t.validSignature(undefined, sig));
});

test('activePlan reads tier, size and end date', () => {
  const snap = (data) => ({exists: data !== null, get: (k) => data && data[k]});
  const ts = (ms) => ({toMillis: () => ms});
  const now = Date.UTC(2027, 0, 1);
  assert.strictEqual(t.activePlan(snap(null), now), null);
  assert.strictEqual(t.activePlan(snap({tier: 'clientFree'}), now), null);
  assert.strictEqual(t.activePlan(snap({tier: 'clientPaid', planMb: 80, planUntil: ts(now - 1)}), now), null);
  assert.deepStrictEqual(
      t.activePlan(snap({tier: 'clientPaid', planMb: 150, planUntil: ts(now + 1)}), now),
      {mb: 150, until: now + 1});
  // Set by hand without an end date: never ends, biggest size by default.
  assert.deepStrictEqual(t.activePlan(snap({tier: 'clientPaid'}), now), {mb: 250, until: null});
});

test('accountHash is the hex sha256 the app sends to Play', () => {
  assert.strictEqual(t.accountHash('abc'),
      'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad');
});
