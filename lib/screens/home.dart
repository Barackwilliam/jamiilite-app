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
        final owner = s.owner ?? {};
        final name = '${owner['business_name'] ?? ''}';
        final announcement = '${owner['announcement'] ?? ''}';
        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 110),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            // Kichwa
            Row(
              children: [
                const BrandLogo(size: 46, glow: false),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_greeting(s), style: const TextStyle(color: Brand.muted, fontSize: 13)),
                      Text(name, style: headline.copyWith(fontSize: 19), overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                offline == null ? LivePill(label: s.t('Moja kwa moja')) : LivePill(label: s.t('Offline'), color: Brand.yellow),
                const SizedBox(width: 8),
                GlassIcon(icon: Icons.notifications_none_rounded, size: 42, badge: live?.unread ?? 0, onTap: () => push(const NotificationsScreen())),
              ],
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
            const SizedBox(height: 16),
            // Salio
            _BalanceCard(
              s: s,
              balance: o['balance'] as num,
              today: sum['today_amount'] as num,
              todayCount: sum['today_count'] as num,
              onWithdraw: () => push(const WalletScreen()),
              onVouchers: () => onOpenTab(2),
            ),
            const SizedBox(height: 14),
            // Mapato ya wiki (gusa kuona mauzo yote)
            Glass(
              onTap: () => push(const SalesScreen()),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.t('Mapato siku 7'), style: const TextStyle(color: Brand.muted, fontSize: 13)),
                            const SizedBox(height: 2),
                            CountUp(value: weekTotal, prefix: 'Tsh ', style: headline.copyWith(fontSize: 22)),
                          ],
                        ),
                      ),
                      if (change != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: (change >= 0 ? Brand.green : Brand.red).withValues(alpha: .14),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            '${change >= 0 ? '▲' : '▼'} ${change.abs()}%',
                            style: TextStyle(color: change >= 0 ? Brand.green : Brand.red, fontWeight: FontWeight.w700, fontSize: 12.5),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  AreaChart(values: [for (final w in week) w['amount'] as num], labels: [for (final w in week) dayLabel('${w['date']}', s.lang)]),
                ],
              ),
            ),
            const SizedBox(height: 14),
            // Takwimu
            Row(
              children: [
                Expanded(
                  child: _Stat(icon: Icons.people_alt_rounded, color: Brand.cyan, label: s.t('Wateja online'), value: '${o['clients_online']}'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Stat(
                    icon: Icons.router_rounded,
                    color: (o['routers_online'] as num) < (o['routers_total'] as num) ? Brand.yellow : Brand.green,
                    label: s.t('Routers'),
                    value: '${o['routers_online']}/${o['routers_total']}',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Stat(icon: Icons.calendar_month_rounded, color: Brand.orange, label: s.t('Mwezi huu'), value: _short(sum['month_amount'] as num)),
                ),
              ],
            ),
            SectionHead(s.t('Hatua za haraka')),
            Row(
              children: [
                Expanded(
                  child: QuickAction(icon: Icons.confirmation_number_rounded, label: s.t('Tengeneza vocha'), color: Brand.orange, onTap: () => onOpenTab(2)),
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
                  child: QuickAction(
                    icon: Icons.inventory_2_rounded,
                    label: s.t('Vifurushi'),
                    color: const Color(0xFFB18CFF),
                    onTap: () => push(const PackagesScreen()),
                  ),
                ),
              ],
            ),
            SectionHead(s.t('Routers zako'), action: s.t('Zote'), onAction: () => onOpenTab(3)),
            SizedBox(
              height: 128,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: d.routers.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, i) => _RouterCard(s: s, r: d.routers[i] as Map),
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

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.s,
    required this.balance,
    required this.today,
    required this.todayCount,
    required this.onWithdraw,
    required this.onVouchers,
  });

  final Session s;
  final num balance;
  final num today;
  final num todayCount;
  final VoidCallback onWithdraw;
  final VoidCallback onVouchers;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1B3A78), Color(0xFF0F2350), Color(0xFF2A1E3D)]),
        border: Border.all(color: Colors.white.withValues(alpha: .12)),
        boxShadow: [BoxShadow(color: Brand.orange.withValues(alpha: .18), blurRadius: 50, spreadRadius: -16, offset: const Offset(0, 24))],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: -70,
            top: -90,
            child: Container(
              width: 230,
              height: 230,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [Brand.orange.withValues(alpha: .32), Brand.orange.withValues(alpha: 0)]),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.shield_rounded, size: 15, color: Brand.green),
                  const SizedBox(width: 6),
                  Text(s.t('Salio unaloweza kutoa'), style: const TextStyle(color: Color(0xFFB9C4D8), fontSize: 13)),
                ],
              ),
              const SizedBox(height: 8),
              CountUp(
                value: balance,
                prefix: 'Tsh ',
                style: headline.copyWith(fontSize: 34, color: Colors.white),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: Brand.green.withValues(alpha: .16), borderRadius: BorderRadius.circular(99)),
                    child: Text(
                      '+${tsh(today)} ${s.t('leo')}',
                      style: const TextStyle(color: Brand.green, fontWeight: FontWeight.w700, fontSize: 12.5),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('$todayCount ${s.t('vifurushi')}', style: const TextStyle(color: Color(0xFFB9C4D8), fontSize: 12.5)),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _PillButton(label: s.t('Toa pesa'), icon: Icons.north_east_rounded, filled: true, onTap: onWithdraw),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _PillButton(label: s.t('Vocha'), icon: Icons.confirmation_number_outlined, onTap: onVouchers),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PillButton extends StatelessWidget {
  const _PillButton({required this.label, required this.icon, required this.onTap, this.filled = false});

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: onTap,
        child: Ink(
          height: 46,
          decoration: BoxDecoration(
            gradient: filled ? Brand.grad : null,
            color: filled ? null : Colors.white.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(99),
            border: filled ? null : Border.all(color: Colors.white.withValues(alpha: .14)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: filled ? const Color(0xFF2A1702) : Colors.white),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(fontWeight: FontWeight.w800, color: filled ? const Color(0xFF2A1702) : Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.color, required this.label, required this.value});

  final IconData icon;
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Glass(
      padding: const EdgeInsets.all(14),
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 10),
          Text(value, style: headline.copyWith(fontSize: 19)),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Brand.muted, fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}

class _RouterCard extends StatelessWidget {
  const _RouterCard({required this.s, required this.r});

  final Session s;
  final Map r;

  @override
  Widget build(BuildContext context) {
    final online = r['is_online'] == true;
    final color = online ? Brand.green : const Color(0xFFFF6B6B);
    return SizedBox(
      width: 210,
      child: Glass(
        padding: const EdgeInsets.all(14),
        radius: 20,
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
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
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
            Text('${r['location'] ?? ''}', style: const TextStyle(color: Brand.muted, fontSize: 12)),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${r['clients_online']}', style: headline.copyWith(fontSize: 17)),
                      Text(s.t('wateja'), style: const TextStyle(color: Brand.muted, fontSize: 11)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(number(r['today_amount'] as num), style: headline.copyWith(fontSize: 17, color: Brand.yellow)),
                    Text(
                      online ? s.t('leo (Tsh)') : '${s.t('mwisho')} ${shortTime(r['last_seen_at'] as String?)}',
                      style: const TextStyle(color: Brand.muted, fontSize: 11),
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
