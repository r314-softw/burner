# TODO

Planned work for Peteca, roughly in priority order. When an item ships, remove
it from here and add it to [CHANGELOG.md](CHANGELOG.md).

---

## 1. Ubuntu: feel like a native desktop tool

**Goal:** Peteca lives in the top bar and the file manager like a built-in
utility, instead of a window you have to open first.

### 1a. Status bar (tray) icon
*Done:* top-bar icon and menu (Open, Send files…, Receive a code, Be visible
nearby, Start with Ubuntu, Quit), close to tray, start hidden at login.

Still to do:
- **Send clipboard** and **Recent drops** menu items.
- **Notifications:** a desktop notification when a drop is ready ("Code
  ABC-234 copied"). (Nearby requests and received files already notify.)
- A setting to change the close behaviour after the first answer.

### 1b. File manager integration
*Done in 1.2.0:* command-line files open on Send, and the desktop entry from
`linux/install-desktop-entry.sh` registers Peteca under **Open With…**.

Still to do:
- **Single instance:** if Peteca is already running, `burner file.pdf` should
  hand the files to the existing window instead of opening a second one. Make
  the `GtkApplication` in `linux/runner/my_application.cc` unique and handle
  `open`/`command-line`, then forward the paths to `ShareIntake` over a method
  channel (the same path the Android share uses).
- **Right-click "Send with Peteca":** install a Nautilus script
  (`~/.local/share/nautilus/scripts/Send with Peteca`) that runs
  `burner <files>`, or a Nautilus Python extension for a top-level menu item.
- **Packaging (later):** a `.deb`, Snap or Flatpak that installs the desktop
  entry, icon, MIME associations and Nautilus script, so the install script
  isn't needed.

### Done when
- Peteca starts in the tray, stays running after the window is closed, and
  the tray menu works on Ubuntu 24.04 (X11 and Wayland).
- Right-clicking a file in Nautilus → **Send with Peteca** produces a drop in
  the running instance, with no second window.

---

## 2. Nearby follow-ups

Nearby shipped in 1.2.0 (Bluetooth LE discovery + Firestore handshake). Next:
- **Test on hardware** across Android 10, 12, 14+ and Ubuntu 22.04/24.04
  (BlueZ advertising needs `bluetoothd` 5.48+). Note which adapters can't
  advertise.
- **Start receiving after a reboot** (Android): a boot receiver that restarts
  the visible service. Needs the shared engine to be started headless.
- **Manage trusted people:** a list in the account menu to remove someone you
  chose "Always accept from…" for.
- **Web:** own devices work everywhere and Chrome/Edge can pick nearby
  devices; revisit passive scanning if Web Bluetooth's `requestLEScan` ships
  without a flag. A browser can't be found by other people (it can't
  advertise).
- **BLE licence:** move from flutter_blue_plus to a BSD-licensed package
  (e.g. `universal_ble`) if Peteca goes commercial.

---

## Backlog

- Google sign-in (needs a desktop OAuth flow on Linux)
- Folder drops (zip on the fly)
- Optional end-to-end encryption, with the key carried in the link fragment
- Re-enable sign-up (`BURNER_SIGNUP_ENABLED`) once there's a plan for abuse
  (invite codes or an allowlist in the rules)
- Play refunds: Real-time developer notifications (Pub/Sub) so a refunded
  Google Play purchase takes the months back, like AbacatePay's webhook does
- Dropmail on Android in the background: a push when an item arrives
  (reuse `pushTokens` + a function) instead of waiting for the app to open
- Rules tests for Nearby (beacons, handshakes) and tickets in `test/rules/`
- Google sign-in: put Google's official "G" mark on the "Continue with
  Google" button (download it from Google's sign-in branding guidelines,
  add it to `assets/branding/`, use it in `AuthScreen`), and offer "Sign in
  with Google" on the trial's "create an account" screen copy
