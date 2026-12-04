# CLAUDE.md

Context for AI assistants working on **Peteca**.

## What it is

Peteca is an AirDrop-style tool for Ubuntu, web and Android. A user drags files
(or pastes text) into the window, burner uploads them and returns a short code
(`ABC-234`), a link and a QR code. Another device signed in to burner enters
the code and downloads the contents. Drops expire (10 min to 7 days) and can be
"burn after first open". Other ways in: public links (no sign-in), Android
"Share → Peteca", Ubuntu "Open With", and **Nearby** (Bluetooth LE discovery +
a verified handshake, files still over the internet).

## Hard constraints

- **No server/backend.** No custom API. Clients talk to
  Firebase directly; all authorisation is in `firestore.rules` and
  `storage.rules`. Don't propose a backend to solve a problem; find a
  rules-based or client-side approach (or a Firebase/GCS-native feature like
  TTL policies and bucket lifecycle rules). The **exceptions**, approved by
  the owner, live in `functions/` and nowhere else:
  - `pushNearbyRequest` (index.js): sending an FCM push needs a
    service-account credential that can't ship in the app. It only reads and
    pushes.
  - `createCheckout`, `abacatepayWebhook`, `verifyPlayPurchase` (billing.js,
    approved 2026-12-04): a payment gateway's secret key, its webhooks and the
    Play Developer API can't live in the app. They create checkouts, verify
    payments and write `orders/*` and the plan fields of `users/*`; nothing
    else.
  Keep them that small and don't add other functions.
- **Only authenticated users** (Firebase Auth, email + password) can read or
  write anything in Firestore or Storage. The exceptions: opening a
  **public link** drop (long secret token, burns once), which the rules allow
  without auth, and the **trial** (Firebase *anonymous* auth, behind
  `BURNER_TRIAL_ENABLED`), which the rules limit to 3 private drops per
  account and per device (`isTrial()`, `trials/{id}`).
- **Platforms:** Linux (Ubuntu) desktop, web, Android. The UI must be
  responsive across all three. iOS/macOS/Windows folders exist from
  `flutter create` but are not targets.

## Architecture

Flutter app, no FlutterFire. FlutterFire has no Linux support, so every
Firebase call goes through small pure-Dart REST clients built on
`package:http`. One code path for all platforms.

```
lib/
  main.dart                    wires services, reads ?code= / ?p= from the web
                               URL and file paths from the command line
  app.dart                     MaterialApp, auth gate, SetupRequiredApp
  config/firebase_config.dart  values from --dart-define-from-file
  models/drop.dart             Drop, DropFile, UsageStats (+ Firestore mapping)
  services/
    auth_service.dart          Identity Toolkit REST: sign in/up, reset,
                               reCAPTCHA token from lib/auth/bot_check.dart,
                               token refresh; session in shared_preferences
    firestore_client.dart      Firestore v1 REST: get/commit/delete/runQuery,
                               FirestoreCodec for typed Value JSON
    storage_client.dart        Storage v0 REST: streamed upload, download, delete
    drop_service.dart          domain logic + DropLimits (shared with the rules)
    file_saver*.dart           conditional import: io (Downloads dir / Android
                               save dialog) vs web (blob download)
    firebase_exception.dart    REST error parsing + user-facing messages
    share_intake.dart          content shared INTO Peteca: Android channel
                               `burner/share` (MainActivity.kt) + Linux args
    account_service.dart       users/{uid}: Tier, TierPolicy, plan, terms
    send_draft.dart            unsent Send text/options/files (local, per uid)
    dropmail_inbox.dart        Dropmail list, per-device "seen", polling
  billing/                     Premium: PremiumCatalog, PlansConfig,
                               BillingApi (payment functions), PremiumStore
                               (AbacatePayStore / PlayStore), order status
  auth/                        BotCheck (reCAPTCHA), TrialIdentity (device
                               hash for the trial limit, per platform)
  nearby/                      Bluetooth discovery + Firestore handshake
    beacon.dart                BLE manufacturer-data payload (12-byte id)
    nearby_radio*.dart         NearbyRadio interface; native impl (FBP scan,
                               flutter_ble_peripheral / BlueZ advertise, both
                               connectable with a read-only GATT char holding
                               the beacon id); web impl = Chrome/Edge chooser
                               via FBP + GATT read (`pick()`)
    handshake.dart             NearbyDevice, Handshake, 4-digit check code
    nearby_service.dart        nearby/{id} + handshakes/{id} REST ops,
                               NearbyLimits (shared with the rules)
    nearby_controllers.dart    NearbyReceiver / NearbySender state machines
    device_identity.dart       local device name (shared_preferences)
  ui/
    services_scope.dart        InheritedWidget giving pages the services
    theme.dart                 design system: BurnerTheme, BurnerColors
                               (ThemeExtension), Radii, Space, Motion,
                               Breakpoints, ContentWidth, showMessage
    widgets/ui_kit.dart        BurnerCard, GradientButton, PageHeader,
                               SectionLabel, StatusPill, IconBadge, EmptyState,
                               CodeTiles, FadeSlideIn, PulseRings, DashedBorder
    home_screen.dart           shell: rail (>=840px) / bottom bar; owns the
                               NearbyReceiver and reacts to ShareIntake
    send_page.dart             DropTarget + file_picker + text + nearby send,
                               "To my Dropmail", draft restore
    paywall_sheet.dart         PremiumSheet: size, length, pay, wait for order
    dropmail_page.dart         Dropmail tab (Premium) or its upsell
    trial.dart                 trial banner, "tries used up", create account
    receive_page.dart          code entry, Nearby visibility, downloads
    history_page.dart          the user's drops + usage counters
    nearby/                    visibility card + request dialog, send sheet
    widgets/share_card.dart    code tiles, copy buttons, QR
    widgets/tier_badge.dart    Free / Premium / Dev tag on the avatar and menu
```

