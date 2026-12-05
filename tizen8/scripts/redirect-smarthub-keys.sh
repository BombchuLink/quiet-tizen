#!/bin/sh
set -eu
umask 077
D=/opt/usr/share/quiet-tizen-backups/tizen8-smarthub-redirect-01
S=/home/owner/share/tmp/sdk_tools/quiet-tizen
if [ -e "$D" ]; then echo 'Refusing to overwrite existing backup'; exit 1; fi
mkdir -p "$D"
sqlite3 -readonly /opt/dbspace/.app-context.db ".backup '$D/app-context-before.db'"
sqlite3 -readonly -header -csv /opt/dbspace/.app-context.db "SELECT rowid,* FROM key_filter WHERE rowid IN (61,62,63,64,66);" > "$D/routes-before.csv"
test "$(sqlite3 -readonly /opt/dbspace/.app-context.db "SELECT count(*) FROM key_filter WHERE rowid IN (61,62,63,64,66) AND target_selector='package:com.samsung.tv.csfs';")" = 5
cp "$S/restore-tizen8-smarthub.sh" "$D/restore-routing.sh"
chmod 700 "$D/restore-routing.sh"
sqlite3 -bail /opt/dbspace/.app-context.db <<'SQL'
BEGIN IMMEDIATE;
CREATE TEMP TABLE guard(ok INTEGER CHECK(ok=1));
INSERT INTO guard
SELECT count(*)=5 FROM key_filter
WHERE rowid IN (61,62,63,64,66)
AND target_selector='package:com.samsung.tv.csfs';
UPDATE key_filter
SET target_selector='package:com.samsung.tv.stpreview-quickpanel',
    args=CASE rowid
        WHEN 61 THEN 'quiet_page:home'
        WHEN 62 THEN 'quiet_page:settings'
        WHEN 63 THEN 'quiet_page:home'
        WHEN 64 THEN 'quiet_page:apps'
        WHEN 66 THEN 'quiet_page:home'
    END
WHERE rowid IN (61,62,63,64,66);
DROP TABLE guard;
COMMIT;
SQL
vconftool set -f -t int memory/appfw/app_context_db_change 1
sqlite3 -readonly -header -csv /opt/dbspace/.app-context.db "SELECT rowid,appid,key,target_selector,args FROM key_filter WHERE rowid IN (61,62,63,64,66);"
echo 'Smart Hub key entry points redirected to Quiet Home.'