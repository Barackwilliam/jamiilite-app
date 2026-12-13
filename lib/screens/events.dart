import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../events.dart';
import '../format.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';

/// Rangi na ikoni ya kila aina ya tukio.
(Color, IconData) eventStyle(SysEvent e) => switch (e.kind) {
  EventKind.sale => (Brand.green, Icons.south_west_rounded),
  EventKind.routerUp => (Brand.cyan, Icons.router_rounded),
  EventKind.routerDown => (Brand.red, Icons.portable_wifi_off_rounded),
  EventKind.withdrawal => (Brand.accent, Icons.north_east_rounded),
};

class EventTile extends StatelessWidget {
  const EventTile({super.key, required this.event, this.last = false});

  final SysEvent event;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = eventStyle(event);
    final amount = event.amount;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 44,
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: color.withValues(alpha: .3)),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                if (!last)
                  Expanded(
                    child: Container(width: 1.5, margin: const EdgeInsets.symmetric(vertical: 4), color: Brand.fg.withValues(alpha: .08)),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 18, top: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(event.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                        const SizedBox(height: 3),
                        Text(event.subtitle, style: TextStyle(color: Brand.muted, fontSize: 12.5, height: 1.3)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (amount != null)
                        Text(
                          '${amount >= 0 ? '+' : '−'}${number(amount.abs())}',
                          style: headline.copyWith(fontSize: 14.5, color: amount >= 0 ? Brand.green : Brand.text),
                        ),
                      const SizedBox(height: 3),
                      Text(DateFormat('HH:mm').format(event.when), style: TextStyle(color: Brand.muted, fontSize: 11.5)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key, this.embedded = false});

  /// Ndani ya kichupo cha Live: kichwa kiko juu ya vichupo, kwa hiyo hakirudiwi hapa.
  final bool embedded;

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  int _filter = 0;

  static const _filters = ['Yote', 'Mauzo', 'Routers', 'Pesa'];

  bool _keep(SysEvent e) => switch (_filter) {
    1 => e.kind == EventKind.sale,
    2 => e.kind == EventKind.routerUp || e.kind == EventKind.routerDown,
    3 => e.kind == EventKind.withdrawal,
    _ => true,
  };

  String _day(Session s, DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return s.t('Leo');
    if (diff == 1) return s.t('Jana');
    return DateFormat('EEEE, d MMM').format(d);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Loader<List<SysEvent>>(
      load: () => loadEvents(s),
      builder: (context, all, reload) {
        final items = all.where(_keep).toList();
        final groups = <String, List<SysEvent>>{};
        for (final e in items) {
          groups.putIfAbsent(_day(s, e.when), () => []).add(e);
        }
        final todaySales = all.where((e) => e.kind == EventKind.sale && _day(s, e.when) == s.t('Leo'));
        return ListView(
          padding: EdgeInsets.fromLTRB(18, widget.embedded ? 16 : 8, 18, 110),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            if (!widget.embedded) ...[
              Row(
                children: [
                  Expanded(child: Text(s.t('Matukio'), style: headline.copyWith(fontSize: 24))),
                  LivePill(label: s.t('Moja kwa moja')),
                ],
              ),
              const SizedBox(height: 6),
            ],
            Text(
              '${todaySales.length} ${s.t('mauzo leo')} · ${tsh(todaySales.fold<num>(0, (a, e) => a + (e.amount ?? 0)))}',
              style: TextStyle(color: Brand.muted),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _filters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final on = i == _filter;
                  return GestureDetector(
                    onTap: () => setState(() => _filter = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: on ? Brand.pill : Brand.card,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: on ? Brand.pill : Brand.line),
                      ),
                      child: Text(
                        s.t(_filters[i]),
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: on ? Brand.onPill : Brand.text),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 40),
                child: EmptyState(icon: Icons.bolt_rounded, title: s.t('Hakuna matukio bado')),
              ),
            for (final entry in groups.entries) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 22, 4, 12),
                child: Text(
                  entry.key.toUpperCase(),
                  style: TextStyle(color: Brand.muted, fontWeight: FontWeight.w700, fontSize: 11.5, letterSpacing: 1.2),
                ),
              ),
              Glass(
                child: Column(
                  children: [for (var i = 0; i < entry.value.length; i++) EventTile(event: entry.value[i], last: i == entry.value.length - 1)],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
