#!/bin/sh
D=/opt/usr/share/quiet-tizen-backups/tizen8-telemetry-01
systemctl mask --runtime --now data-service.service media-analytics-service.service
rc=$?
{
 echo "runtime_mask_rc=$rc"
 systemctl is-active data-service.service media-analytics-service.service 2>&1 || true
 systemctl is-enabled data-service.service media-analytics-service.service 2>&1 || true
} | tee "$D/logger-runtime-mask-result.txt"
exit "$rc"
