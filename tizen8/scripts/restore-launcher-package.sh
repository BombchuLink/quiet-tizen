#!/bin/sh
# Usage: restore-launcher-package.sh PHASE
set -eu
phase=${1:?Usage: restore-launcher-package.sh PHASE}
case "$phase" in ''|*[!A-Za-z0-9_-]*) exit 1;; esac
A=/opt/usr/apps/com.samsung.tv.stpreview-quickpanel
D=/opt/usr/share/quiet-tizen-backups/$phase
test -d "$D/package-original"
app_launcher -u 5001 -k com.samsung.tv.stpreview-quickpanel >/dev/null 2>&1 || true
rm -rf "$A"
cp -a "$D/package-original" "$A"
find "$A" -type d -exec chmod 755 {} \;
find "$A" -type f -exec chmod 644 {} \;
find "$A" -exec chown 201:0 {} \;
find "$A" -exec chsmack -a User::Pkg::com.samsung.tv.stpreview-quickpanel::RO {} \;
echo "Restored package contents from $D. Restore Home routing separately if it was assigned."