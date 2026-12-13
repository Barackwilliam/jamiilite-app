import 'package:material_ui/material_ui.dart';

import '../events.dart';
import '../format.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';
import 'events.dart';
import 'notifications.dart';
import 'packages.dart';
import 'profile.dart';
import 'routers.dart';
import 'sales.dart';
import 'wallet.dart';
import '../live.dart';
import '../widgets/kit.dart';

import 'package:intl/intl.dart';

class HomeData {
  HomeData(this.overview, this.routers, this.events);

  final Map<String, dynamic> overview;
  final List routers;
  final List<SysEvent> events;
}

/// Nyumbani: salio, mapato ya wiki, hali ya routers na matukio ya sasa hivi.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onOpenTab, this.offlineSince});

  final ValueChanged<int> onOpenTab;
  final String? offlineSince;

  String _greeting(Session s) {
    final h = DateTime.now().hour;
    if (h < 12) return s.t('Habari za asubuhi');
    if (h < 16) return s.t('Habari za mchana');
    if (h < 19) return s.t('Habari za jioni');
    return s.t('Habari za usiku');
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final live = LiveScope.maybeOf(context);
    final offline = offlineSince ?? (live?.offlineSince == null ? null : DateFormat('HH:mm').format(live!.lastSync ?? live.offlineSince!));
    void push(Widget w) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));
    return Loader<HomeData>(
      refreshToken: live?.version,
      load: () async {
        final r = await Future.wait([s.api.get('overview/'), s.api.get('routers/'), loadEvents(s)]);
        return HomeData(r[0] as Map<String, dynamic>, (r[1] as Map)['results'] as List, r[2] as List<SysEvent>);
      },
      builder: (context, d, reload) {
        final o = d.overview;
        final sum = o['summary'] as Map;
        final week = (o['week'] as List).cast<Map>();
        final weekTotal = sum['week_amount'] as num;
        final prev = sum['prev_week_amount'] as num;
        final change = prev > 0 ? ((weekTotal - prev) / prev * 100).round() : null;
        final today = sum['today_amount'] as num;
        final yesterday = week.length > 1 ? week[week.length - 2]['amount'] as num : 0;
        final best = week.fold<num>(0, (m, w) => (w['amount'] as num) > m ? w['amount'] as num : m);
        final vsYesterday = yesterday > 0 ? ((today - yesterday) / yesterday * 100).round() : null;
        final owner = s.owner ?? {};
        final name = '${owner['business_name'] ?? ''}';
        final announcement = '${owner['announcement'] ?? ''}';
        final routersOnline = o['routers_online'] as num;
        final routersTotal = o['routers_total'] as num;
        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 120),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            // Kichwa
            Row(
              children: [
                GestureDetector(
                  onTap: () => push(const ProfileScreen()),
                  child: Avatar(name: name, logo: owner['logo_url'] as String?),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${_greeting(s)},', style: TextStyle(color: Brand.muted, fontSize: 13)),
                      Text(
                        name,
                        style: headline.copyWith(fontSize: 19, color: Brand.text),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                GlassIcon(icon: Icons.notifications_none_rounded, size: 46, badge: live?.unread ?? 0, onTap: () => push(const NotificationsScreen())),
              ],
            ),
            const SizedBox(height: 18),
            Center(
              child: offline == null
                  ? _StatusPill(
                      color: routersTotal == 0 ? Brand.muted : (routersOnline < routersTotal ? Brand.gold : Brand.green),
                      text: routersTotal == 0 ? s.t('Bado hujaunganisha router') : '$routersOnline/$routersTotal ${s.t('routers hewani')}',
                      trailing: s.t('Moja kwa moja'),
                    )
                  : _StatusPill(color: Brand.gold, text: s.t('Offline'), trailing: offline),
            ),
            if (offline != null) ...[
              const SizedBox(height: 14),
              Notice(
                kind: NoticeKind.offline,
                title: s.t('Uko nje ya mtandao'),
                message: '${s.t('Unaona data ya mwisho ya saa')} $offline. ${s.t('Tutasasisha yenyewe mtandao ukirudi.')}',
              ),
            ],
            if (announcement.isNotEmpty) ...[
              const SizedBox(height: 14),
              GoldAnnouncement(text: announcement, style: '${owner['announcement_style'] ?? 'ticker'}'),
            ],
            const SizedBox(height: 10),
            // Pete ya mauzo ya leo (inajaa kulingana na siku bora ya wiki hii)
            GestureDetector(
              onTap: () => push(const SalesScreen()),
              child: Center(
                child: RingGauge(
                  value: best > 0 ? today / best : 0,
                  size: 250,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        s.t('MAUZO YA LEO'),
                        style: TextStyle(color: Brand.accent, fontWeight: FontWeight.w700, fontSize: 11.5, letterSpacing: 1.6),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        child: CountUp(
                          value: today,
                          style: headline.copyWith(fontSize: 46, color: Brand.text, letterSpacing: -1.5),
                        ),
                      ),
                      Text(s.t('Shilingi za Kitanzania'), style: TextStyle(color: Brand.muted, fontSize: 12.5)),
                      const SizedBox(height: 10),
                      if (vsYesterday != null)
                        _ChangePill(change: vsYesterday, label: s.t('kuliko jana'))
                      else
                        Text(
                          '${sum['today_count']} ${s.t('vifurushi')}',
                          style: TextStyle(color: Brand.text2, fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            // Takwimu
            Row(
              children: [
                Expanded(
                  child: _Stat(
                    icon: Icons.person_outline_rounded,
                    color: Brand.green,
                    label: s.t('Wateja online'),
                    value: '${o['clients_online']}',
                    onTap: () => onOpenTab(3),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Stat(
                    icon: Icons.confirmation_number_outlined,
                    color: Brand.accent,
                    label: s.t('Vifurushi leo'),
                    value: '${sum['today_count']}',
                    onTap: () => push(const SalesScreen()),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Stat(
                    icon: Icons.account_balance_wallet_outlined,
                    color: Brand.gold,
                    label: s.t('Salio'),
                    value: _short(o['balance'] as num),
                    onTap: () => push(const WalletScreen()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Mapato ya wiki (gusa kuona mauzo yote)
            Glass(
              onTap: () => push(const SalesScreen()),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: Brand.fg.withValues(alpha: .06)),
                        child: Icon(Icons.schedule_rounded, size: 19, color: Brand.text2),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.t('Siku 7 zilizopita'),
                              style: TextStyle(color: Brand.text, fontWeight: FontWeight.w700, fontSize: 14.5),
                            ),
                            Text('${s.t('Mwezi huu')}: ${tsh(sum['month_amount'] as num)}', style: TextStyle(color: Brand.muted, fontSize: 12)),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: Brand.line),
                        ),
                        child: Text(
                          tsh(weekTotal),
                          style: TextStyle(color: Brand.text, fontWeight: FontWeight.w700, fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  WeekBars(days: week, lang: s.lang),
                  if (change != null) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [_ChangePill(change: change, label: s.t('kuliko wiki iliyopita'))],
                    ),
                  ],
                ],
              ),
            ),
            SectionHead(s.t('Hatua za haraka')),
            Row(
              children: [
                Expanded(
                  child: QuickAction(icon: Icons.confirmation_number_rounded, label: s.t('Tengeneza vocha'), color: Brand.accent, onTap: () => onOpenTab(2)),
                ),
                Expanded(
                  child: QuickAction(icon: Icons.add_link_rounded, label: s.t('Ongeza router'), color: Brand.cyan, onTap: () => onOpenTab(3)),
                ),
                Expanded(
                  child: QuickAction(
                    icon: Icons.account_balance_wallet_rounded,
                    label: s.t('Toa pesa'),
                    color: Brand.green,
                    onTap: () => push(const WalletScreen()),
                  ),
                ),
                Expanded(
                  child: QuickAction(icon: Icons.inventory_2_rounded, label: s.t('Vifurushi'), color: Brand.violet, onTap: () => push(const PackagesScreen())),
                ),
              ],
            ),
            SectionHead(s.t('Routers zako'), action: s.t('Zote'), onAction: () => onOpenTab(3)),
            SizedBox(
              height: 132,
              child: d.routers.isEmpty
                  ? Glass(
                      onTap: () => onOpenTab(3),
                      child: Row(
                        children: [
                          IconTile(icon: Icons.add_link_rounded, color: Brand.cyan),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              s.t('Ongeza router'),
                              style: TextStyle(color: Brand.text, fontWeight: FontWeight.w700),
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded, color: Brand.muted),
                        ],
                      ),
                    )
                  : ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: d.routers.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (_, i) => _RouterCard(
                        s: s,
                        r: d.routers[i] as Map,
                        onTap: () => push(RouterDetailScreen(id: (d.routers[i] as Map)['id'] as int)),
                      ),
                    ),
            ),
            SectionHead(s.t('Matukio ya sasa hivi'), action: s.t('Ona yote'), onAction: () => onOpenTab(1)),
            Glass(
              child: d.events.isEmpty
                  ? EmptyState(icon: Icons.bolt_rounded, title: s.t('Hakuna matukio bado'))
                  : Column(
                      children: [for (var i = 0; i < d.events.length && i < 5; i++) EventTile(event: d.events[i], last: i == 4 || i == d.events.length - 1)],
                    ),
            ),
          ],
        );
      },
    );
  }

  static String _short(num v) => v >= 1000000 ? '${(v / 1000000).toStringAsFixed(1)}M' : (v >= 1000 ? '${(v / 1000).round()}K' : '$v');
}

