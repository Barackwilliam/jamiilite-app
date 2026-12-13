import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../format.dart';
import '../live.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/kit.dart';
import '../widgets/ui.dart';
import 'notifications.dart';
import 'packages.dart';
import 'profile.dart';
import 'sales.dart';
import 'settings.dart';
import 'wallet.dart';

/// Fungua ukurasa wa tovuti nje ya app (usajili, mwongozo, WhatsApp).
Future<void> openWeb(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

/// Menu: wasifu juu, kisha makundi: Biashara, Akaunti (pamoja na Mipangilio), Msaada.
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final live = LiveScope.maybeOf(context);
    final owner = s.owner ?? {};
    final sub = (owner['subscription'] as Map?) ?? {};
    final expired = sub['state'] == 'expired';
    final unread = live?.unread ?? 0;
    void open(Widget screen) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 120),
      children: [
        TabHeader(
          title: s.t('Menu'),
          subtitle: s.t('Biashara, akaunti na msaada'),
          trailing: GlassIcon(icon: Icons.settings_rounded, onTap: () => open(const SettingsScreen())),
        ),
        _ProfileCard(owner: owner, onTap: () => open(const ProfileScreen())),
        const SizedBox(height: 12),
        _SubscriptionStrip(expired: expired, daysLeft: sub['days_left']),
        Label(s.t('Biashara yako')),
        GridView.count(
          padding: EdgeInsets.zero,
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.55,
          children: [
            _Tile(
              icon: Icons.account_balance_wallet_rounded,
              color: Brand.accent,
              title: s.t('Salio'),
              sub: s.t('Toa pesa'),
              onTap: () => open(const WalletScreen()),
            ),
            _Tile(
              icon: Icons.insights_rounded,
              color: Brand.green,
              title: s.t('Mauzo'),
              sub: s.t('Ripoti na historia'),
              onTap: () => open(const SalesScreen()),
            ),
            _Tile(
              icon: Icons.inventory_2_rounded,
              color: Brand.cyan,
              title: s.t('Vifurushi'),
              sub: s.t('Bei na muda'),
              onTap: () => open(const PackagesScreen()),
            ),
            _Tile(
              icon: Icons.notifications_rounded,
              color: Brand.violet,
              title: s.t('Arifa'),
              sub: unread > 0 ? '$unread ${s.t('mpya')}' : s.t('Zote zimesomwa'),
              badge: unread,
              onTap: () => open(const NotificationsScreen()),
            ),
          ],
        ),
        Label(s.t('Akaunti')),
        MenuGroup(
          children: [
            MenuRow(
              icon: Icons.storefront_rounded,
              color: Brand.accent,
              title: s.t('Wasifu wa biashara'),
              subtitle: s.t('Logo, jina na namba ya kupokea pesa'),
              onTap: () => open(const ProfileScreen()),
            ),
            MenuRow(
              icon: Icons.workspace_premium_rounded,
              color: expired ? Brand.red : Brand.gold,
              title: s.t('Usajili'),
              subtitle: expired ? s.t('Umeisha · lipia uendelee kuuza') : '${sub['days_left'] ?? ''} ${s.t('siku zimebaki')}',
              onTap: () => openWeb('$apiBase/dashboard/usajili/'),
            ),
            MenuRow(
              icon: Icons.settings_rounded,
              color: Brand.violet,
              title: s.t('Mipangilio'),
              subtitle: s.t('Mwonekano, lugha, usalama na sasisho'),
              onTap: () => open(const SettingsScreen()),
            ),
          ],
        ),
        Label(s.t('Msaada')),
        MenuGroup(
          children: [
            MenuRow(
              icon: Icons.menu_book_rounded,
              color: Brand.accent,
              title: s.t('Mwongozo wa kuunganisha'),
              subtitle: 'PDF',
              onTap: () => openWeb('${owner['guide_pdf_url'] ?? '$apiBase/mwongozo/'}'),
            ),
            if ('${owner['whatsapp_number'] ?? ''}'.isNotEmpty)
              MenuRow(
                icon: Icons.chat_rounded,
                color: Brand.green,
                title: s.t('Msaada kwa WhatsApp'),
                subtitle: s.t('Tunajibu haraka'),
                onTap: () => openWeb('https://wa.me/${owner['whatsapp_number']}'),
              ),
            MenuRow(icon: Icons.public_rounded, color: Brand.cyan, title: s.t('Fungua dashboard ya website'), onTap: () => openWeb('$apiBase/dashboard/')),
          ],
        ),
        const SizedBox(height: 18),
        SignOutButton(s: s),
        const SizedBox(height: 28),
        const AppVersion(),
      ],
    );
  }
}

