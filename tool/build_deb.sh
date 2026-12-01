#!/usr/bin/env bash
# Packages the Linux release build as a Debian/Ubuntu .deb.
#
#   flutter build linux --release --dart-define-from-file=config/firebase.env.json
#   ./tool/build_deb.sh
#
# Output: build/deb/burner_<version>_amd64.deb. Installs to /opt/burner with a
# `burner` command, an app-grid entry (also offered under "Open With") and the
# icon. Install with: sudo apt install ./build/deb/burner_<version>_amd64.deb
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_ID="com.example.burner"   # must match APPLICATION_ID in linux/CMakeLists.txt
VERSION="$(sed -n 's/^version: \([0-9.]*\).*/\1/p' "$ROOT/pubspec.yaml")"
BUNDLE="$ROOT/build/linux/x64/release/bundle"
OUT="$ROOT/build/deb"
PKG="$OUT/burner_${VERSION}_amd64"

if [[ ! -x "$BUNDLE/burner" ]]; then
  echo "No release build at $BUNDLE. Run:" >&2
  echo "  flutter build linux --release --dart-define-from-file=config/firebase.env.json" >&2
  exit 1
fi

rm -rf "$PKG"
mkdir -p "$PKG/DEBIAN" "$PKG/opt/burner" "$PKG/usr/bin" \
  "$PKG/usr/share/applications" "$PKG/usr/share/icons/hicolor/512x512/apps"

cp -r "$BUNDLE/." "$PKG/opt/burner/"
ln -s /opt/burner/burner "$PKG/usr/bin/burner"
cp "$ROOT/linux/icons/burner.png" "$PKG/usr/share/icons/hicolor/512x512/apps/$APP_ID.png"

cat > "$PKG/usr/share/applications/$APP_ID.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Burner
Comment=Send files and text between your devices
Exec=/opt/burner/burner %F
Icon=$APP_ID
Terminal=false
Categories=Network;FileTransfer;Utility;
StartupNotify=true
StartupWMClass=burner
MimeType=application/octet-stream;application/pdf;application/zip;image/png;image/jpeg;image/gif;image/webp;video/mp4;audio/mpeg;text/plain;
DESKTOP

INSTALLED_KB="$(du -sk "$PKG" | cut -f1)"
cat > "$PKG/DEBIAN/control" <<CONTROL
Package: burner
Version: $VERSION
Architecture: amd64
Maintainer: Burner <noreply@berner-314.web.app>
Installed-Size: $INSTALLED_KB
Depends: libgtk-3-0, libayatana-appindicator3-1, zenity | kdialog
Recommends: bluez
Section: net
Priority: optional
Homepage: https://berner-314.web.app
Description: AirDrop-style file and text sharing
 Send files and text between Ubuntu, Android and the web with a short code,
 a link, a QR code or Nearby (Bluetooth discovery). Drops expire and can burn
 after the first open. Lives in the top bar.
CONTROL

cat > "$PKG/DEBIAN/postinst" <<'POSTINST'
#!/bin/sh
set -e
command -v update-desktop-database >/dev/null && update-desktop-database -q /usr/share/applications || true
command -v gtk-update-icon-cache >/dev/null && gtk-update-icon-cache -q /usr/share/icons/hicolor || true
POSTINST
cp "$PKG/DEBIAN/postinst" "$PKG/DEBIAN/postrm"
chmod 0755 "$PKG/DEBIAN/postinst" "$PKG/DEBIAN/postrm"

dpkg-deb --root-owner-group --build "$PKG" >/dev/null
echo "Built $PKG.deb"
