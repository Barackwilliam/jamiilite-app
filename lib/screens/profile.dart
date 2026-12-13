import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../format.dart';
import '../picker.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/kit.dart';
import '../widgets/ui.dart';

/// Wasifu wa biashara: logo (inaonekana kwa wateja kwenye ukurasa wa kulipia), jina na namba ya kupokea pesa.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final Session _s = AppScope.of(context);
  final _name = TextEditingController();
  final _phone = TextEditingController();
  bool _filled = false;
  bool _saving = false;
  bool _uploading = false;
  Map<String, String> _errors = {};

  /// Wasifu ukifika baada ya ukurasa kufunguka (mtandao wa polepole), jaza sehemu mara moja.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final owner = AppScope.of(context).owner;
    if (_filled || owner == null) return;
    _filled = true;
    _name.text = '${owner['business_name'] ?? ''}';
    _phone.text = phoneDisplay(owner['phone'] as String?);
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  String _digits(String v) => v.replaceAll(RegExp(r'\D'), '');

  bool get _phoneChanged {
    final now = _digits(_phone.text);
    final was = '${_s.owner?['phone'] ?? ''}';
    final local = was.startsWith('255') ? '0${was.substring(3)}' : was;
    return now != local && now != was;
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    String? password;
    if (_phoneChanged) {
      password = await _askPassword();
      if (password == null) return;
    }
    setState(() {
      _saving = true;
      _errors = {};
    });
    try {
      final data = await _s.api.patch('me/', {'business_name': _name.text.trim(), 'phone': _phone.text.trim(), 'password': ?password});
      _s.updateOwner(data);
      _phone.text = phoneDisplay(data['phone'] as String?);
      if (mounted) showNotice(context, NoticeKind.success, _s.t('Wasifu umehifadhiwa'));
    } catch (e) {
      setState(() => _errors = e is ApiException && e.fields.isNotEmpty ? e.fields : {'detail': errorText(e)});
      if (_errors['password'] != null && mounted) showNotice(context, NoticeKind.error, _errors['password']!);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Namba ya kupokea pesa ikibadilika, password inahitajika (simu ikiibiwa, token peke yake isitoshe).
  Future<String?> _askPassword() {
    final controller = TextEditingController();
    return showGlassSheet<String>(
      context,
      title: _s.t('Thibitisha ni wewe'),
      subtitle: _s.t('Pesa zako zitatumwa kwenye namba mpya. Andika password yako kuthibitisha.'),
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppField(
            controller: controller,
            label: _s.t('Password'),
            icon: Icons.lock_outline_rounded,
            obscure: true,
            autofocus: true,
            onSubmitted: (v) => Navigator.pop(ctx, v),
          ),
          const SizedBox(height: 18),
          GoldButton(label: _s.t('Thibitisha'), icon: Icons.check_rounded, onTap: () => Navigator.pop(ctx, controller.text)),
        ],
      ),
    ).then((v) => (v == null || v.isEmpty) ? null : v);
  }

  Future<void> _pickLogo() async {
    final image = await pickImage();
    if (image == null || !mounted) return;
    await _uploadLogo(() => _s.api.upload('me/', const {}, field: 'logo', bytes: image.bytes, filename: image.filename), _s.t('Logo imehifadhiwa'));
  }

  Future<void> _removeLogo() async {
    final ok = await confirmSheet(
      context,
      title: _s.t('Ondoa logo?'),
      message: _s.t('Wateja wataona jina la biashara peke yake kwenye ukurasa wa kulipia.'),
      confirm: _s.t('Ndiyo, ondoa'),
      cancel: _s.t('Hapana, acha'),
      icon: Icons.delete_outline_rounded,
      danger: true,
    );
    if (ok) await _uploadLogo(() => _s.api.upload('me/', const {'remove_logo': 'true'}), _s.t('Logo imeondolewa'));
  }

  Future<void> _uploadLogo(Future<Map<String, dynamic>> Function() call, String done) async {
    setState(() => _uploading = true);
    try {
      _s.updateOwner(await call());
      HapticFeedback.lightImpact();
      if (mounted) showNotice(context, NoticeKind.success, done);
    } catch (e) {
      if (mounted) showNotice(context, NoticeKind.error, errorText(e));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final owner = s.owner ?? {};
    final logo = owner['logo_url'] as String?;
    final hasLogo = (logo ?? '').isNotEmpty;

    return SubPage(
      title: s.t('Wasifu wa biashara'),
      subtitle: s.t('Wateja wako wanaona hivi'),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 40),
        children: [
          Glass(
            glow: Brand.accent,
            padding: const EdgeInsets.fromLTRB(18, 24, 18, 18),
            child: Column(
              children: [
                GestureDetector(
                  onTap: _uploading ? null : _pickLogo,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Avatar(name: '${owner['business_name'] ?? ''}', logo: logo, size: 112, filled: true),
                      if (_uploading)
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.black.withValues(alpha: .45)),
                            child: const Center(
                              child: SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 2.6, color: Colors.white)),
                            ),
                          ),
                        ),
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: Brand.accent,
                            shape: BoxShape.circle,
                            border: Border.all(color: Brand.card, width: 3),
                          ),
                          child: Icon(Icons.photo_camera_rounded, size: 18, color: Brand.onAccent),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(hasLogo ? s.t('Logo yako') : s.t('Weka logo ya biashara'), style: headline.copyWith(fontSize: 17, color: Brand.text)),
                const SizedBox(height: 4),
                Text(
                  s.t('Inaonekana kwa wateja kwenye ukurasa wa kulipia WiFi. Picha ya mraba inapendeza zaidi.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: soft, fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: GhostButton(
                        label: hasLogo ? s.t('Badilisha') : s.t('Chagua picha'),
                        icon: Icons.image_rounded,
                        height: 48,
                        onTap: _uploading ? () {} : _pickLogo,
                      ),
                    ),
                    if (hasLogo) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: GhostButton(
                          label: s.t('Ondoa'),
                          icon: Icons.delete_outline_rounded,
                          color: Brand.red,
                          height: 48,
                          onTap: _uploading ? () {} : _removeLogo,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          Label(s.t('Taarifa za biashara')),
          AppField(controller: _name, label: s.t('Jina la biashara'), icon: Icons.storefront_rounded, error: _errors['business_name']),
          const SizedBox(height: 14),
          AppField(
            controller: _phone,
            label: s.t('Namba ya kupokea pesa'),
            icon: Icons.phone_android_rounded,
            keyboard: TextInputType.phone,
            error: _errors['phone'],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              s.t('Pesa unazotoa zinatumwa kwenye namba hii. Ukiibadilisha tutakuuliza password.'),
              style: TextStyle(color: soft, fontSize: 12.5, height: 1.4),
            ),
          ),
          if (_errors['detail'] != null) ...[const SizedBox(height: 14), Notice(kind: NoticeKind.error, title: _errors['detail']!)],
          const SizedBox(height: 22),
          GoldButton(label: s.t('Hifadhi mabadiliko'), busy: _saving, onTap: _save, icon: Icons.check_rounded),
        ],
      ),
    );
  }
}
