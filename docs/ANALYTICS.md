# Analytics, conversions, crashes and monitoring

Peteca sends two kinds of telemetry, both over plain REST so Ubuntu, web and
Android share one code path (`lib/telemetry/`). Neither needs a backend.

| What | Where it goes | Cost |
| --- | --- | --- |
| Usage events, conversions, timings | Google Analytics 4 (Measurement Protocol) | free |
| Crashes and unexpected errors | Google Cloud Error Reporting | free |

Nothing personal is sent: a random id per install, the platform, the app
version and the plan tier. Never the uid, email, drop codes, file names or
text. Users can switch it off in the account menu ("Share usage and crash
reports").

## Setup

### 1. Google Analytics 4

1. Firebase console → Project settings → Integrations → Google Analytics →
   enable (or create a GA4 property at analytics.google.com).
2. GA4 → Admin → Data streams → add a **Web** stream for the Hosting URL.
   Every platform reports through it; the `platform` user property tells them
   apart.
3. In that stream: **Measurement Protocol API secrets** → Create.
4. In `config/firebase.env.json` (and the `FIREBASE_ENV_JSON` CI secret):

   ```json
   "PETECA_GA_MEASUREMENT_ID": "G-XXXXXXXXXX",
   "PETECA_GA_API_SECRET": "…"
   ```

5. GA4 → Admin → Custom definitions: register the parameters you want in
   reports, for example:
   - Custom dimensions (event scope): `screen_name`, `result`, `reason`, `where`, `type`
   - Custom dimensions (user scope): `platform`, `app_version`, `tier`
   - Custom metrics: `bytes` (bytes), `duration_ms` (milliseconds), `files`, `startup_ms` (milliseconds)

### 2. Key events (conversions)

GA4 → Admin → Events → mark these as key events:

| Event | Meaning |
| --- | --- |
| `sign_up` | account created |
| `drop_create` | a drop was sent (the core action) |
| `drop_receive` | a drop was opened by someone else |
| `public_drop_open` | a public link was opened |
| `nearby_send` | Nearby transfer finished (filter `result = delivered`) |
| `begin_checkout` | the user opened the payment page |

Payments can't be seen by the app (no webhooks without a backend), so
"purchase" is the owner setting `tier = clientPaid`; compare `begin_checkout`
with the `tier` user property.

Useful funnels (GA4 → Explore → Funnel): `screen_view (send)` → `drop_create`
→ `drop_receive`; `paywall_view` → `begin_checkout`.

### 3. Crash reporting (Cloud Error Reporting)

1. Enable the API:
   `https://console.cloud.google.com/apis/library/clouderrorreporting.googleapis.com?project=<project>`
2. Credentials → the Firebase **Browser key**: if it has API restrictions,
   add "Error Reporting API" to the list (Android uses the same Web API key).
3. Set `"PETECA_ERROR_REPORTING": "true"` in `config/firebase.env.json`.
4. Cloud console → Error Reporting → **Configure notifications**: email
   on new errors and on recurring ones.

Errors are grouped per service (`peteca-linux`, `peteca-android`,
`peteca-web`, `peteca-windows`) and version. Each run reports a given error
once and at most 20 errors, so a crash loop can't flood it.

## Events

| Event | Parameters | Sent from |
| --- | --- | --- |
| `app_start` | `startup_ms`, `signed_in`, `public_link`, `via_share` | `main.dart` |
| `screen_view` | `screen_name` (`sign_in`, `send`, `receive`, `my_drops`, `public_link`) | pages |
| `login` / `sign_up` | `method` (`password`, `google`) | `AuthScreen` |
| `password_reset` | | `AuthScreen` |
| `drop_create` | `files`, `bytes`, `has_text`, `public`, `burn`, `ttl_hours`, `duration_ms` | `DropService.create` |
| `drop_receive` | `files`, `bytes`, `has_text`, `burn` | `DropService.markReceived` |
| `drop_not_found` | | `DropService.find` |
| `public_drop_open` | `files` | `DropService.openPublic` |
| `file_download` | `bytes`, `public`, `duration_ms` | `DropService.download*` |
| `nearby_accept` | `auto`, `files`, `bytes` | `NearbyReceiver.accept` |
| `nearby_send` | `result` (`delivered`/`declined`/`failed`), `same_account` | `NearbySender` |
| `paywall_view` | `reason` (`menu` or the limit hit) | `showPaywall` |
| `begin_checkout` | `currency`, `value`, `interval` | plans sheet |
| `ticket_create` | `category` | `SupportService.create` |
| `update_install` | `to_version` | `UpdateController` |
| `app_exception` | `fatal`, `type`, `where` | `Telemetry.error` |
| `telemetry_off` | | the opt-out switch (last event sent) |
| `cookie_choice` | `analytics` (always 1: declining sends nothing) | web cookie banner |

Booleans are sent as 1/0.

## Monitoring

- **Performance:** `duration_ms` on `drop_create` (upload + commit) and
  `file_download`, `startup_ms` on `app_start`. Explore by `platform` and
  `bytes` to spot slow uploads.
- **Stability:** `app_exception` with `fatal = 1` over `app_start` gives a
  crash rate per version in GA4; Error Reporting has the stack traces.
- **Uptime:** Cloud Monitoring → Uptime checks → HTTPS check on the Hosting
  URL, with an email alert.
- **Spend:** Billing → Budgets & alerts (see `COSTS.md`); analytics and
  Error Reporting add nothing to it.