/// Kidonge cha hali juu ya pete: routers hewani na "moja kwa moja".
class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.color, required this.text, this.trailing});

  final Color color;
  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 14, 8),
      decoration: BoxDecoration(
        color: Brand.card,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Brand.line),
        boxShadow: Brand.shadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Pulse(color: color),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(color: Brand.text, fontWeight: FontWeight.w600, fontSize: 13),
          ),
          if (trailing != null) Text('  ·  $trailing', style: TextStyle(color: Brand.muted, fontSize: 12.5)),
        ],
      ),
    );
  }
}

/// ↑ 12% kuliko jana.
class _ChangePill extends StatelessWidget {
  const _ChangePill({required this.change, required this.label});

  final int change;
  final String label;

  @override
  Widget build(BuildContext context) {
    final up = change >= 0;
    final color = up ? Brand.green : Brand.red;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Brand.line),
        color: Brand.card,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(up ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            '${change.abs()}%',
            style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12.5),
          ),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(color: Brand.text2, fontSize: 12.5)),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.color, required this.label, required this.value, this.onTap});

  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Glass(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 14),
      radius: 22,
      onTap: onTap,
      child: Column(
        children: [
          IconTile(icon: icon, color: color, size: 36),
          const SizedBox(height: 10),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: Brand.muted, fontSize: 11.5),
          ),
          const SizedBox(height: 2),
          FittedBox(
            child: Text(value, style: headline.copyWith(fontSize: 22, color: Brand.text)),
          ),
        ],
      ),
    );
  }
}

