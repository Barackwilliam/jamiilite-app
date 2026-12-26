import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/kit.dart';
import '../widgets/ui.dart';
import 'events.dart';

/// Hali ya kidonge cha juu: data ya kweli, mfano, au mtandao umekatika.
enum LiveStatus { live, demo, offline }

/// Kichupo cha ⚡: "Mtandao" (ramani live, kama dashboard) na "Matukio" (historia).
class LiveTab extends StatefulWidget {
  const LiveTab({super.key, required this.active});

  /// Kichupo kinaonekana: ramani inauliza server tu ikiwa kweli.
  final bool active;

  @override
  State<LiveTab> createState() => _LiveTabState();
}

class _LiveTabState extends State<LiveTab> {
  int _view = 0;
  final _status = ValueNotifier(LiveStatus.live);

  @override
  void dispose() {
    _status.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(s.t('Live'), style: headline.copyWith(fontSize: 26, color: Brand.text)),
              ),
              ValueListenableBuilder(
                valueListenable: _status,
                builder: (_, status, _) => switch (status) {
                  LiveStatus.live => LivePill(label: s.t('LIVE')),
                  LiveStatus.demo => LivePill(label: s.t('MFANO'), color: Brand.gold),
                  LiveStatus.offline => LivePill(label: s.t('Hakuna mtandao'), color: Brand.red),
                },
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
          child: Segmented(items: [s.t('Mtandao'), s.t('Matukio')], index: _view, onChanged: (i) => setState(() => _view = i)),
        ),
        Expanded(
          child: IndexedStack(
            index: _view,
            children: [
              NetworkView(active: widget.active && _view == 0, status: _status),
              const EventsScreen(embedded: true),
            ],
          ),
        ),
      ],
    );
  }
}

// --- Data ---------------------------------------------------------------------

class LiveEvent {
  LiveEvent({
    required this.id,
    required this.kind,
    required this.label,
    required this.router,
    required this.routerName,
    this.device = '',
    this.detail = '',
    this.amount,
    required this.at,
  });

  factory LiveEvent.fromJson(Map<String, dynamic> j) => LiveEvent(
    id: '${j['id']}',
    kind: '${j['kind']}',
    label: '${j['label']}',
    router: '${j['router']}',
    routerName: '${j['router_name'] ?? ''}',
    device: '${j['device'] ?? ''}',
    detail: '${j['detail'] ?? ''}',
    amount: j['amount'] as num?,
    at: DateTime.fromMillisecondsSinceEpoch((j['at'] as num).toInt()),
  );

  final String id;
  final String kind;
  final String label;
  final String router;
  final String routerName;
  final String device;
  final String detail;
  final num? amount;
  final DateTime at;
}

class LiveRouter {
  LiveRouter({required this.id, required this.name, required this.online, required this.clients, this.seen});

  factory LiveRouter.fromJson(Map<String, dynamic> j) => LiveRouter(
    id: '${j['id']}',
    name: '${j['name']}',
    online: j['online'] == true,
    clients: (j['clients'] as num?)?.toInt() ?? 0,
    seen: (j['seen'] as num?)?.toInt(),
  );

  final String id;
  final String name;
  bool online;
  int clients;
  int? seen;
}

/// Njia ya packet ya kila aina ya tukio (kama `ui/static/ui/live.js` ya dashboard).
class _Kind {
  const _Kind(this.hops, this.tone, {this.reply, this.shape = _Shape.dot, this.size = 6, this.coin = false});

  final List<String> hops;
  final _Tone tone;
  final _Tone? reply;
  final _Shape shape;
  final double size;
  final bool coin;
}

enum _Shape { dot, diamond, ring }

enum _Tone { request, good, bad, pay, acct, muted }

