import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../events.dart';
import '../format.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/kit.dart';
import '../widgets/ui.dart';

/// Mauzo: jumla ya leo / siku 7 / siku 30, kisha kila malipo kwa siku. Inapakia zaidi ukishuka chini.
class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  final List<Map> _items = [];
  final _scroll = ScrollController();
  Map<String, dynamic>? _summary;
  int _page = 0;
  int _pages = 1;
  int _period = 0;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300 && !_loading && _page < _pages) _more();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_page == 0 && !_loading) _more(reset: true);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _more({bool reset = false}) async {
    final s = AppScope.of(context);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final next = reset ? 1 : _page + 1;
      final data = await s.api.get('sales/', {'page': '$next'});
      setState(() {
        if (reset) _items.clear();
        _items.addAll((data['results'] as List).cast<Map>());
        _page = data['page'] as int;
        _pages = data['pages'] as int;
        _summary = data['summary'] as Map<String, dynamic>;
      });
    } catch (e) {
      setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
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
    Widget body;
    if (_summary == null && _loading) {
      body = const Center(child: CircularProgressIndicator(color: Brand.orange));
    } else if (_summary == null) {
      body = Padding(
        padding: const EdgeInsets.all(18),
        child: EmptyHero(
          icon: Icons.wifi_off_rounded,
          color: Brand.yellow,
          title: s.t('Imeshindikana kupakia mauzo'),
          text: _error,
          action: GoldButton(label: s.t('Jaribu tena'), icon: Icons.refresh_rounded, onTap: () => _more(reset: true)),
        ),
      );
    } else {
      final sum = _summary!;
      final key = ['today', 'week', 'month'][_period];
      final groups = <String, List<Map>>{};
      for (final x in _items) {
        final when = parseWhen(x['paid_at'] as String?);
        if (when == null) continue;
        groups.putIfAbsent(_day(s, when), () => []).add(x);
      }
      body = RefreshIndicator(
        color: Brand.orange,
        onRefresh: () => _more(reset: true),
        child: ListView(
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 40),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Segmented(items: [s.t('Leo'), s.t('Siku 7'), s.t('Siku 30')], index: _period, onChanged: (i) => setState(() => _period = i)),
            const SizedBox(height: 14),
            Glass(
              glow: Brand.green,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.t('Mapato'), style: const TextStyle(color: soft, fontSize: 13)),
                        const SizedBox(height: 4),
                        CountUp(
                          key: ValueKey(key),
                          value: (sum['${key}_amount'] as num?) ?? 0,
                          prefix: 'Tsh ',
                          style: headline.copyWith(fontSize: 30, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(number(sum['${key}_count'] as num), style: headline.copyWith(fontSize: 26, color: Brand.green)),
                      Text(s.t('vifurushi'), style: const TextStyle(color: soft, fontSize: 12.5)),
                    ],
                  ),
                ],
              ),
            ),
            if (_items.isEmpty) ...[
              const SizedBox(height: 18),
              EmptyHero(
                icon: Icons.receipt_long_rounded,
                color: Brand.green,
                title: s.t('Bado hakuna mauzo'),
                text: s.t('Mteja akilipa kifurushi, malipo yataonekana hapa papo hapo.'),
              ),
            ],
            for (final entry in groups.entries) ...[
              Label(
                entry.key,
                trailing: Text(
                  tsh(entry.value.fold<num>(0, (a, x) => a + ((x['amount'] as num?) ?? 0))),
                  style: const TextStyle(color: soft, fontWeight: FontWeight.w700, fontSize: 12.5),
                ),
              ),
              Glass(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(children: [for (final x in entry.value) SaleRow(sale: x)]),
              ),
            ],
            if (_page < _pages)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Center(
                  child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Brand.orange)),
                ),
              ),
          ],
        ),
      );
    }
    return SubPage(title: s.t('Mauzo'), subtitle: s.t('Kila malipo ya wateja wako'), child: body);
  }
}

/// Malipo moja: kifurushi, namba ya mteja (nusu imefichwa), eneo, kiasi na saa.
class SaleRow extends StatelessWidget {
  const SaleRow({super.key, required this.sale});

  final Map sale;

  @override
  Widget build(BuildContext context) {
    final when = parseWhen(sale['paid_at'] as String?);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          const IconTile(icon: Icons.south_west_rounded, color: Brand.green, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${sale['package']}',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14.5),
                ),
                const SizedBox(height: 2),
                Text(
                  '${maskPhone(sale['phone'] as String?)} · ${sale['router']}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: soft, fontSize: 12.5),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('+${number(sale['amount'] as num)}', style: headline.copyWith(fontSize: 15, color: Brand.green)),
              const SizedBox(height: 2),
              Text(when == null ? '' : DateFormat('HH:mm').format(when), style: const TextStyle(color: soft, fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }
}
