#!/usr/bin/env bash
# Captures d'écran sur l'émulateur de montre : wear/tools/captures.sh <dossier>
set -u
out=$1; mkdir -p "$out"
app=fr.kokoonbebe.kokoon_bebe
main=$app/fr.kokoonbebe.montre.MainActivity
shot() { sleep "${2:-3}"; adb exec-out screencap -p > "$out/$1.png"; }
size=$(adb shell wm size | grep -oE '[0-9]+x[0-9]+' | tail -1); w=${size%x*}; h=${size#*x}
tap() { adb shell input tap $((w * $1 / 100)) $((h * $2 / 100)); }
scroll() { adb shell input swipe $((w / 2)) $((h * 75 / 100)) $((w / 2)) $((h * 25 / 100)) 600; }
open() { adb shell am start -W -S -n $main "$@" > /dev/null; }

adb shell pm clear $app > /dev/null
open;                                  shot 00-sans-telephone 12
open --es demo day;                    shot 01-accueil 6
scroll;                                shot 02-accueil-suite
scroll; scroll;                        shot 03-accueil-fin
open --es demo day --es open meal;     shot 04-repas
adb shell input swipe $((w / 2)) $((h * 60 / 100)) $((w / 2)) $((h * 45 / 100)) 400
open --es demo day --es open diaper;   shot 08-change
tap 50 50;                             shot 09-note 0.6
open --es demo day --es open sleep;    shot 07-dodo
open --es demo sleep;                  shot 10-accueil-dodo
open --es demo sleep --es open sleep;  shot 11-reveil
open --es demo feed;                   shot 12-accueil-tetee
tap 25 45;                             shot 06-tetee
open --es demo day --es open meal;     sleep 3; tap 50 47; shot 05-biberon
open --es demo day; sleep 3
adb shell am broadcast -a com.google.android.wearable.app.DEBUG_SURFACE --es operation add-tile \
  --ecn component $app/fr.kokoonbebe.montre.KokoonTileService
sleep 4
adb shell am broadcast -a com.google.android.wearable.app.DEBUG_SYSUI --es operation show-tile --ei index 0
shot 13-tuile 8
adb logcat -d -b crash > "$out/plantages.txt"
adb logcat -d | grep -iE "kokoon|AndroidRuntime" | tail -300 > "$out/journal.txt"
