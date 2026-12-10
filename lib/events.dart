import 'format.dart';
import 'session.dart';

enum EventKind { sale, routerUp, routerDown, withdrawal }

/// Tukio halisi la mfumo wa mmiliki: mauzo, router kuwaka/kuzima, kutoa pesa.
class SysEvent {
  SysEvent(this.kind, this.title, this.subtitle, this.when, {this.amount, this.status});

  final EventKind kind;
  final String title;
  final String subtitle;
  final DateTime when;
  final num? amount;
  final String? status;
}

/// Namba ya mteja inafichwa nusu: 0712 ••• 678.
String maskPhone(String? phone) {
  final p = phoneDisplay(phone);
  if (p.length < 12) return p;
  return '${p.substring(0, 4)} ••• ${p.substring(9)}';
}

/// Inakusanya matukio kutoka API zilizopo (mauzo, routers, salio), mapya kwanza.
Future<List<SysEvent>> loadEvents(Session s) async {
  final results = await Future.wait([s.api.get('sales/'), s.api.get('routers/'), s.api.get('wallet/')]);
  final sales = results[0]['results'] as List;
  final routers = results[1]['results'] as List;
  final withdrawals = results[2]['withdrawals'] as List? ?? const [];
  final now = DateTime.now();
  final events = <SysEvent>[
    for (final x in sales)
      if (parseWhen((x as Map)['paid_at'] as String?) != null)
        SysEvent(
          EventKind.sale,
          '${x['package']}',
          '${maskPhone(x['phone'] as String?)} · ${x['router']}',
          parseWhen(x['paid_at'] as String?)!,
          amount: x['amount'] as num,
        ),
    for (final r in routers)
      if (parseWhen((r as Map)['last_seen_at'] as String?) != null)
        r['is_online'] == true
            ? SysEvent(EventKind.routerUp, '${r['name']} ${s.t('iko hewani')}', '${r['clients_online']} ${s.t('wateja wameunganishwa')}', now)
            : SysEvent(
                EventKind.routerDown,
                '${r['name']} ${s.t('imezimika')}',
                s.t('Haijawasiliana na mfumo. Angalia umeme na internet.'),
                parseWhen(r['last_seen_at'] as String?)!,
              ),
    for (final w in withdrawals)
      SysEvent(
        EventKind.withdrawal,
        s.t('Ombi la kutoa pesa'),
        '${phoneDisplay((w as Map)['phone'] as String?)} · ${w['status_label']}',
        parseWhen(w['created_at'] as String?) ?? now,
        amount: -(w['amount'] as num),
        status: '${w['status']}',
      ),
  ];
  events.sort((a, b) => b.when.compareTo(a.when));
  return events;
}