class _RouterCard extends StatelessWidget {
  const _RouterCard({required this.s, required this.r, this.onTap});

  final Session s;
  final Map r;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final online = r['is_online'] == true;
    final color = online ? Brand.green : Brand.red;
    return SizedBox(
      width: 214,
      child: Glass(
        onTap: onTap,
        padding: const EdgeInsets.all(16),
        radius: 22,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${r['name']}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: Brand.text),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: color.withValues(alpha: .15), borderRadius: BorderRadius.circular(99)),
                  child: Text(
                    online ? s.t('Hewani') : s.t('Imezimika'),
                    style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text('${r['location'] ?? ''}', style: TextStyle(color: Brand.muted, fontSize: 12)),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${r['clients_online']}', style: headline.copyWith(fontSize: 18, color: Brand.text)),
                      Text(s.t('wateja'), style: TextStyle(color: Brand.muted, fontSize: 11)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(number(r['today_amount'] as num), style: headline.copyWith(fontSize: 18, color: Brand.text)),
                    Text(
                      online ? s.t('leo (Tsh)') : '${s.t('mwisho')} ${shortTime(r['last_seen_at'] as String?)}',
                      style: TextStyle(color: Brand.muted, fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Nukta inayopiga taratibu: data ni ya sasa hivi.
class _Pulse extends StatefulWidget {
  const _Pulse({required this.color});

  final Color color;

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 14,
      height: 14,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) => Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 6 + 8 * _c.value,
              height: 6 + 8 * _c.value,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color.withValues(alpha: .4 * (1 - _c.value)),
              ),
            ),
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(shape: BoxShape.circle, color: widget.color),
            ),
          ],
        ),
      ),
    );
  }
}
