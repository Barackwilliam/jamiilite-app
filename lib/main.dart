import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'screens/login.dart';
import 'screens/more.dart';
import 'screens/overview.dart';
import 'screens/routers.dart';
import 'screens/sales.dart';
import 'screens/vouchers.dart';
import 'session.dart';
import 'theme.dart';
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
  bool _checkedVersion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_checkedVersion) {
      _checkedVersion = true;
      _checkVersion();
    }
  }

  /// Toleo jipya likiwa kwenye website, mmiliki anaambiwa apakue (app haiko Play Store bado).
  Future<void> _checkVersion() async {
    final s = AppScope.of(context);
    try {
      final info = await PackageInfo.fromPlatform();
      final data = await s.api.get('app/version/');
      final latest = '${data['latest_version'] ?? ''}';
      final url = '${data['apk_url'] ?? ''}'.isNotEmpty ? '${data['apk_url']}' : '${data['download_page'] ?? ''}';
      if (latest.isEmpty || !_newer(latest, info.version) || !mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: Brand.surface,
          title: Text(s.t('Toleo jipya la app')),
          content: Text('${s.t('Kuna toleo jipya lenye maboresho. Pakua ulisakinishe.')}\n\n$latest'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(s.t('Baadaye'))),
            FilledButton(
              onPressed: () {
                Navigator.pop(context);
                launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
              },
              child: Text(s.t('Pakua sasa')),
            ),
          ],
        ),
      );
    } catch (_) {}
  }

  static bool _newer(String a, String b) {
    List<int> parts(String v) => v.split('+').first.split('.').map((x) => int.tryParse(x) ?? 0).toList();
    final x = parts(a), y = parts(b);
    for (var i = 0; i < 3; i++) {
      final p = i < x.length ? x[i] : 0, q = i < y.length ? y[i] : 0;
      if (p != q) return p > q;
    }
    return false;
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
