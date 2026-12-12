import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'live.dart';
import 'lock.dart';
import 'push.dart';
import 'screens/events.dart';
import 'screens/notifications.dart' show NotificationsScreen;
import 'screens/packages.dart';
import 'screens/sales.dart';
import 'screens/wallet.dart';
import 'screens/home.dart';
import 'screens/lock.dart';
import 'screens/login.dart';
import 'screens/more.dart';
import 'screens/routers.dart';
import 'screens/vouchers.dart';
import 'session.dart';
import 'theme.dart';
import 'update/update.dart';
import 'widgets/common.dart';
import 'widgets/kit.dart';
import 'widgets/ui.dart';

/// Picha za skrini tu (`--dart-define=SHOWCASE=true` + `?screen=`): kufuli, offline, kosa.
const _showcase = bool.fromEnvironment('SHOWCASE');
String get showcaseScreen => _showcase ? (Uri.base.queryParameters['screen'] ?? '') : '';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final session = Session()..load();
  runApp(
    JamiiLiteApp(
      session: session,
      live: LiveFeed(session, seedForShowcase: _showcase),
      lock: AppLock()..load(),
    ),
  );
}

/// Inaruhusu kufungua ukurasa mmiliki akigusa arifa (push).
final navigatorKey = GlobalKey<NavigatorState>();

class JamiiLiteApp extends StatelessWidget {
  const JamiiLiteApp({super.key, required this.session, required this.live, required this.lock});

  final Session session;
  final LiveFeed live;
  final AppLock lock;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      session: session,
      child: LockScope(
        lock: lock,
        child: LiveScope(
          feed: live,
          child: MaterialApp(
            navigatorKey: navigatorKey,
            title: 'JamiiLite 5G',
            debugShowCheckedModeBanner: false,
            theme: buildTheme(),
            home: const _Root(),
            builder: (context, child) => _LockGate(child: child ?? const SizedBox()),
          ),
        ),
      ),
    );
  }
}

class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    if (!s.ready) {
      return const Scaffold(
        body: NightBackground(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                BrandLogo(size: 140),
                SizedBox(height: 28),
                SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Brand.orange)),
              ],
            ),
          ),
        ),
      );
    }
    if (s.signedIn && (showcaseScreen == 'lock' || showcaseScreen == 'pin')) {
      return LockScreen(lock: LockScope.of(context), startWithPin: showcaseScreen == 'pin');
    }
    return s.signedIn ? const HomeShell() : const LoginScreen();
  }
}

/// Inafunika app nzima (pamoja na kurasa zilizofunguliwa juu) kufuli ikiwa imefungwa.
class _LockGate extends StatefulWidget {
  const _LockGate({required this.child});

  final Widget child;

