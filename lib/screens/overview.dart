import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/common.dart';

class OverviewScreen extends StatelessWidget {
  const OverviewScreen({super.key, required this.onOpenTab});

  final ValueChanged<int> onOpenTab;

  String _greeting(Session s) {
    final h = DateTime.now().hour;
    return s.t(h < 12 ? 'Asubuhi njema' : (h < 17 ? 'Mchana mwema' : 'Jioni njema'));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final owner = s.owner ?? {};
    final sub = (owner['subscription'] as Map?) ?? {};
    return Loader<Map<String, dynamic>>(
      load: () => s.api.get('overview/'),
      builder: (context, data, reload) {
        final summary = data['summary'] as Map;
        final sales = data['recent_sales'] as List;
        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Text(_greeting(s), style: const TextStyle(color: Brand.muted, fontSize: 14)),
            const SizedBox(height: 2),
            Text('${owner['business_name'] ?? ''}', style: headline.copyWith(fontSize: 24)),
            const SizedBox(height: 16),
            if ((owner['announcement'] ?? '').toString().isNotEmpty) ...[
              GoldAnnouncement(text: owner['announcement'] as String, style: '${owner['announcement_style'] ?? 'ticker'}'),
              const SizedBox(height: 14),
            ],
            if (sub['state'] == 'expired') ...[
              Panel(
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: Brand.red),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text('${s.t('Usajili umeisha')} · ${s.t('Lipia kwenye website')}', style: const TextStyle(color: Brand.red)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            _BalanceHero(
              balance: data['balance'] as num,
              today: summary['today_amount'] as num,
              todayCount: summary['today_count'] as num,
              s: s,
              onWithdraw: () => onOpenTab(4),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _Stat(label: s.t('Siku 7'), value: tsh(summary['week_amount'] as num)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Stat(label: s.t('Siku 30'), value: tsh(summary['month_amount'] as num)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _Stat(
                    label: s.t('Routers online'),
                    value: '${data['routers_online']} / ${data['routers_total']}',
                    dot: (data['routers_online'] as num) > 0,
                    onTap: () => onOpenTab(3),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Stat(label: s.t('Wateja online'), value: '${data['clients_online']}'),
                ),
              ],
            ),
            if ((data['next_setup_step'] as num) > 0)
              _SetupSteps(done: data['setup_steps_done'] as int, next: data['next_setup_step'] as int, s: s, onOpenTab: onOpenTab),
            SectionTitle(s.t('Siku 7')),
            Panel(
              child: WeekBars(days: data['week'] as List, lang: s.lang),
            ),
            SectionTitle(
              s.t('Mauzo ya karibuni'),
              trailing: TextButton(
                onPressed: () => onOpenTab(1),
                child: Text(s.t('Mauzo'), style: const TextStyle(color: Brand.cyan)),
              ),
            ),
            if (sales.isEmpty)
              Panel(
                child: EmptyState(icon: Icons.receipt_long_rounded, title: s.t('Bado hakuna mauzo'), text: s.t('Mauzo yataonekana hapa mteja akilipa.')),
              )
            else
              Panel(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(children: [for (final sale in sales) SaleTile(sale: sale as Map)]),
              ),
          ],
        );
      },
    );
  }
}

class _BalanceHero extends StatelessWidget {
  const _BalanceHero({required this.balance, required this.today, required this.todayCount, required this.s, required this.onWithdraw});

  final num balance;
  final num today;
  final num todayCount;
  final Session s;
  final VoidCallback onWithdraw;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1A3F7A), Color(0xFF0C2148), Color(0xFF2A1F2E)]),
        border: Border.all(color: Colors.white.withValues(alpha: .1)),
        boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 30, offset: Offset(0, 16), spreadRadius: -12)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(s.t('Salio'), style: const TextStyle(color: Brand.muted, fontSize: 14)),
              const Spacer(),
              TextButton.icon(
                onPressed: onWithdraw,
                style: TextButton.styleFrom(foregroundColor: Brand.orange),
                icon: const Icon(Icons.north_east_rounded, size: 18),
                label: Text(s.t('Toa pesa')),
              ),
            ],
          ),
          moneyText(balance, size: 34, color: Brand.yellow),
          const SizedBox(height: 14),
          Divider(color: Colors.white.withValues(alpha: .1), height: 1),
          const SizedBox(height: 12),
          Row(
            children: [
              Text('${s.t('Leo')} ', style: const TextStyle(color: Brand.muted)),
              moneyText(today, size: 15),
              Text(' · ${number(todayCount)} ${s.t('vifurushi')}', style: const TextStyle(color: Brand.muted)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.dot, this.onTap});

  final String label;
  final String value;
  final bool? dot;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Panel(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (dot != null) ...[StatusDot(online: dot!), const SizedBox(width: 6)],
              Flexible(
                child: Text(
                  label,
                  style: const TextStyle(color: Brand.muted, fontSize: 13),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(value, style: headline.copyWith(fontSize: 18)),
        ],
      ),
    );
  }
}

class _SetupSteps extends StatelessWidget {
  const _SetupSteps({required this.done, required this.next, required this.s, required this.onOpenTab});

  final int done;
  final int next;
  final Session s;
  final ValueChanged<int> onOpenTab;

  @override
  Widget build(BuildContext context) {
    final steps = [s.t('Ongeza router yako'), s.t('Iunganishe na JamiiLite'), s.t('Weka vifurushi na bei'), s.t('Jaribu kama mteja')];
    final tabs = [3, 3, 4, 0];
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(s.t('Anza kuuza'), style: headline.copyWith(fontSize: 17))),
                Text('$done / 4', style: const TextStyle(color: Brand.muted)),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: LinearProgressIndicator(value: done / 4, minHeight: 6, color: Brand.orange, backgroundColor: Colors.white.withValues(alpha: .08)),
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < 4; i++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: Icon(
                  i < next - 1 ? Icons.check_circle_rounded : (i == next - 1 ? Icons.radio_button_unchecked_rounded : Icons.circle_outlined),
                  color: i < next - 1 ? Brand.green : (i == next - 1 ? Brand.orange : Brand.muted),
                ),
                title: Text(
                  steps[i],
                  style: TextStyle(
                    fontWeight: i == next - 1 ? FontWeight.w600 : FontWeight.w400,
                    color: i < next - 1 ? Brand.muted : Brand.text,
                    decoration: i < next - 1 ? TextDecoration.lineThrough : null,
                  ),
                ),
                trailing: i == next - 1 ? const Icon(Icons.chevron_right_rounded, color: Brand.orange) : null,
                onTap: i == next - 1 ? () => onOpenTab(tabs[i]) : null,
              ),
          ],
        ),
      ),
    );
  }
}

class SaleTile extends StatelessWidget {
  const SaleTile({super.key, required this.sale});

  final Map sale;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: Brand.green.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)),
        child: const Icon(Icons.south_west_rounded, color: Brand.green, size: 20),
      ),
      title: Text('${sale['package']}', style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text('${phoneDisplay(sale['phone'] as String?)} · ${sale['router']}', style: const TextStyle(color: Brand.muted, fontSize: 12.5)),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text('+${tsh(sale['amount'] as num)}', style: headline.copyWith(fontSize: 14, color: Brand.green)),
          const SizedBox(height: 2),
          Text(shortTime(sale['paid_at'] as String?), style: const TextStyle(color: Brand.muted, fontSize: 11.5)),
        ],
      ),
    );
  }
}
