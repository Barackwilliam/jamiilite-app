import 'package:material_ui/material_ui.dart';

import 'screens/login.dart';
import 'screens/more.dart';
import 'screens/overview.dart';
import 'screens/routers.dart';
import 'screens/sales.dart';
import 'screens/vouchers.dart';
import 'session.dart';
import 'theme.dart';
import 'update/update.dart';
import 'widgets/common.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final session = Session()..load();
  runApp(JamiiLiteApp(session: session));
}

class JamiiLiteApp extends StatelessWidget {
  const JamiiLiteApp({super.key, required this.session});

  final Session session;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      session: session,
      child: MaterialApp(
        title: 'JamiiLite 5G',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const _Root(),
      ),
    );
  }
}

class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    if (!s.ready) return const Scaffold(body: NightBackground(child: Center(child: CircularProgressIndicator(color: Brand.orange))));
    return s.signedIn ? const HomeShell() : const LoginScreen();
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Sasisho: app ikifunguliwa na ikirudi mbele (si zaidi ya mara moja kila saa 6).
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
    _lifecycle = AppLifecycleListener(onResume: _check);
  }

  void _check() {
    if (mounted) checkForUpdate(context, AppScope.of(context));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final pages = [
      OverviewScreen(onOpenTab: (i) => setState(() => _tab = i)),
      const SalesScreen(),
      const VouchersScreen(),
      const RoutersScreen(),
      const MoreScreen(),
    ];
    return Scaffold(
      body: NightBackground(child: SafeArea(bottom: false, child: IndexedStack(index: _tab, children: pages))),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home_rounded), label: s.t('Muhtasari')),
          NavigationDestination(icon: const Icon(Icons.bar_chart_rounded), label: s.t('Mauzo')),
          NavigationDestination(icon: const Icon(Icons.confirmation_number_outlined), selectedIcon: const Icon(Icons.confirmation_number_rounded), label: s.t('Vocha')),
          NavigationDestination(icon: const Icon(Icons.router_outlined), selectedIcon: const Icon(Icons.router_rounded), label: s.t('Routers')),
          NavigationDestination(icon: const Icon(Icons.grid_view_rounded), label: s.t('Zaidi')),
        ],
      ),
    );
  }
}
