#!/bin/sh
# Usage: restore-home.sh PHASE
set -eu
phase=${1:?Usage: restore-home.sh PHASE}
case "$phase" in ''|*[!A-Za-z0-9_-]*) exit 1;; esac
D=/opt/usr/share/quiet-tizen-backups/$phase
test -s "$D/restore-home.sh"
"$D/restore-home.sh"
printf 'Restored Home/startup routing from %s.\n' "$D/routing-before.txt"
cat "$D/routing-before.txt"