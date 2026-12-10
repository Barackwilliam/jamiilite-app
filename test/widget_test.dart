import 'package:flutter_test/flutter_test.dart';
import 'package:jamiilite/format.dart';
import 'package:jamiilite/update/update.dart';

void main() {
  test('tsh inaweka koma za maelfu', () {
    expect(tsh(15000), 'Tsh 15,000');
  });

  test('phoneDisplay inaonyesha 0 badala ya 255', () {
    expect(phoneDisplay('255711000222'), '0711 000 222');
  });

  test('toleo jipya linalinganishwa kwa version na build', () {
    Release r(String v, int b) => Release(v, b, '', 'x', 0);
    expect(isNewer(r('1.0.1', 0), '1.0.0', 5), isTrue);
    expect(isNewer(r('1.0.0', 6), '1.0.0', 5), isTrue);
    expect(isNewer(r('1.0.0', 5), '1.0.0', 5), isFalse);
    expect(isNewer(r('0.9.9', 99), '1.0.0', 1), isFalse);
    expect(compareVersions('1.10.0', '1.9.3'), 1);
  });
}
