# Running costs

Target: **at most US$200/month for 200–300 users.** Prices are Firestore and
Cloud Storage list prices (read ~US$0.03–0.06 per 100k depending on region,
write ~US$0.18 per 100k, Storage download ~US$0.12/GB). Check the project's
region in the console for exact numbers.

## What costs money

| Source | Why | Per always-on device |
| --- | --- | --- |
| Nearby polling | the receiver asks Firestore for requests; every ask is a billed read, even when empty | see below |
| Beacon renewal | while "Stay visible" is on, a new beacon every ~9 minutes (1 write + 1 delete) | ~4,800 writes + 4,800 deletes / month |
| File downloads | Storage egress | depends on use; the free plan caps a user at 100 MB/day |
| Push for requests | `pushNearbyRequest` runs once per Nearby request: 2 reads + 1 FCM message (FCM is free) | per request, not per device |
| Dropmail (Premium only) | the inbox lists the user's drops every 2 min while the app is in front (1 read per drop returned, at least 1) | ~30 checks/hour on screen: a few thousand reads/month per Premium device |
| Payments | `createCheckout` / webhook / `verifyPlayPurchase`: a few reads and writes per purchase | negligible |
| Everything else | sign-in, drops, history, tickets, push token (1 write per app start) | negligible |

Polling (`NearbyReceiver`, set from `HomeScreen` app lifecycle):
- on screen (`pollEvery`): every **3 s**
- in the background, tray or closed Android app (`backgroundPollEvery`): every **30 s**
- while an accepted transfer is on its way: every 3 s
- web tab hidden: **stops being visible** (a tab can't receive in the background)

Assuming 1 hour on screen per day: ~1,200 + ~2,760 = **~4,000 reads/day,
~120k/month per device** (was ~1.3M/month with the old 2 s polling).

## Budget for 300 users (≈ 750 devices, 2.5 each)

| Item | Month |
| --- | --- |
| Reads: 750 × 120k = 90M (minus 1.5M free) | US$27–53 |
| Writes + deletes for beacons (3.6M each, minus free) | ~US$6 |
| Downloads, typical (10–20% of the free cap) | ~US$11–22 |
| Downloads, worst case (every free user maxes 100 MB/day: 900 GB) | ~US$108 |
| Downloads, Premium: each Premium user may send up to 2 GB/day; 30 heavy Premium users at 1 GB/day ≈ 900 GB | ~US$108 more (paid for by ~R$1,000 of plans) |
| Cloud Function: even 100k requests/month is inside the free 2M invocations; the 200k reads cost < US$0.10 | ~US$0 |
| **Total typical / worst case** | **~US$45–80 / ~US$170** |

## Keep it there

- Push makes background receiving fast without polling faster: prefer
  making push more reliable over lowering `backgroundPollEvery`.

- Don't lower `backgroundPollEvery` below 30 s or `pollEvery` below 3 s
  without redoing this table.
- Paid plans (2 GB/day) cost up to ~US$7/month each in downloads if maxed:
  price them above that.
- Set a budget alert at US$200 in Google Cloud Billing (Budgets & alerts) for
  project `berner-314`, so a surprise shows up early.
