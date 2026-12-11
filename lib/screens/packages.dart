import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../format.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/kit.dart';
import '../widgets/ui.dart';

/// Vifurushi: bei na muda ambao wateja wanaona kwenye ukurasa wa hotspot.
class PackagesScreen extends StatefulWidget {
  const PackagesScreen({super.key});

  @override
  State<PackagesScreen> createState() => _PackagesScreenState();
}

class _PackagesScreenState extends State<PackagesScreen> {
  final _loader = GlobalKey<LoaderState<Map<String, dynamic>>>();

  Future<void> _edit(Session s, [Map? package]) async {
    final saved = await showGlassSheet<bool>(
      context,
      title: package == null ? s.t('Kifurushi kipya') : s.t('Badilisha kifurushi'),
      subtitle: s.t('Wateja wataona jina, bei na muda huu.'),
      builder: (ctx) => _PackageForm(s: s, package: package),
    );
    if (saved == true) {
      _loader.currentState?.reload();
      if (mounted) showNotice(context, NoticeKind.success, s.t('Kifurushi kimehifadhiwa'));
    }
  }

  Future<void> _toggle(Session s, Map p, bool on) async {
    try {
      await s.api.patch('packages/${p['id']}/', {'is_active': on});
      _loader.currentState?.reload();
    } catch (e) {
      if (mounted) showNotice(context, NoticeKind.error, s.t('Imeshindikana kubadilisha'), message: errorText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return SubPage(
      title: s.t('Vifurushi'),
      subtitle: s.t('Bei na muda ambao wateja wanaona'),
      action: GlassIcon(icon: Icons.add_rounded, color: Brand.yellow, onTap: () => _edit(s)),
      child: Loader<Map<String, dynamic>>(
        key: _loader,
        load: () => s.api.get('packages/'),
        builder: (context, data, reload) {
          final items = (data['results'] as List).cast<Map>();
          return RefreshIndicator(
            color: Brand.orange,
            onRefresh: reload,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 40),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                if (items.isEmpty)
                  EmptyHero(
                    icon: Icons.inventory_2_rounded,
                    color: Brand.yellow,
                    title: s.t('Bado hakuna vifurushi'),
                    text: s.t('Anza na vifurushi 4 vilivyozoeleka (saa, siku, wiki, mwezi), kisha ubadilishe bei.'),
                    action: GoldButton(
                      label: s.t('Weka vifurushi 4 vya kuanzia'),
                      leading: Icons.bolt_rounded,
                      onTap: () async {
                        await s.api.post('packages/', {'starter': true});
                        reload();
                      },
                    ),
                  ),
                for (final p in items) ...[_PackageCard(p: p, s: s, onTap: () => _edit(s, p), onToggle: (v) => _toggle(s, p, v)), const SizedBox(height: 12)],
                if (items.isNotEmpty) GhostButton(label: s.t('Ongeza kifurushi'), icon: Icons.add_rounded, onTap: () => _edit(s)),
              ],
            ),
          );
        },
      ),
    );
  }
}

(Color, IconData) durationStyle(num minutes) {
  if (minutes < 1440) return (Brand.cyan, Icons.timer_outlined);
  if (minutes < 10080) return (Brand.yellow, Icons.wb_sunny_outlined);
  if (minutes < 43200) return (Brand.green, Icons.date_range_rounded);
  return (const Color(0xFFB18CFF), Icons.calendar_month_rounded);
}

class _PackageCard extends StatelessWidget {
  const _PackageCard({required this.p, required this.s, required this.onTap, required this.onToggle});

