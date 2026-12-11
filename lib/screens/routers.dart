import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../format.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/kit.dart';
import '../widgets/ui.dart';

/// Routers: hali ya kila eneo (hewani, wateja, mapato ya leo) na kuongeza router mpya.
class RoutersScreen extends StatefulWidget {
  const RoutersScreen({super.key});

  @override
  State<RoutersScreen> createState() => _RoutersScreenState();
}

class _RoutersScreenState extends State<RoutersScreen> {
  final _loader = GlobalKey<LoaderState<Map<String, dynamic>>>();

  Future<void> _add(Session s) async {
    final created = await showGlassSheet<Map<String, dynamic>>(
      context,
      title: s.t('Ongeza router'),
      subtitle: s.t('Ipe jina la eneo, kisha tutakupa mstari mmoja wa kuiunganisha.'),
      builder: (ctx) => _AddRouterForm(s: s),
    );
    if (created != null && mounted) {
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => RouterDetailScreen(id: created['id'] as int)));
      _loader.currentState?.reload();
    }
  }

  Future<void> _open(int id) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => RouterDetailScreen(id: id)));
    _loader.currentState?.reload();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Loader<Map<String, dynamic>>(
      key: _loader,
      load: () => s.api.get('routers/'),
      builder: (context, data, reload) {
        final routers = (data['results'] as List).cast<Map>();
        final online = routers.where((r) => r['is_online'] == true).toList();
        final clients = online.fold<num>(0, (a, r) => a + ((r['clients_online'] as num?) ?? 0));
        final today = routers.fold<num>(0, (a, r) => a + ((r['today_amount'] as num?) ?? 0));
        return RefreshIndicator(
          color: Brand.orange,
          onRefresh: reload,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 120),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              TabHeader(
                title: s.t('Routers'),
                subtitle: routers.isEmpty ? s.t('Maeneo yako ya WiFi') : '${online.length} ${s.t('kati ya')} ${routers.length} ${s.t('ziko hewani')}',
                trailing: GlassIcon(icon: Icons.add_rounded, color: Brand.yellow, onTap: () => _add(s)),
              ),
              if (routers.isEmpty)
                EmptyHero(
                  icon: Icons.router_rounded,
                  title: s.t('Unganisha router yako ya kwanza'),
                  text: s.t('Inachukua dakika 2: ipe jina, bandika mstari mmoja kwenye MikroTik, umemaliza.'),
                  action: GoldButton(label: s.t('Ongeza router'), leading: Icons.add_rounded, onTap: () => _add(s)),
                )
              else ...[
                Row(
                  children: [
                    Expanded(
                      child: _Mini(label: s.t('Hewani'), value: '${online.length}/${routers.length}', color: Brand.green),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Mini(label: s.t('Wateja'), value: number(clients), color: Brand.cyan),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Mini(label: s.t('Leo'), value: number(today), color: Brand.yellow),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                for (final r in routers) ...[_RouterCard(r: r, s: s, onTap: () => _open(r['id'] as int)), const SizedBox(height: 12)],
                GhostButton(label: s.t('Ongeza router nyingine'), icon: Icons.add_rounded, onTap: () => _add(s)),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _Mini extends StatelessWidget {
  const _Mini({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Glass(
      radius: 18,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: soft, fontSize: 12)),
          const SizedBox(height: 4),
          FittedBox(
            child: Text(value, style: headline.copyWith(fontSize: 20, color: color)),
          ),
        ],
      ),
    );
  }
}

String lastSeen(Session s, String? iso) {
  final when = parseWhen(iso);
  if (when == null) return s.t('Bado haijaunganishwa');
  return '${s.t('Ilionekana')} ${shortTime(iso)}';
}

class _RouterCard extends StatelessWidget {
  const _RouterCard({required this.r, required this.s, required this.onTap});

  final Map r;
  final Session s;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final online = r['is_online'] == true;
    final color = online ? Brand.green : soft;
    final never = r['last_seen_at'] == null;
    return Glass(
      onTap: onTap,
      glow: online ? Brand.green : null,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              IconTile(icon: Icons.router_rounded, color: online ? Brand.green : Brand.cyan, size: 50),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${r['name']}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: headline.copyWith(fontSize: 17, color: Colors.white),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${r['location'] ?? ''}'.isEmpty ? lastSeen(s, r['last_seen_at'] as String?) : '${r['location']}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: soft, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              StatusChip(
                label: online ? s.t('Hewani') : (never ? s.t('Haijaunganishwa') : s.t('Imezimika')),
                color: online ? Brand.green : (never ? Brand.yellow : soft),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(color: Colors.black.withValues(alpha: .2), borderRadius: BorderRadius.circular(14)),
            child: Row(
              children: [
                Icon(Icons.people_alt_rounded, size: 17, color: color),
                const SizedBox(width: 6),
                Text(
                  '${r['clients_online'] ?? 0} ${s.t('wateja')}',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const Spacer(),
                Text('${s.t('Leo')} ', style: const TextStyle(color: soft, fontSize: 13)),
                Text(tsh(r['today_amount'] as num), style: headline.copyWith(fontSize: 14, color: Brand.yellow)),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right_rounded, color: soft, size: 20),
              ],
            ),
          ),
          if (r['routeros_too_old'] == true) ...[
            const SizedBox(height: 10),
            Notice(
              kind: NoticeKind.offline,
              title: s.t('RouterOS ni ya zamani'),
              message: s.t('Sasisha MikroTik iwe 7.15 au zaidi ili kila kitu kifanye kazi.'),
            ),
          ],
        ],
      ),
    );
  }
}

