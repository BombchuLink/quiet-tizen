# Tizen 8 backport notes

This directory documents a working port of Quiet Tizen to a **Samsung UN50DU6900DXZA**, software **T-KSU2EDAKUC-1400.0**. The TV reports **Tizen 8.0.0 (Tizen8/TV)**, Linux 5.4.249 ARMv7, and .NET 6.0.9. It is not a Tizen 9 U8000F. Do not use these files on another model/firmware without a fresh inventory and a separate profile.

The port keeps the native Tizen display, audio, HDMI, Bluetooth, and settings stack. It does not flash firmware, remount system partitions, replace `csfs`, or replace Samsung's SDB key/password. Temporary root is reacquired from the computer for maintenance.

## What changed

- The identity helper now accepts `QUIET_TIZEN_PROFILE`; the default U8000F profile is unchanged.
- Fixed `exec --script`: scripts are base64-decoded before being passed to `/bin/sh`. Without this, script runs can falsely appear to succeed.
- The launcher runs inside `com.samsung.tv.stpreview-quickpanel`, not the absent `com.samsung.tv.bixby-promotion`. That package is writable, has the required settings/key/Bluetooth privileges, and includes a removable native-image cache.
- Replaced Tizen 9-only NUI calls:
  - `Window.Default` → `Window.Instance`
  - removed `ImageView.SamplingMode` / `BoxThenLanczos`
  - removed the missing `CSharpGetItemMinMaxStepValue` import; brightness uses a fixed 0–50 range.
- Added the two-card HDMI layout, top-right toolbar navigation, and Jellyfin/browser/Device Cast catalog support.
- `QuickLaunch.dll` is a small bridge that sends Settings requests to Quiet Home rather than opening Samsung's panel.
- Smart Hub entry points that explicitly name `com.samsung.tv.csfs` in `key_filter` are redirected to Quiet Home. `csfs` itself is not disabled or modified.

## Debloat results

The profile separates these groups so they can be applied and restored independently:

| Group | Count | Purpose |
|---|---:|---|
| `telemetry-ads` | 8 | Samsung analytics, ACR, content analysis, ad services |
| `mic-voice` | 20 | Bixby, Alexa, voice assistants, wake-word/AOV components |
| `smartthings-iot` | 20 | SmartThings, IoT widgets and multi-control helpers |
| `gaming` | 6 | Gaming Hub helpers |
| `tv-plus` | 3 | Samsung TV Plus and provider |
| `browser-hbbtv` | 7 | Browser and HbbTV components |
| `context` | 7 | Context-aware and AI/grab helpers |

`org.tizen.browser` is separately re-enabled so the Web browser shortcut works. YouTube and all Bluetooth components are excluded from the disable groups. Voice preferences and `db/was/preload_by_country` were also set to off.

After a normal reboot, the registry flags and stop markers persisted. All ALSA capture streams were closed, the microphone ADC was off, Bluetooth services were active, and no disabled-group processes were found. The `data-service` and `media-analytics-service` masks are runtime-only because `/etc` is read-only; they must be reapplied after each boot if desired.

## Prerequisites

Use Python 3.12+, Samsung's SDB, the .NET 6 SDK, and the TV's own four framework assemblies. Set:

```sh
export TV_IP=192.0.2.50                 # replace with the TV's address
export TV_FIRMWARE=T-KSU2EDAKUC-1400.0 # verify on About This TV
export SDB=/absolute/path/to/sdb
export QUIET_TIZEN_PROFILE=$PWD/tizen8/profiles/un50du6900dxza-1400.0.json
tv() { python3 tools/tv.py --host "$TV_IP" --firmware "$TV_FIRMWARE" --sdb "$SDB" "$@"; }
python3 tools/build.py payloads
tv doctor
tv root-check
```

Never bypass the identity check. If the model or firmware differs, stop and make a new profile.

## Snapshot and generate a cleanup plan

For each phase, use a new name. The first snapshot is the original state and must never be overwritten.

```sh
tv exec --script tizen8/scripts/snapshot.sh --arg tizen8-debloat-01
tv pull /opt/usr/share/quiet-tizen-backups/tizen8-debloat-01/.pkgmgr_parser.db \
  .local/tizen8-debloat-01.db

for group in telemetry-ads mic-voice smartthings-iot gaming tv-plus browser-hbbtv context; do
  python3 tools/plan_cleanup.py \
    --snapshot .local/tizen8-debloat-01.db \
    --profile "$QUIET_TIZEN_PROFILE" \
    --groups "$group" \
    --output ".local/plans/tizen8-$group-01"
done
```

