#!/usr/bin/env bash
# Pokreće provjeru sviranja na uključenom emulatoru i sprema slike aplikacije.
# Upotreba: tool/emulator_test.sh <release.apk> <mapa za slike>
set -euo pipefail
apk=$1
out=$2
songs=$(mktemp -d)
mkdir -p "$out"
trap 'adb logcat -d > "$out/logcat.txt" || true' EXIT

# Test javlja kad treba ugasiti ekran (KEYCODE_SLEEP).
adb logcat -c
(
  adb logcat | grep -m1 'ZENPLAY_UGASI_EKRAN' > /dev/null
  adb shell input keyevent 223
) &
timeout 900 flutter test integration_test/playback_test.dart

# Release verzija: prave datoteke iz mape Music i slike u obje teme.
adb shell input keyevent 224
adb shell wm dismiss-keyguard
adb uninstall hr.zenplay.app > /dev/null || true
adb install "$apk"
python3 - "$songs" <<'PY'
import math, struct, sys, wave
for name, hz in [("Jutarnja kava", 330), ("Lagana šetnja", 440), ("Večernji mir", 550)]:
    with wave.open(f"{sys.argv[1]}/{name}.wav", "wb") as f:
        f.setparams((1, 2, 22050, 0, "NONE", ""))
        f.writeframes(b"".join(
            struct.pack("<h", int(6000 * math.sin(2 * math.pi * hz * i / 22050)))
            for i in range(22050 * 60)))
PY
adb shell mkdir -p /sdcard/Music
for song in "$songs"/*.wav; do adb push "$song" /sdcard/Music/; done
adb shell content call --uri content://media --method scan_volume --arg external_primary
shot() { adb exec-out screencap -p > "$out/$1.png"; }
adb shell am start -W -n hr.zenplay.app/hr.zenplay.zenplay.MainActivity
sleep 5
shot 1-dopustenje
adb shell am force-stop hr.zenplay.app
adb shell pm grant hr.zenplay.app android.permission.READ_MEDIA_AUDIO
adb shell cmd uimode night yes
adb shell am start -W -n hr.zenplay.app/hr.zenplay.zenplay.MainActivity
sleep 5
shot 2-popis-tamna
# Prva pjesma na popisu.
size=$(adb shell wm size | grep -oE '[0-9]+x[0-9]+' | tail -1)
adb shell input tap $((${size%x*} / 3)) $((${size#*x} * 22 / 100))
sleep 6
shot 3-sviranje-tamna
adb shell cmd uimode night no
sleep 3
shot 4-sviranje-svijetla
adb shell cmd statusbar expand-notifications
sleep 3
shot 5-obavijest
adb shell input keyevent 223
sleep 8
adb shell dumpsys media_session > "$out/media_session.txt"
# S ugašenim ekranom glazba i dalje svira.
grep -A25 'hr.zenplay.app' "$out/media_session.txt" | grep -qE 'state=(PLAYING|3)'
