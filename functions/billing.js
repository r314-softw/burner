// Peteca Premium payments (see CLAUDE.md, "Plans, prices and payments").
//
// The app can't hold a payment gateway's secret key or receive webhooks, so
// these three HTTPS functions do exactly that and nothing else:
//
//  - createCheckout: a signed-in user asks for a plan; this creates an
//    AbacatePay hosted checkout (sandbox or production key) tied to an
//    `orders/{id}` document and returns its URL.
//  - abacatepayWebhook: AbacatePay reports the payment; this checks the
//    webhook secret and signature and switches the plan on.
//  - verifyPlayPurchase: the Android app reports a Google Play purchase; this
//    checks it with the Play Developer API and switches the plan on.
//
// Granting a plan sets users/{uid}.tier = clientPaid, planMb and planUntil,
// which clients can never write themselves (firestore.rules).

const crypto = require('node:crypto');
const {onRequest} = require('firebase-functions/v2/https');
const {defineSecret, defineString} = require('firebase-functions/params');
const {logger} = require('firebase-functions');
const {getAuth} = require('firebase-admin/auth');
const {getFirestore, FieldValue, Timestamp} = require('firebase-admin/firestore');
const {GoogleAuth} = require('google-auth-library');

const {planById, addMonths} = require('./catalog');

const REGION = 'southamerica-east1';
const ABACATEPAY_API = 'https://api.abacatepay.com/v2';

// AbacatePay keys: `abc_dev_…` (test mode) and `abc_prod_…` (live). Set with
// `firebase functions:secrets:set ABACATEPAY_KEY_SANDBOX` etc.
const KEY_SANDBOX = defineSecret('ABACATEPAY_KEY_SANDBOX');
const KEY_PRODUCTION = defineSecret('ABACATEPAY_KEY_PRODUCTION');
// The secret you type when registering the webhook in AbacatePay (32+ chars).
const WEBHOOK_SECRET = defineSecret('ABACATEPAY_WEBHOOK_SECRET');
// Android application id, for the Play Developer API.
const PLAY_PACKAGE = defineString('PLAY_PACKAGE_NAME', {default: 'com.example.burner'});

// AbacatePay signs webhook bodies with this fixed, published key (it is the
// same for every account; the webhook secret is what proves the sender).
const ABACATEPAY_SIGNING_KEY =
  't9dXRhHHo3yDEj5pVDYz0frf7q6bMKyMRmxxCPIPp3RCplBfXRxqlC6ZpiWmOqj4L63qEaeU' +
  'OtrCI8P0VMUgo6iIga2ri9ogaHFs0WIIywSMg0q7RmBfybe1E5XJcfC4IW3alNqym0tXoAKk' +
  'zvfEjZxV6bE0oG2zJrNNYmUCKZyV0KZ3JS8Votf9EAWWYdiDkMkpbMdPggfh1EqHlVkMiTad' +
  'y6jOR3hyzGEHrIz2Ret0xHKMbiqkr9HS1JhNHDX9';

const ENVS = ['sandbox', 'production'];

function projectId() {
  if (process.env.GCLOUD_PROJECT) return process.env.GCLOUD_PROJECT;
  try {
    return JSON.parse(process.env.FIREBASE_CONFIG || '{}').projectId;
  } catch (_) {
    return undefined;
  }
}

/** Where the buyer lands after paying (the web app shows the result). */
function appUrl(query) {
  return `https://${projectId()}.web.app/?${new URLSearchParams(query)}`;
}

class HttpError extends Error {
  constructor(status, code) {
    super(code);
    this.status = status;
    this.code = code;
  }
}

/** The caller's verified Firebase ID token. Trial (anonymous) users can't buy. */
async function caller(req) {
  const header = req.get('authorization') || '';
  const match = header.match(/^Bearer (.+)$/);
  if (!match) throw new HttpError(401, 'unauthenticated');
  let token;
  try {
    token = await getAuth().verifyIdToken(match[1]);
  } catch (_) {
    throw new HttpError(401, 'unauthenticated');
  }
  if (token.firebase && token.firebase.sign_in_provider === 'anonymous') {
    throw new HttpError(403, 'sign_up_required');
  }
  return token;
}

