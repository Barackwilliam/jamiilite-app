import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../lock.dart';
import '../session.dart';
import '../theme.dart';
import '../update/update.dart';
import '../widgets/kit.dart';
import '../widgets/ui.dart';
import 'lock.dart' show setupPin, verifyOwner;
import 'more.dart' show AppVersion, SignOutButton;
import 'notifications.dart';
import 'profile.dart';

/// Mipangilio yote mahali pamoja: mwonekano, lugha, usalama, arifa, app na akaunti.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    void open(Widget screen) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

    return SubPage(
      title: s.t('Mipangilio'),
      subtitle: s.t('Mwonekano, lugha, usalama na sasisho'),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 40),
        children: [
          Label(s.t('Mwonekano')),
          const _LookPicker(),
          Label(s.t('Lugha')),
          MenuGroup(
            children: [
              MenuRow(
                icon: Icons.translate_rounded,
                color: Brand.cyan,
                title: s.t('Lugha ya app'),
                subtitle: s.lang == 'sw' ? 'Kiswahili' : 'English',
                trailing: SizedBox(
                  width: 124,
                  child: Segmented(items: const ['EN', 'SW'], index: s.lang == 'sw' ? 1 : 0, onChanged: (i) => s.setLang(i == 1 ? 'sw' : 'en', remote: true)),
                ),
              ),
            ],
          ),
          Label(s.t('Usalama')),
          const _SecurityGroup(),
          Label(s.t('Arifa')),
          MenuGroup(
            children: [
              MenuRow(
                icon: Icons.notifications_rounded,
                color: Brand.violet,
                title: s.t('Kituo cha arifa'),
                subtitle: s.t('Mauzo, salio na hali ya routers'),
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
            ],
          ),
          Label(s.t('App')),
          MenuGroup(
            children: [
              MenuRow(
                icon: Icons.system_update_rounded,
                color: Brand.green,
                title: s.t('Angalia toleo jipya'),
                subtitle: s.t('Sasisha app bila kwenda website'),
                onTap: () async {
                  final shown = await checkForUpdate(context, s, force: true);
                  if (!context.mounted || shown == true) return;
                  showNotice(
                    context,
                    shown == null ? NoticeKind.error : NoticeKind.success,
                    shown == null ? s.t('Hakuna mtandao. Angalia internet yako.') : s.t('Una toleo jipya zaidi'),
                  );
                },
              ),
              FutureBuilder<PackageInfo>(
                future: PackageInfo.fromPlatform(),
                builder: (_, snap) => MenuRow(
                  icon: Icons.info_outline_rounded,
                  color: Brand.cyan,
                  title: s.t('Toleo la app'),
                  trailing: Text(
                    snap.hasData ? snap.data!.version : '…',
                    style: TextStyle(color: soft, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          SignOutButton(s: s),
          const SizedBox(height: 28),
          const AppVersion(),
        ],
      ),
    );
  }
}

/// Kadi nne za mwonekano, kila moja na picha ndogo ya rangi zake.
class _LookPicker extends StatelessWidget {
  const _LookPicker();

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final look = LookScope.of(context);
    final options = [
      (Look.classic, s.t('Asili'), s.t('Navy na machungwa'), const [Color(0xFF020B1F), Color(0xFF0E2148), Color(0xFFF5A623)]),
      (Look.dark, s.t('Giza'), s.t('Nyeusi ya kisasa'), const [Color(0xFF05070C), Color(0xFF141A24), Color(0xFFFFFFFF)]),
      (Look.light, s.t('Mwanga'), s.t('Nyeupe angavu'), const [Color(0xFFF3F5F9), Color(0xFFFFFFFF), Color(0xFF0B0F17)]),
      (Look.system, s.t('Simu'), s.t('Inafuata simu yako'), const [Color(0xFF05070C), Color(0xFFF3F5F9), Color(0xFF4D8DFF)]),
    ];
    return GridView.count(
      padding: EdgeInsets.zero,
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.18,
      children: [
        for (final (value, title, sub, colors) in options)
          _LookCard(title: title, sub: sub, colors: colors, split: value == Look.system, selected: look.look == value, onTap: () => look.set(value)),
      ],
    );
  }
}

class _LookCard extends StatelessWidget {
  const _LookCard({required this.title, required this.sub, required this.colors, required this.split, required this.selected, required this.onTap});

  final String title;
  final String sub;
  final List<Color> colors;
  final bool split;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = colors[0], card = colors[1], pill = colors[2];
    return Semantics(
      selected: selected,
      button: true,
      label: title,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Brand.card,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: selected ? Brand.accent : Brand.line, width: selected ? 2 : 1),
            boxShadow: Brand.shadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Picha ndogo ya skrini kwa rangi za mwonekano huo.
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: bg,
                          // Simu: nusu giza, nusu mwanga.
                          gradient: split
                              ? LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [bg, bg, card, card], stops: const [0, .5, .5, 1])
                              : null,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(9),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              height: 16,
                              decoration: BoxDecoration(
                                color: split ? Colors.white.withValues(alpha: .5) : card,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: Colors.black.withValues(alpha: .06)),
                              ),
                            ),
                            const Spacer(),
                            Container(
                              height: 12,
                              width: 46,
                              decoration: BoxDecoration(color: pill, borderRadius: BorderRadius.circular(99)),
                            ),
                          ],
                        ),
                      ),
                      if (selected)
                        Positioned(
                          top: 6,
                          right: 6,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(color: Brand.accent, shape: BoxShape.circle),
                            child: Icon(Icons.check_rounded, size: 14, color: Brand.onAccent),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 9),
              Text(title, style: headline.copyWith(fontSize: 15, color: Brand.text)),
              Text(
                sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: soft, fontSize: 11.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kufuli ya app: kuwasha/kuzima (kwa uthibitisho), alama ya kidole na kubadilisha PIN.
class _SecurityGroup extends StatelessWidget {
  const _SecurityGroup();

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

    return MenuGroup(
      children: [
        MenuRow(
          icon: lock.enabled ? Icons.lock_rounded : Icons.lock_open_rounded,
          color: lock.enabled ? Brand.green : Brand.accent,
          title: s.t('Kufuli ya app'),
          subtitle: lock.enabled ? s.t('Imewashwa · inafunga baada ya sekunde 30 nyuma') : s.t('Imezimwa · mtu yeyote anaweza kufungua'),
          trailing: Switch(value: lock.enabled, onChanged: toggle),
        ),
        if (lock.enabled && lock.biometricAvailable)
          MenuRow(
            icon: Icons.fingerprint_rounded,
            color: Brand.cyan,
            title: s.t('Alama ya kidole'),
            subtitle: s.t('Fungua kwa kidole au uso'),
            trailing: Switch(value: lock.biometric, onChanged: toggleBio),
          ),
        if (lock.enabled) MenuRow(icon: Icons.dialpad_rounded, color: Brand.violet, title: s.t('Badilisha PIN'), onTap: changePin),
      ],
    );
  }
}
