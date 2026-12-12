import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jamiilite/lock.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('bila PIN kufuli imezimwa', () async {
    final lock = AppLock();
    await lock.load();
    expect(lock.enabled, isFalse);
    expect(lock.locked, isFalse);
    expect(lock.biometricAvailable, isFalse);
  });

  test('PIN inahifadhiwa kama hash na inakaguliwa; majaribio mabaya yanahesabiwa', () async {
    final lock = AppLock();
    await lock.load();
    await lock.setPin('2580');
    expect(lock.enabled, isTrue);
    expect(await lock.checkPin('1111'), isFalse);
    expect(lock.triesLeft, AppLock.maxTries - 1);
    expect(await lock.checkPin('2580'), isTrue);
    expect(lock.failures, 0);

    // App ikifunguliwa upya: kufuli iko na imefungwa, PIN haionekani wazi.
    final again = AppLock();
    await again.load();
    expect(again.enabled, isTrue);
    expect(again.locked, isTrue);
    expect(await again.checkPin('2580'), isTrue);
    final stored = await const FlutterSecureStorage().readAll();
    expect(stored.values, isNot(contains('2580')));
  });

  test('inafunga tu baada ya kukaa nyuma zaidi ya sekunde 30', () async {
    var now = DateTime(2026, 1, 1, 10);
    final lock = AppLock(clock: () => now);
    await lock.load();
    await lock.setPin('2580');

    lock.onHidden();
    now = now.add(const Duration(seconds: 10));
    lock.onShown();
    expect(lock.locked, isFalse);

    lock.onHidden();
    now = now.add(const Duration(seconds: 45));
    lock.onShown();
    expect(lock.locked, isTrue);
    lock.unlock();
    expect(lock.locked, isFalse);
  });

  test('kuzima kufuli kunafuta PIN', () async {
    final lock = AppLock();
    await lock.load();
    await lock.setPin('2580');
    await lock.clear();
    expect(lock.enabled, isFalse);
    final again = AppLock();
    await again.load();
    expect(again.enabled, isFalse);
  });
}
