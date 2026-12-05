#!/bin/sh
# Usage: disable-voice-mic.sh apply|restore PHASE
set -eu
umask 077
action=${1:?}; phase=${2:?}
case "$phase" in ''|*[!A-Za-z0-9_-]*) exit 1;; esac
D=/opt/usr/share/quiet-tizen-backups/$phase
test -d "$D" || { echo "Missing phase directory $D"; exit 1; }

keyval() {
    vconftool get "$1" 2>/dev/null | sed -n 's/.*, value = \(.*\) (.*/\1/p'
}

case "$action" in
    apply)
        if [ ! -e "$D/voice-prefs-recorded" ]; then
            for key in db/menu/voice/voice_activated db/menu/voice/wakeupless_status \
                db/si_service/voice_recog_enable db/multi-assistant/prelaunch_mode; do
                printf '%s|%s\n' "$key" "$(keyval "$key")" >> "$D/voice-prefs-before.txt"
            done
            amixer -c 0 cget numid=145 2>/dev/null | sed -n 's/.*: values=\([0-9][0-9]*\).*/\1/p' > "$D/adc-before.txt" || true
            touch "$D/voice-prefs-recorded"
        fi
        vconftool set -f -t bool db/menu/voice/voice_activated 0
        vconftool set -f -t int db/menu/voice/wakeupless_status 0
        vconftool set -f -t bool db/si_service/voice_recog_enable 0
        vconftool set -f -t bool db/multi-assistant/prelaunch_mode 0
        amixer -c 0 cset numid=145 1 >/dev/null 2>&1 || true
        ;;
    restore)
        test -s "$D/voice-prefs-before.txt" || { echo 'No saved preferences'; exit 1; }
        while IFS='|' read -r key value; do
            case "$key" in
                db/menu/voice/wakeupless_status) type=int;;
                *) type=bool;;
            esac
            vconftool set -f -t "$type" "$key" "$value"
        done < "$D/voice-prefs-before.txt"
        if [ -s "$D/adc-before.txt" ]; then
            amixer -c 0 cset numid=145 "$(cat "$D/adc-before.txt")" >/dev/null 2>&1 || true
        fi
        ;;
    *) echo 'Use apply or restore'; exit 1;;
esac
for key in db/menu/voice/voice_activated db/menu/voice/wakeupless_status \
    db/si_service/voice_recog_enable db/multi-assistant/prelaunch_mode; do
    printf '%s= ' "$key"; vconftool get "$key"
done