const _kinds = <String, _Kind>{
  'auth_accept': _Kind(['phone', 'router', 'cloud'], _Tone.request, reply: _Tone.good),
  'auth_reject': _Kind(['phone', 'router', 'cloud'], _Tone.request, reply: _Tone.bad),
  'acct_start': _Kind(['router', 'cloud'], _Tone.acct, size: 4.5),
  'acct_update': _Kind(['router', 'cloud'], _Tone.acct, size: 4.5),
  'acct_stop': _Kind(['router', 'cloud'], _Tone.muted, size: 4.5),
  'payment_started': _Kind(['phone', 'router', 'cloud', 'gateway'], _Tone.pay, shape: _Shape.diamond),
  'payment_paid': _Kind(['gateway', 'cloud', 'router'], _Tone.pay, shape: _Shape.diamond, coin: true),
  'payment_failed': _Kind(['gateway', 'cloud'], _Tone.bad, shape: _Shape.ring),
  'command': _Kind(['cloud', 'router'], _Tone.request),
  'checkin': _Kind(['router', 'cloud'], _Tone.muted, size: 2.5, reply: _Tone.muted),
};

Color _color(_Tone t) => switch (t) {
  _Tone.request => Brand.cyan,
  _Tone.good => Brand.green,
  _Tone.bad => Brand.red,
  _Tone.pay => const Color(0xFFF5A623),
  _Tone.acct => Brand.violet,
  _Tone.muted => Brand.muted,
};

/// Rangi na ikoni ya tukio kwenye orodha.
(Color, IconData) _eventStyle(String kind) => switch (kind) {
  'auth_accept' => (Brand.green, Icons.login_rounded),
  'auth_reject' => (Brand.red, Icons.block_rounded),
  'acct_start' => (Brand.cyan, Icons.wifi_rounded),
  'acct_update' => (Brand.violet, Icons.swap_vert_rounded),
  'acct_stop' => (Brand.muted, Icons.logout_rounded),
  'payment_started' => (const Color(0xFFF5A623), Icons.phone_android_rounded),
  'payment_paid' => (Brand.green, Icons.payments_rounded),
  'payment_failed' => (Brand.red, Icons.money_off_rounded),
  _ => (Brand.cyan, Icons.settings_remote_rounded),
};

class _Packet {
  _Packet(this.router, this.hops, this.kind, this.tone, this.start, {this.then});

  final String router;
  final List<String> hops;
  final _Kind kind;
  final _Tone tone;
  final int start;
  final VoidCallback? then;
}

class _Floater {
  _Floater(this.router, this.text, this.start);

  final String router;
  final String text;
  final int start;
}

const _pollEvery = Duration(seconds: 3);
const _speed = 0.16; // px kwa ms
const _maxLog = 40;
const _maxRouters = 3;

// --- Skrini ya mtandao --------------------------------------------------------

class NetworkView extends StatefulWidget {
  const NetworkView({super.key, required this.active, required this.status});

  final bool active;
  final ValueNotifier<LiveStatus> status;

  @override
  State<NetworkView> createState() => _NetworkViewState();
}