  final Map p;
  final Session s;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final active = p['is_active'] == true;
    final (color, icon) = durationStyle((p['duration_minutes'] as num?) ?? 60);
    final sold = (p['sold_30_days'] as num?) ?? 0;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: active ? 1 : .55,
      child: Glass(
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(16, 16, 12, 12),
        child: Column(
          children: [
            Row(
              children: [
                IconTile(icon: icon, color: color, size: 48),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${p['name']}', style: headline.copyWith(fontSize: 17, color: Colors.white)),
                      const SizedBox(height: 3),
                      Text(
                        [
                          '${p['duration_label']}',
                          if ('${p['rate_limit'] ?? ''}'.isNotEmpty) '${p['rate_limit']}',
                          if (((p['shared_users'] as num?) ?? 1) > 1) '${p['shared_users']} ${s.t('simu')}',
                        ].join(' · '),
                        style: const TextStyle(color: soft, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                Text(tsh(p['price'] as num), style: headline.copyWith(fontSize: 18, color: Brand.yellow)),
              ],
            ),
            const SizedBox(height: 12),
            Container(height: 1, color: Colors.white.withValues(alpha: .06)),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.trending_up_rounded, size: 17, color: sold > 0 ? Brand.green : soft),
                const SizedBox(width: 6),
                Text(
                  '$sold ${s.t('mauzo siku 30')}',
                  style: TextStyle(color: sold > 0 ? Brand.green : soft, fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                Text(active ? s.t('Kinauzwa') : s.t('Kimesimamishwa'), style: const TextStyle(color: soft, fontSize: 12.5)),
                Switch(value: active, onChanged: onToggle, activeThumbColor: ink, activeTrackColor: Brand.yellow),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PackageForm extends StatefulWidget {
  const _PackageForm({required this.s, this.package});

  final Session s;
  final Map? package;

  @override
  State<_PackageForm> createState() => _PackageFormState();
}

class _PackageFormState extends State<_PackageForm> {
  static const _units = [(1, 'Dakika'), (60, 'Saa'), (1440, 'Siku'), (10080, 'Wiki'), (43200, 'Mwezi')];
  static const _speeds = [('', 'Bila kikomo'), ('512k/1M', '1 Mbps'), ('1M/2M', '2 Mbps'), ('1M/3M', '3 Mbps'), ('2M/5M', '5 Mbps'), ('3M/10M', '10 Mbps')];
  late final _name = TextEditingController(text: '${widget.package?['name'] ?? ''}');
  late final _price = TextEditingController(text: widget.package == null ? '' : '${widget.package!['price']}');
  int _value = 1;
  int _unit = 60;
  String _speed = '';
  int _phones = 1;
  bool _active = true;
  bool _busy = false;
  Map<String, String> _errors = {};

  @override
  void initState() {
    super.initState();
    final p = widget.package;
    if (p == null) return;
    final minutes = p['duration_minutes'] as int;
    for (final (unit, _) in _units.reversed) {
      if (minutes % unit == 0) {
        _unit = unit;
        _value = minutes ~/ unit;
        break;
      }
    }
    _speed = '${p['rate_limit'] ?? ''}';
    _phones = (p['shared_users'] as int?) ?? 1;
    _active = p['is_active'] == true;
  }

  Future<void> _save() async {
    final s = widget.s;
    final body = {
      'name': _name.text.trim(),
      'price': int.tryParse(_price.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
      'duration_minutes': _value * _unit,
      'rate_limit': _speed,
      'shared_users': _phones,
      'is_active': _active,
    };
    setState(() {
      _busy = true;
      _errors = {};
    });
    try {
      if (widget.package == null) {
        await s.api.post('packages/', body);
      } else {
        await s.api.patch('packages/${widget.package!['id']}/', body);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() => _errors = e is ApiException && e.fields.isNotEmpty ? e.fields : {'detail': errorText(e)});
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _counter(int value, ValueChanged<int> set, {int min = 1, int max = 999}) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      GlassIcon(icon: Icons.remove_rounded, size: 40, onTap: () => value > min ? set(value - 1) : null),
      SizedBox(
        width: 54,
        child: Text(
          '$value',
          textAlign: TextAlign.center,
          style: headline.copyWith(fontSize: 22, color: Colors.white),
        ),
      ),
      GlassIcon(icon: Icons.add_rounded, size: 40, onTap: () => value < max ? set(value + 1) : null),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppField(controller: _name, label: s.t('Jina la kifurushi'), hint: s.t('mfano: Siku 1'), icon: Icons.label_outline_rounded, error: _errors['name']),
        const SizedBox(height: 14),
        AppField(controller: _price, label: s.t('Bei'), hint: '1000', prefix: 'Tsh', keyboard: TextInputType.number, error: _errors['price']),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: Text(
                s.t('Muda'),
                style: const TextStyle(color: Color(0xFFB4C0DA), fontWeight: FontWeight.w600),
              ),
            ),
            _counter(_value, (v) => setState(() => _value = v)),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [for (final (u, l) in _units) ChoicePill(label: s.t(l), selected: _unit == u, onTap: () => setState(() => _unit = u))],
        ),
        if (_errors['duration_minutes'] != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_errors['duration_minutes']!, style: const TextStyle(color: Color(0xFFFF6B6B))),
          ),
        const SizedBox(height: 18),
        Text(
          s.t('Kasi'),
          style: const TextStyle(color: Color(0xFFB4C0DA), fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [for (final (v, l) in _speeds) ChoicePill(label: s.t(l), selected: _speed == v, onTap: () => setState(() => _speed = v))],
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.t('Simu kwa vocha moja'),
                    style: const TextStyle(color: Color(0xFFB4C0DA), fontWeight: FontWeight.w600),
                  ),
                  Text(s.t('Mfano familia moja'), style: const TextStyle(color: soft, fontSize: 12)),
                ],
              ),
            ),
            _counter(_phones, (v) => setState(() => _phones = v), max: 10),
          ],
        ),
        const SizedBox(height: 12),
        Glass(
          padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
          radius: 16,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  s.t('Kinauzwa sasa'),
                  style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.white),
                ),
              ),
              Switch(value: _active, onChanged: (v) => setState(() => _active = v), activeThumbColor: ink, activeTrackColor: Brand.yellow),
            ],
          ),
        ),
        if (_errors['detail'] != null) ...[const SizedBox(height: 14), Notice(kind: NoticeKind.error, title: _errors['detail']!)],
        const SizedBox(height: 20),
        GoldButton(label: s.t('Hifadhi'), leading: Icons.check_rounded, busy: _busy, onTap: _save),
      ],
    );
  }
}
