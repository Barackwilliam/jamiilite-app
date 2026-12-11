import 'package:flutter_test/flutter_test.dart';
import 'package:jamiilite/push.dart';

void main() {
  test('push imezimwa bila vitambulisho vya Firebase (hakuna crash, hakuna usajili)', () async {
    expect(Push.instance.configured, isFalse);
    await Push.instance.unregister();
    expect(Push.instance.token, isNull);
  });
}
