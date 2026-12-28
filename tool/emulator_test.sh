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
  grep -m1 'ZENPLAY_UGASI_EKRAN' < <(adb logcat) > /dev/null
  adb shell input keyevent 223
) &
sounds_right() {
  timeout 900 flutter test integration_test/playback_test.dart | tee "$out/sviranje.txt"
}
# Alat se ponekad ne uspije spojiti na emulator, pa nijedan test ni ne počne.
# Samo se tada pokušava još jednom; pravi pad testa ostaje pad.
sounds_right || {
  grep -q 'Failed to start Dart Development Service' "$out/sviranje.txt"
  echo 'Alat se nije spojio na emulator, pokušavam još jednom'
  sounds_right
}

# Release verzija: prave datoteke iz mape Music i slike u obje teme.
adb shell input keyevent 224
adb shell wm dismiss-keyguard
adb uninstall hr.zenplay.app > /dev/null || true
adb install "$apk"
python3 - "$songs" <<'PY'
import math, struct, sys, wave, zlib
for name, hz in [("Jutarnja kava", 330), ("Lagana šetnja", 440), ("Večernji mir", 550)]:
    with wave.open(f"{sys.argv[1]}/{name}.wav", "wb") as f:
        f.setparams((1, 2, 22050, 0, "NONE", ""))
        f.writeframes(b"".join(
            struct.pack("<h", int(6000 * math.sin(2 * math.pi * hz * i / 22050)))
            for i in range(22050 * 60)))

# Tihi MP3 s jednobojnom slikom albuma, da se ona prepozna na ekranu.
def chunk(kind, data):
    return (struct.pack(">I", len(data)) + kind + data
            + struct.pack(">I", zlib.crc32(kind + data)))
def frame(kind, data):
    return kind + struct.pack(">IH", len(data), 0) + data
size = 400
png = (b"\x89PNG\r\n\x1a\n"
       + chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0))
       + chunk(b"IDAT", zlib.compress((b"\0" + bytes([0, 160, 90]) * size) * size))
       + chunk(b"IEND", b""))
tags = (frame(b"TIT2", b"\0Zora sa slikom")
        + frame(b"APIC", b"\0image/png\0\x03\0" + png))
length = bytes(len(tags) >> shift & 127 for shift in (21, 14, 7, 0))
silence = b"\xff\xfb\x90\x64" + bytes(413)
with open(f"{sys.argv[1]}/zora.mp3", "wb") as f:
    f.write(b"ID3\x03\0\0" + length + tags + silence * 1200)
