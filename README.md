# JamiiLite 5G — app ya Android

App ya wamiliki wa WiFi hotspot wa [JamiiLite 5G](https://wifi.jamiitek.co.tz). Inatumia API ile ile ya website (`/api/v1/`), kwa hiyo data na sheria ni moja.

## Inafanya nini
- Muhtasari: salio, mauzo ya leo/siku 7/siku 30, routers online, tangazo
- Mauzo (yote, ukurasa kwa ukurasa)
- Vocha: tengeneza na shiriki PDF
- Routers: ongeza, mstari wa usanidi, reboot / sasisha / badili ufunguo
- Vifurushi, salio na kutoa pesa, mwongozo PDF, Kiswahili/English

## Kuendesha
```
flutter pub get
flutter run --dart-define=API_BASE=http://10.0.2.2:8000   # backend ya ndani
flutter analyze && flutter test
```
Bila `API_BASE`, app inatumia `https://wifi.jamiitek.co.tz`.

## Kujenga APK (Codemagic)
1. Pakia keystore Codemagic › Team settings › Code signing identities, jina `jamiilite_keystore`.
2. Ongeza toleo kwenye `pubspec.yaml`, kisha push tag `vX.Y.Z`. Codemagic inajenga `jamiilite-5g.apk`.
3. Weka APK mahali pa kupakua na sasisha `JAMIILITE_APP_VERSION` / `JAMIILITE_APP_APK_URL` kwenye Render. App inamwambia mmiliki apakue toleo jipya.

Keystore isipotee: bila hiyo, matoleo mapya hayataweza kusakinishwa juu ya ya zamani.
