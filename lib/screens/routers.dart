import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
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
          color: Brand.accent,
          onRefresh: reload,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 120),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              TabHeader(
                title: s.t('Routers'),
                subtitle: routers.isEmpty ? s.t('Maeneo yako ya WiFi') : '${online.length} ${s.t('kati ya')} ${routers.length} ${s.t('ziko hewani')}',
                trailing: GlassIcon(icon: Icons.add_rounded, color: Brand.accent, onTap: () => _add(s)),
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
                      child: _Mini(label: s.t('Leo'), value: number(today), color: Brand.accent),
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
          Text(label, style: TextStyle(color: soft, fontSize: 12)),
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
                      style: headline.copyWith(fontSize: 17, color: Brand.text),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${r['location'] ?? ''}'.isEmpty ? lastSeen(s, r['last_seen_at'] as String?) : '${r['location']}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: soft, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              StatusChip(
                label: online ? s.t('Hewani') : (never ? s.t('Haijaunganishwa') : s.t('Imezimika')),
                color: online ? Brand.green : (never ? Brand.accent : soft),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(color: Brand.well, borderRadius: BorderRadius.circular(16)),
            child: Row(
              children: [
                Icon(Icons.people_alt_rounded, size: 17, color: color),
                const SizedBox(width: 6),
                Text(
                  '${r['clients_online'] ?? 0} ${s.t('wateja')}',
                  style: TextStyle(color: Brand.text, fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const Spacer(),
                Text('${s.t('Leo')} ', style: TextStyle(color: soft, fontSize: 13)),
                Text(tsh(r['today_amount'] as num), style: headline.copyWith(fontSize: 14, color: Brand.text)),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded, color: soft, size: 20),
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

/// Router moja: hali ya sasa, wateja walio online na udhibiti wake (kata, muda wa bure),
/// udhibiti wa router (washa upya, WiFi, jina, kasi), na mstari wa kuiunganisha.
class RouterDetailScreen extends StatefulWidget {
  const RouterDetailScreen({super.key, required this.id});

  final int id;

  @override
  State<RouterDetailScreen> createState() => _RouterDetailScreenState();
}

class _RouterDetailScreenState extends State<RouterDetailScreen> {
  final _loader = GlobalKey<LoaderState<Map<String, dynamic>>>();
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    // Wateja na maagizo yanabadilika haraka: onyesha upya kimya kila sekunde 8 ukurasa ukiwa wazi.
    _poll = Timer.periodic(const Duration(seconds: 8), (_) => _loader.currentState?.reload());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  /// Tuma agizo; data mpya ya router inarudi moja kwa moja.
  Future<bool> _send(Session s, Map<String, dynamic> body, {String? done}) async {
    try {
      await s.api.post('routers/${widget.id}/action/', body);
      HapticFeedback.mediumImpact();
      if (mounted) showNotice(context, NoticeKind.success, done ?? s.t('Agizo limetumwa'), message: s.t('Router itatekeleza ndani ya sekunde chache.'));
      _loader.currentState?.reload();
      return true;
    } catch (e) {
      if (mounted) showNotice(context, NoticeKind.error, s.t('Imeshindikana kutuma agizo'), message: errorText(e));
      return false;
    }
  }

  Future<void> _rotate(Session s) async {
    final ok = await confirmSheet(
      context,
      title: s.t('Badilisha siri ya router?'),
      message: s.t('Mstari wa zamani utaacha kufanya kazi. Utabandika mstari mpya kwenye MikroTik.'),
      confirm: s.t('Ndiyo, badilisha'),
      cancel: s.t('Ghairi'),
      icon: Icons.key_rounded,
      danger: true,
    );
    if (ok) await _send(s, {'action': 'rotate'}, done: s.t('Siri mpya imewekwa'));
  }

  Future<void> _reboot(Session s) async {
    final ok = await confirmSheet(
      context,
      title: s.t('Washa upya router?'),
      message: s.t('Wateja wote watakatika kwa dakika 1 hadi 2, kisha wataunganishwa tena wenyewe.'),
      confirm: s.t('Ndiyo, washa upya'),
      cancel: s.t('Ghairi'),
      icon: Icons.restart_alt_rounded,
    );
    if (ok) await _send(s, {'action': 'reboot'});
  }

  Future<void> _wifi(Session s, bool on) async {
    if (!on) {
      final ok = await confirmSheet(
        context,
        title: s.t('Zima WiFi?'),
        message: s.t('Wateja hawataona WiFi yako mpaka uiwashe tena hapa. Router itaendelea kuwasiliana na mfumo.'),
        confirm: s.t('Ndiyo, zima WiFi'),
        cancel: s.t('Ghairi'),
        icon: Icons.wifi_off_rounded,
        danger: true,
      );
      if (!ok) return;
    }
    await _send(s, {'action': 'wifi', 'on': on}, done: on ? s.t('WiFi inawashwa') : s.t('WiFi inazimwa'));
  }

  Future<void> _rename(Session s, Map r) async {
    final saved = await showGlassSheet<bool>(
      context,
      title: s.t('Badilisha jina'),
      subtitle: s.t('Jina la WiFi likibadilika, simu za wateja zitaona jina jipya ndani ya dakika 1.'),
      builder: (ctx) => _RenameForm(s: s, id: widget.id, r: r),
    );
    if (saved == true) {
      _loader.currentState?.reload();
      if (mounted) showNotice(context, NoticeKind.success, s.t('Imehifadhiwa'));
    }
  }

  Future<void> _speed(Session s, Map r) async {
    final choices = ((r['speed_choices'] as List?) ?? const []).cast<Map>();
    final current = '${r['speed_limit'] ?? ''}';
    final picked = await showGlassSheet<String>(
      context,
      title: s.t('Kasi ya router'),
      subtitle: s.t('Kasi ya juu kwa wateja wote kwa pamoja. Kasi ya kila kifurushi inabaki kama ulivyoweka.'),
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final c in choices)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _OptionRow(
                icon: '${c['value']}'.isEmpty ? Icons.all_inclusive_rounded : Icons.speed_rounded,
                title: '${c['label']}',
                sub: '${c['value']}'.isEmpty ? null : '${c['value']}',
                selected: '${c['value']}' == current,
                onTap: () => Navigator.pop(ctx, '${c['value']}'),
              ),
            ),
        ],
      ),
    );
    if (picked != null && picked != current) await _send(s, {'action': 'speed', 'limit': picked}, done: s.t('Kasi mpya inawekwa'));
  }

  Future<void> _addTime(Session s, Map r, Map c) async {
    final options = ((r['add_time_choices'] as List?) ?? const [1800, 3600, 10800, 86400]).cast<num>();
    final seconds = await showGlassSheet<int>(
      context,
      title: s.t('Mpe muda wa bure'),
      subtitle: '${s.t('Vocha')} ${c['code']} · ${c['package']}',
      builder: (ctx) => Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [for (final o in options) ChoicePill(label: _duration(s, o.toInt()), selected: false, onTap: () => Navigator.pop(ctx, o.toInt()))],
      ),
    );
    if (seconds != null) {
      await _send(s, {'action': 'add_time', 'code': c['code'], 'seconds': seconds}, done: '${s.t('Ameongezewa')} ${_duration(s, seconds)}');
    }
  }

  Future<void> _kick(Session s, Map c) async {
    final choice = await showGlassSheet<String>(
      context,
      title: s.t('Mkate mteja huyu?'),
      subtitle: '${s.t('Vocha')} ${c['code']} · ${c['package']}',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _OptionRow(
            icon: Icons.logout_rounded,
            title: s.t('Mkate sasa tu'),
            sub: s.t('Anaweza kuingia tena kwa vocha yake.'),
            onTap: () => Navigator.pop(ctx, 'kick'),
          ),
          const SizedBox(height: 10),
          _OptionRow(
            icon: Icons.block_rounded,
            color: Brand.red,
            title: s.t('Mkate na umalize vocha'),
            sub: s.t('Vocha inaisha sasa hivi; hawezi kuingia tena.'),
            onTap: () => Navigator.pop(ctx, 'end'),
          ),
          const SizedBox(height: 14),
          GhostButton(label: s.t('Ghairi'), onTap: () => Navigator.pop(ctx)),
        ],
      ),
    );
    if (choice == null) return;
    await _send(s, {'action': 'kick', 'code': c['code'], 'mac': c['mac'], 'end': choice == 'end'}, done: s.t('Mteja anakatwa'));
  }

  Future<void> _freeTime(Session s, Map r) async {
    final created = await showGlassSheet<Map<String, dynamic>>(
      context,
      title: s.t('Toa muda wa bure'),
      subtitle: s.t('Chagua kifurushi. Tutatengeneza vocha moja ya bure ya kumpa mtu.'),
      builder: (ctx) => _FreeVoucherForm(s: s, routerId: widget.id),
    );
    if (created == null || !mounted) return;
    final code = '${(created['codes'] as List).first}';
    HapticFeedback.mediumImpact();
    await showGlassSheet<void>(
      context,
      title: s.t('Vocha ya bure iko tayari'),
      subtitle: '${created['package']} · ${r['name']}',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 22),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Brand.well,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Brand.line),
            ),
            child: SelectableText(code, style: headline.copyWith(fontSize: 34, letterSpacing: 4, color: Brand.text)),
          ),
          const SizedBox(height: 16),
          GoldButton(
            label: s.t('Tuma kwa mteja'),
            leading: Icons.share_rounded,
            onTap: () => SharePlus.instance.share(ShareParams(text: '${s.t('Vocha yako ya WiFi')}: $code (${created['package']})')),
          ),
          const SizedBox(height: 10),
          GhostButton(
            label: s.t('Nakili'),
            icon: Icons.copy_rounded,
            onTap: () async {
              await Clipboard.setData(ClipboardData(text: code));
              if (ctx.mounted) Navigator.pop(ctx);
            },
          ),
        ],
      ),
    );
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
        final clients = ((r['clients'] as List?) ?? const []).cast<Map>();
        final pending = ((r['pending'] as List?) ?? const []).cast<String>();
        final wifiOn = r['wifi_enabled'] != false;
        final speed = '${r['speed_limit'] ?? ''}';
        final version = '${r['routeros_version'] ?? ''}'.split(' ').first;
        return SubPage(
          title: '${r['name']}',
          subtitle: [
            online ? s.t('Hewani') : (never ? s.t('Bado haijaunganishwa') : lastSeen(s, r['last_seen_at'] as String?)),
            if ('${r['location'] ?? ''}'.isNotEmpty) '${r['location']}',
            if (version.isNotEmpty) 'RouterOS $version',
          ].join(' · '),
          action: GlassIcon(icon: Icons.edit_outlined, onTap: () => _rename(s, r)),
          child: Stack(
            children: [
              RefreshIndicator(
                color: Brand.accent,
                onRefresh: reload,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 120),
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    if (online) _LiveCard(s: s, r: r, clients: clients.length) else _StatusHero(online: online, never: never, r: r, s: s),
                    if (pending.isNotEmpty) ...[const SizedBox(height: 12), _PendingBar(s: s, pending: pending, online: online)],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _Control(icon: Icons.restart_alt_rounded, label: s.t('Washa upya'), onTap: () => _reboot(s)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _Control(
                            icon: wifiOn ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                            label: wifiOn ? s.t('Zima WiFi') : s.t('Washa WiFi'),
                            color: wifiOn ? null : Brand.red,
                            active: !wifiOn,
                            onTap: () => _wifi(s, !wifiOn),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _Control(icon: Icons.drive_file_rename_outline_rounded, label: s.t('Jina'), onTap: () => _rename(s, r)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _Control(
                            icon: Icons.speed_rounded,
                            label: speed.isEmpty ? s.t('Kasi') : speed.split('/').last.replaceAll('M', ' Mbps'),
                            active: speed.isNotEmpty,
                            onTap: () => _speed(s, r),
                          ),
                        ),
                      ],
                    ),
                    if (online) ...[
                      Label(
                        s.t('Walio online sasa'),
                        trailing: Text(
                          '${clients.length}',
                          style: TextStyle(color: Brand.muted, fontWeight: FontWeight.w700),
                        ),
                      ),
                      if (clients.isEmpty)
                        Glass(
                          child: Row(
                            children: [
                              IconTile(icon: Icons.person_off_outlined, color: Brand.muted, size: 40),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(s.t('Hakuna mteja wa vocha aliyeunganishwa sasa hivi.'), style: TextStyle(color: Brand.text2, fontSize: 13.5)),
                              ),
                            ],
                          ),
                        )
                      else
                        Glass(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                          child: Column(
                            children: [
                              for (var i = 0; i < clients.length; i++)
                                _ClientRow(
                                  s: s,
                                  c: clients[i],
                                  last: i == clients.length - 1,
                                  onAddTime: () => _addTime(s, r, clients[i]),
                                  onKick: () => _kick(s, clients[i]),
                                ),
                            ],
                          ),
                        ),
                    ],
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
                    Label(s.t('Zaidi')),
                    Glass(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                      child: Column(
                        children: [
                          _MoreRow(
                            icon: Icons.sync_rounded,
                            color: Brand.green,
                            title: s.t('Tuma usanidi'),
                            sub: s.t('Weka upya usanidi wa JamiiLite kwenye router'),
                            onTap: () => _send(s, {'action': 'reapply'}),
                          ),
                          if ('${r['portal_url'] ?? ''}'.isNotEmpty)
                            _MoreRow(
                              icon: Icons.language_rounded,
                              color: Brand.accent,
                              title: s.t('Ona kama mteja'),
                              sub: s.t('Vifurushi na malipo kama wateja wanavyoviona'),
                              onTap: () => launchUrl(Uri.parse('${r['portal_url']}'), mode: LaunchMode.externalApplication),
                            ),
                          _MoreRow(
                            icon: Icons.key_rounded,
                            color: Brand.red,
                            title: s.t('Badilisha siri'),
                            sub: s.t('Mstari wa zamani ukivuja'),
                            onTap: () => _rotate(s),
                            last: true,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 18,
                right: 18,
                bottom: 0,
                child: SafeArea(
                  minimum: const EdgeInsets.only(bottom: 16),
                  child: GoldButton(label: s.t('Toa muda wa bure'), leading: Icons.add_rounded, onTap: () => _freeTime(s, r)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Muda kwa maneno: "saa 3" / "3 h", "siku 1" / "1 day".
String _duration(Session s, int seconds) {
  final en = s.lang == 'en';
  if (seconds % 86400 == 0) {
    final d = seconds ~/ 86400;
    return en ? '$d ${d == 1 ? 'day' : 'days'}' : 'siku $d';
  }
  if (seconds % 3600 == 0) {
    final h = seconds ~/ 3600;
    return en ? '$h ${h == 1 ? 'hour' : 'hours'}' : 'saa $h';
  }
  final m = seconds ~/ 60;
  return en ? '$m min' : 'dakika $m';
}

/// Muda uliobaki kwa ufupi: "dk 12", "saa 3 dk 20", "siku 2".
String _left(Session s, num seconds) {
  final en = s.lang == 'en';
  final m = (seconds / 60).floor();
  if (m < 60) return en ? '$m min' : 'dk $m';
  final h = m ~/ 60;
  final rest = m % 60;
  if (h < 48) return en ? '${h}h${rest > 0 ? ' ${rest}m' : ''}' : 'saa $h${rest > 0 ? ' dk $rest' : ''}';
  return en ? '${h ~/ 24} days' : 'siku ${h ~/ 24}';
}

String _mb(num bytes) => bytes >= 1e9 ? '${(bytes / 1e9).toStringAsFixed(1)} GB' : '${(bytes / 1e6).toStringAsFixed(bytes >= 1e8 ? 0 : 1)} MB';

/// Kadi ya hali ya router iliyo hewani: wateja, mapato ya leo, muda iliowaka, WiFi.
class _LiveCard extends StatelessWidget {
  const _LiveCard({required this.s, required this.r, required this.clients});

  final Session s;
  final Map r;
  final int clients;

  @override
  Widget build(BuildContext context) {
    final uptime = '${r['uptime'] ?? ''}';
    final wifi = '${r['wifi_name'] ?? ''}';
    return Glass(
      padding: const EdgeInsets.all(18),
      radius: 26,
      glow: Brand.accent,
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.t('WATEJA ONLINE'),
                      style: TextStyle(color: Brand.muted, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.4),
                    ),
                    const SizedBox(height: 2),
                    Text('${r['clients_online'] ?? clients}', style: headline.copyWith(fontSize: 44, color: Brand.accent, height: 1.1)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    s.t('LEO'),
                    style: TextStyle(color: Brand.muted, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.4),
                  ),
                  const SizedBox(height: 2),
                  Text(_k(r['today_amount'] as num? ?? 0), style: headline.copyWith(fontSize: 44, color: Brand.violet, height: 1.1)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _Chip(icon: Icons.timer_outlined, text: uptime.isEmpty ? '–' : _uptime(uptime)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Chip(icon: r['wifi_enabled'] == false ? Icons.wifi_off_rounded : Icons.wifi_rounded, text: wifi.isEmpty ? s.t('WiFi ya router') : wifi),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _k(num v) => v >= 1000000 ? '${(v / 1000000).toStringAsFixed(1)}M' : (v >= 1000 ? '${(v / 1000).toStringAsFixed(v >= 10000 ? 0 : 1)}k' : '$v');

  /// "6d04:12:33" / "1w2d03:00:00" ya RouterOS -> "6d 4h".
  static String _uptime(String raw) {
    final w = RegExp(r'(\d+)w').firstMatch(raw)?.group(1);
    final d = RegExp(r'(\d+)d').firstMatch(raw)?.group(1);
    final hms = RegExp(r'(\d+):(\d+):(\d+)').firstMatch(raw);
    final days = (int.tryParse(w ?? '0') ?? 0) * 7 + (int.tryParse(d ?? '0') ?? 0);
    final h = int.tryParse(hms?.group(1) ?? '') ?? int.tryParse(RegExp(r'(\d+)h').firstMatch(raw)?.group(1) ?? '0') ?? 0;
    final m = int.tryParse(hms?.group(2) ?? '') ?? int.tryParse(RegExp(r'(\d+)m').firstMatch(raw)?.group(1) ?? '0') ?? 0;
    if (days > 0) return 'Uptime ${days}d ${h}h';
    if (h > 0) return 'Uptime ${h}h ${m}m';
    return 'Uptime ${m}m';
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Brand.line),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 15, color: Brand.text2),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Brand.text, fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kitufe cha udhibiti (washa upya, WiFi, jina, kasi).
class _Control extends StatelessWidget {
  const _Control({required this.icon, required this.label, required this.onTap, this.color, this.active = false});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final c = color ?? (active ? Brand.accent : Brand.text);
    return Glass(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      radius: 20,
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 14),
      child: Column(
        children: [
          Icon(icon, color: c, size: 24),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: active ? c : Brand.text2, fontWeight: FontWeight.w600, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

/// Maagizo yanayosubiri router (yanaondoka router ikiyapokea).
class _PendingBar extends StatelessWidget {
  const _PendingBar({required this.s, required this.pending, required this.online});

  final Session s;
  final List<String> pending;
  final bool online;

  @override
  Widget build(BuildContext context) {
    final names = {
      'reboot': s.t('Washa upya'),
      'reapply_setup': s.t('Tuma usanidi'),
      'kick': s.t('Kata mteja'),
      'add_time': s.t('Muda wa bure'),
      'wifi': 'WiFi',
      'speed': s.t('Kasi'),
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Brand.accent.withValues(alpha: Brand.dark ? .1 : .07),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Brand.accent.withValues(alpha: .3)),
      ),
      child: Row(
        children: [
          SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2, color: Brand.accent)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '${online ? s.t('Inatekelezwa') : s.t('Inasubiri router iwe hewani')}: ${pending.map((p) => names[p] ?? p).toSet().join(', ')}',
              style: TextStyle(color: Brand.text, fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// Mteja mmoja aliye online: vocha, kifurushi, muda uliobaki, data, na hatua.
class _ClientRow extends StatelessWidget {
  const _ClientRow({required this.s, required this.c, required this.onAddTime, required this.onKick, this.last = false});

  final Session s;
  final Map c;
  final VoidCallback onAddTime;
  final VoidCallback onKick;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final left = (c['seconds_left'] as num?) ?? 0;
    final low = left < 15 * 60;
    final used = ((c['down'] as num?) ?? 0) + ((c['up'] as num?) ?? 0);
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 12, 8, 12),
      decoration: BoxDecoration(
        border: last ? null : Border(bottom: BorderSide(color: Brand.line)),
      ),
      child: Row(
        children: [
          IconTile(icon: Icons.smartphone_rounded, color: low ? Brand.red : Brand.accent, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${c['code']}',
                  style: TextStyle(color: Brand.text, fontWeight: FontWeight.w700, fontSize: 14.5, letterSpacing: .6),
                ),
                const SizedBox(height: 2),
                Text(
                  '${c['package']} · ${_left(s, left)} ${s.t('zimebaki')}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: low ? Brand.red : Brand.muted, fontSize: 12),
                ),
                if (used > 0) Text(_mb(used), style: TextStyle(color: Brand.muted, fontSize: 11.5)),
              ],
            ),
          ),
          _SmallPill(label: '+${s.t('Muda')}', onTap: onAddTime),
          const SizedBox(width: 6),
          _SmallPill(label: s.t('Kata'), color: Brand.red, onTap: onKick),
        ],
      ),
    );
  }
}

class _SmallPill extends StatelessWidget {
  const _SmallPill({required this.label, required this.onTap, this.color});

  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Brand.text;
    return Material(
      color: color == null ? Brand.card : c.withValues(alpha: .08),
      shape: StadiumBorder(side: BorderSide(color: color == null ? Brand.line : c.withValues(alpha: .4))),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(
            label,
            style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 12.5),
          ),
        ),
      ),
    );
  }
}

/// Chaguo kwenye karatasi ya chini (kasi, aina ya kukata).
class _OptionRow extends StatelessWidget {
  const _OptionRow({required this.icon, required this.title, required this.onTap, this.sub, this.selected = false, this.color});

  final IconData icon;
  final String title;
  final String? sub;
  final bool selected;
  final Color? color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Brand.accent;
    return Material(
      color: selected ? c.withValues(alpha: .08) : Brand.well,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: selected ? c : Brand.line, width: selected ? 1.5 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              IconTile(icon: icon, color: c, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(color: Brand.text, fontWeight: FontWeight.w700, fontSize: 14.5),
                    ),
                    if (sub != null) Text(sub!, style: TextStyle(color: Brand.muted, fontSize: 12.5)),
                  ],
                ),
              ),
              if (selected) Icon(Icons.check_circle_rounded, color: c),
            ],
          ),
        ),
      ),
    );
  }
}

