#!/bin/sh
set -u
A=/opt/usr/apps/com.samsung.tv.quicklaunch
S=/home/owner/share/tmp/sdk_tools/quiet-tizen
D=/opt/usr/share/quiet-tizen-backups/tizen8-quicklaunch-01
if [ -e "$D" ]; then echo 'Refusing to overwrite existing backup'; exit 1; fi
mkdir -p "$D" || exit 1
cp -a "$A" "$D/package-original" || exit 1
sqlite3 -readonly /opt/dbspace/.app-context.db ".backup '$D/app-context-before.db'" || exit 1
sqlite3 -readonly /opt/dbspace/.pkgmgr_parser.db ".backup '$D/pkgmgr-before.db'" || exit 1
sha256sum "$A/bin/QuickLaunch.dll" > "$D/original-quicklaunch.sha256"
app_launcher -u 5001 -k com.samsung.tv.quicklaunch >/dev/null 2>&1 || true
if [ -d "$A/bin/.native_image" ]; then mv "$A/bin/.native_image" "$D/native-image" || exit 1; fi
cp "$S/quicklaunch-bridge.dll" "$A/bin/QuickLaunch.dll" || exit 1
chown 201:0 "$A/bin/QuickLaunch.dll" || exit 1
chmod 755 "$A/bin/QuickLaunch.dll" || exit 1
chsmack -a User::Pkg::com.samsung.tv.quicklaunch::RO "$A/bin/QuickLaunch.dll" || exit 1
rm -f /tmp/quiet-home-bridge.txt
app_launcher -u 5001 -s com.samsung.tv.quicklaunch
sleep 3
if [ -f /tmp/quiet-home-bridge.txt ]; then cat /tmp/quiet-home-bridge.txt; else echo 'No bridge state file'; fi
sha256sum "$A/bin/QuickLaunch.dll"