State management is plain `ChangeNotifier` / `setState`; no provider/bloc.
Keep it that way unless the app clearly outgrows it.

## Data model

- `drops/{id}`: `ownerUid`, `text`, `files[] {name,size,contentType,path}`,
  `createdAt` (server time), `expiresAt`, `burnAfterRead`, `public`, `burned`,
  `downloads`, plus `burnedAt` (server time) once burned. For private drops
  the id is the 6-char code from `ABCDEFGHJKLMNPQRSTUVWXYZ23456789`. For public
  drops it's a 24-char `[A-Za-z0-9]` token, `burnAfterRead` is always true,
  and `public` is true. Older docs may lack `public`; read it as false.
- `users/{uid}`: usage counters `dropsCreated`, `bytesUploaded`,
  `dropsReceived`, `bytesDownloaded`, `lastActiveAt`. Written with Firestore
  `increment` transforms in the same commit as the drop. Also `termsVersion` +
  `termsAcceptedAt` (terms of use acceptance register), `filesConsentVersion`
  + `filesConsentAt` (agreeing to how sent files are handled, asked once
  before the first send by `ensureFilesConsent`), `windowStartedAt` +
  `windowBytes` (the free tier's rolling 24 h sending window, self-reported
  and only enforced client-side) and the plan: `tier` (`dev | clientFree |
  clientPaid`, missing = `clientFree`), `planMb` (80/150/250) and
  `planUntil` (Premium ends; absent = never, for a tier set by hand).
  Clients can never write the plan fields: the payment functions
  (`functions/billing.js`) or the owner in the console do.
  `AccountService` reads/writes this doc; `AccountProfile.policyAt(now)` is
  the limit in effect (an expired plan is the free tier).
- Drops may also carry `mailbox: true` + `fromDevice` (Dropmail, Premium:
  only the owner can open them, 7-day TTL, never public or burned) or
  `trialId` (sent during a trial). Older docs lack them.
- `trials/{id}`: `uses`, `updatedAt`. One per device (id = SHA-256 of the
  machine id / ANDROID_ID / browser traits, `TrialIdentity`); trial drops
  bump it in the same commit; never deleted.
- `orders/{id}`: a Premium purchase: `uid`, `planId`, `dropMb`, `months`,
  `amountCents`, `currency`, `provider` (`abacatepay | play`), `env`
  (`sandbox | production`), `status` (`pending → paid`, or
  `refunded | disputed`), `checkoutId` / `playOrderId`, `createdAt`,
  `paidAt`, `grantedUntil`. Written only by the functions; the buyer can read
  their own (that's how the app learns a checkout was paid).
- `billing/settings`: `sandboxTesters` (emails allowed to pay in sandbox,
  besides `tier: dev`). Closed to clients; the owner edits it in the console.
- `config/app`: `maintenance` (bool) and `message`. World-readable, never
  writable from clients; the owner flips it in the console. `AppConfigService`
  reads it without auth; `MaintenanceGate` shows the pause screen and the
  rules refuse new drops/handshakes while it is on. Fails open.
- `nearby/{beaconId}`: `ownerUid`, `ownerEmail` (must equal the auth
  token's email), `deviceName`, `platform`, `createdAt`, `expiresAt` (≤ 10
  min), optional `deviceId`: the install's id (`DeviceIdentity.installId`,
  or the `pushTokens` id on Android with push), so `NearbySender.devices`
  lists one entry per device; a receiver also withdraws beacons a killed
  run left behind (`burner.nearby.beacons` in prefs). Other people's
  beacons are get-by-id only (knowing the id proves you
  heard the Bluetooth beacon); you may list **your own** (`ownerUid == uid`),
  which is how your devices find each other without Bluetooth (web too).