class _AddRouterForm extends StatefulWidget {
  const _AddRouterForm({required this.s});

  final Session s;

  @override
  State<_AddRouterForm> createState() => _AddRouterFormState();
}

class _AddRouterFormState extends State<_AddRouterForm> {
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
      final data = await widget.s.api.post('routers/', {'name': _name.text.trim(), 'location': _location.text.trim(), 'wifi_name': _wifi.text.trim()});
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppField(
          controller: _name,
          label: s.t('Jina la eneo'),
          hint: s.t('mfano: Duka la Kati'),
          icon: Icons.storefront_rounded,
          error: _errors['name'],
          autofocus: true,
        ),
        const SizedBox(height: 14),
        AppField(
          controller: _location,
          label: s.t('Mahali (si lazima)'),
          hint: s.t('mfano: Kariakoo, Dar'),
          icon: Icons.place_outlined,
          error: _errors['location'],
        ),
        const SizedBox(height: 14),
        AppField(controller: _wifi, label: s.t('Jina la WiFi (si lazima)'), hint: 'JamiiTek WiFi', icon: Icons.wifi_rounded, error: _errors['wifi_name']),
        if (_errors['detail'] != null) ...[const SizedBox(height: 14), Notice(kind: NoticeKind.error, title: _errors['detail']!)],
        const SizedBox(height: 20),
        GoldButton(label: s.t('Hifadhi na endelea'), busy: _busy, onTap: _save),
      ],
    );
  }
}

/// Router moja: hali, mstari wa kuiunganisha, na hatua (washa upya, tuma usanidi, badilisha siri).
class RouterDetailScreen extends StatefulWidget {
  const RouterDetailScreen({super.key, required this.id});

  final int id;

  @override
  State<RouterDetailScreen> createState() => _RouterDetailScreenState();
}

class _RouterDetailScreenState extends State<RouterDetailScreen> {
  final _loader = GlobalKey<LoaderState<Map<String, dynamic>>>();

