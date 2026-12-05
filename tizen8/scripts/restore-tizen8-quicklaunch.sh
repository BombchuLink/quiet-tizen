#!/bin/sh
set -eu
A=/opt/usr/apps/com.samsung.tv.quicklaunch
D=/opt/usr/share/quiet-tizen-backups/tizen8-quicklaunch-01
test -f "$D/package-original/bin/QuickLaunch.dll"
app_launcher -u 5001 -k com.samsung.tv.quicklaunch >/dev/null 2>&1 || true
cp -a "$D/package-original/bin/QuickLaunch.dll" "$A/bin/QuickLaunch.dll"
chown 201:0 "$A/bin/QuickLaunch.dll"
chmod 755 "$A/bin/QuickLaunch.dll"
chsmack -a User::Pkg::com.samsung.tv.quicklaunch::RO "$A/bin/QuickLaunch.dll"
if [ -d "$D/native-image" ]; then
    rm -rf "$A/bin/.native_image"
    mv "$D/native-image" "$A/bin/.native_image"
fi
sha256sum "$A/bin/QuickLaunch.dll"
echo 'Restored original QuickLaunch package files.'