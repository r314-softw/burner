# TODO

Planned work for Burner, roughly in priority order. When an item ships, remove
it from here and add it to [CHANGELOG.md](CHANGELOG.md).

---

## 1. Ubuntu: feel like a native desktop tool

**Goal:** Burner lives in the top bar and the file manager like a built-in
utility, instead of a window you have to open first.

### 1a. Status bar (tray) icon
*Done:* top-bar icon and menu (Open, Send files…, Receive a code, Be visible
nearby, Start with Ubuntu, Quit), close to tray, start hidden at login.

Still to do:
- **Send clipboard** and **Recent drops** menu items.
- **Notifications:** a desktop notification when a drop is ready ("Code
  ABC-234 copied"), when a download is saved, and for Nearby requests while
  the window is hidden (`local_notifier`).
- A setting to change the close behaviour after the first answer.

### 1b. File manager integration
*Done in 1.2.0:* command-line files open on Send, and the desktop entry from
`linux/install-desktop-entry.sh` registers Burner under **Open With…**.

Still to do:
- **Single instance:** if Burner is already running, `burner file.pdf` should
  hand the files to the existing window instead of opening a second one. Make
  the `GtkApplication` in `linux/runner/my_application.cc` unique and handle
  `open`/`command-line`, then forward the paths to `ShareIntake` over a method
  channel (the same path the Android share uses).
- **Right-click "Send with Burner":** install a Nautilus script
  (`~/.local/share/nautilus/scripts/Send with Burner`) that runs
  `burner <files>`, or a Nautilus Python extension for a top-level menu item.
- **Packaging (later):** a `.deb`, Snap or Flatpak that installs the desktop
  entry, icon, MIME associations and Nautilus script, so the install script
  isn't needed.

### Done when
- Burner starts in the tray, stays running after the window is closed, and
  the tray menu works on Ubuntu 24.04 (X11 and Wayland).
- Right-clicking a file in Nautilus → **Send with Burner** produces a drop in
  the running instance, with no second window.

---

## 2. Nearby follow-ups

Nearby shipped in 1.2.0 (Bluetooth LE discovery + Firestore handshake). Next:
- **Test on hardware** across Android 10, 12, 14+ and Ubuntu 22.04/24.04
  (BlueZ advertising needs `bluetoothd` 5.48+). Note which adapters can't
  advertise.
- **Rotate the beacon ID** every couple of minutes while visible, so a device
  can't be tracked by its ID for the full 10 minutes.
- **Receive while in the background** (Android foreground service) so the
  screen doesn't have to stay on Receive.
- **Remember trusted devices:** auto-accept from your own other devices (same
  account) after the first confirmation.
- **Web:** own devices work everywhere and Chrome/Edge can pick nearby
  devices; revisit passive scanning if Web Bluetooth's `requestLEScan` ships
  without a flag. A browser can't be found by other people (it can't
  advertise).
- **BLE licence:** move from flutter_blue_plus to a BSD-licensed package
  (e.g. `universal_ble`) if Burner goes commercial.

---

## Backlog

- Google sign-in (needs a desktop OAuth flow on Linux)
- Folder drops (zip on the fly)
- Rules unit tests with the Firebase emulator (needs Java)
- Optional end-to-end encryption, with the key carried in the link fragment
- Re-enable sign-up (`BURNER_SIGNUP_ENABLED`) once there's a plan for abuse
  (invite codes or an allowlist in the rules)