  @override
  State<_LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<_LockGate> {
  late final AppLifecycleListener _lifecycle;
  AppLock? _lock;
  Session? _session;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: () => _lock?.onHidden(), onShow: () => _lock?.onShown());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _lock = LockScope.of(context);
    final session = AppScope.of(context);
    if (_session != session) {
      _session?.removeListener(_onSession);
      _session = session..addListener(_onSession);
    }
  }

  // Mmiliki akitoka, kufuli yake inafutwa (mwingine akiingia kwenye simu hii aweke yake).
  void _onSession() {
    final lock = _lock;
    if (lock != null && _session?.ready == true && !_session!.signedIn && lock.enabled) lock.clear();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _session?.removeListener(_onSession);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lock = LockScope.of(context);
    final s = AppScope.of(context);
    final cover = s.signedIn && !_showcase && (!lock.ready || (lock.enabled && lock.locked));
    return Stack(
      children: [
        // Maudhui ya app hayasomwi na msomaji wa skrini wala kuguswa ikiwa imefungwa.
        ExcludeSemantics(
          excluding: cover,
          child: AbsorbPointer(absorbing: cover, child: widget.child),
        ),
        if (cover)
          Positioned.fill(
            child: lock.ready ? LockScreen(lock: lock) : const ColoredBox(color: Brand.night),
          ),
      ],
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = const {'events': 1, 'vouchers': 2, 'routers': 3, 'more': 4}[showcaseScreen] ?? 0;

  late final AppLifecycleListener _lifecycle;
  LiveFeed? _live;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_live != null) return;
    final s = AppScope.of(context);
    _live = LiveScope.of(context)
      ..onNote = (n) {
        if (!mounted) return;
        showNotice(
          context,
          n.kind == NoteKind.routerDown ? NoticeKind.error : (n.kind == NoteKind.sale ? NoticeKind.success : NoticeKind.info),
          n.title,
          message: n.body,
          action: s.t('Ona arifa'),
          onAction: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const NotificationsScreen())),
        );
      };
    _live!.start();
    Push.instance
      ..onForeground = (kind, title, body) {
        if (!mounted) return;
        // Mauzo: LiveFeed inayaona na kuonyesha ujumbe wake. Mengine: onyesha hapa.
        if (kind == 'sale') {
          _live?.refresh();
        } else if (kind == 'update') {
          // Toleo jipya: onyesha karatasi ya kusasisha moja kwa moja.
          _check(force: true);
        } else if (title.isNotEmpty) {
          showNotice(context, NoticeKind.info, title, message: body.isEmpty ? null : body);
        }
      }
      ..onOpen = (kind) {
        if (kind == 'update') {
          WidgetsBinding.instance.addPostFrameCallback((_) => _check(force: true));
          return;
        }
        final page = switch (kind) {
          'sale' => const SalesScreen(),
          'withdrawal' => const WalletScreen(),
          _ => const NotificationsScreen(),
        };
        WidgetsBinding.instance.addPostFrameCallback((_) => navigatorKey.currentState?.push(MaterialPageRoute<void>(builder: (_) => page)));
      }
      ..register(s.api);
  }

  @override
  void initState() {
    super.initState();
    // Sasisho: app ikifunguliwa na ikirudi mbele (si zaidi ya mara moja kila saa 6).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _check();
      _offerLock();
      // Picha za skrini tu (SHOWCASE): fungua ukurasa wa ndani moja kwa moja.
      final page = switch (showcaseScreen) {
        'wallet' => const WalletScreen(),
        'packages' => const PackagesScreen(),
        'sales' => const SalesScreen(),
        'notifications' => const NotificationsScreen(),
        'router' => RouterDetailScreen(id: int.tryParse(Uri.base.queryParameters['id'] ?? '') ?? 1),
        _ => null,
      };
      if (_showcase && page != null) Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
    });
    if (showcaseScreen == 'error') {
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (!mounted) return;
        final s = AppScope.of(context);
        showNotice(
          context,
          NoticeKind.error,
          s.t('Imeshindikana kutoa pesa'),
          message: s.t('Kiasi cha chini cha kutoa ni Tsh 5,000. Salio lako linatosha, badilisha kiasi kisha jaribu tena.'),
          action: s.t('Badilisha kiasi'),
        );
      });
    }
    _lifecycle = AppLifecycleListener(
      onResume: () {
        _check();
        _live?.resume();
      },
      onPause: () => _live?.pause(),
    );
  }

  /// Mara moja baada ya kuingia: pendekeza kufuli (kidole/PIN) kama bado haijawashwa.
  Future<void> _offerLock() async {
    if (_showcase || !mounted) return;
    final lock = LockScope.of(context);
    final s = AppScope.of(context);
    final prefs = await SharedPreferences.getInstance();
    if (lock.enabled || prefs.getBool('lock:offered') == true || !mounted) return;
    await prefs.setBool('lock:offered', true);
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    final yes = await confirmSheet(
      context,
      title: s.t('Linda app yako'),
      message: lock.biometricAvailable
          ? s.t('Weka PIN na alama ya kidole ili mtu akishika simu yako asione mauzo wala kutoa pesa.')
          : s.t('Weka PIN ili mtu akishika simu yako asione mauzo wala kutoa pesa.'),
      confirm: s.t('Weka kufuli sasa'),
      cancel: s.t('Baadaye'),
      icon: Icons.lock_rounded,
    );
    if (yes && mounted) await setupPin(context, lock);
  }

  void _check({bool force = false}) {
    if (mounted) checkForUpdate(context, AppScope.of(context), force: force);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _live
      ?..onNote = null
      ..stop();
    Push.instance
      ..onForeground = null
      ..onOpen = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final pages = [
      HomeScreen(onOpenTab: (i) => setState(() => _tab = i), offlineSince: showcaseScreen == 'offline' ? '01:42' : null),
      const EventsScreen(),
      VouchersScreen(onOpenTab: (i) => setState(() => _tab = i)),
      const RoutersScreen(),
      const MoreScreen(),
    ];
    final items = [
      (Icons.home_outlined, Icons.home_rounded, s.t('Nyumbani')),
      (Icons.bolt_outlined, Icons.bolt_rounded, s.t('Matukio')),
      (Icons.confirmation_number_outlined, Icons.confirmation_number_rounded, s.t('Vocha')),
      (Icons.router_outlined, Icons.router_rounded, s.t('Routers')),
      (Icons.grid_view_outlined, Icons.grid_view_rounded, s.t('Zaidi')),
    ];
    return Scaffold(
      extendBody: true,
      body: NightBackground(
        child: SafeArea(
          bottom: false,
          child: IndexedStack(index: _tab, children: pages),
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: Container(
          height: 68,
          decoration: BoxDecoration(
            color: const Color(0xF20B1A3A),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: .1)),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .45), blurRadius: 30, offset: const Offset(0, 12))],
          ),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => setState(() => _tab = i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                          decoration: BoxDecoration(gradient: i == _tab ? Brand.grad : null, borderRadius: BorderRadius.circular(99)),
                          child: Icon(i == _tab ? items[i].$2 : items[i].$1, size: 22, color: i == _tab ? const Color(0xFF2A1702) : Brand.muted),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          items[i].$3,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: i == _tab ? FontWeight.w800 : FontWeight.w600,
                            color: i == _tab ? Brand.text : Brand.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
