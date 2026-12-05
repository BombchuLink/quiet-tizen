#!/bin/sh
set -eu
D=/opt/usr/share/quiet-tizen-backups/tizen8-smarthub-redirect-01
test -s "$D/app-context-before.db"
sqlite3 -bail /opt/dbspace/.app-context.db <<SQL
ATTACH '$D/app-context-before.db' AS before;
BEGIN IMMEDIATE;
CREATE TEMP TABLE guard(ok INTEGER CHECK(ok=1));
INSERT INTO guard
SELECT count(*)=5 FROM key_filter live
JOIN before.key_filter old ON live.rowid=old.rowid
WHERE live.rowid IN (61,62,63,64,66)
AND live.target_selector='package:com.samsung.tv.stpreview-quickpanel'
AND old.target_selector='package:com.samsung.tv.csfs';
UPDATE key_filter
SET target_selector=(SELECT old.target_selector FROM before.key_filter old WHERE old.rowid=key_filter.rowid),
    args=(SELECT old.args FROM before.key_filter old WHERE old.rowid=key_filter.rowid)
WHERE rowid IN (61,62,63,64,66);
DROP TABLE guard;
COMMIT;
SQL
vconftool set -f -t int memory/appfw/app_context_db_change 1
echo 'Restored original Smart Hub key routes.'