class _MoreRow extends StatelessWidget {
  const _MoreRow({required this.icon, required this.color, required this.title, required this.sub, required this.onTap, this.last = false});

  final IconData icon;
  final Color color;
  final String title;
  final String sub;
  final VoidCallback onTap;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
        decoration: BoxDecoration(
          border: last ? null : Border(bottom: BorderSide(color: Brand.line)),
        ),
        child: Row(
          children: [
            IconTile(icon: icon, color: color, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(color: Brand.text, fontWeight: FontWeight.w700, fontSize: 14.5),
                  ),
                  Text(sub, style: TextStyle(color: Brand.muted, fontSize: 12.5)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: Brand.muted),
          ],
        ),
      ),
    );
  }
}

class _RenameForm extends StatefulWidget {
  const _RenameForm({required this.s, required this.id, required this.r});

  final Session s;
  final int id;
  final Map r;

  @override
  State<_RenameForm> createState() => _RenameFormState();
}

class _RenameFormState extends State<_RenameForm> {
  late final _name = TextEditingController(text: '${widget.r['name'] ?? ''}');
  late final _location = TextEditingController(text: '${widget.r['location'] ?? ''}');
  late final _wifi = TextEditingController(text: '${widget.r['wifi_name'] ?? ''}');
  bool _busy = false;
  Map<String, String> _errors = {};

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _errors = {};
    });
    try {
      await widget.s.api.patch('routers/${widget.id}/', {'name': _name.text.trim(), 'location': _location.text.trim(), 'wifi_name': _wifi.text.trim()});
      if (mounted) Navigator.of(context).pop(true);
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
        AppField(controller: _name, label: s.t('Jina la eneo'), icon: Icons.storefront_rounded, error: _errors['name']),
        const SizedBox(height: 14),
        AppField(controller: _location, label: s.t('Mahali (si lazima)'), icon: Icons.place_outlined, error: _errors['location']),
        const SizedBox(height: 14),
        AppField(controller: _wifi, label: s.t('Jina la WiFi'), hint: 'JamiiTek WiFi', icon: Icons.wifi_rounded, error: _errors['wifi_name']),
        if (_errors['detail'] != null) ...[const SizedBox(height: 14), Notice(kind: NoticeKind.error, title: _errors['detail']!)],
        const SizedBox(height: 20),
        GoldButton(label: s.t('Hifadhi'), busy: _busy, onTap: _save, icon: Icons.check_rounded),
      ],
    );
  }
}

