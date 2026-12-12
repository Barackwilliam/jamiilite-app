# CLAUDE.md — JamiiLite 5G (app ya Android)

Sheria za kudumu na maelezo ya biashara yako kwenye repo ya backend (`jamiilite-5g/CLAUDE.md`). Hapa ni mambo ya app tu.

## 📌 Ni nini
App ya Flutter kwa wamiliki wa hotspot tu (si wateja). Inaongea na `/api/v1/` ya backend kwa token.

## 🛠️ Stack
- Flutter stable (3.50+), Dart 3; Material iko kwenye package `material_ui`
- Packages: http, flutter_secure_storage (token), shared_preferences (lugha, arifa), firebase_core + firebase_messaging (push), local_auth + crypto (kufuli), url_launcher, share_plus, path_provider, package_info_plus, intl
- Fonts: Outfit (vichwa), Inter (maandishi) ndani ya `assets/fonts`
- Logo: `assets/brand/logo.webp` (widget `BrandLogo` kwenye `lib/widgets/ui.dart`); icon ya launcher (adaptive, navy `#020830`) na splash zinatoka logo hiyo hiyo
- Build: Codemagic (`codemagic.yaml`), APK iliyosainiwa; Android tu

## 📁 Muundo
- `lib/main.dart` — app, shell ya vichupo 5, ukaguzi wa toleo jipya
- `lib/api.dart` — mteja wa API (`API_BASE` kwa `--dart-define`), makosa `ApiException`
- `lib/session.dart` — token, mmiliki, lugha (`AppScope`)
- `lib/strings.dart` — tafsiri: ufunguo ni Kiswahili, `_en` ni Kiingereza
- `lib/theme.dart` — `Brand` (rangi ni getters), `LookController`/`LookScope` (Simu, Mwanga, Giza, Asili; prefs `look`), `rebuildAll`
- `lib/format.dart`, `lib/widgets/common.dart`, `lib/widgets/kit.dart` (vipande vya UI: SubPage, AppField, GoldButton, sheets)
- `lib/live.dart` — LiveFeed: inauliza overview/routers kila sekunde 20 app ikiwa wazi, inatengeneza arifa (mauzo, router hewani/imezimika)
- `lib/push.dart` — arifa za FCM: kusajili simu (`devices/`), arifa ikiwa wazi (`onForeground`), kugusa arifa (`onOpen` → Mauzo/Salio)
- `lib/lock.dart` — AppLock: PIN (SHA-256 + salt kwenye secure storage), alama ya kidole, kufunga baada ya sekunde 30 nyuma, FLAG_SECURE; `_LockGate` kwenye `main.dart` inafunika app nzima
- `lib/screens/` — lock (PinPad, setupPin, verifyOwner), login (karibu + fomu), home (pete ya mauzo), events, vouchers, routers (udhibiti: kata, muda, washa upya, WiFi, kasi, jina, muda wa bure), more (lugha, mwonekano), wallet, packages, sales, notifications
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
- Kiingereza ni lugha ya msingi ya app (kama website); lugha ya mmiliki kutoka backend inashinda baada ya kuingia.
- Arifa nje ya app ni FCM (bure); vitambulisho vya Firebase vinaingia kwa `--dart-define` kutoka kundi la env `firebase` la Codemagic (hakuna google-services.json wala Gradle plugin). Bila hivyo push inazimwa kimya.
- Channel ya Android `jamiilite_events` (umuhimu wa juu) inaundwa kwenye `MainActivity.kt`; icon ya arifa ni `drawable/ic_notification.xml`.
- Kufuli ni ya hiari (More › Usalama, au ombi la mara moja baada ya kuingia); majaribio 5 mabaya ya PIN = kutoka na kuingia kwa password, kwa sababu PIN ya tarakimu 4 isibahatishwe.
- FLAG_SECURE inawaka tu kufuli ikiwa imewashwa, kwa sababu wamiliki wengine wanahitaji screenshots (mfano kutuma msaada).
- `MainActivity` ni `FlutterFragmentActivity` na theme ni AppCompat, kwa sababu local_auth inavihitaji.
- Build ya majaribio: anzisha build kwa API na `PUBLISH=false`; APK haipakiwi website.
- Toleo jipya likipakiwa, Codemagic inaita `app/announce/`: simu zote zinapata arifa (`kind=update`), na kuigusa kunafungua karatasi ya kusasisha.
- Rangi ni getters za `Brand` zinazofuata mwonekano, na `rebuildAll` inajenga upya hata vipande vya const, kwa sababu kubadili mwonekano kusifunge kurasa zilizo wazi.
- Mwonekano wa "Asili" (navy na machungwa ya toleo la kwanza) umebaki kama chaguo, kwa sababu wamiliki wengine wanaupenda.
- Udhibiti wa router unatuma amri kwenye foleni ya backend (inatekelezwa kwenye check-in ~sekunde 10); skrini inauliza tena kila sekunde 8.
- `min_version` ikiwa juu ya toleo lililosakinishwa, sasisho ni la lazima (karatasi haifungiki).

## ✅ Hali
- Muundo mpya (Mwanga, Giza, Asili, au kufuata simu), udhibiti wa router, live updates, kituo cha arifa, push (FCM) na kufuli ya PIN/kidole; analyze na test zinapita. Toleo 1.3.0 (1.1.0 iko hewani).
- Hapa hakuna Android SDK; Codemagic ndiyo inathibitisha Kotlin/Gradle.

## 🎯 Hatua zinazofuata
1. Merge PR ya backend (udhibiti wa router + migration) kwanza, kisha jaribu APK 1.3.0 kwenye simu halisi na MikroTik halisi (kata, muda, WiFi, kasi, jina, washa upya)
2. Thibitisha kufuli, kidole na arifa kwenye simu, kisha toa toleo kwa wote
3. Ulinzi zaidi: ukaguzi wa root/debugger, `network_security_config`
4. Cache ya offline (muhtasari na mauzo bila mtandao)
