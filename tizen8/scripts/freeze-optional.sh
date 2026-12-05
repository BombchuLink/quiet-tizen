#!/bin/sh
count=0
for p in /proc/[0-9]*; do
    [ -r "$p/cmdline" ] || continue
    cmd=$(tr '\0' ' ' < "$p/cmdline" 2>/dev/null)
    case "$cmd" in
        *"com.samsung.tv.alexa"*|*"com.samsung.tv.aov-"*|*"com.samsung.tv.bixby"*|*"org.tizen.voice"*|*"com.samsung.tv.voice"*|*"com.samsung.tv.farfieldvoice"*|*"com.samsung.tv.utterance"*|*"com.samsung.tv.wakeup-engine"*)
            kill -STOP "${p##*/}" 2>/dev/null || true; count=$((count+1));;
        *"com.samsung.tizen.smartthings"*|*"com.samsung.tv.MultiControl"*|*"com.samsung.tv.coba.mviotcamera"*|*"com.samsung.tv.iot-"*|*"com.samsung.tv.iotwidget"*|*"com.samsung.tv.tvcamera-iot"*|*"com.samsung.tv.tvsensor-iot"*)
            kill -STOP "${p##*/}" 2>/dev/null || true; count=$((count+1));;
        *"com.samsung.tv.gamehome"*|*"com.samsung.tv.gaminghub"*|*"com.samsung.tv.gamepadguide"*|*"com.samsung.tv.home.game"*|*"com.samsung.tv.ghdaemon"*|*"com.samsung.tv.ghservice"*)
            kill -STOP "${p##*/}" 2>/dev/null || true; count=$((count+1));;
        *"com.samsung.tv.tvplus"*|*"com.samsung.tv.tvPlusDeeplinker"*|*"com.samsung.tv.slive"*)
            kill -STOP "${p##*/}" 2>/dev/null || true; count=$((count+1));;
        *"org.tizen.browser"*|*"com.samsung.tv.ContentsBrowser"*|*"com.samsung.tv.knox-browser"*|*"org.tizen.hbbtv"*)
            kill -STOP "${p##*/}" 2>/dev/null || true; count=$((count+1));;
        *"com.samsung.tv.context-aware"*|*"content-grab-service"*|*"com.samsung.tv.vif"*)
            kill -STOP "${p##*/}" 2>/dev/null || true; count=$((count+1));;
    esac
done
echo "Froze $count optional-feature processes"
exit 0