/** Sandbox checkouts only for dev accounts and the emails in billing/settings. */
async function mayUseSandbox(db, token) {
  const [user, settings] = await Promise.all([
    db.doc(`users/${token.uid}`).get(),
    db.doc('billing/settings').get(),
  ]);
  if (user.exists && user.get('tier') === 'dev') return true;
  const testers = settings.exists ? settings.get('sandboxTesters') : null;
  const email = String(token.email || '').toLowerCase();
  return Array.isArray(testers) && email !== '' &&
    testers.some((t) => String(t).toLowerCase() === email);
}

/** Active Premium of a users/{uid} snapshot: {mb, until} or null. */
function activePlan(user, now) {
  if (!user.exists || user.get('tier') !== 'clientPaid') return null;
  const until = user.get('planUntil');
  const untilMs = until && until.toMillis ? until.toMillis() : null;
  if (untilMs !== null && untilMs <= now) return null;
  return {mb: Number(user.get('planMb') || 250), until: untilMs};
}

function send(res, status, body) {
  res.status(status).json(body);
}

function handle(fn) {
  return async (req, res) => {
    try {
      await fn(req, res);
    } catch (e) {
      if (e instanceof HttpError) {
        send(res, e.status, {error: e.code});
      } else {
        logger.error('billing error', {message: e && e.message});
        send(res, 500, {error: 'internal'});
      }
    }
  };
}

// ---- AbacatePay -------------------------------------------------------

async function abacate(key, method, path, body) {
  const res = await fetch(`${ABACATEPAY_API}${path}`, {
    method,
    headers: {'Authorization': `Bearer ${key}`, 'Content-Type': 'application/json'},
    body: body ? JSON.stringify(body) : undefined,
  });
  let json = {};
  try {
    json = await res.json();
  } catch (_) {
    // Empty or non-JSON body.
  }
  if (!res.ok || json.success === false) {
    const message = json && json.error ? String(json.error) : `HTTP ${res.status}`;
    const err = new Error(`AbacatePay ${path}: ${message}`);
    err.abacate = message;
    throw err;
  }
  return json.data;
}

const knownProducts = new Set();

/** Makes sure the AbacatePay product for `plan` exists; returns its externalId. */
async function ensureProduct(key, env, plan) {
  const externalId = `${plan.id}_${plan.cents}`;
  const cacheKey = `${env}:${externalId}`;
  if (knownProducts.has(cacheKey)) return externalId;
  const found = await abacate(key, 'GET',
      `/products/list?externalId=${encodeURIComponent(externalId)}`);
  if (!Array.isArray(found) || found.length === 0) {
    try {
      await abacate(key, 'POST', '/products/create', {
        externalId,
        name: `Peteca Premium ${plan.dropMb} MB · ${plan.months} meses`,
        description: `Envios de até ${plan.dropMb} MB e Dropmail por ${plan.months} meses. Pagamento único, sem renovação automática.`,
        price: plan.cents,
        currency: 'BRL',
      });
    } catch (e) {
      // Created by a concurrent request in the meantime.
      if (!/already exists/i.test(e.abacate || '')) throw e;
    }
  }
  knownProducts.add(cacheKey);
  return externalId;
}

exports.createCheckout = onRequest(
  {region: REGION, cors: true, maxInstances: 5, secrets: [KEY_SANDBOX, KEY_PRODUCTION]},
  handle(async (req, res) => {
    if (req.method !== 'POST') throw new HttpError(405, 'method_not_allowed');
    const token = await caller(req);
    const body = req.body || {};
    const plan = planById(body.planId);
    if (!plan) throw new HttpError(400, 'invalid_plan');
    const env = ENVS.includes(body.env) ? body.env : 'production';

    const db = getFirestore();
    if (env === 'sandbox' && !(await mayUseSandbox(db, token))) {
      throw new HttpError(403, 'testers_only');
    }
    // A cheaper size would shrink an active bigger plan: not on sale then.
    const active = activePlan(await db.doc(`users/${token.uid}`).get(), Date.now());
    if (active && active.mb > plan.dropMb) throw new HttpError(409, 'smaller_than_active');

    const key = (env === 'sandbox' ? KEY_SANDBOX : KEY_PRODUCTION).value();
    const prefix = env === 'sandbox' ? 'abc_dev_' : 'abc_prod_';
    if (!key || !key.startsWith(prefix)) {
      logger.error('AbacatePay key missing or for the wrong mode', {env});
      throw new HttpError(503, 'payments_not_configured');
    }

    const order = db.collection('orders').doc();
    const product = await ensureProduct(key, env, plan);
    const checkout = await abacate(key, 'POST', '/checkouts/create', {
      items: [{id: product, quantity: 1}],
      externalId: order.id,
      methods: ['PIX', 'CARD'],
      completionUrl: appUrl({checkout: order.id}),
      returnUrl: appUrl({checkout: order.id, cancelled: '1'}),
      metadata: {uid: token.uid, planId: plan.id, env},
    });
    await order.set({
      uid: token.uid,
      planId: plan.id,
      dropMb: plan.dropMb,
      months: plan.months,
      amountCents: plan.cents,
      currency: 'BRL',
      provider: 'abacatepay',
      env,
      status: 'pending',
      checkoutId: checkout.id,
      createdAt: FieldValue.serverTimestamp(),
    });
    send(res, 200, {orderId: order.id, url: checkout.url});
  }),
);

