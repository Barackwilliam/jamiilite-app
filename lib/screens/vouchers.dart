import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../format.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/kit.dart';
import '../widgets/ui.dart';
import 'packages.dart';

/// Vocha: chagua kifurushi na idadi, tengeneza, kisha shiriki PDF. Chini ni makundi ya karibuni.
class VouchersScreen extends StatefulWidget {
  const VouchersScreen({super.key, this.onOpenTab});

  final ValueChanged<int>? onOpenTab;

  @override
  State<VouchersScreen> createState() => _VouchersScreenState();
}

class _VouchersScreenState extends State<VouchersScreen> {
  final _loader = GlobalKey<LoaderState<List<dynamic>>>();
  int? _package;
  int? _router;
  int _count = 20;
  bool _busy = false;

  Future<List<dynamic>> _load(Session s) => Future.wait([s.api.get('packages/'), s.api.get('routers/'), s.api.get('vouchers/')]);

  Future<void> _create(Session s) async {
    setState(() => _busy = true);
    try {
      final data = await s.api.post('vouchers/', {'package': _package, 'router': _router, 'count': _count});
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      await showGlassSheet<void>(
        context,
        title: s.t('Vocha ziko tayari'),
        subtitle: '${data['package']} · ${(data['codes'] as List).length} ${s.t('vocha')}',
        builder: (ctx) => _Created(data: data, s: s),
      );
      _loader.currentState?.reload();
    } catch (e) {
      if (mounted) showNotice(context, NoticeKind.error, s.t('Imeshindikana kutengeneza vocha'), message: errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Loader<List<dynamic>>(
      key: _loader,
      load: () => _load(s),
      builder: (context, data, reload) {
        final packages = ((data[0] as Map)['results'] as List).cast<Map>().where((p) => p['is_active'] == true).toList();
        final routers = ((data[1] as Map)['results'] as List).cast<Map>();
        final batches = ((data[2] as Map)['results'] as List).cast<Map>();
        if (_package == null || !packages.any((p) => p['id'] == _package)) _package = packages.isEmpty ? null : packages.first['id'] as int;
        if (_router == null || !routers.any((r) => r['id'] == _router)) _router = routers.isEmpty ? null : routers.first['id'] as int;
        final selected = packages.where((p) => p['id'] == _package).firstOrNull;
        final price = (selected?['price'] as num?) ?? 0;
        return RefreshIndicator(
          color: Brand.orange,
          onRefresh: reload,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 120),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              TabHeader(title: s.t('Vocha'), subtitle: s.t('Tengeneza, chapisha na shiriki')),
              if (routers.isEmpty)
                EmptyHero(
                  icon: Icons.router_rounded,
                  title: s.t('Ongeza router kwanza'),
                  text: s.t('Vocha zinafanya kazi kwenye router yako. Iunganishe, kisha urudi hapa.'),
                  action: GoldButton(label: s.t('Ongeza router'), onTap: () => widget.onOpenTab?.call(3)),
                )
              else if (packages.isEmpty)
                EmptyHero(
                  icon: Icons.inventory_2_rounded,
                  color: Brand.yellow,
                  title: s.t('Weka vifurushi kwanza'),
                  text: s.t('Chagua bei na muda wa vifurushi vyako, kisha utengeneze vocha.'),
                  action: GoldButton(
                    label: s.t('Fungua vifurushi'),
                    onTap: () async {
                      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PackagesScreen()));
                      reload();
                    },
                  ),
                )
              else
                Glass(
                  glow: Brand.orange,
                  padding: const EdgeInsets.fromLTRB(0, 20, 0, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _step('1', s.t('Chagua kifurushi')),
                      SizedBox(
                        height: 118,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          itemCount: packages.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 10),
                          itemBuilder: (_, i) {
                            final p = packages[i];
                            return _PackageTicket(package: p, selected: p['id'] == _package, onTap: () => setState(() => _package = p['id'] as int));
                          },
                        ),
                      ),
                      if (routers.length > 1) ...[
                        const SizedBox(height: 20),
                        _step('2', s.t('Eneo (router)')),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final r in routers)
                                ChoicePill(label: '${r['name']}', selected: _router == r['id'], onTap: () => setState(() => _router = r['id'] as int)),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 22),
                      _step(routers.length > 1 ? '3' : '2', s.t('Idadi ya vocha')),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                _RoundBtn(
                                  icon: Icons.remove_rounded,
                                  onTap: _count > 1 ? () => setState(() => _count = (_count - (_count > 10 ? 5 : 1)).clamp(1, 100)) : null,
                                ),
                                Expanded(
                                  child: Column(
                                    children: [
                                      AnimatedSwitcher(
                                        duration: const Duration(milliseconds: 180),
                                        transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                                        child: Text(
                                          '$_count',
                                          key: ValueKey(_count),
                                          style: headline.copyWith(fontSize: 40, color: Colors.white),
                                        ),
                                      ),
                                      Text(s.t('vocha'), style: const TextStyle(color: soft, fontSize: 13)),
                                    ],
                                  ),
                                ),
                                _RoundBtn(
                                  icon: Icons.add_rounded,
                                  onTap: _count < 100 ? () => setState(() => _count = (_count + (_count >= 10 ? 5 : 1)).clamp(1, 100)) : null,
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                for (final n in [10, 20, 50, 100]) ...[
                                  Expanded(
                                    child: ChoicePill(label: '$n', selected: _count == n, onTap: () => setState(() => _count = n)),
                                  ),
                                  if (n != 100) const SizedBox(width: 8),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                          decoration: BoxDecoration(color: Colors.black.withValues(alpha: .22), borderRadius: BorderRadius.circular(14)),
                          child: Row(
                            children: [
                              const Icon(Icons.payments_outlined, color: soft, size: 19),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text('${s.t('Thamani')} · $_count × ${tsh(price)}', style: const TextStyle(color: soft, fontSize: 13.5)),
                              ),
                              Text(tsh(_count * price), style: headline.copyWith(fontSize: 16, color: Brand.yellow)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: GoldButton(
                          label: '${s.t('Tengeneza vocha')} $_count',
                          leading: Icons.auto_awesome_rounded,
                          busy: _busy,
                          onTap: _package == null ? null : () => _create(s),
                        ),
                      ),
                    ],
                  ),
                ),
              if (batches.isNotEmpty) ...[
                Label(s.t('Makundi ya karibuni')),
                for (final b in batches) ...[_BatchTicket(batch: b, s: s), const SizedBox(height: 12)],
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _step(String n, String text) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
    child: Row(
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Brand.yellow.withValues(alpha: .6)),
          ),
          child: Text(
            n,
            style: const TextStyle(color: Brand.yellow, fontSize: 11.5, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          text,
          style: const TextStyle(color: Color(0xFFD5DDF0), fontWeight: FontWeight.w700, fontSize: 14.5),
        ),
      ],
    ),
  );
}