/// Vocha moja ya bure kwa router hii (inatumia vocha za mkono za backend).
class _FreeVoucherForm extends StatefulWidget {
  const _FreeVoucherForm({required this.s, required this.routerId});

  final Session s;
  final int routerId;

  @override
  State<_FreeVoucherForm> createState() => _FreeVoucherFormState();
}

class _FreeVoucherFormState extends State<_FreeVoucherForm> {
  List<Map>? _packages;
  int? _package;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.s.api
        .get('packages/')
        .then((d) {
          if (!mounted) return;
          final list = ((d['results'] as List?) ?? const []).cast<Map>().where((p) => p['is_active'] != false).toList();
          setState(() {
            _packages = list;
            _package = list.isEmpty ? null : list.first['id'] as int;
          });
        })
        .catchError((Object e) {
          if (mounted) setState(() => _error = errorText(e));
        });
  }

  Future<void> _create() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final data = await widget.s.api.post('vouchers/', {'package': _package, 'router': widget.routerId, 'count': 1});
      if (mounted) Navigator.of(context).pop(data);
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final packages = _packages;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (packages == null && _error == null)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator(color: Brand.accent)),
          )
        else if (packages != null && packages.isEmpty)
          Notice(kind: NoticeKind.info, title: s.t('Bado huna vifurushi'), message: s.t('Ongeza kifurushi kwanza kwenye Zaidi › Vifurushi.'))
        else if (packages != null)
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final p in packages)
                ChoicePill(
                  label: '${p['name']}',
                  sub: '${p['duration_label']}',
                  selected: p['id'] == _package,
                  onTap: () => setState(() => _package = p['id'] as int),
                ),
            ],
          ),
        if (_error != null) ...[const SizedBox(height: 14), Notice(kind: NoticeKind.error, title: _error!)],
        const SizedBox(height: 20),
        GoldButton(label: s.t('Tengeneza vocha ya bure'), leading: Icons.card_giftcard_rounded, busy: _busy, onTap: _package == null ? null : _create),
      ],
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
    final color = widget.online ? Brand.green : (widget.never ? Brand.accent : Brand.red);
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
                    Text(title, style: headline.copyWith(fontSize: 19, color: Brand.text)),
                    const SizedBox(height: 3),
                    Text(text, style: TextStyle(color: soft, fontSize: 13, height: 1.35)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _Stat(label: s.t('Mapato leo'), value: tsh(widget.r['today_amount'] as num), color: Brand.accent),
              ),
              Container(width: 1, height: 34, color: Brand.fg.withValues(alpha: .08)),
              Expanded(
                child: _Stat(label: s.t('Wateja'), value: '${widget.r['clients_online'] ?? 0}', color: Brand.cyan),
              ),
              Container(width: 1, height: 34, color: Brand.fg.withValues(alpha: .08)),
              Expanded(
                child: _Stat(
                  label: 'RouterOS',
                  value: '${widget.r['routeros_version'] ?? '–'}'.isEmpty ? '–' : '${widget.r['routeros_version'] ?? '–'}',
                  color: Brand.text,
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
        Text(label, style: TextStyle(color: soft, fontSize: 11.5)),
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
                    decoration: BoxDecoration(color: Brand.pill, shape: BoxShape.circle),
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(color: Brand.onPill, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(steps[i].$2, style: TextStyle(color: Brand.text, fontSize: 14, height: 1.3)),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Terminal ni nyeusi kila mara (kama ya MikroTik), kwa mwonekano wowote.
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF070A10),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Brand.line),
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
                      style: TextStyle(color: Color(0xFF7D8696), fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: SelectableText(
                  command,
                  maxLines: 4,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5, height: 1.5, color: Color(0xFF9FE8C0)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        GhostButton(
          label: s.t('Nakili mstari'),
          icon: Icons.copy_rounded,
          onTap: () async {
            await Clipboard.setData(ClipboardData(text: command));
            if (context.mounted) showNotice(context, NoticeKind.success, s.t('Imenakiliwa'), message: s.t('Sasa bandika kwenye Terminal ya MikroTik.'));
          },
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
          child: Row(
            children: [
              Icon(Icons.lock_outline_rounded, size: 15, color: soft),
              const SizedBox(width: 6),
              Expanded(
                child: Text(s.t('Mstari huu ni siri yako: usimpe mtu.'), style: TextStyle(color: soft, fontSize: 12.5)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