/** Constant-time string comparison. */
function sameString(a, b) {
  const x = Buffer.from(String(a));
  const y = Buffer.from(String(b));
  return x.length === y.length && crypto.timingSafeEqual(x, y);
}

function validSignature(rawBody, signature) {
  if (!rawBody || !signature) return false;
  const expected = crypto.createHmac('sha256', ABACATEPAY_SIGNING_KEY)
      .update(rawBody).digest('base64');
  return sameString(expected, signature);
}

exports.abacatepayWebhook = onRequest(
  {region: REGION, maxInstances: 5, secrets: [WEBHOOK_SECRET]},
  handle(async (req, res) => {
    if (req.method !== 'POST') throw new HttpError(405, 'method_not_allowed');
    const secret = req.get('x-webhook-secret') || req.query.webhookSecret || '';
    if (!WEBHOOK_SECRET.value() || !sameString(secret, WEBHOOK_SECRET.value())) {
      throw new HttpError(401, 'bad_secret');
    }
    if (!validSignature(req.rawBody, req.get('x-webhook-signature'))) {
      throw new HttpError(401, 'bad_signature');
    }
    const event = req.body || {};
    const checkout = event.data && event.data.checkout;
    if (!checkout || !checkout.externalId) {
      send(res, 200, {ignored: true});
      return;
    }

    // Retries repeat the same event; grant() and revoke() are idempotent per
    // order, so handling one twice changes nothing.
    const db = getFirestore();
    const orderRef = db.doc(`orders/${checkout.externalId}`);
    const order = await orderRef.get();
    if (!order.exists || order.get('provider') !== 'abacatepay') {
      logger.warn('webhook for unknown order', {event: event.event});
      send(res, 200, {ignored: true});
      return;
    }
    const devMode = event.devMode === true || checkout.devMode === true;
    if ((order.get('env') === 'sandbox') !== devMode) {
      logger.warn('webhook mode does not match the order', {order: order.id});
      send(res, 200, {ignored: true});
      return;
    }

    if (event.event === 'checkout.completed') {
      const paid = Number(checkout.paidAmount != null ? checkout.paidAmount : checkout.amount);
      // A 100% coupon arrives as REDEEMED with amount 0.
      const ok = checkout.status === 'REDEEMED' ||
        (checkout.status === 'PAID' && paid >= order.get('amountCents'));
      if (!ok) {
        logger.warn('payment not accepted', {order: order.id, status: checkout.status});
        send(res, 200, {ignored: true});
        return;
      }
      await grant(db, orderRef, {checkoutId: checkout.id, paidCents: paid});
    } else if (event.event === 'checkout.refunded' || event.event === 'checkout.disputed') {
      await revoke(db, orderRef, event.event === 'checkout.refunded' ? 'refunded' : 'disputed');
    }
    send(res, 200, {ok: true});
  }),
);

/**
 * Switches the order's plan on: tier clientPaid, the bigger of the current
 * and bought drop size, and the months added after the current end date.
 * Idempotent: an order is granted once.
 */
async function grant(db, orderRef, extra) {
  return db.runTransaction(async (tx) => {
    const order = await tx.get(orderRef);
    if (order.get('status') === 'paid') return order.get('grantedUntil');
    const plan = planById(order.get('planId'));
    if (!plan) throw new Error(`order ${order.id} has an unknown plan`);
    const userRef = db.doc(`users/${order.get('uid')}`);
    const user = await tx.get(userRef);
    const now = Date.now();
    const active = activePlan(user, now);
    const start = active && active.until !== null ? Math.max(now, active.until) : now;
    const until = Timestamp.fromMillis(addMonths(start, plan.months));
    const update = {
      planMb: Math.max(active ? active.mb : 0, plan.dropMb),
      planUntil: until,
    };
    // A dev account keeps its tier (it already has the biggest limits).
    if (!user.exists || user.get('tier') !== 'dev') update.tier = 'clientPaid';
    tx.set(userRef, update, {merge: true});
    tx.update(orderRef, {
      ...extra,
      status: 'paid',
      paidAt: FieldValue.serverTimestamp(),
      grantedUntil: until,
    });
    return until;
  });
}

