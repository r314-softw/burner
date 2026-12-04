// Peteca Premium plans: what can be bought and what it grants.
// This is what charges and grants. The app shows the same table from
// lib/billing/premium_catalog.dart; keep the two in sync. The ids are also
// the Google Play in-app product ids. AbacatePay products are created on
// demand with the externalId `<id>_<cents>`, so a price change makes a new
// product instead of reusing one with the old price.

const PLANS = {};
for (const [dropMb, prices] of [
  [80, {3: 1490, 6: 2590, 12: 4490}],
  [150, {3: 1990, 6: 3490, 12: 5990}],
  [250, {3: 2490, 6: 4390, 12: 7490}],
]) {
  for (const [months, cents] of Object.entries(prices)) {
    const id = `premium_${dropMb}_${months}m`;
    PLANS[id] = {id, dropMb, months: Number(months), cents};
  }
}

/** The plan for `id`, or null. */
function planById(id) {
  return typeof id === 'string' && Object.prototype.hasOwnProperty.call(PLANS, id) ?
    PLANS[id] : null;
}

/** `date` plus `months` calendar months (UTC), in milliseconds. */
function addMonths(ms, months) {
  const d = new Date(ms);
  d.setUTCMonth(d.getUTCMonth() + months);
  return d.getTime();
}

module.exports = {PLANS, planById, addMonths};