  Future<void> _act(Session s, String action, {bool confirm = false}) async {
    if (confirm) {
      final ok = await confirmSheet(
        context,
        title: s.t('Badilisha siri ya router?'),
        message: s.t('Mstari wa zamani utaacha kufanya kazi. Utabandika mstari mpya kwenye MikroTik.'),
        confirm: s.t('Ndiyo, badilisha'),
        cancel: s.t('Ghairi'),
        icon: Icons.key_rounded,
        danger: true,
      );
      if (!ok) return;
    }
    try {
      await s.api.post('routers/${widget.id}/action/', {'action': action});
      if (mounted) showNotice(context, NoticeKind.success, s.t('Agizo limetumwa'), message: s.t('Router itapokea ndani ya dakika moja.'));
      _loader.currentState?.reload();
    } catch (e) {
      if (mounted) showNotice(context, NoticeKind.error, s.t('Imeshindikana kutuma agizo'), message: errorText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Loader<Map<String, dynamic>>(
      key: _loader,
      load: () => s.api.get('routers/${widget.id}/'),
      builder: (context, r, reload) {
        final online = r['is_online'] == true;
        final never = r['last_seen_at'] == null;
        final command = '${r['setup_command'] ?? ''}';
        return SubPage(
          title: '${r['name']}',
          subtitle: '${r['location'] ?? ''}'.isEmpty ? lastSeen(s, r['last_seen_at'] as String?) : '${r['location']}',
          child: RefreshIndicator(
            color: Brand.orange,
            onRefresh: reload,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 40),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                _StatusHero(online: online, never: never, r: r, s: s),
                if (!online) ...[
                  Label(never ? s.t('Unganisha router hii') : s.t('Iunganishe tena')),
                  _Steps(s: s),
                  const SizedBox(height: 12),
                ] else
                  Label(s.t('Mstari wa usanidi')),
                if (command.isEmpty)
                  Notice(kind: NoticeKind.info, title: s.t('Mstari bado haupo'), message: s.t('Bonyeza "Tuma usanidi" hapo chini kupata mstari mpya.'))
                else
                  _Terminal(command: command, s: s),
                Label(s.t('Hatua')),
                Row(
                  children: [
                    Expanded(
                      child: _Action(icon: Icons.restart_alt_rounded, color: Brand.cyan, label: s.t('Washa upya'), onTap: () => _act(s, 'reboot')),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Action(icon: Icons.sync_rounded, color: Brand.green, label: s.t('Tuma usanidi'), onTap: () => _act(s, 'reapply')),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Action(
                        icon: Icons.key_rounded,
                        color: const Color(0xFFFF8A80),
                        label: s.t('Badilisha siri'),
                        onTap: () => _act(s, 'rotate', confirm: true),
                      ),
                    ),
                  ],
                ),
                if ('${r['portal_url'] ?? ''}'.isNotEmpty) ...[
                  Label(s.t('Ukurasa wa wateja')),
                  Glass(
                    onTap: () => launchUrl(Uri.parse('${r['portal_url']}'), mode: LaunchMode.externalApplication),
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const IconTile(icon: Icons.language_rounded, color: Brand.yellow, size: 42),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.t('Ona kama mteja'),
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                              ),
                              Text(s.t('Vifurushi na malipo kama wateja wanavyoviona'), style: const TextStyle(color: soft, fontSize: 12.5)),
                            ],
                          ),
                        ),
                        const Icon(Icons.open_in_new_rounded, color: soft, size: 20),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StatusHero extends StatefulWidget {
  const _StatusHero({required this.online, required this.never, required this.r, required this.s});

  final bool online;
  final bool never;
  final Map r;
  final Session s;

  @override
  State<_StatusHero> createState() => _StatusHeroState();
}

class _StatusHeroState extends State<_StatusHero> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final color = widget.online ? Brand.green : (widget.never ? Brand.yellow : const Color(0xFFFF6B6B));
    final title = widget.online ? s.t('Iko hewani') : (widget.never ? s.t('Bado haijaunganishwa') : s.t('Imezimika'));
    final text = widget.online
        ? '${widget.r['clients_online'] ?? 0} ${s.t('wateja wameunganishwa sasa')}'
        : (widget.never ? s.t('Fuata hatua 3 hapo chini.') : s.t('Haijawasiliana na mfumo. Angalia umeme na internet.'));
    return Glass(
      glow: color,
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 64,
                height: 64,
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (_, _) => Stack(
                    alignment: Alignment.center,
                    children: [
                      if (widget.online)
                        Container(
                          width: 40 + 24 * _c.value,
                          height: 40 + 24 * _c.value,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: color.withValues(alpha: .25 * (1 - _c.value)),
                          ),
                        ),
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: color.withValues(alpha: .18),
                          border: Border.all(color: color.withValues(alpha: .6)),
                        ),
                        child: Icon(widget.online ? Icons.wifi_rounded : Icons.wifi_off_rounded, color: color, size: 22),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: headline.copyWith(fontSize: 19, color: Colors.white)),
                    const SizedBox(height: 3),
                    Text(text, style: const TextStyle(color: soft, fontSize: 13, height: 1.35)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _Stat(label: s.t('Mapato leo'), value: tsh(widget.r['today_amount'] as num), color: Brand.yellow),
              ),
              Container(width: 1, height: 34, color: Colors.white.withValues(alpha: .08)),
              Expanded(
                child: _Stat(label: s.t('Wateja'), value: '${widget.r['clients_online'] ?? 0}', color: Brand.cyan),
              ),
              Container(width: 1, height: 34, color: Colors.white.withValues(alpha: .08)),
              Expanded(
                child: _Stat(
                  label: 'RouterOS',
                  value: '${widget.r['routeros_version'] ?? '–'}'.isEmpty ? '–' : '${widget.r['routeros_version'] ?? '–'}',
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        FittedBox(
          child: Text(value, style: headline.copyWith(fontSize: 16, color: color)),
        ),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(color: soft, fontSize: 11.5)),
      ],
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps({required this.s});

  final Session s;

  @override
  Widget build(BuildContext context) {
    final steps = [
      (Icons.terminal_rounded, s.t('Fungua Winbox, kisha New Terminal')),
      (Icons.content_paste_rounded, s.t('Nakili mstari hapo chini, bandika, bonyeza Enter')),
      (Icons.hourglass_bottom_rounded, s.t('Subiri dakika 1: router itaonekana hewani hapa')),
    ];
    return Glass(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        children: [
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i == steps.length - 1 ? 0 : 12),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(gradient: Brand.grad, shape: BoxShape.circle),
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(color: ink, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(steps[i].$2, style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.3)),
                  ),
                  Icon(steps[i].$1, color: soft, size: 19),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Terminal extends StatelessWidget {
  const _Terminal({required this.command, required this.s});

  final String command;
  final Session s;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF050B1A),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: .1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              children: [
                for (final c in const [Color(0xFFFF5F57), Color(0xFFFFBD2E), Color(0xFF28C840)])
                  Container(
                    width: 10,
                    height: 10,
                    margin: const EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(color: c, shape: BoxShape.circle),
                  ),
                const SizedBox(width: 6),
                const Text(
                  'MikroTik Terminal',
                  style: TextStyle(color: soft, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: SelectableText(
              command,
              maxLines: 4,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5, height: 1.5, color: Color(0xFF9FE8C0)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: GoldButton(
              label: s.t('Nakili mstari'),
              leading: Icons.copy_rounded,
              onTap: () async {
                await Clipboard.setData(ClipboardData(text: command));
                if (context.mounted) showNotice(context, NoticeKind.success, s.t('Imenakiliwa'), message: s.t('Sasa bandika kwenye Terminal ya MikroTik.'));
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Row(
              children: [
                const Icon(Icons.lock_outline_rounded, size: 15, color: soft),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(s.t('Mstari huu ni siri yako: usimpe mtu.'), style: const TextStyle(color: soft, fontSize: 12.5)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.color, required this.label, required this.onTap});

  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Glass(
      onTap: onTap,
      radius: 20,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      child: Column(
        children: [
          IconTile(icon: icon, color: color, size: 44),
          const SizedBox(height: 10),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}