/// Kadi ya wasifu: logo, jina na namba. Kuigusa kunafungua Wasifu.
class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.owner, required this.onTap});

  final Map owner;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final name = '${owner['business_name'] ?? ''}';
    return Glass(
      glow: Brand.accent,
      onTap: onTap,
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Avatar(name: name, logo: owner['logo_url'] as String?, size: 64, filled: true),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: headline.copyWith(fontSize: 19, color: Brand.text),
                ),
                const SizedBox(height: 3),
                Text(phoneDisplay(owner['phone'] as String?), style: TextStyle(color: soft, fontSize: 13.5)),
                const SizedBox(height: 8),
                Text(
                  s.t('Hariri wasifu'),
                  style: TextStyle(color: Brand.accent, fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: soft),
        ],
      ),
    );
  }
}

class _SubscriptionStrip extends StatelessWidget {
  const _SubscriptionStrip({required this.expired, required this.daysLeft});

  final bool expired;
  final Object? daysLeft;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => openWeb('$apiBase/dashboard/usajili/'),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
          decoration: BoxDecoration(
            color: (expired ? Brand.red : Brand.gold).withValues(alpha: .1),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: (expired ? Brand.red : Brand.gold).withValues(alpha: .3)),
          ),
          child: Row(
            children: [
              Icon(Icons.workspace_premium_rounded, color: expired ? Brand.red : Brand.gold, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  expired ? s.t('Usajili umeisha · lipia uendelee kuuza') : '${s.t('Usajili hai')} · ${daysLeft ?? ''} ${s.t('siku zimebaki')}',
                  style: TextStyle(color: expired ? Brand.red : Brand.text, fontWeight: FontWeight.w600, fontSize: 13.5),
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: soft),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.color, required this.title, required this.sub, required this.onTap, this.badge = 0});

  final IconData icon;
  final Color color;
  final String title;
  final String sub;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return Glass(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      radius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconTile(icon: icon, color: color, size: 40),
              const Spacer(),
              if (badge > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: Brand.red, borderRadius: BorderRadius.circular(99)),
                  child: Text(
                    '$badge',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
                  ),
                ),
            ],
          ),
          const Spacer(),
          Text(title, style: headline.copyWith(fontSize: 15.5, color: Brand.text)),
          const SizedBox(height: 2),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: soft, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

/// Kutoka kwenye akaunti (kwa uthibitisho).
class SignOutButton extends StatelessWidget {
  const SignOutButton({super.key, required this.s});

  final Session s;

  @override
  Widget build(BuildContext context) {
    return GhostButton(
      label: s.t('Toka kwenye akaunti'),
      icon: Icons.logout_rounded,
      color: Brand.red,
      onTap: () async {
        final ok = await confirmSheet(
          context,
          title: s.t('Toka kwenye akaunti?'),
          message: s.t('Utahitaji kuingia tena kwa namba na password.'),
          confirm: s.t('Ndiyo, toka'),
          cancel: s.t('Hapana, baki'),
          icon: Icons.logout_rounded,
          danger: true,
        );
        if (!ok) return;
        await s.signOut();
        if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
      },
    );
  }
}

/// Logo na toleo la app chini ya ukurasa.
class AppVersion extends StatelessWidget {
  const AppVersion({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (_, snap) => Column(
        children: [
          const BrandLogo(size: 44, glow: false),
          const SizedBox(height: 8),
          Text(
            'JamiiLite 5G${snap.hasData ? ' · ${snap.data!.version}' : ''}',
            style: TextStyle(color: Brand.muted, fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
