#!/usr/bin/env bash
# Téléphone émulé : réveille le code Dart comme le ferait la montre, appli
# fermée, et vérifie qu'il répond (« signedOut », personne n'étant connecté).
set -u
app=fr.kokoonbebe.kokoon_bebe
mkdir -p lien
adb root; sleep 3
adb install -r build/app/outputs/flutter-apk/app-release.apk
adb shell am start -W -n $app/.MainActivity
sleep 20
adb exec-out screencap -p > lien/telephone.png
adb shell input keyevent HOME; sleep 2
adb shell am kill $app; sleep 2
echo "processus après fermeture : $(adb shell pidof $app)"
adb shell am broadcast -n $app/es.antonborri.home_widget.HomeWidgetBackgroundReceiver \
  -a es.antonborri.home_widget.action.BACKGROUND -d kokoon://watch \
  --es es.antonborri.home_widget.extra.CALLBACK_KEY watch
sleep 25
adb logcat -d > lien/logcat.txt
adb shell cat /data/data/$app/shared_prefs/HomeWidgetPreferences.xml | tee lien/prefs.xml
grep -iE "kokoon|HomeWidget|AndroidRuntime|flutter" lien/logcat.txt | tail -60
grep -q signedOut lien/prefs.xml