class _RoundBtn extends StatelessWidget {
  const _RoundBtn({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onTap == null ? .35 : 1,
      child: GlassIcon(icon: icon, onTap: onTap ?? () {}, size: 52),
    );
  }
}

/// Kadi ya kifurushi kama tiketi; iliyochaguliwa inawaka dhahabu.
class _PackageTicket extends StatelessWidget {
  const _PackageTicket({required this.package, required this.selected, required this.onTap});

  final Map package;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: 136,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: selected
              ? const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFFD45C), Brand.yellow, Brand.orange2])
              : LinearGradient(colors: [Colors.white.withValues(alpha: .07), Colors.white.withValues(alpha: .03)]),
          border: Border.all(color: selected ? Colors.transparent : Colors.white.withValues(alpha: .1)),
          boxShadow: selected ? [BoxShadow(color: Brand.orange.withValues(alpha: .45), blurRadius: 22, spreadRadius: -8, offset: const Offset(0, 10))] : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.schedule_rounded, size: 15, color: selected ? ink : soft),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    '${package['duration_label'] ?? ''}',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: selected ? ink.withValues(alpha: .8) : soft),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              '${package['name']}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: selected ? ink : Colors.white),
            ),
            const SizedBox(height: 2),
            FittedBox(
              child: Text(tsh(package['price'] as num), style: headline.copyWith(fontSize: 19, color: selected ? ink : Brand.yellow)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kundi la vocha kama tiketi yenye matundu pembeni.
class _BatchTicket extends StatelessWidget {
  const _BatchTicket({required this.batch, required this.s});

  final Map batch;
  final Session s;

  @override
  Widget build(BuildContext context) {
    final count = (batch['count'] as num?) ?? 0;
    final used = (batch['used'] as num?) ?? 0;
    return ClipPath(
      clipper: _TicketClipper(),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [Colors.white.withValues(alpha: .08), Colors.white.withValues(alpha: .03)]),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white.withValues(alpha: .09)),
        ),
        child: Row(
          children: [
            const IconTile(icon: Icons.confirmation_number_rounded, color: Brand.yellow, size: 48),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          '${batch['package']}',
                          overflow: TextOverflow.ellipsis,
                          style: headline.copyWith(fontSize: 16, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '× $count',
                        style: const TextStyle(color: soft, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(shortTime(batch['created_at'] as String?), style: const TextStyle(color: soft, fontSize: 12.5)),
                  const SizedBox(height: 10),
                  ThinProgress(value: count == 0 ? 0 : used / count, color: Brand.green),
                  const SizedBox(height: 6),
                  Text('$used / $count ${s.t('zimetumika')}', style: const TextStyle(color: soft, fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            GlassIcon(
              icon: Icons.ios_share_rounded,
              color: Brand.cyan,
              onTap: () => sharePdf(context, s, batch['pdf_url'] as String, 'vocha-${batch['batch']}.pdf'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TicketClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    const r = 9.0;
    final y = size.height / 2;
    final rect = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(22)));
    final holes = Path()
      ..addOval(Rect.fromCircle(center: Offset(0, y), radius: r))
      ..addOval(Rect.fromCircle(center: Offset(size.width, y), radius: r));
    return Path.combine(PathOperation.difference, rect, holes);
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _Created extends StatelessWidget {
  const _Created({required this.data, required this.s});

  final Map<String, dynamic> data;
  final Session s;

  @override
  Widget build(BuildContext context) {
    final codes = (data['codes'] as List).map((c) => '$c').toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 700),
          curve: Curves.elasticOut,
          builder: (_, v, child) => Transform.scale(scale: v, child: child),
          child: Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Brand.green.withValues(alpha: .15),
                border: Border.all(color: Brand.green.withValues(alpha: .5)),
                boxShadow: [BoxShadow(color: Brand.green.withValues(alpha: .35), blurRadius: 30)],
              ),
              child: const Icon(Icons.check_rounded, color: Brand.green, size: 40),
            ),
          ),
        ),
        const SizedBox(height: 18),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 230),
          child: GridView.count(
            shrinkWrap: true,
            crossAxisCount: 2,
            childAspectRatio: 3.1,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            children: [
              for (final code in codes)
                Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: .25),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white.withValues(alpha: .08)),
                  ),
                  child: Text(
                    code,
                    style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w700, letterSpacing: 2.5, fontSize: 15, color: Colors.white),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        GoldButton(
          label: s.t('Shiriki PDF'),
          leading: Icons.ios_share_rounded,
          onTap: () => sharePdf(context, s, data['pdf_url'] as String, 'vocha-${data['batch']}.pdf'),
        ),
        const SizedBox(height: 10),
        GhostButton(
          label: s.t('Nakili namba zote'),
          icon: Icons.copy_rounded,
          onTap: () async {
            await Clipboard.setData(ClipboardData(text: codes.join('\n')));
            if (context.mounted) showNotice(context, NoticeKind.success, s.t('Imenakiliwa'));
          },
        ),
      ],
    );
  }
}

Future<void> sharePdf(BuildContext context, Session s, String url, String name) async {
  try {
    final bytes = await s.api.download(url);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(Uint8List.fromList(bytes), name: name, mimeType: 'application/pdf')],
        fileNameOverrides: [name],
      ),
    );
  } catch (e) {
    if (context.mounted) showNotice(context, NoticeKind.error, s.t('Imeshindikana kufungua PDF'), message: errorText(e));
  }
}
