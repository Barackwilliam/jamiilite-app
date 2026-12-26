import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'push.dart';
import 'strings.dart';

/// Hali ya app: token, mmiliki na lugha. Skrini zinaisikiliza kupitia AppScope.
class Session extends ChangeNotifier {
  Session({Api? api, FlutterSecureStorage? storage}) : api = api ?? Api(), _storage = storage ?? const FlutterSecureStorage();

  final Api api;
  final FlutterSecureStorage _storage;
  Map<String, dynamic>? owner;
  String lang = 'en';
  bool ready = false;

  bool get signedIn => api.token != null;
  String t(String sw) => tr(lang, sw);

  Future<void> load() async {
    try {
      api.token = await _storage.read(key: 'token');
    } catch (_) {
      api.token = null;
    }
    final prefs = await SharedPreferences.getInstance();
    lang = prefs.getString('lang') ?? 'en';
    _syncMessages();
    ready = true;
    notifyListeners();
    if (signedIn) refreshOwner();
  }

  Future<void> signIn(String phone, String password) async {
    await _adopt(await api.post('auth/login/', {'phone': phone, 'password': password}));
  }

  /// Akaunti mpya ndani ya app; backend inarudisha token kama kuingia, kwa hiyo mmiliki yuko ndani papo hapo.
  Future<void> signUp(String businessName, String phone, String password) async {
    await _adopt(await api.post('auth/signup/', {'business_name': businessName, 'phone': phone, 'password': password, 'language': lang}));
  }

  Future<void> _adopt(Map<String, dynamic> data) async {
    api.token = data['token'] as String;
    owner = data['owner'] as Map<String, dynamic>?;
    await _storage.write(key: 'token', value: api.token);
    final ownerLang = owner?['language'] as String?;
    if (ownerLang == 'en' || ownerLang == 'sw') await setLang(ownerLang!);
    notifyListeners();
  }

  Future<void> refreshOwner() async {
    try {
      owner = await api.get('me/');
      notifyListeners();
    } on ApiException catch (e) {
      if (e.unauthorized) await signOut(remote: false);
    }
  }

  /// Wasifu mpya kutoka backend (baada ya kuhifadhi).
  void updateOwner(Map<String, dynamic> data) {
    owner = data;
    notifyListeners();
  }

  Future<void> signOut({bool remote = true}) async {
    final device = Push.instance.token;
    if (remote) {
      try {
        await api.post('auth/logout/', {'device': ?device});
      } catch (_) {}
    }
    await Push.instance.unregister();
    api.token = null;
    owner = null;
    await _storage.delete(key: 'token');
    notifyListeners();
  }

  /// [remote]: hifadhi pia kwenye akaunti (dashboard na arifa zitumie lugha hiyo hiyo).
  Future<void> setLang(String value, {bool remote = false}) async {
    lang = value;
    _syncMessages();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lang', value);
    notifyListeners();
    if (remote && signedIn && owner?['language'] != value) {
      try {
        updateOwner(await api.patch('me/', {'language': value}));
      } catch (_) {}
    }
  }

  void _syncMessages() {
    api.lang = lang;
    api.networkError = t('Hakuna mtandao. Angalia internet yako.');
    api.genericError = t('Kuna tatizo. Jaribu tena.');
  }
}

class AppScope extends InheritedNotifier<Session> {
  const AppScope({super.key, required Session session, required super.child}) : super(notifier: session);

  static Session of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
