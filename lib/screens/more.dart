import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../format.dart';
import '../live.dart';
import '../lock.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/kit.dart';
import '../widgets/ui.dart';
import 'lock.dart' show setupPin, verifyOwner;
import 'notifications.dart';
import 'packages.dart';
import 'sales.dart';
import 'wallet.dart';

/// Zaidi: akaunti, salio, vifurushi, mauzo, arifa, lugha, msaada na kutoka.
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final live = LiveScope.maybeOf(context);
    final owner = s.owner ?? {};
    final sub = (owner['subscription'] as Map?) ?? {};
    final expired = sub['state'] == 'expired';
    final name = '${owner['business_name'] ?? ''}';
    void open(Widget screen) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    Future<void> web(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 120),
      children: [
        TabHeader(title: s.t('Zaidi'), subtitle: s.t('Akaunti na mipangilio')),
        // Wasifu
        Glass(
          glow: Brand.accent,
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: Brand.pill),
                    child: Text(name.isEmpty ? '?' : name.characters.first.toUpperCase(), style: headline.copyWith(fontSize: 26, color: ink)),
                  ),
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
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () => web('$apiBase/dashboard/usajili/'),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                  decoration: BoxDecoration(color: Brand.well, borderRadius: BorderRadius.circular(16)),
                  child: Row(
                    children: [
                      Icon(Icons.workspace_premium_rounded, color: expired ? Brand.red : Brand.gold, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          expired ? s.t('Usajili umeisha · lipia uendelee kuuza') : '${s.t('Usajili hai')} · ${sub['days_left'] ?? ''} ${s.t('siku zimebaki')}',
                          style: TextStyle(color: expired ? Brand.red : Brand.text, fontWeight: FontWeight.w600, fontSize: 13.5),
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: soft),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // Njia za haraka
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
              sub: (live?.unread ?? 0) > 0 ? '${live!.unread} ${s.t('mpya')}' : s.t('Zote zimesomwa'),
              badge: live?.unread ?? 0,
              onTap: () => open(const NotificationsScreen()),
            ),
          ],
        ),
        Label(s.t('Mipangilio')),
        Glass(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              _Row(
                icon: Icons.translate_rounded,
                color: Brand.cyan,
                title: s.t('Lugha'),
                trailing: SizedBox(
                  width: 132,
                  child: Segmented(items: const ['EN', 'SW'], index: s.lang == 'sw' ? 1 : 0, onChanged: (i) => s.setLang(i == 1 ? 'sw' : 'en')),
                ),
              ),
              Divider(height: 1, indent: 70, color: Brand.line),
              _Row(
                icon: Brand.classic ? Icons.palette_rounded : (Brand.dark ? Icons.dark_mode_rounded : Icons.light_mode_rounded),
                color: Brand.violet,
                title: s.t('Mwonekano'),
                subtitle: switch (LookScope.of(context).look) {
                  Look.system => s.t('Kama simu yako'),
                  Look.light => s.t('Mwanga'),
                  Look.dark => s.t('Giza'),
                  Look.classic => s.t('Asili (navy)'),
                },
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Segmented(
                  items: [s.t('Simu'), s.t('Mwanga'), s.t('Giza'), s.t('Asili')],
                  index: LookScope.of(context).look.index,
                  onChanged: (i) => LookScope.of(context).set(Look.values[i]),
                ),
              ),
            ],
          ),
        ),
        Label(s.t('Usalama')),
        const _SecurityCard(),
        Label(s.t('Msaada')),
        Glass(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              _Row(
                icon: Icons.menu_book_rounded,
                color: Brand.accent,
                title: s.t('Mwongozo wa kuunganisha'),
                subtitle: 'PDF',
                onTap: () => web('${owner['guide_pdf_url'] ?? '$apiBase/mwongozo/'}'),
              ),
              if ('${owner['whatsapp_number'] ?? ''}'.isNotEmpty)
                _Row(
                  icon: Icons.chat_rounded,
                  color: Brand.green,
                  title: s.t('Msaada kwa WhatsApp'),
                  subtitle: s.t('Tunajibu haraka'),
                  onTap: () => web('https://wa.me/${owner['whatsapp_number']}'),
                ),
              _Row(icon: Icons.public_rounded, color: Brand.cyan, title: s.t('Fungua dashboard ya website'), onTap: () => web('$apiBase/dashboard/')),
            ],
          ),
        ),
        const SizedBox(height: 18),
        GhostButton(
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
            if (ok) await s.signOut();
          },
        ),
        const SizedBox(height: 28),
        FutureBuilder<PackageInfo>(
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
        ),
      ],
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

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.color, required this.title, this.subtitle, this.trailing, this.onTap});

  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        child: Row(
          children: [
            IconTile(icon: icon, color: color, size: 40),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: Brand.text),
                  ),
                  if (subtitle != null) Text(subtitle!, style: TextStyle(color: soft, fontSize: 12.5)),
                ],
              ),
            ),
            trailing ?? (onTap != null ? Icon(Icons.chevron_right_rounded, color: soft) : const SizedBox()),
          ],
        ),
      ),
    );
  }
}

/// Kufuli ya app: kuwasha/kuzima (kwa uthibitisho), alama ya kidole na kubadilisha PIN.
class _SecurityCard extends StatelessWidget {
  const _SecurityCard();

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final lock = LockScope.of(context);

    Future<void> toggle(bool on) async {
      if (on) {
        await setupPin(context, lock);
        return;
      }
      if (!await verifyOwner(context, lock)) return;
      await lock.clear();
      if (context.mounted) showNotice(context, NoticeKind.info, s.t('Kufuli imezimwa'));
    }

    Future<void> toggleBio(bool on) async {
      if (on && !await lock.authenticate(s.t('Thibitisha alama ya kidole'))) return;
      await lock.setBiometric(on);
    }

    Future<void> changePin() async {
      if (!await verifyOwner(context, lock)) return;
      if (context.mounted) await setupPin(context, lock);
    }

    return Glass(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          _Row(
            icon: lock.enabled ? Icons.lock_rounded : Icons.lock_open_rounded,
            color: lock.enabled ? Brand.green : Brand.accent,
            title: s.t('Kufuli ya app'),
            subtitle: lock.enabled ? s.t('Imewashwa · inafunga baada ya sekunde 30 nyuma') : s.t('Imezimwa · mtu yeyote anaweza kufungua'),
            trailing: Switch(value: lock.enabled, onChanged: toggle, activeThumbColor: ink, activeTrackColor: Brand.accent),
          ),
          if (lock.enabled && lock.biometricAvailable)
            _Row(
              icon: Icons.fingerprint_rounded,
              color: Brand.cyan,
              title: s.t('Alama ya kidole'),
              subtitle: s.t('Fungua kwa kidole au uso'),
              trailing: Switch(value: lock.biometric, onChanged: toggleBio, activeThumbColor: ink, activeTrackColor: Brand.accent),
            ),
          if (lock.enabled) _Row(icon: Icons.dialpad_rounded, color: Brand.violet, title: s.t('Badilisha PIN'), onTap: changePin),
        ],
      ),
    );
  }
}
