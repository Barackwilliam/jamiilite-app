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

## Kutoa toleo jipya (Codemagic)
Mara moja tu:
1. Kundi la env `keystore` (secure): `CM_KEYSTORE` (base64 ya .jks), `CM_KEYSTORE_PASSWORD`, `CM_KEY_ALIAS`, `CM_KEY_PASSWORD`.
2. Tengeneza kundi la env `supabase` (secure): `SUPABASE_PROJECT_REF`, `SUPABASE_STORAGE_BUCKET`, `SUPABASE_S3_REGION`, `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` (S3 keys za Supabase Storage, zile zile za Render).

Kila toleo:
1. Ongeza `version:` kwenye `pubspec.yaml` (mfano `1.0.1+2`), merge kwenda `main`.
2. Push tag `v1.0.1`. Codemagic inajenga, inapakia APK na `app/latest.json` Supabase.
3. Ndani ya dakika 5, `wifi.jamiitek.co.tz/app/` inaonyesha toleo jipya na app zilizosakinishwa zinamwonyesha mmiliki "Sasisha sasa".

Kulazimisha sasisho: weka `APP_MIN_VERSION` kwenye kundi la env kabla ya build.

Keystore isipotee: bila hiyo, matoleo mapya hayataweza kusakinishwa juu ya ya zamani.
