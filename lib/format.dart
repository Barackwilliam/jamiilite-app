import 'package:intl/intl.dart';

final _money = NumberFormat('#,##0', 'en_US');

String tsh(num? value) => 'Tsh ${_money.format(value ?? 0)}';
String number(num? value) => _money.format(value ?? 0);

DateTime? parseWhen(String? iso) => iso == null ? null : DateTime.tryParse(iso)?.toLocal();

String shortTime(String? iso) {
  final when = parseWhen(iso);
  if (when == null) return '';
  final now = DateTime.now();
  final sameDay = when.year == now.year && when.month == now.month && when.day == now.day;
  return sameDay ? DateFormat('HH:mm').format(when) : DateFormat('d MMM, HH:mm').format(when);
}

String dayLabel(String iso, String lang) {
  final when = DateTime.tryParse(iso);
  if (when == null) return '';
  const sw = ['Jtt', 'Jnn', 'Jtn', 'Alh', 'Ijm', 'Jms', 'Jpl'];
  const en = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  return (lang == 'en' ? en : sw)[when.weekday - 1];
}

/// Namba ya simu kwa mtindo wa Tanzania: 0712 345 678.
String phoneDisplay(String? phone) {
  if (phone == null || phone.isEmpty) return '';
  var p = phone;
  if (p.startsWith('255') && p.length == 12) p = '0${p.substring(3)}';
  if (p.length == 10) return '${p.substring(0, 4)} ${p.substring(4, 7)} ${p.substring(7)}';
  return p;
}
