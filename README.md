<div align="center">

<img src="assets/branding/icon.png" alt="Peteca icon" width="112">

# Peteca

**AirDrop-style sharing for Ubuntu, the web and Android.**

Drop files or text in, get a short code, link or QR code, and pick it up on another device. Drops expire and can burn after the first open.

[![Flutter](https://img.shields.io/badge/Flutter-3.44-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.12-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Auth%20%C2%B7%20Firestore%20%C2%B7%20Storage-FFCA28?logo=firebase&logoColor=black)](https://firebase.google.com)
[![Version](https://img.shields.io/badge/version-1.3.0-E8590C)](CHANGELOG.md)

[![Ubuntu](https://img.shields.io/badge/Ubuntu-E95420?logo=ubuntu&logoColor=white)](#running)
[![Web](https://img.shields.io/badge/Web-4285F4?logo=googlechrome&logoColor=white)](https://berner-314.web.app)
[![Android](https://img.shields.io/badge/Android-3DDC84?logo=android&logoColor=white)](#running)

</div>

---

Drag files (or paste text) into Peteca, get a short code like `ABC-234`, a
link and a QR code, then open that code on another device to download
everything. You can also send a **public link** to someone who doesn't use
Peteca: it opens in any browser without signing in and works once. Or skip
the code entirely with **Nearby**: devices around you find each other over
Bluetooth, you confirm a 4-digit code, and the files arrive.

There's no server. The app talks to Firebase directly (Auth, Cloud Firestore,
Cloud Storage), and the security rules in this repo decide who can do what.

## Screenshots

### Desktop (Ubuntu and web)

<table>
  <tr>
    <td align="center"><img src="assets/prints/v1.2/desktop-signin.png" alt="Sign-in screen with brand panel" width="420"><br><sub><b>Sign in</b></sub></td>
    <td align="center"><img src="assets/prints/v1.2/desktop-receive.png" alt="Receive: code entry and Nearby visibility" width="420"><br><sub><b>Receive</b>: code, link or Nearby</sub></td>
  </tr>
  <tr>
    <td align="center" colspan="2"><img src="assets/prints/v1.2/desktop-my-drops-light.png" alt="My drops in light mode: usage cards and drop list" width="640"><br><sub><b>My drops</b> (light mode): usage and status at a glance</sub></td>
  </tr>
</table>

### Mobile and Nearby

<table>
  <tr>
    <td align="center"><img src="assets/prints/v1.2/mobile-send.png" alt="Send on a phone" width="190"><br><sub><b>Send</b></sub></td>
    <td align="center"><img src="assets/prints/v1.2/mobile-nearby-visible.png" alt="Visible to nearby devices" width="190"><br><sub><b>Be visible</b></sub></td>
    <td align="center"><img src="assets/prints/v1.2/mobile-nearby-scan.png" alt="Scanning for nearby devices" width="190"><br><sub><b>Pick a device</b></sub></td>
    <td align="center"><img src="assets/prints/v1.2/mobile-nearby-request.png" alt="Incoming request with check code" width="190"><br><sub><b>Confirm the code</b></sub></td>
  </tr>
</table>

<sub>Rendered from the app with sample data. Earlier screenshots of the 1.1
design are in <code>assets/prints/</code>.</sub>

## Features

- **Drag and drop** files onto the window (Linux desktop and web), or pick
  them with the file chooser (all platforms).
- **Share to Peteca (Android):** pick Peteca in any app's share sheet. Files,
  photos, text and links land on the Send page.
- **Open With Peteca (Ubuntu):** right-click a file → Open With → Peteca, or
  run `burner file.pdf`; the files land on the Send page.
- **Nearby:** the receiver taps **Be visible**, the sender picks it from a
  list, both screens show the same check code, and the receiver accepts.
  Your own signed-in devices always find each other (web included, no
  Bluetooth). The Android and Ubuntu apps also find people around you over
  Bluetooth LE, and Chrome/Edge can too through **Find with Bluetooth**.
  Bluetooth only finds and identifies devices; files still go over the
  internet.
- **Ubuntu top bar:** a flame icon with Open, Send files…, Receive a code, Be
  visible nearby, Start with Ubuntu and Quit. Closing the window keeps Peteca
  running there.
- **English, Español, Português:** follows the system language; change it
  from the sign-in screen or the account menu.
- **Text drops**: send a note, link or snippet, with or without files.
- **Code, link and QR**: the link opens the web app with the code already
  filled in.
- **Expiry**: 10 minutes, 1 hour, 24 hours or 7 days.
- **Burn after first open**: only the first device that opens the code gets it.
- **My drops**: your drops, their status and open count, plus usage totals
  (drops sent/received, bytes uploaded/downloaded).
- **Public links**: share with someone who doesn't use Peteca. The link opens
  in any browser without signing in, works once, and burns when opened.
- **Signed-in users only** for everything else: without Firebase Auth, the only
  thing anyone can do is open a public link they were given.
- **Responsive and themed**: a side rail on wide windows, a bottom bar on
  phones, light and dark modes, bundled Inter / JetBrains Mono fonts, and
  motion that respects the system's reduce-motion setting.

## How it works

```
 Device A (sender)                          Device B (receiver)
 ─────────────────                          ───────────────────
 1. upload files ─────► Cloud Storage
    drops/{uid}/{random}/…
 2. commit ───────────► Firestore            4. GET drops/{code} ◄── enters code
    drops/{code}  + users/{uid} usage        5. downloads +1 (burn if needed)
 3. show code / link / QR  ─ ─ ─ ─ ─ ─ ─ ►   6. download files ◄── Cloud Storage
```

Every request carries the user's Firebase ID token, so the rules in
[`firestore.rules`](firestore.rules) and [`storage.rules`](storage.rules) are
enforced on every call.

## Firebase setup

You need a Firebase project on the **Blaze** plan. Cloud Storage for Firebase
requires it for new buckets, and the free usage quotas still apply.

1. **Authentication** → Sign-in method → enable **Email/Password**.
2. **Firestore Database** → create a database (Native mode).
3. **Storage** → get started (this creates the default bucket).
4. **Project settings** → General → *Your apps* → add a **Web app**. Copy
   `apiKey`, `projectId` and `storageBucket`.
5. Create the app config:

   ```bash
   cp config/firebase.env.example.json config/firebase.env.json
   ```

   Fill in the values. `BURNER_WEB_URL` is where you host the web build
   (for example `https://<project-id>.web.app`). It's used for share links;
   leave it empty if you don't host the web app. Public links need it.
   `BURNER_SIGNUP_ENABLED` shows the "Create an account" button; it's
   `false` for now, so create accounts in the Firebase console
   (Authentication → Users → Add user). This file is gitignored.

6. Deploy the rules (needs the [Firebase CLI](https://firebase.google.com/docs/cli)):

   ```bash
   firebase login
   firebase use --add            # pick your project
   firebase deploy --only firestore:rules,storage
   ```

   Run this interactively (not with `--non-interactive`). The first time, it
   asks to grant Cloud Storage an IAM role so `storage.rules` can read
   Firestore. Answer **Y**, or public-link downloads fail with 403.

7. **Auto-delete expired data.** The app cleans up a user's expired drops when
   they open it. For everything else, Firestore TTL policies on `expiresAt`
   (for `drops`, `nearby` and `handshakes`) are defined in
   `firestore.indexes.json`, and a bucket lifecycle rule removes old files:

   ```bash
   firebase deploy --only firestore:indexes
   ```

   ```bash
   # Storage: delete uploaded files older than 8 days (max expiry is 7)
   gcloud storage buckets update gs://<bucket> --lifecycle-file=storage-lifecycle.json
   ```

   TTL deletion runs in the background, usually within a day of expiry, so
   the rules and app still check `expiresAt` themselves.

8. **Web downloads need CORS** on the bucket. This step is required: without
   it, downloads in the browser fail with "No 'Access-Control-Allow-Origin'
   header". Error responses carry that header anyway, so a quick check can
   look fine before this is set.

   ```bash
   gcloud storage buckets update gs://<bucket> --cors-file=storage-cors.json
   ```

   No `gcloud` locally? Open [Cloud Shell](https://shell.cloud.google.com/),
   upload `storage-cors.json` or paste its contents into a file, and run the
   same command. You can replace `"*"` in `storage-cors.json` with your
   hosting origin(s), but keep a `localhost` origin if you use
   `flutter run -d chrome`.

> **API key restrictions:** if you restrict the Web API key in Google Cloud
> Console, the Linux and Android builds call the same REST APIs without a
> browser referrer. Either leave application restrictions off (API
> restrictions to Identity Toolkit, Token Service, Firestore and Firebase
> Storage are fine) or use a separate key for the native builds.

## Running

### Prerequisites

- Flutter 3.44+ (Dart 3.12+)
- **Ubuntu desktop builds:**

  ```bash
  sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev liblzma-dev libstdc++-12-dev zenity libayatana-appindicator3-dev
  ```

  The file chooser uses `zenity`. Nearby talks to BlueZ over D-Bus, so the
  `bluetooth` service must be running (it is by default on Ubuntu desktop);
  advertising needs BlueZ 5.48 or newer.
- **Android:** Android SDK / Android Studio. Nearby asks for the "Nearby
  devices" permission (Android 12+) or location (Android 11 and older) the
  first time it's used; Bluetooth is optional, so devices without BLE can still
  install Peteca.

### Commands

```bash
flutter pub get
```

```bash
flutter run -d linux --dart-define-from-file=config/firebase.env.json
```

```bash
flutter run -d chrome --dart-define-from-file=config/firebase.env.json
```

```bash
flutter run -d <android-device-id> --dart-define-from-file=config/firebase.env.json
```

### Building and deploying

```bash
flutter build linux --release --dart-define-from-file=config/firebase.env.json
```

```bash
flutter build apk --release --dart-define-from-file=config/firebase.env.json
```

```bash
flutter build web --release --dart-define-from-file=config/firebase.env.json && firebase deploy --only hosting
```

The Linux bundle is written to `build/linux/x64/release/bundle/`. To add
Peteca to the Ubuntu app grid and dock, with its icon:

```bash
./linux/install-desktop-entry.sh
```

Run it again after each new build. `--uninstall` removes it.

### Icons and splash

The icons, favicon and splash images are generated from the Material flame
glyph used in the UI:

```bash
python3 tool/generate_icons.py
```

This needs Pillow. The script writes `web/favicon.png`, `web/icons/`,
`web/splash/`, the Android `mipmap-*`/`drawable-*` images, `linux/icons/` and
`assets/branding/`.

### Tests

```bash
flutter analyze && flutter test
```

## Security model

- Every Firestore and Storage operation requires a signed-in user, except
  opening a public link (below).
- Anyone signed in who knows a code can open a **live** drop (not expired, not
  burned). Codes are 6 characters from a 32-symbol alphabet (~1 billion
  combinations), and users can't list other people's drops.
- Only the owner can create, list or delete their drops and files. Recipients
  can only increment the open counter and set `burned`.
- Files sit under a random 20-character folder that's only revealed through a
  live drop document. Storage itself only checks that the user is signed in.
- Usage counters are written by the client, so they're self-reported. The
  rules only stop them from going down.
- **Public links** are drops whose id is a 24-character random token
  (62²⁴ ≈ 10⁴³) carried in the link (`?p=…`), never a short code. Without
  sign-in, someone can read only a public drop that is live, burn it once, and
  download its files until 15 minutes after it burns. The Storage rule checks
  the drop document (a cross-service rule) before serving a file. The receiver
  page only burns when they tap **Open**, so link previews don't use it up.
  Anyone the link is forwarded to before it's opened can open it.
- **Sign-up:** the app hides "Create an account" (`BURNER_SIGNUP_ENABLED`).
  That doesn't stop direct API calls, so also turn off sign-ups under
  Authentication → Settings → User actions.
- **Nearby** uses Bluetooth only to exchange a random 12-byte beacon ID; no
  name, email or file data goes over the air. The ID maps to
  `nearby/{beaconId}`, which signed-in users can read by ID but never list
  (except their own devices), so only someone in radio range can find another
  person's visible device. The apps also serve the same ID on a read-only
  Bluetooth characteristic for browsers that picked the device. The rules check that
  the email shown to senders is the owner's verified sign-in email. A send
  request (`handshakes/{id}`) can only be created for a live beacon, only the
  receiver can accept or decline it, and only the sender can attach the drop
  code after acceptance. Both screens show a 4-digit code derived from the
  request, so the person accepting can tell it apart from another request.
  The transfer itself is a private, burn-after-read drop that expires after 10
  minutes. Visibility switches itself off after 10 minutes.
- **Burn after first open is best-effort.** Two devices opening the same code
  at the same moment can both get it, and a modified client could skip the
  burn step.

## Third-party licence note

Nearby uses [flutter_blue_plus](https://pub.dev/packages/flutter_blue_plus),
which is free for personal, nonprofit and educational use; **commercial use
needs a paid licence** from its authors (or a switch to a BSD-licensed BLE
package such as `universal_ble`). Peteca declares `License.nonprofit` when
connecting.

## Translations

UI strings live in `tool/l10n_strings.py` (English, Spanish and Portuguese side
by side). After editing, regenerate the ARB files and Dart code:

```bash
python3 tool/l10n_strings.py && flutter gen-l10n
```

`test/l10n_test.dart` fails if a language is missing a key or a placeholder.

## Limits

| | |
|---|---|
| File size | 100 MB per file |
| Files per drop | 20 |
| Text | 100,000 characters |
| Expiry | up to 7 days |

These are enforced in both the app (`DropLimits` in
`lib/services/drop_service.dart`) and the rules. Change them in both places.

## Project layout

See [CLAUDE.md](CLAUDE.md) for the architecture, data model and conventions.

## Roadmap

See [TODO.md](TODO.md). Next up: an Ubuntu top-bar tray icon and
single-instance file handling, plus Nearby testing on more hardware and
beacon rotation.