- `handshakes/{id}`: `beaconId`, `fromUid`, `fromEmail`, `fromName`, `toUid`,
  `nonce`, `fileCount`, `totalBytes`, `hasText`, `files[] {name,type,size}`
  (preview for the receiver, ≤ 20, optional), `status`
  (`pending → accepted|declined → delivered`, or `cancelled`), `dropCode`,
  `createdAt`, `expiresAt` (≤ 3 min). Create requires a live beacon owned by
  `toUid`; each party may only make its own transition.
- `pushTokens/{deviceId}`: `ownerUid`, `token` (FCM), `platform`
  (`android`), `updatedAt`. Owner-only; `deviceId` is 20 random
  `[A-Za-z0-9]` kept in prefs (a new one if another account owns it).
- Storage: `drops/{ownerUid}/{folder}/{index}_{safeName}`. `folder` is a
  20-char random id for private drops, or the drop's token for public drops.
  The public Storage rule uses it to `firestore.get` the drop.

Flow: upload files → one Firestore `commit` creates the drop
(`currentDocument.exists=false`) and bumps usage. On a code collision the
commit fails (ALREADY_EXISTS or PERMISSION_DENIED) and `create` retries with a
new code. If the commit fails, uploaded files are deleted.

Saving: `saveDownloadedFile` (conditional import) returns a `SavedFile`.
Linux writes to Downloads; Android 10+ copies into `Download/Peteca` through
MediaStore (`burner/files` channel in `MainActivity.kt`, `AndroidFiles`), older
Android falls back to the SAF dialog. Don't call path_provider on Android: its
JNI lookup throws `ClassNotFoundException: android/content/Context` on the shared
engine; `AndroidFiles.cacheDir()` (`FilesChannel.kt`) gives a scratch folder. `revealSavedFile` opens the folder
(D-Bus `FileManager1.ShowItems`, then `xdg-open`; Android `revealDownloads`).
`showSaved` adds the **Show in folder** snackbar action.

Background receiving: `NearbySettings` (prefs: stay visible, visible to
everyone, trusted emails) feeds `NearbyReceiver`, which renews its beacon
(`renewMargin`) when staying visible and auto-accepts own-account and trusted
senders. `NearbyInbox` (lib/nearby) owns request/delivery handling: dialog when
the app is in front, `AppNotifier` notification (Accept/Always/Decline) when it
isn't, `IncomingTransfer` downloads and saves a delivery, `BackgroundHost` starts
the Android foreground service. Android keeps one shared `FlutterEngine`
(`EngineHolder.kt`) alive with `ReceiverService.kt`, so Dart keeps running with
the activity gone; notifications live in `AppNotifications.kt`. Ubuntu stays
alive in the tray and uses `notify-send` (`LinuxNotifier`).

Receiving: `find` (GET) → `markReceived` (download +1, set `burned` and
`burnedAt` when burn-after-read) → per-file download.

Public links (`?p=<token>`): `main.dart` reads the token and `BurnerApp`
shows `PublicReceiveScreen` instead of the auth gate. It uses
`FirestoreClient.anonymous` / `StorageClient.anonymous` (no token, `?key=`).
The steps are `findPublic` → the user taps Open → `openPublic` (burn) →
`downloadPublic`. Files stay readable for `DropService.publicDownloadWindow`
(15 min, mirrored in `storage.rules`) after `burnedAt`. Pasting a public link
into the in-app Receive page pushes the same screen.

Nearby flow: receiver `NearbyReceiver.start()` → random beacon id →
`publishBeacon` + BLE advertise → polls `handshakes` (toUid == me). Sender
`NearbySender.startScan()` → BLE sightings → `lookup(beaconId)` →
`sendTo` creates a pending handshake → both UIs show
`Handshake.verificationCode` → receiver accepts → sender uploads a private
burn-after-read drop (10 min TTL) → `deliver(code)` → receiver opens it on the
Receive page. Bluetooth carries only the beacon id; no GATT connections.

Push for Nearby requests (Android): `PushService` (lib/push) stores the FCM
token in `pushTokens/{deviceId}` and the beacon carries `deviceId`. On
handshake create, the `pushNearbyRequest` function (functions/index.js,
region `southamerica-east1`) checks that the token's owner is `toUid` and
sends a high-priority data message. `PetecaMessagingService.kt` hands it to
Dart (`burner/push` → `NearbyInbox._onPush` → `NearbyReceiver.claimPushed`,
which re-reads the handshake and de-duplicates with polling) or, with Dart
not running, shows `RequestNotification.kt` natively; its tap/buttons open
the app and arrive through `takeInitial`. Firebase is configured on Android
from `FIREBASE_ANDROID_*` / `FIREBASE_MESSAGING_SENDER_ID` in
`config/firebase.env.json`, turned into string resources by
`android/app/build.gradle.kts` (no google-services.json); without them
there's just no push. The native strings (values*/strings.xml) and the
emoji per file type (`FileKind`) are duplicated in Kotlin.

