#!/bin/sh
# Usage: disable-preload.sh apply|restore PHASE
set -eu
umask 077
action=${1:?}; phase=${2:?}
case "$phase" in ''|*[!A-Za-z0-9_-]*) exit 1;; esac
D=/opt/usr/share/quiet-tizen-backups/$phase
test -s "$D/.webappservice.db" || { echo "Take snapshot $phase first"; exit 1; }
case "$action" in
    apply)
        if [ ! -e "$D/preload-recorded" ]; then
            vconftool get db/was/preload_by_country | sed -n 's/.*, value = \(.*\) (.*/\1/p' > "$D/preload-vconf-before.txt"
            sqlite3 -readonly /opt/dbspace/.webappservice.db "SELECT json_extract(value,'$.rsp.preloadByCountry') FROM WASConfigTable WHERE name='RESERVED_18' AND json_valid(value);" > "$D/preload-was-before.txt"
            touch "$D/preload-recorded"
        fi
        sqlite3 -bail /opt/dbspace/.webappservice.db <<'SQL'
BEGIN IMMEDIATE;
CREATE TEMP TABLE guard(ok INTEGER CHECK(ok=1));
INSERT INTO guard SELECT count(*)=1 FROM WASConfigTable
WHERE name='RESERVED_18' AND json_valid(value)
AND json_type(value,'$.rsp.preloadByCountry')='text'
AND json_extract(value,'$.rsp.preloadByCountry')='true';
UPDATE WASConfigTable SET value=json_set(value,'$.rsp.preloadByCountry','false')
WHERE name='RESERVED_18';
DROP TABLE guard;
COMMIT;
SQL
        vconftool set -f -t string db/was/preload_by_country false
        ;;
    restore)
        test -s "$D/preload-vconf-before.txt" || { echo 'No saved preload state'; exit 1; }
        was=$(cat "$D/preload-was-before.txt")
        case "$was" in true|false) ;; *) echo 'Unexpected saved WAS value'; exit 1;; esac
        sqlite3 -bail /opt/dbspace/.webappservice.db <<SQL
BEGIN IMMEDIATE;
CREATE TEMP TABLE guard(ok INTEGER CHECK(ok=1));
INSERT INTO guard SELECT count(*)=1 FROM WASConfigTable
WHERE name='RESERVED_18' AND json_valid(value)
AND json_type(value,'\$.rsp.preloadByCountry')='text'
AND json_extract(value,'\$.rsp.preloadByCountry')='false';
UPDATE WASConfigTable SET value=json_set(value,'\$.rsp.preloadByCountry','$was')
WHERE name='RESERVED_18';
DROP TABLE guard;
COMMIT;
SQL
        vconftool set -f -t string db/was/preload_by_country "$(cat "$D/preload-vconf-before.txt")"
        ;;
    *) echo 'Use apply or restore'; exit 1;;
esac
printf 'preload_by_country='; vconftool get db/was/preload_by_country
sqlite3 -readonly /opt/dbspace/.webappservice.db "SELECT json_extract(value,'$.rsp.preloadByCountry') FROM WASConfigTable WHERE name='RESERVED_18' AND json_valid(value);"