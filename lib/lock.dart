import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

/// Kufuli ya app: PIN ya tarakimu 4 na (hiari) alama ya kidole/uso.
///
/// PIN haihifadhiwi kama ilivyo: ni SHA-256 ya salt + PIN ndani ya secure storage
/// (Keystore ya Android). Majaribio [maxTries] mabaya mfululizo yanamtoa mmiliki
/// (aingie tena kwa password), ili mtu asibahatishe PIN zote 10,000.
class AppLock extends ChangeNotifier {
  AppLock({FlutterSecureStorage? storage, LocalAuthentication? auth, DateTime Function()? clock})
    : _storage = storage ?? const FlutterSecureStorage(),
      _auth = auth ?? LocalAuthentication(),
      _clock = clock ?? DateTime.now;

  static const maxTries = 5;

  /// Muda app inaweza kukaa nyuma bila kufungwa tena.
  static const grace = Duration(seconds: 30);

  static const _secure = MethodChannel('tz.co.jamiitek.jamiilite/secure');

  final FlutterSecureStorage _storage;
  final LocalAuthentication _auth;
  final DateTime Function() _clock;

  bool enabled = false;
  bool biometric = false;
  bool biometricAvailable = false;
  bool locked = false;
  int failures = 0;
  bool ready = false;

  String? _hash;
  String? _salt;
  DateTime? _hiddenAt;

  int get triesLeft => maxTries - failures;

  Future<void> load() async {
    try {
      _hash = await _storage.read(key: 'lock:pin');
      _salt = await _storage.read(key: 'lock:salt');
      biometric = await _storage.read(key: 'lock:bio') == '1';
      failures = int.tryParse(await _storage.read(key: 'lock:fails') ?? '') ?? 0;
    } catch (_) {
      _hash = null;
    }
    enabled = _hash != null && _salt != null;
    locked = enabled;
    biometricAvailable = await _checkBiometric();
    if (!biometricAvailable) biometric = false;
    await _applySecure();
    ready = true;
    notifyListeners();
  }

  Future<bool> _checkBiometric() async {
    if (kIsWeb) return false;
    try {
      return await _auth.canCheckBiometrics && (await _auth.getAvailableBiometrics()).isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static String _digest(String salt, String pin) => sha256.convert(utf8.encode('$salt:$pin')).toString();

  /// Weka (au badilisha) PIN na uwashe kufuli.
  Future<void> setPin(String pin) async {
    final rnd = Random.secure();
    final salt = base64Url.encode(List<int>.generate(16, (_) => rnd.nextInt(256)));
    _salt = salt;
    _hash = _digest(salt, pin);
    await _storage.write(key: 'lock:salt', value: salt);
    await _storage.write(key: 'lock:pin', value: _hash);
    await _resetFailures();
    enabled = true;
    locked = false;
    await _applySecure();
    notifyListeners();
  }

  /// Inarudisha true PIN ikiwa sahihi. Majaribio mabaya yanahesabiwa.
  Future<bool> checkPin(String pin) async {
    if (_hash == null || _salt == null) return false;
    if (_digest(_salt!, pin) == _hash) {
      await _resetFailures();
      return true;
    }
    failures++;
    await _storage.write(key: 'lock:fails', value: '$failures');
    notifyListeners();
    return false;
  }

  Future<void> _resetFailures() async {
    failures = 0;
    await _storage.delete(key: 'lock:fails');
  }

  /// Alama ya kidole/uso ya simu. Inarudisha false mmiliki akighairi.
  Future<bool> authenticate(String reason) async {
    if (!biometricAvailable) return false;
    try {
      return await _auth.authenticate(localizedReason: reason, biometricOnly: true, persistAcrossBackgrounding: true);
    } on LocalAuthException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> setBiometric(bool on) async {
    biometric = on && biometricAvailable;
    await _storage.write(key: 'lock:bio', value: biometric ? '1' : '0');
    notifyListeners();
  }

  void unlock() {
    locked = false;
    notifyListeners();
  }

  /// Zima kufuli kabisa (na mmiliki akitoka kwenye akaunti).
  Future<void> clear() async {
    for (final k in ['lock:pin', 'lock:salt', 'lock:bio', 'lock:fails']) {
      try {
        await _storage.delete(key: k);
      } catch (_) {}
    }
    _hash = _salt = null;
    enabled = biometric = locked = false;
    failures = 0;
    await _applySecure();
    notifyListeners();
  }

  /// App imeenda nyuma.
  void onHidden() => _hiddenAt ??= _clock();

  /// App imerudi: funga kama imekaa nyuma zaidi ya [grace].
  void onShown() {
    final at = _hiddenAt;
    _hiddenAt = null;
    if (enabled && at != null && _clock().difference(at) > grace) {
      locked = true;
      notifyListeners();
    }
  }

  /// Kufuli ikiwa imewashwa, skrini haiwezi kupigwa picha wala kuonekana kwenye "recent apps".
  Future<void> _applySecure() async {
    if (kIsWeb) return;
    try {
      await _secure.invokeMethod('setSecure', enabled);
    } catch (_) {}
  }
}

/// Inaipa kila skrini kufuli ya app.
class LockScope extends InheritedNotifier<AppLock> {
  const LockScope({super.key, required AppLock lock, required super.child}) : super(notifier: lock);

  static AppLock of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<LockScope>()!.notifier!;
}