class _NetworkViewState extends State<NetworkView> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _frame = ValueNotifier(0);
  late final _ticker = createTicker((_) => _tick());
  final _rand = math.Random();

  List<LiveRouter> _routers = [];
  final List<LiveEvent> _log = [];
  final List<_Packet> _packets = [];
  final List<_Floater> _floaters = [];
  final List<int> _recent = []; // muda wa matukio ya dakika iliyopita
  Map<String, dynamic> _stats = const {};
  String? _gateway; // jina kutoka backend ("Bank"/"Benki"); kabla ya hapo neno la app
  int? _cursor;
  bool _loaded = false;
  bool _demo = false;
  bool _foreground = true;
  int _failures = 0;
  int _demoSeq = 0;
  Timer? _poller;
  Timer? _demoTimer;

  bool get _running => widget.active && _foreground;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_running) _poll();
  }

  @override
  void didUpdateWidget(NetworkView old) {
    super.didUpdateWidget(old);
    if (old.active != widget.active) _resume();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _resume();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _poller?.cancel();
    _demoTimer?.cancel();
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  /// Anza au simamisha kuuliza server na mfano, kulingana na kama skrini inaonekana.
  void _resume() {
    _poller?.cancel();
    _demoTimer?.cancel();
    if (!_running) return;
    if (_demo) {
      _demoLoop();
    } else {
      _poll();
    }
  }

  void _setStatus(LiveStatus s) {
    if (widget.status.value != s) widget.status.value = s;
  }

  Future<void> _poll() async {
    _poller?.cancel();
    if (!_running || _demo) return;
    final s = AppScope.of(context);
    try {
      final data = await s.api.get('live/', _cursor == null ? null : {'since': '$_cursor'});
      if (!mounted || _demo) return;
      _failures = 0;
      _apply(data);
    } catch (_) {
      _failures++;
      if (_failures >= 2) _setStatus(LiveStatus.offline);
    }
    if (!mounted || !_running || _demo) return;
    final wait = _failures == 0 ? _pollEvery : Duration(milliseconds: math.min(30000, _pollEvery.inMilliseconds * (1 + _failures)));
    _poller = Timer(wait, _poll);
  }

  void _apply(Map<String, dynamic> data) {
    final first = !_loaded;
    final before = {for (final r in _routers) r.id: r.seen};
    final routers = [for (final r in (data['routers'] as List? ?? const [])) LiveRouter.fromJson(r as Map<String, dynamic>)];
    final events = [for (final e in (data['events'] as List? ?? const [])) LiveEvent.fromJson(e as Map<String, dynamic>)];
    setState(() {
      _loaded = true;
      _routers = routers;
      _stats = Map<String, dynamic>.from(data['stats'] as Map? ?? const {});
      _gateway = data['gateway'] as String?;
      _cursor = (data['cursor'] as num?)?.toInt() ?? _cursor;
      if (data['backfill'] == true) {
        _log
          ..clear()
          ..insertAll(0, events.reversed);
      }
    });
    _setStatus(LiveStatus.live);
    if (first && (data['router_total'] as num? ?? 0) == 0) {
      _setDemo(true);
      return;
    }
    if (data['backfill'] == true) return;
    // Router imeripoti tena tangu tulipoangalia: packet ndogo ya check-in.
    for (final r in routers) {
      final was = before[r.id];
      if (was != null && r.seen != null && r.seen != was) _send('checkin', r.id);
    }
    final gap = events.isEmpty ? 0 : math.min(600, _pollEvery.inMilliseconds ~/ events.length);
    for (var i = 0; i < events.length; i++) {
      Timer(Duration(milliseconds: i * gap), () {
        if (mounted && !_demo) _play(events[i]);
      });
    }
  }

  void _play(LiveEvent e) {
    setState(() {
      _log.insert(0, e);
      if (_log.length > _maxLog) _log.removeLast();
    });
    _send(e.kind, e.router, amount: e.amount);
  }

  int get _now => DateTime.now().millisecondsSinceEpoch;

  void _send(String kindName, String router, {num? amount}) {
    final kind = _kinds[kindName] ?? _kinds['command']!;
    final now = _now;
    if (kindName != 'checkin') {
      _recent.add(now);
      _recent.removeWhere((t) => now - t > 60000);
    }
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    if (!_routers.any((r) => r.id == router)) return; // router haiko kwenye ramani
    _packets.add(
      _Packet(
        router,
        kind.hops,
        kind,
        kind.tone,
        now,
        then: () {
          if (kind.reply != null) {
            _packets.add(_Packet(router, kind.hops.reversed.toList(), kind, kind.reply!, _now));
          }
          if (kind.coin && amount != null) _floaters.add(_Floater(router, '+${tsh(amount)}', _now));
        },
      ),
    );
    if (!_ticker.isActive) _ticker.start();
  }

  void _tick() {
    final now = _now;
    final done = <_Packet>[];
    for (final p in _packets) {
      final length = _MapLayout.lastLength(p);
      if (length != null && (now - p.start) * _speed >= length) done.add(p);
    }
    for (final p in done) {
      _packets.remove(p);
      p.then?.call();
    }
    _floaters.removeWhere((f) => now - f.start > 1600);
    _frame.value++;
    if (_packets.isEmpty && _floaters.isEmpty) _ticker.stop();
  }

  // --- Mfano -------------------------------------------------------------------

  void _setDemo(bool on) {
    final s = AppScope.of(context);
    _demoTimer?.cancel();
    _poller?.cancel();
    _packets.clear();
    _floaters.clear();
    setState(() {
      _demo = on;
      _log.clear();
      _recent.clear();
      if (on) {
        final names = _routers.isNotEmpty ? _routers.map((r) => r.name).toList() : [s.t('Duka la Kati'), s.t('Kibanda cha Stendi'), s.t('Saluni ya Mama Asha')];
        _routers = [
          for (var i = 0; i < math.min(names.length, _maxRouters); i++)
            LiveRouter(id: 'demo$i', name: names[i], online: true, clients: 2 + (i * 3) % 5, seen: _now),
        ];
        _gateway = s.t('Benki (mfano)');
        _stats = {'today_amount': 18500, 'today_count': 21, 'accepts': 34, 'rejects': 2};
      } else {
        _routers = [];
        _stats = const {};
        _cursor = null;
        _loaded = false;
      }
    });
    _setStatus(on ? LiveStatus.demo : LiveStatus.live);
    _resume();
  }

  void _demoLoop() {
    if (!_demo || !_running) return;
    _demoEvent();
    _demoTimer = Timer(Duration(milliseconds: 700 + _rand.nextInt(1600)), _demoLoop);
  }

  void _demoEvent() {
    final s = AppScope.of(context);
    if (_routers.isEmpty) return;
    final router = _routers[_rand.nextInt(_routers.length)];
    String hex() => _rand.nextInt(256).toRadixString(16).padLeft(2, '0').toUpperCase();
    final device = '…${hex()}:${hex()}';
    final packages = [(s.t('Saa 1'), 500), (s.t('Siku 1'), 1000), (s.t('Wiki'), 5000)];
    final pkg = packages[_rand.nextInt(packages.length)];
    String code() => List.generate(4, (_) => 'ABCDEFGHJKMNPQRSTUVWXYZ23456789'[_rand.nextInt(31)]).join();
    LiveEvent make(String kind, String label, String detail, [num? amount]) => LiveEvent(
      id: 'd${_demoSeq++}',
      kind: kind,
      label: label,
      router: router.id,
      routerName: router.name,
      device: device,
      detail: detail,
      amount: amount,
      at: DateTime.now(),
    );
    final roll = _rand.nextDouble();
    if (roll < .22) {
      // Mteja ananunua: ombi la malipo, analipa, kisha anaingia mwenyewe.
      _play(make('payment_started', s.t('Ombi la malipo'), '${pkg.$1} · 0712…${100 + _rand.nextInt(899)}', pkg.$2));
      Timer(const Duration(milliseconds: 2600), () {
        if (!mounted || !_demo) return;
        _stats = {..._stats, 'today_amount': (_stats['today_amount'] as num) + pkg.$2, 'today_count': (_stats['today_count'] as num) + 1};
        _play(make('payment_paid', s.t('Amelipa'), pkg.$1, pkg.$2));
        Timer(const Duration(milliseconds: 1800), () {
          if (!mounted || !_demo) return;
          router.clients++;
          _stats = {..._stats, 'accepts': (_stats['accepts'] as num) + 1};
          _play(make('auth_accept', s.t('Ameingia'), '${pkg.$1} · ${s.t('vocha')} ${code()}…'));
        });
      });
    } else if (roll < .62) {
      final down = _rand.nextDouble() * 180;
      _play(make('acct_update', s.t('Matumizi'), '↓ ${down.toStringAsFixed(1)} MB · ↑ ${(down / 9).toStringAsFixed(1)} MB'));
    } else if (roll < .8) {
      _stats = {..._stats, 'accepts': (_stats['accepts'] as num) + 1};
      _play(make('auth_accept', s.t('Ameingia'), '${pkg.$1} · ${s.t('vocha')} ${code()}…'));
    } else if (roll < .88) {
      _stats = {..._stats, 'rejects': (_stats['rejects'] as num) + 1};
      _play(make('auth_reject', s.t('Amekataliwa'), [s.t('Vocha si sahihi'), s.t('Muda wa vocha umeisha')][_rand.nextInt(2)]));
    } else if (roll < .95) {
      router.clients = math.max(0, router.clients - 1);
      _play(make('acct_stop', s.t('Ametoka'), '↓ ${(_rand.nextDouble() * 400).toStringAsFixed(1)} MB'));
    } else {
      router.seen = _now;
      _send('checkin', router.id);
    }
  }

  // --- UI ----------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final now = _now;
    _recent.removeWhere((t) => now - t > 60000);
    final clients = _routers.where((r) => r.online).fold<int>(0, (a, r) => a + r.clients);
    final amount = (_stats['today_amount'] as num?) ?? 0;
    final count = (_stats['today_count'] as num?) ?? 0;
    return RefreshIndicator(
      onRefresh: () async {
        if (_demo) return;
        _cursor = null;
        _loaded = false;
        await _poll();
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 110),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Glass(
            glow: const Color(0xFFF5A623),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.t('Mapato ya leo'),
                        style: TextStyle(color: Brand.text2, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 6),
                      CountUp(
                        value: amount,
                        prefix: 'Tsh ',
                        style: headline.copyWith(fontSize: 32, color: const Color(0xFFF5A623)),
                      ),
                    ],
                  ),
                ),
                StatusChip(label: '$count ${s.t('mauzo')}', color: Brand.green, dot: false),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _Stat(icon: Icons.people_alt_rounded, color: Brand.green, label: s.t('Wateja online'), value: clients),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Stat(icon: Icons.check_rounded, color: Brand.cyan, label: s.t('Walioingia leo'), value: (_stats['accepts'] as num?) ?? 0),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _Stat(icon: Icons.warning_amber_rounded, color: Brand.red, label: s.t('Waliokataliwa leo'), value: (_stats['rejects'] as num?) ?? 0),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Stat(icon: Icons.monitor_heart_outlined, color: Brand.gold, label: s.t('Packets dakika hii'), value: _recent.length),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Glass(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(s.t('Ramani ya mtandao'), style: headline.copyWith(fontSize: 18, color: Brand.text)),
                    ),
                    GestureDetector(
                      onTap: () => _setDemo(!_demo),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(99),
                          color: _demo ? Brand.gold.withValues(alpha: .14) : Colors.transparent,
                          border: Border.all(color: _demo ? Brand.gold.withValues(alpha: .5) : Brand.line),
                        ),
                        child: Text(
                          _demo ? s.t('Zima mfano') : s.t('Onyesha mfano'),
                          style: TextStyle(color: _demo ? Brand.gold : Brand.text, fontWeight: FontWeight.w700, fontSize: 12.5),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_demo) ...[const SizedBox(height: 8), Text(s.t('Huu ni mfano: matukio si ya kweli.'), style: TextStyle(color: Brand.gold, fontSize: 12.5))],
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    color: Brand.well,
                    height: 400,
                    child: !_loaded && !_demo
                        ? const Center(child: SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.4)))
                        : CustomPaint(
                            painter: _MapPainter(
                              routers: _routers,
                              packets: _packets,
                              floaters: _floaters,
                              gateway: _gateway ?? s.t('Benki'),
                              labels: (s.t('wateja'), s.t('Online'), s.t('Offline'), s.t('Hakuna router bado')),
                              repaint: _frame,
                            ),
                            size: Size.infinite,
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  children: [
                    _Legend(color: Brand.cyan, label: s.t('Kuingia')),
                    _Legend(color: Brand.green, label: s.t('Amekubaliwa')),
                    _Legend(color: Brand.red, label: s.t('Amekataliwa')),
                    _Legend(color: const Color(0xFFF5A623), label: s.t('Malipo')),
                    _Legend(color: Brand.violet, label: s.t('Matumizi')),
                  ],
                ),
              ],
            ),
          ),
          SectionHead(s.t('Matukio ya mtandao')),
          if (_log.isEmpty)
            Glass(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  s.t('Hakuna tukio bado. Mteja akiingia au kulipa, utaliona hapa papo hapo.'),
                  style: TextStyle(color: Brand.muted),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
            Glass(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Column(
                children: [for (var i = 0; i < _log.length; i++) _LogRow(event: _log[i], last: i == _log.length - 1)],
              ),
            ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.color, required this.label, required this.value});

  final IconData icon;
  final Color color;
  final String label;
  final num value;

  @override
  Widget build(BuildContext context) {
    return Glass(
      padding: const EdgeInsets.all(14),
      radius: 20,
      child: Row(
        children: [
          IconTile(icon: icon, color: color, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Brand.muted, fontSize: 12, height: 1.2),
                ),
                const SizedBox(height: 4),
                Text(number(value), style: headline.copyWith(fontSize: 22, color: Brand.text)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(color: Brand.muted, fontSize: 12)),
      ],
    );
  }
}

