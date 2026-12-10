# CLAUDE.md — JamiiLite 5G (app ya Android)

Sheria za kudumu na maelezo ya biashara yako kwenye repo ya backend (`jamiilite-5g/CLAUDE.md`). Hapa ni mambo ya app tu.

## 📌 Ni nini
App ya Flutter kwa wamiliki wa hotspot tu (si wateja). Inaongea na `/api/v1/` ya backend kwa token.

## 🛠️ Stack
- Flutter stable (3.50+), Dart 3; Material iko kwenye package `material_ui`
- Packages: http, flutter_secure_storage (token), shared_preferences (lugha), url_launcher, share_plus, path_provider, package_info_plus, intl
- Fonts: Sora (vichwa), Inter (maandishi) ndani ya `assets/fonts`
- Logo: `assets/brand/logo.webp` (widget `BrandLogo` kwenye `lib/widgets/ui.dart`); icon ya launcher (adaptive, navy `#020830`) na splash zinatoka logo hiyo hiyo
- Build: Codemagic (`codemagic.yaml`), APK iliyosainiwa; Android tu

## 📁 Muundo
- `lib/main.dart` — app, shell ya vichupo 5, ukaguzi wa toleo jipya
- `lib/api.dart` — mteja wa API (`API_BASE` kwa `--dart-define`), makosa `ApiException`
- `lib/session.dart` — token, mmiliki, lugha (`AppScope`)
- `lib/strings.dart` — tafsiri: ufunguo ni Kiswahili, `_en` ni Kiingereza
- `lib/theme.dart`, `lib/format.dart`, `lib/widgets/common.dart`
- `lib/screens/` — login, overview, sales, vouchers, routers, more (salio, vifurushi)
- `lib/update/` — sasisho ndani ya app: kupakua APK (`installer_io.dart`), channel `tz.co.jamiitek.jamiilite/installer` kwenye `MainActivity.kt`, FileProvider `cache/updates/`

## ▶️ Commands
```
flutter pub get
flutter analyze && flutter test
flutter build web --no-web-resources-cdn --dart-define=API_BASE=http://127.0.0.1:8090   # picha za skrini
```

## 🧭 Maamuzi
- Mantiki yote iko backend; app inaonyesha tu, kwa sababu sheria ziwe moja.
- Toleo jipya linatangazwa na `/api/v1/app/version/`, kwa sababu app haiko Play Store bado.
- Ufunguo wa kusaini ukae Codemagic tu (kundi la env `keystore`, base64); bila `CM_KEYSTORE_PATH` release inasainiwa kwa debug.
- APK na `app/latest.json` zinakaa Supabase Storage (Codemagic inazipakia kwa S3 keys, kundi la env `supabase`).
- Sasisho bila package mpya ya Flutter: Kotlin ndogo + `androidx.core` FileProvider. Android inauliza mmiliki athibitishe (haiwezi kuwa kimya).
- `min_version` ikiwa juu ya toleo lililosakinishwa, sasisho ni la lazima (karatasi haifungiki).

## ✅ Hali
- Skrini zote za msingi na sasisho ndani ya app zimekamilika; analyze na test zinapita.
- Bado haijajengwa kama APK (hakuna Android SDK hapa); Codemagic ndiyo itathibitisha Kotlin/Gradle.

## 🎯 Hatua zinazofuata
1. Weka funguo za S3 kwenye kundi la env `supabase` (Codemagic) ili APK ipakiwe website; jaribu APK kwenye simu
2. Jaribu sasisho: toleo `1.0.1` juu ya `1.0.0`
3. Arifa (push) za mauzo mapya
