# CLAUDE.md — JamiiLite 5G (app ya Android)

Sheria za kudumu na maelezo ya biashara yako kwenye repo ya backend (`jamiilite-5g/CLAUDE.md`). Hapa ni mambo ya app tu.

## 📌 Ni nini
App ya Flutter kwa wamiliki wa hotspot tu (si wateja). Inaongea na `/api/v1/` ya backend kwa token.

## 🛠️ Stack
- Flutter stable (3.50+), Dart 3; Material iko kwenye package `material_ui`
- Packages: http, flutter_secure_storage (token), shared_preferences (lugha, arifa), firebase_core + firebase_messaging (push), local_auth + crypto (kufuli), url_launcher, share_plus, path_provider, package_info_plus, intl
- Fonts: Outfit (vichwa), Inter (maandishi) ndani ya `assets/fonts`
- Logo: "Muhuri" (duara la navy lenye pete za dhahabu) `assets/brand/logo.webp` (widget `BrandLogo` ni duara, `lib/widgets/ui.dart`); icon ya launcher (adaptive, navy `#020830`) na splash zinatoka logo hiyo hiyo
- Build: Codemagic (`codemagic.yaml`), APK iliyosainiwa; Android tu

## 📁 Muundo
- `lib/main.dart` — app, shell ya vichupo 5 (Home, Live, Vocha, Routers, Menu), ukaguzi wa toleo jipya
- `lib/api.dart` — mteja wa API (`API_BASE` kwa `--dart-define`), makosa `ApiException`
- `lib/session.dart` — token, mmiliki, lugha (`AppScope`)
- `lib/strings.dart` — tafsiri: ufunguo ni Kiswahili, `_en` ni Kiingereza
- `lib/theme.dart` — `Brand` (rangi ni getters), `LookController`/`LookScope` (Asili ndiyo ya kuanzia, Giza, Mwanga, Simu; prefs `look`), `rebuildAll`
- `lib/picker.dart` — kuchagua picha ya logo kupitia channel `tz.co.jamiitek.jamiilite/picker` (Kotlin inaipunguza ≤ 512px PNG)
- `lib/format.dart`, `lib/widgets/common.dart`, `lib/widgets/kit.dart` (vipande vya UI: SubPage, AppField, GoldButton, sheets, MenuGroup/MenuRow)
- `lib/live.dart` — LiveFeed: inauliza overview/routers kila sekunde 20 app ikiwa wazi, inatengeneza arifa (mauzo, router hewani/imezimika)
- `lib/push.dart` — arifa za FCM: kusajili simu (`devices/`), arifa ikiwa wazi (`onForeground`), kugusa arifa (`onOpen` → Mauzo/Salio)
- `lib/lock.dart` — AppLock: PIN (SHA-256 + salt kwenye secure storage), alama ya kidole, kufunga baada ya sekunde 30 nyuma, FLAG_SECURE; `_LockGate` kwenye `main.dart` inafunika app nzima
- `lib/screens/network.dart` — kichupo cha Live: "Mtandao" (mapato ya leo, takwimu 4, ramani ya CustomPainter yenye packets, matukio ya mtandao, mfano) na "Matukio" (historia ya `events.dart`); inauliza `live/?since=` kila sekunde 3 kichupo kikiwa wazi tu
- `lib/screens/signup.dart` — kufungua akaunti ndani ya app: karatasi (`showGlassSheet`) yenye jina la biashara, namba na password (jicho + kipimo cha nguvu), `Session.signUp` → `auth/signup/`
- `lib/screens/` — lock (PinPad, setupPin, verifyOwner), login (karibu yenye logo kubwa ndani ya duara la vistari + fomu), home (pete ya mauzo), events, vouchers, routers (udhibiti: kata, muda, washa upya, WiFi, kasi, jina, muda wa bure), more (Menu: wasifu, Biashara, Akaunti, Msaada), settings (mipangilio yote), profile (logo, jina, namba), wallet, packages, sales, notifications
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
- Ufunguo wa kusaini ukae Codemagic tu (kundi la env `keystore`, base64); bila `CM_KEYSTORE_PATH` release inakataliwa (isipokuwa `ALLOW_DEBUG_SIGNING=true` kwa majaribio ya ndani), kwa sababu APK ya debug haiwezi kusasishwa na toleo halisi.
- Kila PR ikiunganishwa kwenye `main` (inayogusa lib/android/assets/pubspec/release_notes), Codemagic inajenga, inapakia website na kutangaza toleo kwa simu zote.
- APK tatu kwa kila toleo, zote na versionCode moja (BUILD_NUMBER): arm64 na arm (ndogo, kwa sasisho ndani ya app, `apks` ya `app/version/`) na ya pamoja (website). Si `--split-per-abi`, kwa sababu inabadilisha versionCode na kuvunja sasisho kati ya APK hizo.
- APK na `app/latest.json` zinakaa Supabase Storage (Codemagic inazipakia kwa S3 keys, kundi la env `supabase`).
- Sasisho bila package mpya ya Flutter: Kotlin ndogo + `androidx.core` FileProvider. Android inauliza mmiliki athibitishe (haiwezi kuwa kimya).
- Kiingereza ni lugha ya msingi ya app (kama website); lugha ya mmiliki kutoka backend inashinda baada ya kuingia.
- Arifa nje ya app ni FCM (bure); vitambulisho vya Firebase vinaingia kwa `--dart-define` kutoka kundi la env `firebase` la Codemagic (hakuna google-services.json wala Gradle plugin). Bila hivyo push inazimwa kimya.
- Channel ya Android `jamiilite_events` (umuhimu wa juu) inaundwa kwenye `MainActivity.kt`; icon ya arifa ni `drawable/ic_notification.xml`.
- Kufuli ni ya hiari (Mipangilio › Usalama, au ombi la mara moja baada ya kuingia); majaribio 5 mabaya ya PIN = kutoka na kuingia kwa password, kwa sababu PIN ya tarakimu 4 isibahatishwe.
- FLAG_SECURE inawaka tu kufuli ikiwa imewashwa, kwa sababu wamiliki wengine wanahitaji screenshots (mfano kutuma msaada).
- `MainActivity` ni `FlutterFragmentActivity` na theme ni AppCompat, kwa sababu local_auth inavihitaji.
- Build ya majaribio: anzisha build kwa API na `PUBLISH=false`; APK haipakiwi website.
- Toleo jipya likipakiwa, Codemagic inaita `app/announce/`: simu zote zinapata arifa (`kind=update`), na kuigusa kunafungua karatasi ya kusasisha.
- Rangi ni getters za `Brand` zinazofuata mwonekano, na `rebuildAll` inajenga upya hata vipande vya const, kwa sababu kubadili mwonekano kusifunge kurasa zilizo wazi.
- Mwonekano wa "Asili" (navy na machungwa ya toleo la kwanza) ndio wa kuanzia, kwa sababu ndio sura ya chapa; Giza, Mwanga na Simu ni machaguo.
- Mipangilio yote iko ukurasa mmoja (Menu › ⚙ au Menu › Akaunti › Mipangilio), na Menu imepangwa kwa makundi (Biashara, Akaunti, Msaada), kwa sababu wamiliki walipotea kwenye orodha moja ndefu.
- Kuchagua logo ni Kotlin ndogo (ACTION_GET_CONTENT + kupunguza picha) badala ya package mpya, kwa sababu ya ukubwa wa APK na sheria ya kutoongeza dependencies bila sababu.
- Live inatumia data ile ile ya ramani ya dashboard (`ui/live.py` kupitia `GET live/`) na njia za packets za `live.js`, kwa sababu app na website zionyeshe kitu kimoja; inaacha kuuliza kichupo kikifichwa au app ikiwa nyuma, kwa sababu ya bando na betri.
- Udhibiti wa router unatuma amri kwenye foleni ya backend (inatekelezwa kwenye check-in ~sekunde 10); skrini inauliza tena kila sekunde 8.
- Kila toleo: sasisha `release_notes.json` (version sawa na pubspec, en + sw, mistari ≤ 6). Codemagic inaziweka kwenye `latest.json` tu kama version inalingana; karatasi ya sasisho (roketi, "Nini kipya") inazionyesha, kwa sababu karatasi ni ya app ya zamani na maandishi lazima yatoke server.
- `min_version` ikiwa juu ya toleo lililosakinishwa, sasisho ni la lazima (karatasi haifungiki).
- Kujisajili ni ndani ya app (karatasi juu ya skrini ya karibu, sehemu 3, bila kurudia password kwa sababu kuna jicho), kwa sababu kumpeleka mmiliki kwenye browser kulimpoteza; backend inatumia `SignupForm` ile ile ya website.
- Skrini ya karibu haionyeshi data ya mfano (vocha, mauzo bandia), kwa sababu mmiliki alitaka isionyeshe kitu cha uongo.
- Avatar inajaza duara (`BoxFit.cover`), kwa sababu logo za mraba zilionekana kisanduku ndani ya duara.

