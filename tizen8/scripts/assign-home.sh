#!/bin/sh
# Usage: assign-home.sh PHASE  (requires Probe.dll in the staging directory)
set -eu
umask 077
phase=${1:?Usage: assign-home.sh PHASE}
case "$phase" in ''|*[!A-Za-z0-9_-]*) exit 1;; esac
S=/home/owner/share/tmp/sdk_tools/quiet-tizen
D=/opt/usr/share/quiet-tizen-backups/$phase
T=com.samsung.tv.stpreview-quickpanel
if [ -e "$D" ]; then echo "Refusing to overwrite $D"; exit 1; fi
test -s "$S/Probe.dll"
mkdir -p "$D"
probe_before=$(/usr/bin/dotnet "$S/Probe.dll")
printf '%s\n' "$probe_before" > "$D/probe-before.txt"
main=$(printf '%s\n' "$probe_before" | sed -n 's/^home_result=0 home=//p' | head -1)
home=$(vconftool get db/appfw/home_appid | sed -n 's/.*, value = \([^ ]*\).*/\1/p')
startup=$(vconftool get db/appfw/startup_appid | sed -n 's/.*, value = \([^ ]*\).*/\1/p')
test -n "$main"; test -n "$home"; test -n "$startup"
printf 'main=%s\nhome=%s\nstartup=%s\n' "$main" "$home" "$startup" | tee "$D/routing-before.txt"
cp "$S/Probe.dll" "$D/Probe.dll"
cat > "$D/restore-home.sh" <<EOF
#!/bin/sh
set -eu
/usr/bin/dotnet "$D/Probe.dll" set-home "$main"
vconftool set -f -t string db/appfw/home_appid "$home"
vconftool set -f -t string db/appfw/startup_appid "$startup"
EOF
chmod 700 "$D/restore-home.sh"
/usr/bin/dotnet "$D/Probe.dll" set-home "$T"
vconftool set -f -t string db/appfw/home_appid "$T"
printf 'Assigned Home to %s; startup remains %s.\n' "$T" "$startup"
/usr/bin/dotnet "$D/Probe.dll" | sed -n '1p'
vconftool get db/appfw/home_appid
vconftool get db/appfw/startup_appid