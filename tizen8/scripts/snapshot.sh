#!/bin/sh
# Usage via tv.py: exec --script tizen8/scripts/snapshot.sh --arg PHASE
set -eu
umask 077
phase=${1:?Usage: snapshot.sh PHASE}
case "$phase" in ''|*[!A-Za-z0-9_-]*) echo 'Invalid phase' >&2; exit 1;; esac
D=/opt/usr/share/quiet-tizen-backups/$phase
if [ -e "$D" ]; then echo "Refusing to overwrite $D"; exit 1; fi
mkdir -p "$D"
for name in .pkgmgr_parser .app-context .webappservice; do
    test -f "/opt/dbspace/$name.db"
    sqlite3 -readonly "/opt/dbspace/$name.db" ".backup '$D/$name.db'"
    test "$(sqlite3 -readonly "$D/$name.db" 'PRAGMA quick_check;')" = ok
done
echo "Consistent snapshot saved in $D"
echo 'Pull .pkgmgr_parser.db into .local/ before generating a cleanup plan.'