Share intake: `MainActivity.kt` copies `content://` URIs into
`cacheDir/shared/<ts>/<i>/<name>` (one folder per file keeps the name, since
`XFile.name` comes from the path) and sends paths over `burner/share`
(`takeInitialShare` on cold start, `onShare` when already running).

Cleanup without a backend: on app start, `DropService.cleanup()` deletes the
current user's expired/burned drops and their files. The backstop for users
who never return is a Firestore TTL policy on `drops.expiresAt` and a bucket
lifecycle rule (`storage-lifecycle.json`); see README.

## Keep these in sync

Limits are duplicated by necessity (rules can't import Dart):

| Limit | Dart (`DropLimits`) | Rules |
| --- | --- | --- |
| 20 files per drop | `maxFiles` | `firestore.rules` |
| 100 000 text chars | `maxTextChars` | `firestore.rules` |
| 7-day max expiry | `maxTtl` | `firestore.rules` (+5 min skew) |
| Code alphabet/length | `DropCodes` | `firestore.rules` regex |
| Drop document fields | `Drop.toCreateMap` | `dropFields()` |
| Public token length | `DropCodes.publicTokenLength` | both rules files |
| Public download window | `DropService.publicDownloadWindow` | `storage.rules` |
| Usage fields | `UsageStats` / `DropService` | `counters()` |
| Terms version | `TermsLimits.current` | `acceptedTerms()` / `acceptsTerms()` |
| Files consent version | `FilesConsentLimits.current` | `acceptsFilesConsent()` |
| Drop size per plan (25 / 80-250 / 250 MB) | `TierPolicy`, `AccountProfile.policyAt` | `dropCapBytes()` + `filesBytes()` in `firestore.rules`, `maxFileBytes()` in `storage.rules` |
| Hard drop cap 250 MB | `DropLimits.maxDropBytes` | the dev branch of the rules above |
| Premium plans, prices, ids | `PremiumCatalog` | `functions/catalog.js` (checked by tests on both sides) |
| Dropmail fields, 7 days | `Drop.toCreateMap`, `DropLimits.mailboxTtl` | `optionalFields()` / `validMailbox()` |
| Trial: 3 sends | `TrialLimits.maxSends` | `validTrial()`, `trials` rule |
| Play account hash (SHA-256 of uid) | `PlayStore.accountHash` | `accountHash` in `functions/billing.js` |
| Visible for 10 min, request 3 min | `NearbyLimits` | `firestore.rules` (+1 min skew) |
| Device name ≤ 40 chars | `NearbyLimits.maxDeviceName` | `firestore.rules` |
| Beacon id = 24 hex chars | `BeaconPayload.idBytes` | `firestore.rules` regex |
| Handshake fields | `NearbyService.request` | `handshakes` create rule |
| Push payload / token fields | `PushService`, `RequestNotification.kt` | `functions/index.js`, `pushTokens` rule |
| Ticket fields and sizes | `SupportService` / `TicketLimits` | `tickets` create rule |

If you change the drop document shape, update `firestore.rules` too or
creates will be denied.

## Ubuntu desktop integration

`lib/desktop/` (conditional import; no-op on web/Android): `tray_manager`
0.5.x (AppIndicator, needs `libayatana-appindicator3-dev` to build) +
`window_manager` 0.5.x (close to tray). Newer versions need Dart 3.13. The
menu labels are localized by `HomeScreen`. "Start with Ubuntu" writes
`~/.config/autostart/com.example.burner.desktop` with `--hidden`; the Linux
runner (`my_application.cc`) then skips showing the window on first frame.

Window chrome: `linux/runner/my_application.cc` creates an undecorated,
transparent GTK window (RGBA visual when composited) and
`lib/desktop/window_frame_linux.dart` draws the title bar, edge-resize and
rounded corners (`BurnerApp.builder`, only when `DesktopIntegration.customFrame`).
The title bar's close button goes through `windowManager.close()`, so the
close-to-tray behaviour still applies.

## Google sign-in

Behind `BURNER_GOOGLE_SIGNIN_ENABLED` (off). `AuthService.signInWithGoogle`
posts Google's ID token to `accounts:signInWithIdp` (no backend). Where the
token comes from (`lib/auth/google_sign_in*.dart`, conditional import;
`createGoogleSignIn` returns null on a platform whose client id is empty,
which hides the button):

- Android: the `google_sign_in` plugin (Credential Manager) with
  `PETECA_GOOGLE_WEB_CLIENT_ID` as the server client id; the Android OAuth
  client is matched by package name + signing-key SHA-1.
- Ubuntu/Windows: `DesktopGoogleSignIn`, OAuth for installed apps: the
  browser, a one-off `127.0.0.1` loopback, PKCE, then the code is exchanged
  at `oauth2.googleapis.com/token` with the Desktop client
  (`PETECA_GOOGLE_DESKTOP_CLIENT_ID` / `_SECRET`; Google doesn't treat that
  secret as confidential). The browser ends on `web/google.html?done=1`.
- Web: `WebGoogleSignIn`, a popup with `response_type=id_token` that lands
  on `web/google.html`, which sends the token back over a BroadcastChannel
  (Google's pages cut `window.opener`), checked against the nonce.

A Google user Firebase hasn't seen gets an account only when
`BURNER_SIGNUP_ENABLED`; otherwise it's deleted again (`GOOGLE_NO_ACCOUNT`).
An existing email/password account with the same email becomes that
account (Google is a trusted provider). During a trial, Google is linked to
the trial account (same uid). `AuthUser.provider` (persisted) tells email
and Google accounts apart; deleting a Google account re-authenticates with
a fresh Google sign-in (`AccountDeletion.runWithGoogle`). The button uses a
neutral icon until the official "G" mark is added (see TODO.md).

## Bot protection on auth

Firebase Auth's reCAPTCHA Enterprise protection for email/password
(Identity Platform; console: Authentication → Settings → reCAPTCHA, or the
`recaptchaConfig` of the project config). Firebase verifies the token, so
there's no backend. `BotCheck` (lib/auth) reads `GET v2/recaptchaConfig?key=`
(site key + `EMAIL_PASSWORD_PROVIDER` state) and adds `captchaResponse`
(`captchaResp` for sendOobCode) + `clientType` + `recaptchaVersion` to
`AuthService`'s sign-in/sign-up/reset. Actions: `signInWithPassword`,
`signUpPassword`, `getOobCode`. Token sources (`createCaptchaSolver`): web
loads `enterprise.js`; Android uses the native SDK (`RecaptchaChannel.kt`,
`burner/recaptcha`, Android key, `CLIENT_TYPE_ANDROID`); Ubuntu/Windows open
`web/captcha.html` on Hosting in the browser, which redirects the token to a
one-off `127.0.0.1` server (web key), and only when the state is ENFORCE.
It fails open when the state is OFF or the config can't be read; a
`*RECAPTCHA*` error re-reads the config and retries once. Roll out with
AUDIT, and only ENFORCE once old app versions are gone (they send no
token and would be locked out).

## Analytics, conversions and crashes

`lib/telemetry/` (see `docs/ANALYTICS.md` for the event list and console
setup). `Telemetry.instance` is a process-wide no-op until `main.dart`
installs a configured one, so tests send nothing. Two REST sinks, no SDK:

- `AnalyticsClient`: GA4 Measurement Protocol (`/mp/collect`), batched, with
  a random install id from prefs. Sent as `text/plain` so the web build
  makes a CORS-simple request (the endpoint answers no preflight).
- `ErrorReporter`: Cloud Error Reporting `events:report` with the Firebase
  API key. Dart traces aren't parsed there, so it sends `reportLocation`
  from `StackLocation.parse`. De-duplicated, capped per run.

Crashes come from `FlutterError.onError` + `PlatformDispatcher.onError`;
handled errors that `describeError` has no message for are reported too
(network errors are ignored). Events live in the services (`drop_create`,
`drop_receive`…) and pages (`screen_view`). Never put the uid, email, codes,
file names or text in an event. The user can opt out (account menu,
`telemetry.enabled` in prefs). On the web nothing is sent and no analytics
id is stored until the visitor answers the cookie banner (`CookieBanner`,
`Telemetry.load(askFirst: kIsWeb)` / `undecided`); "Essential only" also
erases the id. The apps start on. Config: `PETECA_GA_MEASUREMENT_ID`,
`PETECA_GA_API_SECRET`, `PETECA_ERROR_REPORTING` in `config/firebase.env.json`;
empty = off.

## Account deletion

`AccountDeletion` (lib/services) re-authenticates with the password, then
deletes the user's drops + files, `nearby` beacons, `tickets`, `pushTokens`, the
`users/{uid}` profile, finally the Auth account (`accounts:delete`), and
this device's Send drafts. `orders` are kept (payment records). The
rules allow deleting your own profile and tickets for this. Keep it in sync
when a new per-user collection is added.

## Support tickets

`lib/support/`: `SupportService` creates `tickets/{id}` (`uid`, `email`,
`category` bug|question|billing|other, `subject` ≤ 120, `message` ≤ 4000,
`platform`, `appVersion`, `status` open|answered|closed, `createdAt`) and lists
the user's own; the rules allow create/read-own only, so the owner changes
`status` in the console. There's no backend to send notifications, so
`SupportContact` opens the user's email app (`mailto:`) and/or Telegram
(`t.me/<user>?text=`) with the ticket written out, addressed to
`PETECA_SUPPORT_EMAIL` / `PETECA_SUPPORT_TELEGRAM` from `config/plans.env.json`.
Don't put a bot token or email API key in the app instead: it would be public.
`HelpPage` holds the FAQ (l10n `faq*`) and the ticket form.

## Running costs

Budget: ≤ US$200/month for 200–300 users; the math is in `docs/COSTS.md`.
The driver is Nearby polling (every check is a billed Firestore read), so
`NearbyReceiver` polls every 3 s on screen and 30 s in the background
(`setForeground`, driven by `HomeScreen`'s `AppLifecycleListener`), and web
stops being visible while its tab is hidden. Dropmail (`DropmailInbox`)
lists the user's drops every 2 min, only for Premium/dev accounts and only
while the app is in front. Redo the table before making any polling faster.

## Releases and updates

A release has `burner-<v>.apk`, `burner_<v>_amd64.deb`, `burner-setup-<v>.exe`
and `SHA256SUMS.txt`. The apk and deb are built locally (`flutter build apk
--release`, `flutter build linux --release` + `tool/build_deb.sh`); the Windows
installer is built by `.github/workflows/windows-release.yml` when the tag is
pushed (needs the `FIREBASE_ENV_JSON` secret). `lib/updates/` is the desktop
self-updater: `UpdateChecker` reads `releases/latest` from GitHub, picks the
asset by platform (`.deb` / `*setup*.exe`), `UpdateController` downloads it,
verifies it against `SHA256SUMS.txt` and `UpdateInstaller` runs it (`pkexec
apt-get install` on Ubuntu, the Inno Setup installer on Windows). Keep the asset
names in `release_info.dart` in sync with the release.

`tool/release.sh` does a whole release in one go (builds, GitHub release,
Hosting, ApkDrop) once the version is bumped, CHANGELOG updated and the branch
pushed.

The Android build is also published to ApkDrop (https://apk-drop-314.web.app)
with `tool/publish_apkdrop.sh [--no-build] ["notes"]`, which runs the apkdrop
CLI from `../apk-drop/cli` (override with `APKDROP_CLI`). It needs
`APKDROP_TOKEN` or a stored `apkdrop login`; without one it only prints what to
upload. Notes default to the version's CHANGELOG section. ApkDrop needs a new
versionCode (the `+N` in `version:`) for every upload. This machine has the
token stored (`~/.config/apkdrop/credentials.json`). In CI the `apkdrop` job
of `windows-release.yml` publishes the release apk, using the secrets
`APKDROP_TOKEN` and `APKDROP_CLI_REPO_TOKEN` (read access to the private
`r314-softw/apk-drop`, where the CLI lives); without the second it is skipped
and `tool/release.sh` uploads locally instead.

## Translations

All UI text goes through `context.l10n` (`AppLocalizations`, gen-l10n).
Strings live in `tool/l10n_strings.py` (EN/ES/PT side by side): add or change
them there, then `python3 tool/l10n_strings.py && flutter gen-l10n`. The
generated `lib/l10n/*.dart` and `*.arb` are committed. Services never return
English sentences: they throw/return typed values (`DropProblem`,
`NearbyNotice`, `SavedFile`, `FirebaseRestException.code`) and
`ui/errors.dart` translates them. `LocaleController` holds the user's choice.
`ThemeController` (`ui/theme_controller.dart`) does the same for light /
dark / system (account menu → Appearance).

## Motion

Use the ui_kit pieces: `StaggeredColumn` / `FadeSlideIn` (bottom-up entrance),
`AnimatedTabStack` (tab slides), `Pressable` (press/hover), `PopIn`,
`Floating`, `CountUp`, `SuccessCheck`; page routes use
`SlideFadePageTransitionsBuilder`. Each respects `Motion.reduced`. Delays use
cancellable `Timer`s (tests fail on pending timers). Some elements loop
(`Floating`, `PulseRings`), so `pumpAndSettle` never settles: pump in steps.

## Third-party licences

`flutter_blue_plus` is free for personal/nonprofit use only; commercial use
needs its paid licence. `connect()` declares `License.nonprofit`.

## Feature flags

`lib/config/features.dart` holds build-time flags read with
`bool.fromEnvironment`. They're set in `config/firebase.env.json`.

- `BURNER_SIGNUP_ENABLED` (default `false`): shows "Create an account".
  The sign-up code is kept; it's hidden until the owner enables it.

- `BURNER_PAYWALL_ENABLED` (default `false`, set in `config/plans*.env.json`):
  shows the Premium sheet when a free user hits a limit, **Plans** in the
  account menu, and the Dropmail tab to free users (as an upsell).

- `BURNER_TRIAL_ENABLED` (default `false`, needs `BURNER_SIGNUP_ENABLED`):
  "Try without an account" on the sign-in screen. Needs the Anonymous
  provider enabled in Firebase Authentication.

## Closed beta on the website

Web builds show a "BETA · in development" strip in the accent colour on top (`BetaRibbon`,
`ui/beta.dart`, added in `BurnerApp.builder` when `kIsWeb`). While
`PETECA_WEB_ACCESS_KEY` (in `config/firebase.env.json`) is set, the
*deployed* site shows `ClosedBetaPage` instead of the app unless the visit
carries `?access=<key>` once (remembered in that browser's storage).
`WebAccess` (lib/config) decides; localhost, desktop and Android are never
gated, and public links (`?p=`) still open. The key is inside the web
JavaScript, so it keeps the general public out but isn't security. To open
the site to everyone, empty the key and redeploy Hosting; to lock testers
out again, change it.

## Plans, prices and payments

**Peteca Premium** is prepaid (one charge, no renewal): a drop size (80, 150
or 250 MB per drop, all files together) for 3, 6 or 12 months, plus
Dropmail and a 2 GB daily window. Free is 25 MB per drop and 100 MB per day.
`lib/billing/premium_catalog.dart` and `functions/catalog.js` hold the
table (ids like `premium_150_6m`, also the Play product ids). Buying again
adds the months after the current end; a smaller size than the active one
isn't sold (`smaller_than_active`); a bigger one upgrades.

Config: `config/plans.env.json` (release builds, `tool/release.sh`) and
`config/plans.sandbox.env.json` (test builds). Keys:
`BURNER_PAYWALL_ENABLED`, `PETECA_CURRENCY`, `PETECA_PAYMENT_ENV`
(`sandbox | production`: which AbacatePay key the functions charge with),
`PETECA_ANDROID_BILLING` (`play` for Play Store builds, `abacatepay` for
sideloaded ones), `PETECA_FUNCTIONS_REGION`, support contacts.

Flow (`lib/billing/`, `PremiumSheet` in `ui/paywall_sheet.dart`):
- Web/desktop (and Android with `abacatepay`): `AbacatePayStore` →
  `BillingApi.createCheckout` (ID token) → the function creates the
  AbacatePay product on demand (externalId `<plan>_<cents>`), the checkout
  (`externalId` = order id) and `orders/{id}`, and returns the page URL →
  the app opens it and polls `orders/{id}` → the `abacatepayWebhook`
  (`X-Webhook-Secret` + HMAC `X-Webhook-Signature`) marks it paid and sets
  the plan. The page returns to `https://<project>.web.app/?checkout=<order>`,
  which opens the sheet waiting for that order.
- Android with `play`: `PlayStore` (in_app_purchase, consumable products,
  `applicationUserName` = SHA-256 of the uid) → `verifyPlayPurchase` checks
  the token with the Play Developer API, grants and acknowledges → the app
  consumes it. Unverified purchases are retried on the next start.
- Sandbox: only `tier: dev` accounts and `billing/settings.sandboxTesters`
  can pay (`testers_only`), so a sandbox build can't hand out free Premium.
  Keys are Secret Manager secrets `ABACATEPAY_KEY_SANDBOX` (`abc_dev_…`),
  `ABACATEPAY_KEY_PRODUCTION` (`abc_prod_…`), `ABACATEPAY_WEBHOOK_SECRET`.
  Non-secret parameters (`PLAY_PACKAGE_NAME`) are in `functions/.env`; a
  non-interactive deploy fails without them.
- Refunds/disputes (`checkout.refunded|disputed`) take the months back.
  Play refunds aren't handled yet (needs Real-time developer notifications).

## Changelog

Add every user-visible change to `CHANGELOG.md` under `[Unreleased]`
(Keep a Changelog format). On release, move it under a new version heading
and bump `version:` in `pubspec.yaml`.

## TODO

Planned work lives in `TODO.md`. When an item ships, remove it there and add
it to `CHANGELOG.md`.

## Commands

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d linux   --dart-define-from-file=config/firebase.env.json --dart-define-from-file=config/plans.env.json
flutter run -d chrome  --dart-define-from-file=config/firebase.env.json --dart-define-from-file=config/plans.env.json
flutter run -d <android-device> --dart-define-from-file=config/firebase.env.json --dart-define-from-file=config/plans.env.json
flutter build web --dart-define-from-file=config/firebase.env.json --dart-define-from-file=config/plans.env.json && firebase deploy --only hosting
firebase deploy --only firestore:rules,storage
firebase deploy --only functions   # functions/: cd functions && npm install first
cd functions && npm test           # payment functions (pure parts)
# Test build against the AbacatePay sandbox:
flutter run -d chrome --dart-define-from-file=config/firebase.env.json --dart-define-from-file=config/plans.sandbox.env.json
```

`config/firebase.env.json` is gitignored; `config/firebase.env.example.json`
is the template. Without it the app shows `SetupRequiredApp`.

## Branding

- The app name shown to users is **Peteca** (it was Burner until 1.4.1;
  in Portuguese it is feminine: "a Peteca"). Code identifiers (`BurnerTheme`,
  `BurnerColors`, `BurnerApp`…), l10n keys and storage keys keep the old name. The package, binary
  and folder names stay `burner`.
- The icon is a shuttlecock ("peteca") drawn as an outline: mist
  (`#DFF4FF`) on an ink (`#000C12`) squircle. The designed sources are in
  `assets/branding/source/` (dark/light, squircle/round, and the outline
  alone in ink and white); `tool/generate_icons.py` renders every
  platform's icons, splash images, the tray icon and the in-app mark
  (`assets/branding/mark*.png`, which `PetecaMark` tints: the theme's text
  colour, or `brandMist` on the always-dark screens). Re-run the script
  rather than editing PNGs.
- The palette is monochrome, one hue (~200°) from `brandInk` to
  `brandMist`: dark mode is mist on ink, light mode ink on mist. The accent
  flips with the mode, so gradients and the text on them are per-mode
  tokens (`accentGradient` + `onAccent`, `secondaryGradient` +
  `onSecondary` for Nearby, `brandBlue` at mid strength). Red (`danger`) is
  the only other colour, for errors and burn. Sign-in, splash and the
  closed-beta page are always ink (`nightGradient`).
- Splash: Android uses `drawable*/launch_background.xml` (API ≤30) and
  `values*-v31/styles.xml` (API 31+). Web uses the `#splash` div in
  `web/index.html`, removed on `flutter-first-frame`. All platforms then show
  `SplashScreen` while the session restores. On Linux that's the only splash;
  the GTK window appears on the first frame with the brand background.
- Typography: bundled **Inter** (400/500/600/700) for UI and **JetBrains
  Mono** Bold for codes (`assets/fonts/`, SIL OFL). No runtime font fetching.
- Use the design system, not raw values: colours from `BurnerColors.of`,
  spacing from `Space`, radii from `Radii`, durations via `Motion.of(context,
  …)` (zero when the OS asks for reduced motion). Build screens from
  `ui_kit.dart` components; add new shared pieces there.
- Brand colours are duplicated in `BurnerTheme`, `generate_icons.py`,
  `android/.../values/colors.xml`, `web/index.html`, `web/share.html`,
  `web/manifest.json`, `linux/runner/my_application.cc` and the Kotlin
  notifications' `setColor`. Change them together.
- Android notification icon: `drawable-*/ic_stat_peteca.png`, a white shuttlecock on
  transparent (Android only uses its alpha), also from `generate_icons.py`.
  Never pass the launcher mipmap to `setSmallIcon`.
- Linux window icon: `linux/icons/burner.png` is installed to `data/` by
  CMake and loaded in `my_application.cc`. GNOME/Wayland takes the dock icon
  from the desktop entry that `linux/install-desktop-entry.sh` writes.

## Conventions and gotchas

- Share links point to `/s` (`firebase.json` rewrites it to
  `web/share.html`). That page only carries the link-preview meta tags ("Someone
  sent you a burner") and forwards to `./` with the same query. Preview bots
  don't run JS, and Hosting can't vary `index.html` by query string, so the
  separate path is the backend-free way to get a custom preview. Don't add a
  `/s/` rewrite: `./` would loop.

- Deploy storage rules interactively. `storage.rules` uses `firestore.get`,
  which needs `roles/firebaserules.firestoreServiceAgent` on the Storage
  service agent. The CLI only offers the grant in an interactive run and only
  when the rules file changed. Without it, public downloads return 403.

- Firebase REST auth headers: Firestore uses `Authorization: Bearer <idToken>`,
  Storage uses `Authorization: Firebase <idToken>`.
- Firestore REST integers are strings (`integerValue: "42"`); use
  `FirestoreCodec`, don't hand-build Value JSON.
- A GET on a missing or hidden drop returns 403 (rules can't evaluate
  `resource.data` on a null doc), so `find` treats PERMISSION_DENIED as "not
  found".
- `DropTarget` must be disabled when its page is hidden (`SendPage.dropEnabled`)
  or it keeps catching drops.
- On web, upload progress jumps to 100% before the network send finishes
  (BrowserClient buffers the body). Downloads on web need bucket CORS
  (`storage-cors.json`).
- `file_picker` on Linux needs `zenity` (or `kdialog`) installed.
- Nearby is testable without Bluetooth: `FakeRadio` (`test/support/fakes.dart`)
  plus `FakeFirebase` (`test/support/fake_firebase.dart`, an in-memory REST
  fake that does NOT evaluate rules) run full two-account flows.
- Widget tests that screenshot or assert on lists: `FadeSlideIn` needs several
  frames (`pump` in steps), not one long `pump`.
- BLE advertisement uses company id 0xFFFF (reserved for testing) + magic
  `BR` + version byte. Keep the payload ≤ 31 bytes (legacy advertising).
- Tests use `MockClient` from `package:http/testing.dart`; services take an
  optional `http.Client` for that reason. Rules have emulator tests in
  `test/rules/` (Node + Java): `(cd test/rules && npm install)` then
  `firebase emulators:exec --only firestore,storage --project demo-peteca "npm --prefix test/rules test"`.
  They cover plans, Dropmail, the trial, orders and Storage sizes, not
  Nearby yet. Run them after changing either rules file.
- Commit messages and code comments in English. Run `flutter analyze` and
  `flutter test` before committing.
