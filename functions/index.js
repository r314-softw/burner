// Peteca's server-side code (see CLAUDE.md): this push for Nearby requests,
// and the Premium payment functions in billing.js.
//
// Sending an FCM message needs a service-account credential, which can't ship
// inside the app. This function runs when a Nearby send request is created
// and pushes it to the receiving Android device, so the request arrives even
// when that device's polling is slow or its process was killed. Bluetooth and
// polling stay the primary path; whichever arrives first opens the request.
//
// It only reads documents the rules already validated and never writes,
// except to drop a token FCM reports as dead.

const {onDocumentCreated} = require('firebase-functions/v2/firestore');
const {logger} = require('firebase-functions');
const {initializeApp} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');
const {getMessaging} = require('firebase-admin/messaging');

initializeApp();

// FCM data payloads are limited to 4 KB.
const MAX_FILES_JSON = 2500;

/** Up to 20 {n, t, s} previews, trimmed until they fit the payload. */
function filesJson(files) {
  const list = Array.isArray(files) ? files.slice(0, 20) : [];
  const clean = list.map((f) => ({
    n: String((f && f.name) || '').slice(0, 80),
    t: String((f && f.type) || '').slice(0, 60),
    s: Number((f && f.size) || 0),
  }));
  let json = JSON.stringify(clean);
  while (json.length > MAX_FILES_JSON && clean.length > 0) {
    clean.pop();
    json = JSON.stringify(clean);
  }
  return json;
}

exports.pushNearbyRequest = onDocumentCreated(
  {
    document: 'handshakes/{id}',
    region: 'southamerica-east1',
    maxInstances: 5,
    memory: '256MiB',
  },
  async (event) => {
    const snap = event.data;
    if (!snap) return;
    const h = snap.data();
    if (h.status !== 'pending' || !h.beaconId || !h.toUid) return;

    const expiresAt = h.expiresAt && h.expiresAt.toMillis ? h.expiresAt.toMillis() : 0;
    const ttlMs = expiresAt - Date.now();
    if (ttlMs <= 0) return;

    const db = getFirestore();
    const beacon = await db.doc(`nearby/${h.beaconId}`).get();
    const deviceId = beacon.exists ? beacon.get('deviceId') : null;
    if (typeof deviceId !== 'string' || !deviceId) return;

    const tokenRef = db.doc(`pushTokens/${deviceId}`);
    const tokenDoc = await tokenRef.get();
    // The beacon names the device; the token must belong to the same account
    // the request is addressed to.
    if (!tokenDoc.exists || tokenDoc.get('ownerUid') !== h.toUid) return;
    const token = tokenDoc.get('token');
    if (typeof token !== 'string' || !token) return;

    try {
      await getMessaging().send({
        token,
        data: {
          type: 'nearby_request',
          handshakeId: snap.id,
          beaconId: String(h.beaconId),
          nonce: String(h.nonce || ''),
          fromName: String(h.fromName || ''),
          fromEmail: String(h.fromEmail || ''),
          fileCount: String(h.fileCount || 0),
          totalBytes: String(h.totalBytes || 0),
          hasText: String(h.hasText === true),
          expiresAt: String(expiresAt),
          files: filesJson(h.files),
        },
        android: {priority: 'high', ttl: ttlMs},
      });
    } catch (e) {
      const code = e && e.code;
      if (code === 'messaging/registration-token-not-registered' ||
          code === 'messaging/invalid-registration-token') {
        await tokenRef.delete();
        return;
      }
      logger.warn('push failed', {code, handshake: snap.id});
    }
  },
);

// Peteca Premium payments (billing.js).
const billing = require('./billing');
exports.createCheckout = billing.createCheckout;
exports.abacatepayWebhook = billing.abacatepayWebhook;
exports.verifyPlayPurchase = billing.verifyPlayPurchase;
