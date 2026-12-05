#!/bin/sh
# Usage: stop-markers.sh apply|restore PHASE mic-voice|context|gaming|tv-plus|telemetry-ads|all
set -eu
action=${1:?}; phase=${2:?}; group=${3:?}
case "$phase" in ''|*[!A-Za-z0-9_-]*) exit 1;; esac
D=/opt/usr/share/quiet-tizen-backups/$phase
test -s "$D/.pkgmgr_parser.db"
path=/opt/usr/share/systemd/system

mark() {
    unit=$1; marker=$2; target=$path/$marker; saved=$D/marker-$marker
    systemctl cat "$unit" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//' | grep -Fqx "ConditionPathExists=!$target"
    if [ "$action" = apply ]; then
        test ! -e "$saved" || { echo "Already recorded: $saved"; return 1; }
        if [ -e "$target" ]; then printf 'present\n'; else printf 'absent\n'; fi > "$saved"
        systemctl is-active "$unit" > "$saved.active" 2>/dev/null || true
        touch "$target"
        systemctl stop "$unit" 2>/dev/null || true
    else
        test -f "$saved" || { echo "Missing $saved"; return 1; }
        case "$(cat "$saved")" in
            absent) rm -f "$target";;
            present) test -f "$target";;
            *) echo "Invalid marker record: $saved"; return 1;;
        esac
        systemctl reset-failed "$unit" 2>/dev/null || true
        if [ "$(cat "$saved.active")" = active ]; then systemctl start "$unit" 2>/dev/null || true; fi
    fi
    systemctl show -p Id -p ActiveState -p ConditionResult "$unit"
}

case "$group" in
    mic-voice)
        mark com.samsung.tv.bixby-prov.service com.samsung.tv.bixby-prov
        mark com.samsung.tv.ondevice-voice.service com.samsung.tv.ondevice-voice
        mark org.tizen.voice-app.service org.tizen.voice-app
        mark org.tizen.voice-client.service org.tizen.voice-client
        ;;
    context)
        mark com.samsung.tv.context-aware-agent.service com.samsung.tv.context-aware-agent
        mark com.samsung.tv.context-aware-service.service com.samsung.tv.context-aware-service
        ;;
    gaming)
        mark com.samsung.tv.ghdaemon.service com.samsung.tv.ghdaemon
        ;;
    tv-plus)
        mark slive-provider-daemon.service slive-provider-daemon
        mark bms.service bms
        ;;
    telemetry-ads)
        mark pisa-service.service pisa-service
        mark canalysis-service.service canalysis-daemon
        ;;
    all)
        for item in \
            'com.samsung.tv.bixby-prov.service com.samsung.tv.bixby-prov' \
            'com.samsung.tv.ondevice-voice.service com.samsung.tv.ondevice-voice' \
            'org.tizen.voice-app.service org.tizen.voice-app' \
            'org.tizen.voice-client.service org.tizen.voice-client' \
            'com.samsung.tv.context-aware-agent.service com.samsung.tv.context-aware-agent' \
            'com.samsung.tv.context-aware-service.service com.samsung.tv.context-aware-service' \
            'com.samsung.tv.ghdaemon.service com.samsung.tv.ghdaemon' \
            'slive-provider-daemon.service slive-provider-daemon' \
            'bms.service bms' \
            'pisa-service.service pisa-service' \
            'canalysis-service.service canalysis-daemon'
        do
            set -- $item
            mark "$1" "$2"
        done
        ;;
    *) echo 'Unknown group'; exit 1;;
esac