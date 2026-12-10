import 'package:flutter_test/flutter_test.dart';
import 'package:jamiilite/format.dart';

void main() {
  test('tsh inaweka koma za maelfu', () {
    expect(tsh(15000), 'Tsh 15,000');
  });

  test('phoneDisplay inaonyesha 0 badala ya 255', () {
    expect(phoneDisplay('255711000222'), '0711 000 222');
  });
}