class _LogRow extends StatelessWidget {
  const _LogRow({required this.event, required this.last});

  final LiveEvent event;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = _eventStyle(event.kind);
    final sub = [event.routerName, if (event.device.isNotEmpty) event.device, if (event.detail.isNotEmpty) event.detail].join(' · ');
    final t = event.at;
    String two(int v) => v.toString().padLeft(2, '0');
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: last ? null : Border(bottom: BorderSide(color: Brand.line)),
      ),
      child: Row(
        children: [
          IconTile(icon: icon, color: color, size: 34),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.label,
                  style: TextStyle(color: Brand.text, fontWeight: FontWeight.w700, fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Brand.muted, fontSize: 12.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (event.amount != null && event.kind.startsWith('payment'))
                Text(
                  tsh(event.amount),
                  style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 13),
                ),
              Text(
                '${two(t.hour)}:${two(t.minute)}:${two(t.second)}',
                style: TextStyle(color: Brand.muted, fontSize: 11.5, fontFeatures: const [FontFeature.tabularFigures()]),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// --- Ramani -------------------------------------------------------------------

/// Nafasi za vipengele na njia kati yao kwa ukubwa wa sasa wa ramani.
class _MapLayout {
  _MapLayout(Size size, List<LiveRouter> routers) {
    final w = size.width;
    final h = size.height;
    final n = math.max(routers.length, 1);
    cloud = Offset(w / 2, h * .68);
    gateway = Offset(w / 2, h * .9);
    for (var i = 0; i < routers.length; i++) {
      final x = w * (2 * i + 1) / (2 * n);
      final phone = Offset(x, h * .11);
      final router = Offset(x, h * .4);
      phones[routers[i].id] = phone;
      routerPos[routers[i].id] = router;
      wifi[routers[i].id] = Path()
        ..moveTo(phone.dx, phone.dy + 36)
        ..lineTo(router.dx, router.dy - 26);
      uplink[routers[i].id] = Path()
        ..moveTo(router.dx, router.dy + 26)
        ..cubicTo(router.dx, router.dy + 70, cloud.dx, cloud.dy - 70, cloud.dx, cloud.dy - 24);
    }
    pay = Path()
      ..moveTo(cloud.dx, cloud.dy + 24)
      ..lineTo(gateway.dx, gateway.dy - 18);
    _last = this;
  }

  static _MapLayout? _last;

  late final Offset cloud;
  late final Offset gateway;
  final phones = <String, Offset>{};
  final routerPos = <String, Offset>{};
  final wifi = <String, Path>{};
  final uplink = <String, Path>{};
  late final Path pay;

  /// Sehemu za njia ya packet: kila hatua ni njia na kama inasafiri kinyume.
  List<(ui.PathMetric, bool)> segments(_Packet p) {
    final out = <(ui.PathMetric, bool)>[];
    for (var i = 0; i < p.hops.length - 1; i++) {
      final a = p.hops[i];
      final b = p.hops[i + 1];
      final pair = {a, b};
      Path? path;
      if (pair.containsAll(['phone', 'router'])) path = wifi[p.router];
      if (pair.containsAll(['router', 'cloud'])) path = uplink[p.router];
      if (pair.containsAll(['cloud', 'gateway'])) path = pay;
      if (path == null) continue;
      final forward = (a == 'phone') || (a == 'router' && b == 'cloud') || (a == 'cloud' && b == 'gateway');
      out.add((path.computeMetrics().first, !forward));
    }
    return out;
  }

  /// Urefu wa njia nzima ya packet kwenye ramani iliyochorwa mwisho.
  static double? lastLength(_Packet p) {
    final layout = _last;
    if (layout == null) return null;
    return layout.segments(p).fold<double>(0, (a, s) => a + s.$1.length);
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter({required this.routers, required this.packets, required this.floaters, required this.gateway, required this.labels, required Listenable repaint})
    : super(repaint: repaint);

  final List<LiveRouter> routers;
  final List<_Packet> packets;
  final List<_Floater> floaters;
  final String gateway;
  final (String clients, String online, String offline, String empty) labels;

  void _text(Canvas c, String text, Offset center, {double size = 12, Color? color, FontWeight weight = FontWeight.w600, double max = 140}) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(fontSize: size, color: color ?? Brand.text, fontWeight: weight, fontFamily: 'Inter'),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: max);
    tp.paint(c, center - Offset(tp.width / 2, tp.height / 2));
  }

  void _icon(Canvas c, IconData icon, Offset center, double size, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(fontSize: size, color: color, fontFamily: icon.fontFamily, package: icon.fontPackage),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, center - Offset(tp.width / 2, tp.height / 2));
  }

  void _dashed(Canvas c, Path path, Paint paint) {
    for (final m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += 9) {
        c.drawPath(m.extractPath(d, math.min(d + 4.5, m.length)), paint);
      }
    }
  }

  void _box(Canvas c, Offset center, Size size, {required Color fill, required Color border, double radius = 14, bool dashed = false}) {
    final r = RRect.fromRectAndRadius(Rect.fromCenter(center: center, width: size.width, height: size.height), Radius.circular(radius));
    c.drawRRect(r, Paint()..color = fill);
    final stroke = Paint()
      ..color = border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    if (dashed) {
      _dashed(c, Path()..addRRect(r), stroke);
    } else {
      c.drawRRect(r, stroke);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Nukta za gridi
    final dot = Paint()..color = Brand.fg.withValues(alpha: .07);
    for (double y = 14; y < size.height; y += 26) {
      for (double x = 14; x < size.width; x += 26) {
        canvas.drawCircle(Offset(x, y), 1.1, dot);
      }
    }

    final layout = _MapLayout(size, routers);
    final linkPaint = Paint()
      ..color = Brand.fg.withValues(alpha: .16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    for (final r in routers) {
      final on = r.online;
      _dashed(canvas, layout.wifi[r.id]!, linkPaint..color = (on ? Brand.cyan : Brand.muted).withValues(alpha: on ? .35 : .2));
      final up = Paint()
        ..color = (on ? Brand.cyan : Brand.muted).withValues(alpha: on ? .28 : .14)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8;
      if (on) {
        canvas.drawPath(layout.uplink[r.id]!, up);
      } else {
        _dashed(canvas, layout.uplink[r.id]!, up);
      }
    }
    canvas.drawPath(
      layout.pay,
      Paint()
        ..color = const Color(0xFFF5A623).withValues(alpha: .3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    if (routers.isEmpty) {
      _text(canvas, labels.$4, Offset(size.width / 2, size.height * .3), color: Brand.muted, max: size.width - 40);
    }

    final bw = math.min(132.0, size.width / math.max(routers.length, 1) - 14);
    for (final r in routers) {
      final phone = layout.phones[r.id]!;
      final router = layout.routerPos[r.id]!;
      final color = r.online ? Brand.cyan : Brand.muted;
      // Simu za wateja
      _box(canvas, phone - const Offset(0, 4), const Size(22, 34), fill: Brand.card, border: color.withValues(alpha: .6), radius: 6, dashed: !r.online);
      canvas.drawCircle(phone + const Offset(0, 8), 1.6, Paint()..color = color.withValues(alpha: .7));
      _text(canvas, '${r.clients} ${labels.$1}', phone + const Offset(0, 26), size: 11, color: Brand.muted, weight: FontWeight.w500);
      // Router
      _box(canvas, router, Size(bw, 50), fill: Brand.card2, border: r.online ? Brand.cyan.withValues(alpha: .55) : Brand.line, dashed: !r.online);
      canvas.drawCircle(router + Offset(-bw / 2 + 12, -9), 4, Paint()..color = r.online ? Brand.green : Brand.muted);
      _text(canvas, r.name, router + const Offset(6, -9), size: 12.5, weight: FontWeight.w700, max: bw - 30);
      _text(
        canvas,
        r.online ? labels.$2 : labels.$3,
        router + const Offset(0, 11),
        size: 11,
        color: r.online ? Brand.green : Brand.muted,
        weight: FontWeight.w500,
      );
    }

    // Wingu la JamiiLite
    final gold = const Color(0xFFF5A623);
    canvas.drawCircle(layout.cloud, 40, Paint()..color = gold.withValues(alpha: .06));
    _box(canvas, layout.cloud, const Size(132, 46), fill: Brand.card2, border: gold.withValues(alpha: .6), radius: 23);
    _icon(canvas, Icons.cloud_rounded, layout.cloud - const Offset(44, 0), 18, gold);
    _text(canvas, 'JamiiLite 5G', layout.cloud + const Offset(10, 0), size: 12.5, weight: FontWeight.w800);
    // Malipo
    final gw = math.min(190.0, size.width - 40);
    _box(canvas, layout.gateway, Size(gw, 36), fill: Brand.card, border: gold.withValues(alpha: .4), radius: 12);
    _icon(canvas, Icons.account_balance_wallet_rounded, layout.gateway - Offset(gw / 2 - 18, 0), 15, gold);
    _text(canvas, gateway, layout.gateway + const Offset(9, 0), size: 12, color: Brand.text2, max: gw - 48);

    // Packets
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final p in packets) {
      var travel = (now - p.start) * _speed;
      for (final (metric, reverse) in layout.segments(p)) {
        if (travel > metric.length) {
          travel -= metric.length;
          continue;
        }
        final at = metric.getTangentForOffset(reverse ? metric.length - travel : travel)?.position;
        if (at == null) break;
        final color = _color(p.tone);
        final size = p.kind.size;
        canvas.drawCircle(at, size * 2.6, Paint()..color = color.withValues(alpha: .18));
        final paint = Paint()..color = color;
        switch (p.kind.shape) {
          case _Shape.diamond:
            canvas.drawPath(
              Path()
                ..moveTo(at.dx, at.dy - size * 1.3)
                ..lineTo(at.dx + size * 1.3, at.dy)
                ..lineTo(at.dx, at.dy + size * 1.3)
                ..lineTo(at.dx - size * 1.3, at.dy)
                ..close(),
              paint,
            );
          case _Shape.ring:
            canvas.drawCircle(
              at,
              size,
              paint
                ..style = PaintingStyle.stroke
                ..strokeWidth = 2,
            );
          case _Shape.dot:
            canvas.drawCircle(at, size, paint);
        }
        break;
      }
    }

    // "+Tsh" inayopanda juu ya router baada ya malipo
    for (final f in floaters) {
      final at = layout.routerPos[f.router];
      if (at == null) continue;
      final t = ((now - f.start) / 1600).clamp(0.0, 1.0);
      final pos = at - Offset(0, 34 + 26 * t);
      _text(
        canvas,
        f.text,
        pos,
        size: 13,
        color: Brand.green.withValues(alpha: 1 - t * t),
        weight: FontWeight.w800,
      );
    }
  }

  @override
  bool shouldRepaint(_MapPainter old) => true;
}