PY
adb shell mkdir -p /sdcard/Music
for song in "$songs"/*; do adb push "$song" /sdcard/Music/; done
adb shell content call --uri content://media --method scan_volume --arg external_primary
screen_texts() { # Slike iz CI-ja se ne vide u zapisu, pa se ispisuje tekst.
  adb shell uiautomator dump /sdcard/ekran.xml > /dev/null || true
  adb exec-out cat /sdcard/ekran.xml | grep -oE '(text|content-desc)="[^"]+"' || true
}
tap() { # <tekst ili opis elementa> [koji po redu; -1 je zadnji]
  adb shell uiautomator dump /sdcard/ekran.xml > /dev/null
  local point
  point=$(adb exec-out cat /sdcard/ekran.xml | python3 -c '
import re, sys
import xml.etree.ElementTree as ET
nodes = [(n.get("content-desc", "") + n.get("text", ""), n.get("bounds"))
         for n in ET.fromstring(sys.stdin.read()).iter("node")]
# Točan tekst ima prednost: "Allow" je gumb, a "Allow ZenPlay to..." naslov.
found = ([b for text, b in nodes if text.lower() == sys.argv[1].lower()]
         or [b for text, b in nodes if sys.argv[1] in text])
if found:
    x1, y1, x2, y2 = map(int, re.findall(r"\d+", found[int(sys.argv[2])]))
    print((x1 + x2) // 2, (y1 + y2) // 2)
' "$1" "${2:-0}")
  [ -n "$point" ] || { echo "Nema na ekranu: $1"; screen_texts; return 1; }
  # shellcheck disable=SC2086
  adb shell input tap $point
  sleep 2
}
shot() { adb exec-out screencap -p > "$out/$1.png"; }
# Tri Androidove tipke na dnu moraju se vidjeti: dovoljno točaka na traci mora
# se jasno razlikovati od podloge.
adb shell cmd overlay enable com.android.internal.systemui.navbar.threebutton
navigation_visible() { # <opis teme>
  adb exec-out screencap > "$songs/tipke.raw"
  python3 - "$songs/tipke.raw" "$1" <<'PY'
import struct, sys
from collections import Counter
raw = open(sys.argv[1], "rb").read()
width, height = struct.unpack("<II", raw[:8])
row = width * 4
# Pixel 6: traka je visoka 48 dp, oko 126 točaka.
bar = raw[-(row * 120):]
light = [(r * 3 + g * 6 + b) // 10 for r, g, b in zip(bar[0::4], bar[1::4], bar[2::4])]
background = Counter(light).most_common(1)[0][0]
clear = sum(abs(value - background) > 90 for value in light)
print(f"Tipke, {sys.argv[2]}: podloga {background}, jasnih točaka {clear}")
sys.exit(clear < 300)
PY
}
adb shell am start -W -n hr.zenplay.app/hr.zenplay.zenplay.MainActivity
sleep 5
shot 1-dopustenje
adb shell am force-stop hr.zenplay.app
adb shell pm grant hr.zenplay.app android.permission.READ_MEDIA_AUDIO
adb shell cmd uimode night yes
adb shell am start -W -n hr.zenplay.app/hr.zenplay.zenplay.MainActivity
sleep 5
shot 2-popis-tamna
navigation_visible 'tamna tema'
# Sigurnosna kopija: spremi, obriši sve podatke aplikacije kao na novom mobitelu
# i vrati.
tap 'Sve pjesme'
tap 'Više mogućnosti'
tap 'Dodaj u omiljene'
tap Postavke
tap 'Spremi playliste'
sleep 3
shot 11-spremanje-kopije
tap Save
sleep 3
# Kosa crta na kraju je nužna: /sdcard je poveznica, a find je bez nje ne slijedi.
backup=$(adb shell find /sdcard/ -name "'ZenPlay*.json'" 2> /dev/null | tr -d '\r' | sed -n 1p || true)
[ -n "$backup" ] || { echo 'Kopija nije spremljena'; screen_texts; exit 1; }
adb shell cat "'$backup'" | grep '"app":"zenplay"'
adb shell pm clear hr.zenplay.app
adb shell pm grant hr.zenplay.app android.permission.READ_MEDIA_AUDIO
adb shell am start -W -n hr.zenplay.app/hr.zenplay.zenplay.MainActivity
sleep 5
tap Postavke
tap 'Vrati playliste'
sleep 3
shot 12-otvaranje-kopije
# Cijeli naziv, jer dio naziva pogodi i gumb za pregled datoteke.
tap "$(basename "$backup")"
sleep 3
tap Vrati
adb shell input keyevent 4
sleep 2
shot 13-vracene-playliste
tap Omiljene
# Samo se provjerava, bez dodira, da pjesma ne krene.
screen_texts | grep 'Jutarnja kava'
echo 'U redu: omiljene su vraćene iz kopije'
adb shell am force-stop hr.zenplay.app
adb shell am start -W -n hr.zenplay.app/hr.zenplay.zenplay.MainActivity
sleep 5
# Dok svira, ekran se stalno mijenja pa ga uiautomator ne može pročitati. Zato se
# postavke uključuju prije, a sviranjem se dalje upravlja tipkama slušalica.
adb shell cmd notification allow_dnd hr.zenplay.app
tap Postavke
tap 'Utišaj druge aplikacije'
shot 6-postavke
adb shell input keyevent 4
sleep 2
tap 'Sve pjesme'
sleep 3
shot 10-slika-albuma
# Bez -p slika ekrana je niz točaka RGBA, nakon kratkog zaglavlja.
adb exec-out screencap > "$songs/ekran.raw"
python3 - "$songs/ekran.raw" <<'PY'
import sys
data = open(sys.argv[1], "rb").read()[16:]
found = sum(
    red < 40 and 130 < green < 190 and 60 < blue < 120
    for red, green, blue in zip(data[0::4], data[1::4], data[2::4]))
print("Točaka u boji slike albuma:", found)
sys.exit(found < 2000)
PY
echo 'U redu: slika albuma je u popisu'
# Prva u popisu dobije novi naziv, a s njom i datoteka.
tap 'Više mogućnosti'
tap 'Preimenuj pjesmu'
adb shell input text '%sNova'
sleep 1
tap Spremi
shot 7-potvrda-preimenovanja
tap Allow
sleep 3
shot 8-preimenovano
adb shell ls /sdcard/Music
adb shell ls /sdcard/Music | tr -d '\r' | grep -qx 'Jutarnja kava Nova.wav'
# Zadnja u popisu se briše. Prvo pita aplikacija, a zatim Android.
adb shell ls /sdcard/Music/zora.mp3
tap 'Više mogućnosti' -1
tap 'Obriši s mobitela'
shot 14-potvrda-brisanja
tap Obriši
sleep 2
shot 15-androidova-potvrda
tap Allow
sleep 3
shot 16-obrisano
if adb shell ls /sdcard/Music | grep -q zora; then
  echo 'Neuspjeh: datoteka nije obrisana'
  exit 1
fi
if screen_texts | grep 'Zora sa slikom'; then
  echo 'Neuspjeh: obrisana pjesma je još u popisu'
  exit 1
fi
echo 'U redu: datoteka je obrisana s mobitela'
tap 'Jutarnja kava Nova'
sleep 6
shot 3-sviranje-tamna
adb shell cmd uimode night no
sleep 3
shot 4-sviranje-svijetla
navigation_visible 'svijetla tema'
adb shell cmd statusbar expand-notifications
sleep 3
shot 5-obavijest
adb shell input keyevent 223
sleep 8
adb shell dumpsys media_session > "$out/media_session.txt"
# S ugašenim ekranom glazba i dalje svira.
grep -A25 'hr.zenplay.app' "$out/media_session.txt" | grep -qE 'state=(PLAYING|3)'

# Utišavanje drugih aplikacija mora prestati na pauzu i nakon rušenja.
expect_zen() { # <0|1> <najviše sekundi> <opis>
  for _ in $(seq "$2"); do
    if [ "$(adb shell settings get global zen_mode | tr -d '\r')" = "$1" ]; then
      echo "U redu: $3"
      return
    fi
    sleep 1
  done
  echo "Neuspjeh: $3"
  echo "Sviranje:"
  adb shell dumpsys media_session | grep -E 'Media button session|package=|state=PlaybackState' | head -8
  echo "Pravila načina Ne ometaj:"
  adb shell dumpsys notification | grep -E 'hr.zenplay' | grep -iE 'zen|condition|automatic' | cut -c1-700 | tail -12
  adb logcat -d | grep -E 'ZenPlay|MediaSessionService|ZenLog' | tail -15
  return 1
}
expect_zen 1 10 'dok svira, drugi zvukovi su utišani'
adb shell cmd media_session dispatch pause
expect_zen 0 10 'pauza vraća zvukove'
adb shell cmd media_session dispatch play
expect_zen 1 10 'nastavak ih opet utiša'
adb root > /dev/null
adb wait-for-device
adb shell 'kill -9 $(pidof hr.zenplay.app)'
expect_zen 0 300 'nakon rušenja zvukovi se vrate sami'

# Nakon ponovnog otvaranja u donjoj traci čeka zadnja pjesma, ali ne svira.
# Ekran je od provjere iznad ugašen.
adb shell input keyevent 224
adb shell wm dismiss-keyguard
adb shell am start -W -n hr.zenplay.app/hr.zenplay.zenplay.MainActivity
sleep 6
tap 'Jutarnja kava Nova' -1
shot 9-nastavak
adb shell dumpsys media_session > "$out/nastavak.txt"
if grep -A25 'hr.zenplay.app' "$out/nastavak.txt" | grep -qE 'state=(PLAYING|3)'; then
  echo 'Neuspjeh: aplikacija je sama počela svirati'
  exit 1
fi
echo 'U redu: zadnja pjesma čeka nastavak'

# Widget na početnom zaslonu.
playing() {
  adb shell dumpsys media_session | grep -A25 'hr.zenplay.app' | grep -qE 'state=(PLAYING|3)'
}
expect_playing() { # <yes|no> <najviše sekundi> <opis>
  for _ in $(seq "$2"); do
    if { playing && echo yes || echo no; } | grep -qx "$1"; then
      echo "U redu: $3"
      return
    fi
    sleep 1
  done
  echo "Neuspjeh: $3"
  adb logcat -d | grep -iE 'ForegroundService|AndroidRuntime|flutter' | tail -20
  return 1
}
adb shell input keyevent 4
sleep 2
tap Postavke
adb shell input swipe 500 1800 500 400
sleep 2
tap 'Dodaj widget'
sleep 3
shot 17-dodavanje-widgeta
tap 'Add to home screen' -1
adb shell input keyevent 3
sleep 4
# Android ga može staviti i na drugu stranicu.
screen_texts | grep -q 'Pusti samo ovu pjesmu' || {
  adb shell input swipe 900 1200 100 1200 200
  sleep 3
}
shot 18-widget-svijetli
screen_texts
# Aplikacija ne radi, a jedan dodir je pokrene bez otvaranja i sam zaustavi.
adb shell 'kill -9 $(pidof hr.zenplay.app)'
sleep 3
tap 'Pusti samo ovu pjesmu'
expect_playing yes 20 'widget pokreće glazbu i kad je aplikacija ugašena'
adb shell cmd uimode night yes
sleep 4
shot 19-widget-tamni-staje
expect_playing no 90 'glazba je stala na kraju pjesme'
sleep 3
shot 20-widget-nakon-pjesme
screen_texts | grep 'Pusti samo ovu pjesmu'
tap Timer
sleep 3
shot 21-timer-iz-widgeta
screen_texts | grep 'Brzi odabir'
echo 'U redu: mjesec na widgetu otvara timer'
