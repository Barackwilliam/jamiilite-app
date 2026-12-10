import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../format.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/common.dart';

class RoutersScreen extends StatefulWidget {
  const RoutersScreen({super.key});

  @override
  State<RoutersScreen> createState() => _RoutersScreenState();
}

class _RoutersScreenState extends State<RoutersScreen> {
  final _loader = GlobalKey<LoaderState<Map<String, dynamic>>>();

  Future<void> _add(Session s) async {
    final created = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Brand.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _AddRouterSheet(s: s),
    );
    if (created != null && mounted) {
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => RouterDetailScreen(id: created['id'] as int)));
      _loader.currentState?.reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _add(s),
        backgroundColor: Brand.orange,
        foregroundColor: const Color(0xFF2A1702),
        icon: const Icon(Icons.add_rounded),
        label: Text(s.t('Ongeza router'), style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: Loader<Map<String, dynamic>>(
        key: _loader,
        load: () => s.api.get('routers/'),
        builder: (context, data, reload) {
          final routers = data['results'] as List;
          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 96),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Text(s.t('Routers'), style: headline.copyWith(fontSize: 22)),
              const SizedBox(height: 14),
              if (routers.isEmpty)
                Panel(
                  child: EmptyState(icon: Icons.router_rounded, title: s.t('Bado hakuna router'), text: s.t('Ongeza router yako ya MikroTik uanze kuuza.')),
                )
              else
                for (final r in routers) ...[
                  Panel(
                    onTap: () async {
                      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => RouterDetailScreen(id: r['id'] as int)));
                      reload();
                    },
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(color: Brand.cyan.withValues(alpha: .1), borderRadius: BorderRadius.circular(14)),
                          child: const Icon(Icons.router_rounded, color: Brand.cyan),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${(r as Map)['name']}', style: headline.copyWith(fontSize: 16)),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  StatusDot(online: r['is_online'] == true),
                                  const SizedBox(width: 6),
                                  Text(
                                    r['is_online'] == true ? '${s.t('Online')} · ${clientsLabel(s, r['clients_online'] as int)}' : s.t('Offline'),
                                    style: const TextStyle(color: Brand.muted, fontSize: 13),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(s.t('Leo'), style: const TextStyle(color: Brand.muted, fontSize: 12)),
                            Text(number(r['today_amount'] as num), style: headline.copyWith(fontSize: 15)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
            ],
          );
        },
      ),
    );
  }
}

class _AddRouterSheet extends StatefulWidget {
  const _AddRouterSheet({required this.s});

  final Session s;

  @override
  State<_AddRouterSheet> createState() => _AddRouterSheetState();
}

class _AddRouterSheetState extends State<_AddRouterSheet> {
  final _name = TextEditingController();
  final _location = TextEditingController();
  final _wifi = TextEditingController();
  bool _busy = false;
  Map<String, String> _errors = {};

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _errors = {};
    });
    try {
      final data = await widget.s.api.post('routers/', {'name': _name.text, 'location': _location.text, 'wifi_name': _wifi.text});
      if (mounted) Navigator.of(context).pop(data);
    } catch (e) {
      setState(() => _errors = e is ApiException && e.fields.isNotEmpty ? e.fields : {'detail': errorText(e)});
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 18, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(s.t('Ongeza router'), style: headline.copyWith(fontSize: 20)),
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            decoration: InputDecoration(labelText: s.t('Jina la eneo'), hintText: 'Duka la Kati', errorText: _errors['name']),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _location,
            decoration: InputDecoration(labelText: s.t('Mahali (si lazima)'), errorText: _errors['location']),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _wifi,
            decoration: InputDecoration(labelText: s.t('Jina la WiFi (si lazima)'), hintText: 'JamiiTek WiFi', errorText: _errors['wifi_name']),
          ),
          if (_errors['detail'] != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(_errors['detail']!, style: const TextStyle(color: Brand.red)),
            ),
          const SizedBox(height: 18),
          PrimaryButton(label: s.t('Hifadhi'), busy: _busy, onPressed: _save),
        ],
      ),
    );
  }
}

class RouterDetailScreen extends StatelessWidget {
  const RouterDetailScreen({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final loader = GlobalKey<LoaderState<Map<String, dynamic>>>();

    Future<void> act(String action, {bool confirm = false}) async {
      if (confirm) {
        final ok = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            backgroundColor: Brand.surface,
            title: Text(s.t('Uhakika?')),
            content: Text(s.t('Mstari wa zamani utaacha kufanya kazi.')),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: Text(s.t('Ghairi'))),
              TextButton(onPressed: () => Navigator.pop(context, true), child: Text(s.t('Ndiyo'))),
            ],
          ),
        );
        if (ok != true) return;
      }
      try {
        await s.api.post('routers/$id/action/', {'action': action});
        if (context.mounted) toast(context, s.t('Agizo limetumwa.'));
        loader.currentState?.reload();
      } catch (e) {
        if (context.mounted) toast(context, errorText(e));
      }
    }

    return Scaffold(
      appBar: AppBar(),
      extendBodyBehindAppBar: false,
      body: NightBackground(
        child: Loader<Map<String, dynamic>>(
          key: loader,
          load: () => s.api.get('routers/$id/'),
          builder: (context, r, reload) {
            final online = r['is_online'] == true;
            final command = '${r['setup_command'] ?? ''}';
            return ListView(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Text('${r['name']}', style: headline.copyWith(fontSize: 24)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    StatusDot(online: online),
                    const SizedBox(width: 8),
                    Text(
                      online ? '${s.t('Online')} · ${clientsLabel(s, r['clients_online'] as int)}' : s.t('Offline'),
                      style: const TextStyle(color: Brand.muted),
                    ),
                    const Spacer(),
                    Text('${s.t('Leo')}: ${tsh(r['today_amount'] as num)}', style: const TextStyle(fontWeight: FontWeight.w600)),
                  ],
                ),
                SectionTitle(s.t('Mstari wa usanidi')),
                Panel(
                  highlight: !online,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(s.t('Bandika kwenye Terminal ya MikroTik, kisha bonyeza Enter.'), style: const TextStyle(color: Brand.muted)),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(color: Colors.black.withValues(alpha: .35), borderRadius: BorderRadius.circular(14)),
                        child: SelectableText(
                          command,
                          maxLines: 4,
                          style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5, color: Color(0xFF9FE8C0)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      PrimaryButton(
                        label: s.t('Nakili'),
                        icon: Icons.copy_rounded,
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: command));
                          if (context.mounted) toast(context, s.t('Imenakiliwa'));
                        },
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Icon(Icons.lock_outline_rounded, size: 16, color: Brand.muted),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(s.t('Mstari huu ni siri yako: usimpe mtu.'), style: const TextStyle(color: Brand.muted, fontSize: 12.5)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Panel(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.restart_alt_rounded, color: Brand.cyan),
                        title: Text(s.t('Washa upya router')),
                        onTap: () => act('reboot'),
                      ),
                      ListTile(
                        leading: const Icon(Icons.sync_rounded, color: Brand.cyan),
                        title: Text(s.t('Tuma usanidi tena')),
                        onTap: () => act('reapply'),
                      ),
                      ListTile(
                        leading: const Icon(Icons.key_rounded, color: Brand.red),
                        title: Text(s.t('Badilisha siri')),
                        onTap: () => act('rotate', confirm: true),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
