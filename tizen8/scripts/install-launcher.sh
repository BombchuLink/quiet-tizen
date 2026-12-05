#!/bin/sh
# Usage: install-launcher.sh PHASE
# Stage tizen8/.local/package as tizen8-package.tar.gz first.
set -eu
umask 077
phase=${1:?Usage: install-launcher.sh PHASE}
case "$phase" in ''|*[!A-Za-z0-9_-]*) exit 1;; esac
A=/opt/usr/apps/com.samsung.tv.stpreview-quickpanel
E=com.samsung.tv.stpreview-quickpanel.dll
S=/home/owner/share/tmp/sdk_tools/quiet-tizen
D=/opt/usr/share/quiet-tizen-backups/$phase
U=$S/unpacked-$phase
if [ -e "$D" ]; then echo "Refusing to overwrite $D"; exit 1; fi
if [ -e "$U" ]; then echo "Refusing to overwrite $U"; exit 1; fi
test -d "$A/bin"; test -s "$S/tizen8-package.tar.gz"
mkdir -p "$D" "$U"
cp -a "$A" "$D/package-original"
sha256sum "$A/bin/$E" > "$D/original-entry.sha256"
app_launcher -u 5001 -k com.samsung.tv.stpreview-quickpanel >/dev/null 2>&1 || true
if [ -d "$A/bin/.native_image" ]; then mv "$A/bin/.native_image" "$D/native-image"; fi
tar -xzf "$S/tizen8-package.tar.gz" -C "$U"
test -s "$U/BixbyPromotion.dll"
test -s "$U/quiet-home/apps.json"
cp "$U/BixbyPromotion.dll" "$A/bin/$E"
chown 201:0 "$A/bin/$E"; chmod 755 "$A/bin/$E"
chsmack -a User::Pkg::com.samsung.tv.stpreview-quickpanel::RO "$A/bin/$E"
rm -rf "$A/res/quiet-home"
cp -R "$U/quiet-home" "$A/res/quiet-home"
find "$A/res/quiet-home" -type d -exec chmod 755 {} \;
find "$A/res/quiet-home" -type f -exec chmod 644 {} \;
find "$A/res/quiet-home" -exec chown 201:0 {} \;
find "$A/res/quiet-home" -exec chsmack -a User::Pkg::com.samsung.tv.stpreview-quickpanel::RO {} \;
sha256sum "$A/bin/$E" > "$D/installed-entry.sha256"
app_launcher -u 5001 -s com.samsung.tv.stpreview-quickpanel
echo "Installed Quiet Home from $phase. Home/startup routing was not changed."