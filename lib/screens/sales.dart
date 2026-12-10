import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'overview.dart' show SaleTile;

class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  final List<dynamic> _items = [];
  Map<String, dynamic>? _summary;
  int _page = 0;
  int _pages = 1;
  bool _loading = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_page == 0 && !_loading) _more(reset: true);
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
        _items.addAll(data['results'] as List);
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

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    if (_summary == null && _loading) return const Center(child: CircularProgressIndicator(color: Brand.orange));
    if (_summary == null) {
      return Center(
        child: EmptyState(
          icon: Icons.wifi_off_rounded,
          title: _error ?? '',
          action: OutlinedButton(onPressed: () => _more(reset: true), child: Text(s.t('Jaribu tena'))),
        ),
      );
    }
    final sum = _summary!;
    return RefreshIndicator(
      color: Brand.orange,
      onRefresh: () => _more(reset: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Text(s.t('Mauzo'), style: headline.copyWith(fontSize: 22)),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final p in [('Leo', 'today'), ('Siku 7', 'week'), ('Siku 30', 'month')]) ...[
                Expanded(
                  child: Panel(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.t(p.$1), style: const TextStyle(color: Brand.muted, fontSize: 12.5)),
                        const SizedBox(height: 4),
                        FittedBox(child: Text(number(sum['${p.$2}_amount'] as num), style: headline.copyWith(fontSize: 17))),
                        Text('${number(sum['${p.$2}_count'] as num)} ${s.t('vifurushi')}', style: const TextStyle(color: Brand.muted, fontSize: 11.5)),
                      ],
                    ),
                  ),
                ),
                if (p.$2 != 'month') const SizedBox(width: 10),
              ],
            ],
          ),
          SectionTitle(s.t('Malipo ya karibuni')),
          if (_items.isEmpty)
            Panel(
              child: EmptyState(icon: Icons.receipt_long_rounded, title: s.t('Bado hakuna mauzo'), text: s.t('Mauzo yataonekana hapa mteja akilipa.')),
            )
          else
            Panel(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(children: [for (final sale in _items) SaleTile(sale: sale as Map)]),
            ),
          if (_page < _pages) ...[
            const SizedBox(height: 14),
            Center(
              child: _loading ? const CircularProgressIndicator(color: Brand.orange) : OutlinedButton(onPressed: _more, child: Text(s.t('Pakia zaidi'))),
            ),
          ],
        ],
      ),
    );
  }
}