/** Takes a refunded or disputed order's months back off the plan. */
async function revoke(db, orderRef, status) {
  return db.runTransaction(async (tx) => {
    const order = await tx.get(orderRef);
    if (order.get('status') !== 'paid') {
      tx.update(orderRef, {status});
      return;
    }
    const userRef = db.doc(`users/${order.get('uid')}`);
    const user = await tx.get(userRef);
    const until = user.exists ? user.get('planUntil') : null;
    if (until && until.toMillis) {
      const back = addMonths(until.toMillis(), -order.get('months'));
      tx.set(userRef, {planUntil: Timestamp.fromMillis(Math.max(Date.now(), back))},
          {merge: true});
    }
    tx.update(orderRef, {status, revokedAt: FieldValue.serverTimestamp()});
  });
}

// ---- Google Play ------------------------------------------------------

const playAuth = new GoogleAuth({scopes: ['https://www.googleapis.com/auth/androidpublisher']});

/** The id the app passes as the purchase's obfuscated account id. */
function accountHash(uid) {
  return crypto.createHash('sha256').update(uid).digest('hex');
}

exports.verifyPlayPurchase = onRequest(
  {region: REGION, maxInstances: 5},
  handle(async (req, res) => {
    if (req.method !== 'POST') throw new HttpError(405, 'method_not_allowed');
    const token = await caller(req);
    const body = req.body || {};
    const plan = planById(body.productId);
    const purchaseToken = typeof body.purchaseToken === 'string' ? body.purchaseToken : '';
    if (!plan || !purchaseToken || purchaseToken.length > 4096) {
      throw new HttpError(400, 'invalid_purchase');
    }

    const pkg = PLAY_PACKAGE.value();
    const base = 'https://androidpublisher.googleapis.com/androidpublisher/v3/applications/' +
      `${encodeURIComponent(pkg)}/purchases/products/${encodeURIComponent(plan.id)}` +
      `/tokens/${encodeURIComponent(purchaseToken)}`;
    const client = await playAuth.getClient();
    let purchase;
    try {
      purchase = (await client.request({url: base})).data;
    } catch (e) {
      logger.warn('Play purchase lookup failed', {status: e && e.response && e.response.status});
      throw new HttpError(402, 'purchase_not_found');
    }
    if (purchase.purchaseState !== 0) throw new HttpError(402, 'not_purchased');
    if (purchase.obfuscatedExternalAccountId &&
        purchase.obfuscatedExternalAccountId !== accountHash(token.uid)) {
      throw new HttpError(403, 'other_account');
    }

    const db = getFirestore();
    const orderId = 'play_' + crypto.createHash('sha256').update(purchaseToken)
        .digest('hex').slice(0, 40);
    const orderRef = db.doc(`orders/${orderId}`);
    // purchaseType 0 = a license tester's test purchase.
    const env = purchase.purchaseType === 0 ? 'sandbox' : 'production';
    await db.runTransaction(async (tx) => {
      const existing = await tx.get(orderRef);
      if (existing.exists) {
        if (existing.get('uid') !== token.uid) throw new HttpError(403, 'other_account');
        return;
      }
      tx.create(orderRef, {
        uid: token.uid,
        planId: plan.id,
        dropMb: plan.dropMb,
        months: plan.months,
        amountCents: plan.cents,
        currency: 'BRL',
        provider: 'play',
        env,
        status: 'pending',
        playOrderId: String(purchase.orderId || ''),
        createdAt: FieldValue.serverTimestamp(),
      });
    });
    const until = await grant(db, orderRef, {});

    if (purchase.acknowledgementState === 0) {
      try {
        await client.request({url: `${base}:acknowledge`, method: 'POST', data: {}});
      } catch (e) {
        // The app consumes the purchase too, which also acknowledges it.
        logger.warn('acknowledge failed', {order: orderId});
      }
    }
    send(res, 200, {orderId, planUntil: until ? until.toMillis() : null});
  }),
);

// Pure helpers, for functions/test.
exports._test = {validSignature, activePlan, accountHash, sameString, ABACATEPAY_SIGNING_KEY};
