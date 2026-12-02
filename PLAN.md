# PLAN

Working plan for the next batch of Burner work. Written so any session (or
assistant) can resume: pick the first unchecked item, finish it, tick it, commit.
When a group ships, move it to `CHANGELOG.md` and delete it from here.

Product principle: **plug and play.** When I send something nearby, the other
device receives it right away, whether or not it's signed in to my account.
Personal tool for me and some friends for now; may be published later, so the
commercial hooks (terms, tiers, maintenance, paywall) exist from day one.

Hard constraints still apply (see CLAUDE.md): no backend, only Firebase REST +
rules, Linux/web/Android, all text through l10n, limits mirrored in rules.

Git flow (memory `commit-style`): feature branch per group, atomic title-only
commits, no trailers, push the branch, hand over the compare link. Run
`flutter analyze` + `flutter test` before each commit.

---

## Group 1 — Commercial foundations  (DONE on `feat/commercial-foundations`)

Shipped: maintenance switch, terms + acceptance register, tiers, paywall
placeholder (see CHANGELOG `[Unreleased]`). Owner follow-ups (not code):
- Deploy rules: `firebase deploy --only firestore:rules,storage` (interactive).
- In the console set your own `users/{uid}.tier` to `dev` (everyone else
  defaults to `clientFree`, 25 MB per file / 100 MB per day).
- Optional: create `config/app` with `maintenance: false` to see it in the console.
- Firestore rules were written without the emulator (no Java here): review them.

## Group 2 — Ubuntu custom window chrome  (branch `feat/linux-custom-titlebar`)

- [ ] Remove the native title bar (`window_manager` `TitleBarStyle.hidden`,
      GTK client-side decorations off in `my_application.cc`).
- [ ] Custom title bar widget (drag area, minimize / maximize / close, brand
      mark, double-click to maximize), Linux desktop only, hidden on web/Android.
- [ ] Rounded window corners (transparent GTK window + clipped root with
      `Radii.xl`; square when maximized/fullscreen).
- [ ] Keep close-to-tray behaviour; update `my_application.cc` brand notes.

## Group 3 — Open the folder after a download  (branch `feat/reveal-downloads`)

- [ ] `FileSaver` returns the saved path (`SavedFile` already exists); add a
      "Show in folder" action after a download on Linux (`xdg-open` on the
      parent dir / `dbus FileManager1.ShowItems`) and Android (open Downloads /
      the saved file via a channel in `MainActivity.kt`).
- [ ] Auto-reveal option for Nearby receives (setting, default on).

## Group 4 — Background receive + notifications  (branch `feat/background-nearby`)

Biggest group. No push server, so the receiver must keep running.

- [ ] **Android foreground service** that keeps the beacon published + BLE
      advertising + handshake polling while the app is closed (Bluetooth on).
      Persistent low-priority notification "Burner is visible". Runtime
      permissions (POST_NOTIFICATIONS, BLUETOOTH_ADVERTISE/CONNECT, FOREGROUND
      SERVICE type connectedDevice), start on boot optional.
- [ ] **Incoming-request notification** (Android + Ubuntu): "X wants to send you
      files" with Accept / Decline actions; tapping opens the app on the
      Receive page and completes the drop. Ubuntu via `local_notifier` from the
      tray process (already running when the window is closed).
- [ ] **"Something was shared" notification** when a drop is delivered/ready.
- [ ] Beacon id rotation (already in TODO.md §2) while visible.

## Group 5 — Share with people who aren't on my account  (branch `feat/nearby-open-share`)

- [ ] "Visible to everyone" mode: any signed-in Burner user nearby can send;
      receiver sees the request notification (Group 4) and accepts with one tap.
      Own-account devices keep auto-accept.
- [ ] Rules review: handshake create already works cross-account (live beacon
      owned by `toUid`); confirm no rule change needed, otherwise mirror in
      `NearbyLimits`.
- [ ] Decide (and document) whether friends need an account (yes, for now:
      auth is required by the rules; sign-up stays behind
      `BURNER_SIGNUP_ENABLED`, owner creates accounts or enables it).

---

## Notes / decisions

- Tier changes and `config/app` are owner-only by design: no backend means the
  console (or a local admin script) is the admin UI.
- Tier window usage can't be enforced by rules; a determined user could bypass
  the client check. Fine for now (only the paid tier ever matters commercially;
  revisit with a real backend if Burner is sold).
- SSH key at `/home/r314/314/sensitive/314r_dev_sshk` is available for git
  remotes if ever needed; never read or commit it.
