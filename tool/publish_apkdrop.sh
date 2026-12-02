#!/usr/bin/env bash
# Publishes the Peteca Android build to ApkDrop (https://apk-drop-314.web.app)
# with the apkdrop CLI from the apk-drop repo.
#
#   tool/publish_apkdrop.sh              build the release apk, then upload it
#   tool/publish_apkdrop.sh --no-build   upload the apk that is already built
#   tool/publish_apkdrop.sh --no-build "notes"   custom release notes
#
# Auth: set APKDROP_TOKEN (ApkDrop → Account → CLI tokens) or run
# `dart run bin/apkdrop.dart login` once in the CLI folder. Without either it
# only prints the file to upload in the ApkDrop web panel.
# The CLI lives in $APKDROP_CLI (default: ../apk-drop/cli next to this repo).
# Release notes default to this version's section of CHANGELOG.md.
set -euo pipefail
cd "$(dirname "$0")/.."

build=1
if [[ "${1:-}" == "--no-build" ]]; then
  build=0
  shift
fi

version="$(sed -n 's/^version: \([0-9.]*\).*/\1/p' pubspec.yaml)"
apk=build/app/outputs/flutter-apk/app-release.apk
cli="${APKDROP_CLI:-$(cd .. && pwd)/apk-drop/cli}"

if [[ $build == 1 ]]; then
  flutter build apk --release \
    --dart-define-from-file=config/firebase.env.json \
    --dart-define-from-file=config/plans.env.json
fi
[[ -f "$apk" ]] || { echo "No apk at $apk; run without --no-build." >&2; exit 1; }

notes="${1:-}"
if [[ -z "$notes" ]]; then
  notes="$(awk -v v="$version" '$0 ~ "^## \\[" v "\\]" {f=1; next} /^## \[/ {f=0} f' CHANGELOG.md)"
  notes="Peteca $version"$'\n'"${notes}"
fi

if [[ -n "${APKDROP_TOKEN:-}" || -f "$HOME/.config/apkdrop/credentials.json" ]]; then
  [[ -d "$cli" ]] || { echo "apkdrop CLI not found at $cli (set APKDROP_CLI)." >&2; exit 1; }
  abs_apk="$(pwd)/$apk"
  (cd "$cli" && dart pub get >/dev/null && dart run bin/apkdrop.dart upload "$abs_apk" --changelog "$notes")
else
  echo "Built $apk (Peteca $version). Not signed in to ApkDrop: set APKDROP_TOKEN or run"
  echo "  (cd $cli && dart run bin/apkdrop.dart login)"
  echo "and rerun with --no-build, or upload the file in the ApkDrop web panel."
fi
