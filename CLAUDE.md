# CLAUDE.md — JamiiLite 5G (app ya Android)

Sheria za kudumu na maelezo ya biashara yako kwenye repo ya backend (`jamiilite-5g/CLAUDE.md`). Hapa ni mambo ya app tu.

## 📌 Ni nini
App ya Flutter kwa wamiliki wa hotspot tu (si wateja). Inaongea na `/api/v1/` ya backend kwa token.

## 🛠️ Stack
- Flutter stable (3.50+), Dart 3; Material iko kwenye package `material_ui`
- Packages: http, flutter_secure_storage (token), shared_preferences (lugha), url_launcher, share_plus, path_provider, package_info_plus, intl
- Fonts: Sora (vichwa), Inter (maandishi) ndani ya `assets/fonts`
- Build: Codemagic (`codemagic.yaml`), APK iliyosainiwa; Android tu

## 📁 Muundo
- `lib/main.dart` — app, shell ya vichupo 5, ukaguzi wa toleo jipya
- `lib/api.dart` — mteja wa API (`API_BASE` kwa `--dart-define`), makosa `ApiException`
- `lib/session.dart` — token, mmiliki, lugha (`AppScope`)
- `lib/strings.dart` — tafsiri: ufunguo ni Kiswahili, `_en` ni Kiingereza
- `lib/theme.dart`, `lib/format.dart`, `lib/widgets/common.dart`
- `lib/screens/` — login, overview, sales, vouchers, routers, more (salio, vifurushi)

## ▶️ Commands
```
flutter pub get
flutter analyze && flutter test
flutter build web --no-web-resources-cdn --dart-define=API_BASE=http://127.0.0.1:8090   # picha za skrini
```

## 🧭 Maamuzi
- Mantiki yote iko backend; app inaonyesha tu, kwa sababu sheria ziwe moja.
- Toleo jipya linatangazwa na `/api/v1/app/version/`, kwa sababu app haiko Play Store bado.
- Ufunguo wa kusaini ukae Codemagic tu; bila `CM_KEYSTORE_PATH` release inasainiwa kwa debug.

## ✅ Hali
- Skrini zote za msingi zimekamilika; analyze na test zinapita.

## 🎯 Hatua zinazofuata
1. Keystore Codemagic + build ya kwanza ya APK
2. Ukurasa `/app/` kwenye website na mahali pa kuweka APK
3. Arifa (push) za mauzo mapya
