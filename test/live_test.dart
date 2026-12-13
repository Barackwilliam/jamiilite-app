import 'package:flutter_test/flutter_test.dart';
import 'package:jamiilite/screens/network.dart';

void main() {
  test('tukio la live linasomwa kutoka API', () {
    final e = LiveEvent.fromJson({
      'id': 7,
      'kind': 'payment_paid',
      'label': 'Amelipa',
      'router': 3,
      'router_name': 'Duka',
      'device': '…EE:FF',
      'detail': 'Saa 1',
      'amount': 500,
      'at': 1700000000000,
    });
    expect(e.id, '7');
    expect(e.router, '3');
    expect(e.amount, 500);
    expect(e.at.millisecondsSinceEpoch, 1700000000000);
  });

  test('router bila "seen" na wateja inasomwa bila kosa', () {
    final r = LiveRouter.fromJson({'id': 1, 'name': 'Duka', 'online': false});
    expect(r.online, isFalse);
    expect(r.clients, 0);
    expect(r.seen, isNull);
  });
}
