import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../format.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/common.dart';

class VouchersScreen extends StatefulWidget {
  const VouchersScreen({super.key});

  @override
  State<VouchersScreen> createState() => _VouchersScreenState();
}

class _VouchersScreenState extends State<VouchersScreen> {
  final _loader = GlobalKey<LoaderState<List<dynamic>>>();
  int? _package;
  int? _router;
  int _count = 20;
  bool _busy = false;

  Future<List<dynamic>> _load(Session s) async {
    final results = await Future.wait([s.api.get('packages/'), s.api.get('routers/'), s.api.get('vouchers/')]);
    return results;
  }

  Future<void> _create(Session s) async {
    setState(() => _busy = true);
    try {
      final data = await s.api.post('vouchers/', {'package': _package, 'router': _router, 'count': _count});
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Brand.surface,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (_) => _CreatedSheet(data: data, s: s),
      );
      _loader.currentState?.reload();
    } catch (e) {
      if (mounted) toast(context, errorText(e));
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
        final packages = ((data[0] as Map)['results'] as List).where((p) => (p as Map)['is_active'] == true).toList();
        final routers = (data[1] as Map)['results'] as List;
        final batches = (data[2] as Map)['results'] as List;
        _package ??= packages.isEmpty ? null : (packages.first as Map)['id'] as int;
        _router ??= routers.isEmpty ? null : (routers.first as Map)['id'] as int;
        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Text(s.t('Tengeneza vocha'), style: headline.copyWith(fontSize: 22)),
            const SizedBox(height: 14),
            if (routers.isEmpty || packages.isEmpty)
              Panel(
                child: EmptyState(icon: Icons.confirmation_number_outlined, title: routers.isEmpty ? s.t('Bado hakuna router') : s.t('Bado hakuna vifurushi')),
              )
            else
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.t('Kifurushi'), style: const TextStyle(color: Brand.muted)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final p in packages)
                          _Choice(
                            label: '${(p as Map)['name']} · ${number(p['price'] as num)}',
                            selected: _package == p['id'],
                            onTap: () => setState(() => _package = p['id'] as int),
                          ),
                      ],
                    ),
                    if (routers.length > 1) ...[
                      const SizedBox(height: 16),
                      Text(s.t('Eneo (router)'), style: const TextStyle(color: Brand.muted)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final r in routers)
                            _Choice(label: '${(r as Map)['name']}', selected: _router == r['id'], onTap: () => setState(() => _router = r['id'] as int)),
                        ],
                      ),
                    ],
                    const SizedBox(height: 16),
                    Text(s.t('Idadi ya vocha'), style: const TextStyle(color: Brand.muted)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final n in [10, 20, 50, 100]) _Choice(label: '$n', selected: _count == n, onTap: () => setState(() => _count = n)),
                      ],
                    ),
                    const SizedBox(height: 20),
                    PrimaryButton(label: s.t('Tengeneza'), icon: Icons.add_rounded, busy: _busy, onPressed: () => _create(s)),
                  ],
                ),
              ),
            if (batches.isNotEmpty) SectionTitle(s.t('Makundi ya karibuni')),
            if (batches.isNotEmpty)
              Panel(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    for (final b in batches)
                      ListTile(
                        leading: const Icon(Icons.confirmation_number_rounded, color: Brand.orange),
                        title: Text('${(b as Map)['package']} · ${b['count']}', style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(
                          '${b['used']} ${s.t('zimetumika')} · ${shortTime(b['created_at'] as String?)}',
                          style: const TextStyle(color: Brand.muted, fontSize: 12.5),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.ios_share_rounded, color: Brand.cyan),
                          onPressed: () => sharePdf(context, s, b['pdf_url'] as String, 'vocha-${b['batch']}.pdf'),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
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
    if (context.mounted) toast(context, errorText(e));
  }
}

class _Choice extends StatelessWidget {
  const _Choice({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(99),
          color: selected ? Brand.orange.withValues(alpha: .16) : Colors.white.withValues(alpha: .04),
          border: Border.all(color: selected ? Brand.orange : Brand.line),
        ),
        child: Text(
          label,
          style: TextStyle(fontWeight: FontWeight.w600, color: selected ? Brand.orange : Brand.text),
        ),
      ),
    );
  }
}

class _CreatedSheet extends StatelessWidget {
  const _CreatedSheet({required this.data, required this.s});

  final Map<String, dynamic> data;
  final Session s;

  @override
  Widget build(BuildContext context) {
    final codes = data['codes'] as List;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Brand.line, borderRadius: BorderRadius.circular(4)),
              ),
            ),
            const SizedBox(height: 16),
            const Icon(Icons.check_circle_rounded, color: Brand.green, size: 46),
            const SizedBox(height: 8),
            Text(s.t('Vocha zimetengenezwa'), textAlign: TextAlign.center, style: headline.copyWith(fontSize: 20)),
            Text(
              '${data['package']} · ${codes.length}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Brand.muted),
            ),
            const SizedBox(height: 16),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 220),
              child: GridView.count(
                shrinkWrap: true,
                crossAxisCount: 2,
                childAspectRatio: 3.2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                children: [
                  for (final code in codes)
                    Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Brand.line),
                      ),
                      child: Text(
                        '$code',
                        style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w700, letterSpacing: 2, fontSize: 15),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            PrimaryButton(
              label: s.t('Shiriki PDF'),
              icon: Icons.ios_share_rounded,
              onPressed: () => sharePdf(context, s, data['pdf_url'] as String, 'vocha-${data['batch']}.pdf'),
            ),
          ],
        ),
      ),
    );
  }
}
