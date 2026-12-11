import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'api.dart';

// Tunatumia token ya kawaida ya FCM (getToken/onTokenRefresh): ndiyo backend (HTTP v1, `message.token`)
// inaipokea. API mpya ya FID (register/onRegistered) ni changa; tutahamia ikikomaa.
// ignore_for_file: deprecated_member_use

// Vitambulisho vya app ya Firebase vinaletwa na Codemagic (`--dart-define`), si kwenye git.
// Vikikosekana (mfano web au build ya majaribio), arifa za nje ya app zinazimwa kimya.
const _apiKey = String.fromEnvironment('FCM_API_KEY');
const _appId = String.fromEnvironment('FCM_APP_ID');
const _senderId = String.fromEnvironment('FCM_SENDER_ID');
const _projectId = String.fromEnvironment('FCM_PROJECT_ID');

/// Arifa (push) kutoka backend kupitia Firebase Cloud Messaging.
///
/// App ikiwa imefungwa au nyuma, Android yenyewe inaonyesha arifa. App ikiwa wazi,
/// [onForeground] inaitwa ili app ionyeshe ujumbe wake na kusasisha data.
class Push {
  Push._();
  static final instance = Push._();

  bool get configured => !kIsWeb && _apiKey.isNotEmpty && _appId.isNotEmpty && _senderId.isNotEmpty && _projectId.isNotEmpty;

  /// Token ya FCM ya simu hii (backend inaitumia kutuma arifa).
  String? token;

  /// Arifa imefika app ikiwa wazi: `kind` (sale | withdrawal), kichwa na maelezo.
  void Function(String kind, String title, String body)? onForeground;

  /// Mmiliki amegusa arifa: fungua ukurasa unaohusika.
  void Function(String kind)? onOpen;

  bool _ready = false;
  StreamSubscription<String>? _refresh;

  Future<bool> _init() async {
    if (_ready) return true;
    if (!configured) return false;
    try {
      await Firebase.initializeApp(
        options: const FirebaseOptions(apiKey: _apiKey, appId: _appId, messagingSenderId: _senderId, projectId: _projectId),
      );
      FirebaseMessaging.onMessage.listen((m) {
        final n = m.notification;
        onForeground?.call(m.data['kind']?.toString() ?? '', n?.title ?? '', n?.body ?? '');
      });
      FirebaseMessaging.onMessageOpenedApp.listen(_open);
      _ready = true;
    } catch (e) {
      debugPrint('Firebase haikuanza: $e');
    }
    return _ready;
  }

  void _open(RemoteMessage m) => onOpen?.call(m.data['kind']?.toString() ?? '');

  /// Omba ruhusa (Android 13+) na sajili simu hii kwa mmiliki aliyeingia.
  Future<void> register(Api api) async {
    if (!await _init()) return;
    try {
      final messaging = FirebaseMessaging.instance;
      final perm = await messaging.requestPermission();
      if (perm.authorizationStatus == AuthorizationStatus.denied) return;
      token = await messaging.getToken();
      if (token != null) await api.post('devices/', {'token': token});
      _refresh ??= messaging.onTokenRefresh.listen((t) {
        token = t;
        if (api.token != null) api.post('devices/', {'token': t}).ignore();
      });
      // App ilifunguliwa kwa kugusa arifa ikiwa imefungwa kabisa.
      final initial = await messaging.getInitialMessage();
      if (initial != null) _open(initial);
    } catch (e) {
      debugPrint('Usajili wa arifa umeshindwa: $e');
    }
  }

  /// Mmiliki ametoka: simu hii isipokee tena arifa zake.
  Future<void> unregister() async {
    await _refresh?.cancel();
    _refresh = null;
    token = null;
    if (!_ready) return;
    try {
      await FirebaseMessaging.instance.deleteToken();
    } catch (_) {}
  }
}
