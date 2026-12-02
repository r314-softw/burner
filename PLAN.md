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

## Group 2 — Ubuntu custom window chrome  (DONE on `feat/linux-custom-titlebar`)

Shipped: undecorated transparent GTK window, Flutter title bar + rounded
corners + edge resize. Built OK; not visually verified here (no display
capture). Check on a real session (X11 and Wayland): drag, double-click to
maximize, resize from edges, corners clear, tray close still works.

## Group 3 — Open the folder after a download  (DONE on `feat/reveal-downloads`)

Shipped: Show-in-folder action + auto-open after Download all; Android saves
into Download/Burner without a dialog. Nearby auto-download + auto-open comes
with Group 4 (it needs the background receiver).

## Group 4 + 5 — Background receive, notifications, friends  (DONE on `feat/background-nearby`)

Shipped: see CHANGELOG. Build-verified (`flutter build apk --debug`,
`flutter test`) but NOT run on hardware. Check on real devices:
- Android 13/14: allow notifications, background the app / swipe it away,
  send from another device: request notification appears, Accept works from the
  notification, files land in Download/Burner and the notification offers
  Show in folder.
- Android 12+: the foreground service must start while the app is in front.
- Ubuntu: close to tray, send a file, `notify-send` shows buttons (needs
  libnotify 0.8+; older shows text only and the window path still works).
Open follow-ups: boot start, manage trusted people (both in TODO.md). A friend
without an account can't receive: auth is required by the rules, so create the
account for them (or enable sign-up).

---

## Notes / decisions

- Tier changes and `config/app` are owner-only by design: no backend means the
  console (or a local admin script) is the admin UI.
- Tier window usage can't be enforced by rules; a determined user could bypass
  the client check. Fine for now (only the paid tier ever matters commercially;
  revisit with a real backend if Burner is sold).
- SSH key at `/home/r314/314/sensitive/314r_dev_sshk` is available for git
  remotes if ever needed; never read or commit it.
