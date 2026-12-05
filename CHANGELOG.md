# Changelog

All notable changes to Peteca are listed here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and versions follow [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [1.18.0] - 2026-12-05

### Added
- **Plans (test payments):** Peteca Premium appears in the account menu,
  on Dropmail and when a drop is over the free limit. Payments run in the
  AbacatePay sandbox for now, open to testers only.

## [1.17.0] - 2026-12-04

### Added
- **Create an account:** new people can sign up from the sign-in screen.
- **Continue with Google:** sign in or sign up with your Google account.
  An existing Peteca account with the same email becomes that account.

## [1.16.0] - 2026-12-04

### Added
- **Your plan on your avatar:** a small Free, Premium or Dev tag on the
  account button, and next to your email in the account menu.

## [1.15.0] - 2026-12-04

### Added
- **Previews on Send:** pictures you pick show a thumbnail, and every file
  shows its type (PDF, MP4…) next to its size.
- **Before your first send**, Peteca explains how your files and text are
  stored, who can open them and when they're deleted, and asks you to agree
  (once per account).
- **Web:** a cookie banner. Usage measurement and error reports start only
  if you accept; "Essential only" keeps just what's needed to sign in.

### Changed
- **A livelier loading screen:** the shuttlecock sways while Peteca starts,
  and the website's loading page matches the app's.

### Fixed
- **Nearby:** your devices no longer show up several times in the send
  list (one entry per device, even after it renewed its visibility or the
  app was closed abruptly).

## [1.14.0] - 2026-12-04

### Added
- **Light or dark, your choice:** account menu → Appearance picks Light,
  Dark or the system setting. It's remembered on each device.

## [1.13.0] - 2026-12-04

### Added
- **Web:** a "BETA · in development" strip across the top, and the website
  is a closed beta for now: visitors see a "closed beta" page unless they
  were given the access link. Public share links still open.

### Changed
- **New look:** a new outline shuttlecock icon and a calmer, single-colour
  palette, deep ink in dark mode and pale mist in light mode, on every
  platform (app icons, splash, tray and notifications).

### Fixed
- In light mode, the sign-in screen, the closed-beta page and the desktop
  layout no longer show dark text on a dark background.

## [1.12.0] - 2026-12-04

### Added
- **Drafts are kept:** what you type on Send, the options you picked and
  (on Ubuntu and Android) the files you chose are still there after you
  leave the app or reload the page. They're kept only on this device, per
  account, and cleared once sent.
- **Ready for Peteca Premium** (not on sale yet): pay once (PIX or card, or
  Google Play on Android) for 3, 6 or 12 months of bigger drops, 80, 150 or
  250 MB at a time, plus up to 2 GB a day. It won't renew by itself.
- **Dropmail** (comes with Premium): send files and notes to your own
  devices instead of making a code. Every device signed in to your account
  gets them, even one that was off, for up to 7 days.
- **Ready for trying Peteca without an account** (not switched on yet):
  three free sends before signing up, keeping what you sent.

### Changed
- **Limits are per drop:** the free plan sends up to 25 MB per drop (all
  files together) and 100 MB a day; before, the limit was 25 MB per file.
- **New look:** Peteca has a new icon, a shuttlecock ("peteca"), on every
  platform. The app follows it: gold buttons and highlights, teal for
  Nearby, and warm olive-tinted backgrounds in dark and light mode.

## [1.11.1] - 2026-12-04

### Changed
- Usage analytics and crash reports are now switched on (1.11.0 shipped
  them turned off). They stay anonymous and can still be turned off in the
  account menu.

## [1.11.0] - 2026-12-04

### Added

- Anonymous usage analytics and crash reports, to find bugs and see what
  works. No email, codes, file names or text are sent. Turn it off in the
  account menu (**Share usage and crash reports**); the Help page explains
  what is collected.

### Changed
- Refreshed look: a warmer sign-in screen with a bigger flame, larger
  text and fields, an icon on the sign-in button, a lighter navigation bar
  and rail that highlight the current page in ember, and a blue Nearby
  button.

## [1.10.0] - 2026-12-03

### Added
- **Ready for bot protection on sign-in:** signing in, creating an account
  and resetting a password can carry a Google reCAPTCHA check, so scripts
  can't hammer the login. It runs invisibly on the web and Android. On
  Ubuntu and Windows, once the check is enforced, your browser opens for a
  moment to confirm you're not a bot. Nothing changes until it is switched
  on in Firebase.

### Fixed
- The "Choose files to send" box no longer runs off the side of the screen
  on phones and narrow browser windows: its icon, text and button stack
  there. On wider screens the title and hint no longer run together.

## [1.9.0] - 2026-12-02

### Added
- **Requests arrive by push too (Android):** a Nearby send request now also
  comes as a push notification, next to Bluetooth and polling, so it reaches
  the phone right away even when Peteca was in the background for a long
  time or Android closed it. Whichever arrives first opens the request;
  the other is ignored.
- **See what's coming before you accept:** the request pop-up on Android and
  Ubuntu lists each file with its type icon, name and size (and the text
  note), plus the check code. On Android it pops up over other apps (full
  screen on the lock screen where Android allows it); on Ubuntu it stays on
  screen until you answer. It disappears when the request expires.

## [1.8.0] - 2026-12-02

### Added
- **Delete account** (account menu): after you confirm with your password,
  it deletes your drops and their files, your Nearby devices, your support
  tickets, your profile and the account itself. Required by Google Play.

### Changed
- **Lower running cost and battery use:** a visible device checks for Nearby
  requests every 3 seconds only while Peteca is on screen, and every 30
  seconds in the background (it was every 2 seconds all the time). A
  transfer that was accepted still arrives right away. A hidden browser tab
  stops being visible and comes back when you return to it. See
  `docs/COSTS.md`.
- The Windows app and installer have the Peteca flame icon.

### Fixed
- The drop zone said "up to 100 MB each" to everyone; it now shows your own
  plan's limit (25 MB on the free plan).
- Changing a Nearby setting while a file was arriving could cancel the
  transfer.

## [1.7.1] - 2026-12-02

### Fixed
- Android notifications showed a blank square instead of the app icon. They
  now use a white flame silhouette (tinted with the brand color where Android
  shows color).

## [1.7.0] - 2026-12-02

### Added
- **Help & support** (account menu): frequently asked questions, and **Open a
  ticket** to report a problem. Tickets are saved in Firestore (`tickets`,
  with account, platform and app version), and the app then offers to send
  them to support by email and Telegram from the user's own apps. Set the
  addresses in `config/plans.env.json` (`PETECA_SUPPORT_EMAIL`,
  `PETECA_SUPPORT_TELEGRAM`). The user sees their tickets and their status.

## [1.6.0] - 2026-12-02

### Added
- **Plans and prices from one file:** `config/plans.env.json` sets the paid
  plan's name, features, currency and monthly/yearly prices, and every build
  (Android, Ubuntu, Windows, web) uses them.
- **Plans sheet:** shows the paid plan with its prices in the user's currency
  format and opens the payment page; **Plans** in the account menu. Behind
  `BURNER_PAYWALL_ENABLED`, still off.
- **Payment gateway hook, ready for AbacatePay:** paying opens the gateway's
  hosted payment link with the account id and email attached. Without a link
  the plan shows "Payments are coming soon".

## [1.5.1] - 2026-12-02

### Added
- **Download your own drop** from My drops: the drop's card has a
  **Download** button (and **Copy text** for text), so you don't have to copy
  your own code into another device.

### Changed
- The desktop window (Ubuntu and Windows) has one fixed size, 960 × 680; it
  can't be resized or maximized.

### Fixed
- Saving a download on Android failed with `ClassNotFoundException`
  (`android/content/Context`). Android no longer uses path_provider for the
  temporary copy, and saving works while the app is in the background too.
- On phones the Send and Receive titles were hidden behind the top bar.
- The drop card in My drops was taller than its content.

## [1.5.0] - 2026-12-02

### Changed
- **Burner is now Peteca.** Every label, window title, notification, the
  Android/web app name and the installers show the new name. Android saves
  downloads into `Download/Peteca`. Package, binary and repository names stay
  `burner`, so existing installs and auto-updates keep working.

## [1.4.1] - 2026-12-02

### Fixed
- The Windows installer now builds in the release workflow, so 1.4.1 is the
  first release with a `burner-setup-<version>.exe`.

## [1.4.0] - 2026-12-01

### Added
- **Automatic updates** (Ubuntu and Windows): Peteca checks GitHub for a newer
  release at start and every few hours, downloads it in the background, checks
  its SHA-256 and shows **Update and restart**. Turn it off, or check now, from
  the account menu. Ubuntu asks for your password once (`pkexec apt-get`).
- **Windows installer** (`burner-setup-<version>.exe`), built by GitHub Actions
  when a release tag is pushed.
- **Maintenance switch:** set `maintenance: true` (and an optional `message`)
  on the `config/app` document in the Firebase console to pause Peteca for
  everyone. The app shows a pause screen and the rules refuse new drops and
  Nearby requests until you switch it off.
- **Terms of use:** shown after sign-in until accepted. The accepted version
  and time are stored on the user (`termsVersion`, `termsAcceptedAt`) and the
  rules refuse new drops until they're accepted.
- **User tiers:** `users/{uid}.tier` is `dev` (no limits), `clientFree`
  (default: 25 MB per file, 100 MB per day) or `clientPaid` (placeholder).
  Only the owner can set it, in the Firebase console.
- **Paywall placeholder:** "Peteca Pro is coming soon" when a free user hits a
  limit, behind the `BURNER_PAYWALL_ENABLED` flag (off by default).

- **Show in folder:** after a download, a **Show in folder** button opens the
  file manager (Files on Android, your default file manager on Ubuntu with the
  file selected). **Download all** opens the folder by itself when it's done.

- **Always ready to receive:** Peteca stays visible nearby on its own (the
  beacon renews itself with a fresh random id every few minutes) and, on
  Android, a foreground service ("Peteca is visible nearby") keeps it
  receiving with the app closed. On Ubuntu it keeps receiving from the top bar.
- **Receive without a tap:** requests from your own devices are accepted
  automatically, and so are people you chose **Always accept from…** for. A
  delivered drop is downloaded and saved right away, and the folder opens.
- **Notifications:** a request from someone else shows a notification with
  Accept / Always accept / Decline, and received files show one with **Show in
  folder** (Android, and Ubuntu through `notify-send`).
- **Share with friends:** *Visible to people nearby* lets anyone with Peteca
  (their own account) find and send to you over Bluetooth; turn it off to be
  seen only by your own devices.

### Changed
- **Android downloads** are saved straight into `Download/Peteca` with no
  "save as" dialog (Android 10+; older versions still ask).
- **Ubuntu window:** Peteca draws its own title bar (drag, minimize,
  maximize, close) and has rounded corners instead of the native GNOME header
  bar. Needs a compositor (any normal Ubuntu session); without one the window
  stays square.
- A more compact type scale across the app.
- Free users are limited to 25 MB per file (Storage rules); set your own
  account to `dev` in the console to keep the old 100 MB.

## [1.3.0] - 2026-12-01

### Added
- **Ubuntu top bar:** a Peteca flame in the top bar with a menu (Open, Send
  files…, Receive a code, Be visible nearby, Start with Ubuntu, Quit). Closing
  the window keeps Peteca running there (you're asked once). "Start with
  Ubuntu" launches it hidden in the top bar at login.
- **Nearby on the web:** your own signed-in devices find each other without
  Bluetooth on every platform, so a browser can send to your phone and
  receive from it. In Chrome and Edge, **Find with Bluetooth** opens the
  browser's device list to reach other people's Peteca devices nearby.
- **Translations:** English, Español and Português, following the system
  language, with a picker on the sign-in screen and in the account menu.
- **Motion:** sections rise and fade in one after another, tabs slide in from
  the side they're picked on, pages slide in, code tiles pop in, numbers count
  up, cards respond to press and hover, and the drop zone icon floats. All of
  it switches off with the system's reduce-motion setting.
- Firestore TTL policies for `nearby`, `handshakes` and `drops`
  (`firestore.indexes.json`), so expired data is deleted automatically.

### Changed
- Nearby works with Bluetooth off or unavailable: you stay visible to your
  own devices and the app explains what Bluetooth would add.
- The Android and Ubuntu apps now advertise as connectable and serve their
  beacon ID on a read-only Bluetooth characteristic, so browsers can read it.
- Firestore rules let you list your own Nearby beacons (other people's are
  still get-by-ID only).

## [1.2.0] - 2026-12-01

### Added
- **Share to Peteca (Android):** Peteca appears in the system share sheet for
  files, photos, text and links, one or many at a time. Shared content lands on
  the Send page, also when the app was closed or you still had to sign in.
- **Open With Peteca (Ubuntu):** files passed on the command line
  (`burner a.pdf b.png`) or through **Open With** in the file manager are added
  to Send. The desktop-entry installer registers Peteca for that.
- **Nearby:** send to a device next to you without typing a code. The receiver
  taps **Be visible** (10 minutes) and broadcasts a short-lived random ID over
  Bluetooth LE. The sender scans, sees the device's name and verified account
  email, and sends a request. Both screens show the same 4-digit check code,
  and nothing uploads until the receiver taps **Accept**. Files then travel
  over the internet as a private, burn-after-read drop that opens on the
  receiver automatically. Bluetooth is used only for discovery and the
  handshake. Works in the Android and Ubuntu apps.
- Firestore rules for `nearby/{beaconId}` (readable by ID only, never listed)
  and `handshakes/{id}` (each party can make only its own moves).

### Changed
- **New look:** a design system with warm neutrals and the ember brand,
  bundled Inter and JetBrains Mono fonts, light and dark themes, a two-panel
  sign-in screen on desktop, the drop code shown as tiles, a redesigned drop
  zone, file-type icons, status pills, usage cards, empty states, and subtle
  motion that respects the system's reduce-motion setting.
- Share links now use `/s?code=…` and `/s?p=…`. In messengers they preview as
  "Someone sent you a burner" instead of the app's generic description. Older
  links without `/s` still work.

## [1.1.0] - 2026-11-19

### Added
- **Public links:** share a drop with someone who doesn't use Peteca. The
  link opens in any browser without signing in, works once, and burns when the
  receiver taps **Open**. Files stay downloadable for 15 minutes after that.
  Public links use a 24-character secret token instead of the short code.
- "Public link" toggle on the Send page; public drops are labelled in My drops.
- `BURNER_SIGNUP_ENABLED` build flag for the sign-up screen.
- This changelog.

### Changed
- Sign-up is hidden by default. Accounts are created in the Firebase console
  for now. Set `BURNER_SIGNUP_ENABLED` to `true` to bring it back.
- Burning a drop now records `burnedAt` (server time).
- Firestore and Storage rules allow token-less reads and burns of public drops
  only.

## [1.0.0] - 2026-11-18

### Added
- Send files (drag and drop or file picker) and text between devices with a
  6-character code, a link and a QR code.
- Receive by code or link, with per-file and "download all" downloads.
- Expiry of 10 minutes, 1 hour, 24 hours or 7 days, and an optional "burn
  after first open".
- My drops: your drops, their status and open count, and usage totals.
- Email and password sign-in through Firebase Auth, with password reset.
- Firestore and Storage security rules, Firebase Hosting config, bucket
  lifecycle and CORS files.
- Responsive layout: navigation rail on wide windows, bottom bar on phones.
- Flame app icon and splash screens for Android, web and Linux, plus an Ubuntu
  desktop-entry installer.
- Pure-Dart Firebase REST clients, so one code path covers Linux, web and
  Android.

[Unreleased]: https://github.com/r314-softw/burner/compare/v1.9.0...HEAD
[1.9.0]: https://github.com/r314-softw/burner/compare/v1.8.0...v1.9.0
[1.8.0]: https://github.com/r314-softw/burner/compare/v1.7.1...v1.8.0
[1.7.1]: https://github.com/r314-softw/burner/compare/v1.7.0...v1.7.1
[1.7.0]: https://github.com/r314-softw/burner/compare/v1.6.0...v1.7.0
[1.6.0]: https://github.com/r314-softw/burner/compare/v1.5.1...v1.6.0
[1.5.1]: https://github.com/r314-softw/burner/compare/v1.5.0...v1.5.1
[1.5.0]: https://github.com/r314-softw/burner/compare/v1.4.1...v1.5.0
[1.4.1]: https://github.com/r314-softw/burner/compare/v1.4.0...v1.4.1
[1.4.0]: https://github.com/r314-softw/burner/compare/v1.3.0...v1.4.0
[1.3.0]: https://github.com/r314-softw/burner/compare/v1.2.0...v1.3.0
[1.2.0]: https://github.com/r314-softw/burner/compare/v1.1.0...v1.2.0
[1.1.0]: https://github.com/r314-softw/burner/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/r314-softw/burner/releases/tag/v1.0.0
