import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../live.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/kit.dart';
import '../widgets/ui.dart';

(Color, IconData) noteStyle(NoteKind k) => switch (k) {
  NoteKind.sale => (Brand.green, Icons.payments_rounded),
  NoteKind.routerUp => (Brand.cyan, Icons.router_rounded),
  NoteKind.routerDown => (const Color(0xFFFF6B6B), Icons.portable_wifi_off_rounded),
  NoteKind.info => (Brand.yellow, Icons.campaign_rounded),
};

/// Kituo cha arifa: mauzo mapya na mabadiliko ya routers, mapya juu.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    // Zinahesabiwa kama zimesomwa baada ya mmiliki kuziona kidogo.
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) LiveScope.maybeOf(context)?.markAllRead();
    });
  }

  String _day(Session s, DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    if (day == today) return s.t('Leo');
    if (day == today.subtract(const Duration(days: 1))) return s.t('Jana');
    return DateFormat('d MMM yyyy').format(d);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final live = LiveScope.maybeOf(context);
    final notes = live?.notes ?? const <AppNote>[];
    final groups = <String, List<AppNote>>{};
    for (final n in notes) {
      groups.putIfAbsent(_day(s, n.when), () => []).add(n);
    }
    return SubPage(
      title: s.t('Arifa'),
      subtitle: live?.lastSync == null ? s.t('Mauzo na routers, papo hapo') : '${s.t('Imesasishwa')} ${DateFormat('HH:mm').format(live!.lastSync!)}',
      action: notes.isEmpty
          ? null
          : GlassIcon(
              icon: Icons.delete_sweep_rounded,
              color: soft,
              onTap: () async {
                final ok = await confirmSheet(
                  context,
                  title: s.t('Futa arifa zote?'),
                  message: s.t('Mauzo yenyewe hayafutwi, ni arifa tu.'),
                  confirm: s.t('Futa'),
                  cancel: s.t('Ghairi'),
                  icon: Icons.delete_outline_rounded,
                  danger: true,
                );
                if (ok) live?.clear();
              },
            ),
      child: notes.isEmpty
          ? ListView(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 40),
              children: [
                EmptyHero(
                  icon: Icons.notifications_active_rounded,
                  color: const Color(0xFFB18CFF),
                  title: s.t('Hakuna arifa bado'),
                  text: s.t('Mteja akilipa, au router ikizima au kuwaka, utaona hapa papo hapo.'),
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 40),
              children: [
                for (final e in groups.entries) ...[
                  Label(e.key),
                  Glass(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(children: [for (final n in e.value) NoteRow(note: n)]),
                  ),
                ],
              ],
            ),
    );
  }
}

class NoteRow extends StatelessWidget {
  const NoteRow({super.key, required this.note});

  final AppNote note;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = noteStyle(note.kind);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconTile(icon: icon, color: color, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  note.title,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14.5),
                ),
                const SizedBox(height: 3),
                Text(note.body, style: const TextStyle(color: soft, fontSize: 12.5, height: 1.35)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(DateFormat('HH:mm').format(note.when), style: const TextStyle(color: soft, fontSize: 12)),
              if (!note.read) ...[
                const SizedBox(height: 8),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Brand.yellow,
                    boxShadow: [BoxShadow(color: Brand.yellow.withValues(alpha: .8), blurRadius: 6)],
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