Review each `apply.sql`, `restore.sql`, and `before.json`. Apply one group at a time, preserving its restore script on the TV before changing anything:

```sh
tv push .local/plans/tizen8-mic-voice-01/restore.sh restore-tizen8-mic-voice.sh
tv exec --command 'cp /home/owner/share/tmp/sdk_tools/quiet-tizen/restore-tizen8-mic-voice.sh /opt/usr/share/quiet-tizen-backups/tizen8-debloat-01/restore-mic-voice.sh'
tv exec --script .local/plans/tizen8-mic-voice-01/apply.sh
# Verify, then repeat for another group.
```

Apply vendor stop markers only after checking the exact `ConditionPathExists` lines. The included helper does that check:

```sh
tv exec --script tizen8/scripts/stop-markers.sh --arg apply --arg tizen8-debloat-01 --arg mic-voice
tv exec --script tizen8/scripts/stop-markers.sh --arg apply --arg tizen8-debloat-01 --arg context
tv exec --script tizen8/scripts/stop-markers.sh --arg apply --arg tizen8-debloat-01 --arg gaming
tv exec --script tizen8/scripts/stop-markers.sh --arg apply --arg tizen8-debloat-01 --arg tv-plus
tv exec --script tizen8/scripts/stop-markers.sh --arg apply --arg tizen8-debloat-01 --arg telemetry-ads
```

Disable voice preferences and web-app preloading:

```sh
tv exec --script tizen8/scripts/disable-voice-mic.sh --arg apply --arg tizen8-debloat-01
tv exec --script tizen8/scripts/disable-preload.sh --arg apply --arg tizen8-debloat-01
```

`freeze-optional.sh` is a temporary runtime fallback for processes that a supervisor restarts. It clears on reboot. `runtime-mask-loggers.sh` is also runtime-only.

## Build and install Quiet Home

Pull the four reference assemblies from the TV into `.local/tv-framework/` (see `docs/04-launcher.md`), then:

```sh
python3 tizen8/build.py --framework .local/tv-framework
tar -czf .local/tizen8-package.tar.gz -C tizen8/.local/package .
tv push .local/tizen8-package.tar.gz tizen8-package.tar.gz
tv push tizen8/.local/build/Probe/Probe.dll Probe.dll
tv exec --script tizen8/scripts/install-launcher.sh --arg tizen8-ui-01
```

The installer backs up the complete original package before replacing anything and does not change Home/startup. Verify the visible UI, remote, HDMI, sound, settings, app shortcuts, and Bluetooth before assigning Home:

```sh
tv exec --script tizen8/scripts/assign-home.sh --arg tizen8-home-01
```

This changes only the main-operation handler and `home_appid`; the saved startup value is restored by `restore-home.sh`. Then install the Settings bridge:

```sh
tv push tizen8/.local/build/QuickLaunch/QuickLaunch.dll quicklaunch-bridge.dll
tv push tizen8/scripts/restore-tizen8-quicklaunch.sh restore-tizen8-quicklaunch.sh
tv exec --script tizen8/scripts/install-quicklaunch-bridge.sh
```

Finally, if the local key-filter rows match the guarded rows in `redirect-smarthub-keys.sh`, the script redirects Display, Quick Settings, Menu, Apps, and Dex to Quiet Home:

```sh
tv push tizen8/scripts/restore-tizen8-smarthub.sh restore-tizen8-smarthub.sh
tv exec --script tizen8/scripts/redirect-smarthub-keys.sh
```

## Restore

Restore in reverse order and inspect each guard instead of overwriting drift:

```sh
tv exec --script tizen8/scripts/restore-home.sh --arg tizen8-home-01
tv exec --script tizen8/scripts/restore-tizen8-smarthub.sh
tv exec --script tizen8/scripts/restore-tizen8-quicklaunch.sh
tv exec --script tizen8/scripts/restore-launcher-package.sh --arg tizen8-ui-01
tv exec --script .local/plans/tizen8-mic-voice-01/restore.sh
tv exec --script tizen8/scripts/stop-markers.sh --arg restore --arg tizen8-debloat-01 --arg all
tv exec --script tizen8/scripts/disable-preload.sh --arg restore --arg tizen8-debloat-01
tv exec --script tizen8/scripts/disable-voice-mic.sh --arg restore --arg tizen8-debloat-01
```

Reboot only after root sessions have finished, then retest Home, HDMI, sound, network, Bluetooth, and startup.

## Local-only files

`apps.local.json`, `app-icons/`, `.local/`, snapshots, session logs, and framework assemblies stay out of git. Use `tizen8/launcher/assets/apps.local.json` for personal catalogs/URLs, and keep a backup of any original files before publishing.