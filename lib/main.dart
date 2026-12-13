import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'live.dart';
import 'lock.dart';
import 'push.dart';
import 'screens/profile.dart';
import 'screens/settings.dart';
import 'screens/network.dart';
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

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final session = Session()..load();
  // Mwonekano unasomwa kabla ya fremu ya kwanza, ili app isiwake kwa rangi isiyo sahihi.
  final look = LookController()..platformChanged(WidgetsBinding.instance.platformDispatcher.platformBrightness);
  await look.load();
  if (_showcase) {
    final forced = Look.values.asNameMap()[Uri.base.queryParameters['look']];
    if (forced != null) await look.set(forced);
  }
  runApp(
    JamiiLiteApp(
      session: session,
      live: LiveFeed(session, seedForShowcase: _showcase),
      lock: AppLock()..load(),
      look: look,
    ),
  );
}

/// Inaruhusu kufungua ukurasa mmiliki akigusa arifa (push).
final navigatorKey = GlobalKey<NavigatorState>();

class JamiiLiteApp extends StatefulWidget {
  JamiiLiteApp({super.key, required this.session, required this.live, required this.lock, LookController? look}) : look = look ?? LookController();

  final Session session;
  final LiveFeed live;
  final AppLock lock;
  final LookController look;

  @override
  State<JamiiLiteApp> createState() => _JamiiLiteAppState();
}

class _JamiiLiteAppState extends State<JamiiLiteApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.look.addListener(_onLook);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.look.removeListener(_onLook);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => widget.look.platformChanged(WidgetsBinding.instance.platformDispatcher.platformBrightness);

  // Mwonekano umebadilika: jenga upya kila kitu (hata vipande vya const) bila kufunga kurasa zilizo wazi.
  void _onLook() {
    if (!mounted) return;
    setState(() {});
    rebuildAll(context);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Brand.dark;
    return LookScope(
      look: widget.look,
      child: AppScope(
        session: widget.session,
        child: LockScope(
          lock: widget.lock,
          child: LiveScope(
            feed: widget.live,
            child: AnnotatedRegion<SystemUiOverlayStyle>(
              value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: Brand.bg,
                systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
              ),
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
      return Scaffold(
        body: NightBackground(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                BrandLogo(size: 140),
                SizedBox(height: 28),
                SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Brand.accent)),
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
            child: lock.ready ? LockScreen(lock: lock) : ColoredBox(color: Brand.bg),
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
  int _tab = const {'events': 1, 'live': 1, 'vouchers': 2, 'routers': 3, 'more': 4}[showcaseScreen] ?? 0;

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
        'settings' => const SettingsScreen(),
        'profile' => const ProfileScreen(),
        'packages' => const PackagesScreen(),
        'sales' => const SalesScreen(),
        'notifications' => const NotificationsScreen(),
        'router' => RouterDetailScreen(id: int.tryParse(Uri.base.queryParameters['id'] ?? '') ?? 1),
        _ => null,
      };
      if (_showcase && page != null) Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
      if (_showcase && showcaseScreen == 'update') {
        final s = AppScope.of(context);
        final notes = s.lang == 'sw'
            ? ['Menu mpya iliyopangwa kwa makundi', 'Mipangilio yote mahali pamoja', 'Weka logo ya biashara yako, wateja wanaiona wanapolipa']
            : ['A new menu, neatly grouped', 'All settings in one place', 'Add your business logo, customers see it when they pay'];
        showUpdateSheet(context, s, Release('1.4.1', 12, '', '', 33752995, notes: notes));
      }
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
      LiveTab(active: _tab == 1),
      VouchersScreen(onOpenTab: (i) => setState(() => _tab = i)),
      const RoutersScreen(),
      const MoreScreen(),
    ];
    final items = [
      (Icons.home_outlined, Icons.home_rounded, s.t('Nyumbani')),
      (Icons.monitor_heart_outlined, Icons.monitor_heart_rounded, s.t('Live')),
      (Icons.confirmation_number_outlined, Icons.confirmation_number_rounded, s.t('Vocha')),
      (Icons.router_outlined, Icons.router_rounded, s.t('Routers')),
      (Icons.menu_rounded, Icons.menu_open_rounded, s.t('Menu')),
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
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        child: Center(
          heightFactor: 1,
          child: Container(
            height: 66,
            constraints: const BoxConstraints(maxWidth: 420),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Brand.glass,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: Brand.line),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: Brand.dark ? .5 : .12),
                  blurRadius: 30,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var i = 0; i < items.length; i++)
                  Tooltip(
                    message: items[i].$3,
                    child: _NavItem(
                      icon: i == _tab ? items[i].$2 : items[i].$1,
                      label: items[i].$3,
                      active: i == _tab,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _tab = i);
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kipengele kimoja cha menyu ya chini: duara la ikoni; lililochaguliwa ni jeupe (jeusi mwangani).
class _NavItem extends StatelessWidget {
  const _NavItem({required this.icon, required this.label, required this.active, required this.onTap});

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? Brand.pill : Brand.fg.withValues(alpha: Brand.dark ? .06 : .045),
          ),
          child: Icon(icon, size: 23, color: active ? Brand.onPill : Brand.text2),
        ),
      ),
    );
  }
}
