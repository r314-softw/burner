#!/usr/bin/env bash
# Ships the version in pubspec.yaml everywhere:
#   1. builds the Android apk, the Ubuntu .deb and the web app
#   2. creates the GitHub release v<version> with the apk, deb and SHA256SUMS.txt
#      (pushing the tag starts .github/workflows/windows-release.yml, which adds
#      the Windows installer and refreshes the checksums)
#   3. deploys the web app to Firebase Hosting
#   4. publishes the apk to ApkDrop: GitHub Actions does it when the repo has
#      the APKDROP_CLI_REPO_TOKEN secret, otherwise tool/publish_apkdrop.sh here
#
# Before running: bump `version:` in pubspec.yaml, move CHANGELOG.md's
# [Unreleased] notes under the new version, commit and push the branch.
# Usage: tool/release.sh            (add --skip-hosting / --skip-apkdrop)
set -euo pipefail
cd "$(dirname "$0")/.."

hosting=1 apkdrop=1
for arg in "$@"; do
  case "$arg" in
    --skip-hosting) hosting=0 ;;
    --skip-apkdrop) apkdrop=0 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

version="$(sed -n 's/^version: \([0-9.]*\).*/\1/p' pubspec.yaml)"
tag="v$version"
repo="r314-softw/burner"
defines=(--dart-define-from-file=config/firebase.env.json --dart-define-from-file=config/plans.env.json)

[[ -z "$(git status --porcelain -- lib pubspec.yaml CHANGELOG.md config/plans.env.json)" ]] \
  || { echo "Commit your changes first." >&2; exit 1; }
git fetch -q origin "$(git branch --show-current)"
[[ "$(git rev-parse HEAD)" == "$(git rev-parse '@{u}')" ]] \
  || { echo "Push the branch first: the release tag points at HEAD." >&2; exit 1; }
if gh release view "$tag" -R "$repo" >/dev/null 2>&1; then
  echo "$tag already exists; bump the version in pubspec.yaml." >&2
  exit 1
fi
grep -q "^## \[$version\]" CHANGELOG.md || { echo "CHANGELOG.md has no [$version] section." >&2; exit 1; }

echo "==> Building Peteca $version"
flutter build apk --release "${defines[@]}"
flutter build linux --release "${defines[@]}"
tool/build_deb.sh
flutter build web --release "${defines[@]}"

out="build/release/$version"
rm -rf "$out" && mkdir -p "$out"
cp build/app/outputs/flutter-apk/app-release.apk "$out/burner-$version.apk"
cp "build/deb/burner_${version}_amd64.deb" "$out/"
(cd "$out" && sha256sum burner-* burner_* > SHA256SUMS.txt)
awk -v v="$version" '$0 ~ "^## \\[" v "\\]" {f=1; next} /^## \[/ {f=0} f' CHANGELOG.md > "$out/notes.md"

echo "==> GitHub release $tag"
gh release create "$tag" -R "$repo" --target "$(git rev-parse HEAD)" \
  --title "Peteca $version" --notes-file "$out/notes.md" \
  "$out/burner-$version.apk" "$out/burner_${version}_amd64.deb" "$out/SHA256SUMS.txt"

if [[ $hosting == 1 ]]; then
  echo "==> Firebase Hosting"
  firebase deploy --only hosting
fi

if [[ $apkdrop == 1 ]]; then
  echo "==> ApkDrop"
  if gh secret list -R "$repo" 2>/dev/null | grep -q '^APKDROP_CLI_REPO_TOKEN'; then
    # The apkdrop job in windows-release.yml publishes it; uploading here too
    # would be refused (ApkDrop wants a new versionCode per upload).
    echo "Published by GitHub Actions (apkdrop job)."
  else
    tool/publish_apkdrop.sh --no-build || echo "ApkDrop upload failed; rerun tool/publish_apkdrop.sh --no-build"
  fi
fi

echo "Done. The Windows installer is attached by GitHub Actions in a few minutes:"
echo "  gh run list -R $repo --limit 1"