## ✅ Hali
- Muundo mpya (Asili, Giza, Mwanga, Simu), Menu kwa makundi, Mipangilio, Wasifu wenye logo, udhibiti wa router, live updates, arifa (FCM) na kufuli ya PIN/kidole; analyze na test zinapita. Karatasi ya sasisho yenye "Nini kipya". Kichupo cha Live (ramani ya mtandao kama dashboard). Toleo 1.5.0 (build 15) liko hewani tangu 2026-12-26: sasisho dogo kwa kila aina ya simu (APK arm64 ~MB 19.6, arm ~MB 17.2, ya pamoja ~MB 34 kwa website). Toleo 1.6.0 (logo ya Muhuri, karibu mpya, kujisajili ndani ya app) liko kwenye branch; linahitaji `auth/signup/` ya backend iwe hewani kwanza.
- Hapa hakuna Android SDK; Codemagic ndiyo inathibitisha Kotlin/Gradle.

## 🎯 Hatua zinazofuata
1. Jaribu 1.5.0 kwenye simu halisi: sasisho dogo (APK ya arm64/arm), arifa ya toleo, kulipa usajili kwa simu, logo, udhibiti wa router kwenye MikroTik halisi
2. Unganisha webhook ya GitHub kwenye Codemagic: `codemagic.yaml` ina trigger ya push kwenye `main`, lakini merge ya PR #7 haikuanzisha build; kwa sasa build inaanzishwa kwa API (`POST https://api.codemagic.io/builds`, appId `6b1b1c4f931c4d367a81daa7`, workflow `android-release`, branch `main`)
3. Thibitisha kufuli, kidole na arifa kwenye simu
4. Ulinzi zaidi: ukaguzi wa root/debugger, `network_security_config`
5. Cache ya offline (muhtasari na mauzo bila mtandao)
