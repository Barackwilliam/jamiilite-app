import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/kit.dart';
import '../widgets/ui.dart';

/// Kufungua akaunti ndani ya app: karatasi juu ya skrini ya kukaribisha, sehemu tatu tu.
Future<void> showSignupSheet(BuildContext context) {
  final s = AppScope.of(context);
  return showGlassSheet<void>(
    context,
    title: s.t('Fungua akaunti yako'),
    subtitle: s.t('Inachukua chini ya dakika moja.'),
    builder: (_) => const _SignupForm(),
  );
}

class _SignupForm extends StatefulWidget {
  const _SignupForm();

  @override
  State<_SignupForm> createState() => _SignupFormState();
}

class _SignupFormState extends State<_SignupForm> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _hide = true;
  bool _busy = false;
  String? _error;
  Map<String, String> _fields = const {};

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  bool get _nameOk => _name.text.trim().length >= 2;

  // Kama backend (billing.phone): 07xx/06xx, au 255 ikifuatiwa na tarakimu 9.
  bool get _phoneOk {
    final d = _phone.text.replaceAll(RegExp(r'\D'), '');
    return RegExp(r'^0[67]\d{8}$').hasMatch(d) || RegExp(r'^255[67]\d{8}$').hasMatch(d);
  }

  /// 0 = hakuna kitu, 1-4 = dhaifu mpaka imara. Ni mwongozo tu; backend ndiyo inaamua.
  int get _strength {
    final p = _password.text;
    if (p.isEmpty) return 0;
    var n = p.length >= 8 ? 1 : 0;
    if (n == 0) return 1;
    if (RegExp(r'\d').hasMatch(p) && RegExp(r'[A-Za-z]').hasMatch(p)) n++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(p) || RegExp(r'[A-Z]').hasMatch(p)) n++;
    if (p.length >= 12) n++;
    return n;
  }

  Future<void> _submit() async {
    final s = AppScope.of(context);
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _fields = const {};
    });
    try {
      await s.signUp(_name.text.trim(), _phone.text.trim(), _password.text);
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      setState(() {
        _fields = e.fields;
        // kosa lisilo la sehemu fulani (mtandao, kikomo, usajili umefungwa) linaonyeshwa juu ya kitufe
        final known = {'business_name', 'phone', 'password'};
        _error = e.fields.keys.any(known.contains) ? null : e.message;
      });
    } catch (e) {
      setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget? _tick(bool ok) => ok
      ? Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Icon(Icons.check_circle_rounded, color: Brand.green, size: 22),
        )
      : null;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final strength = _strength;
    final labels = ['', s.t('Fupi mno'), s.t('Wastani'), s.t('Nzuri'), s.t('Imara')];
    final colors = [Brand.line, Brand.red, Brand.accent, Brand.green, Brand.green];
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppField(
            controller: _name,
            label: s.t('Jina la biashara'),
            hint: s.t('mfano Kariakoo WiFi'),
            icon: Icons.storefront_outlined,
            autofill: AutofillHints.organizationName,
            action: TextInputAction.next,
            autofocus: true,
            error: _fields['business_name'],
            trailing: _tick(_nameOk),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          AppField(
            controller: _phone,
            label: s.t('Namba ya simu'),
            hint: '0712 345 678',
            icon: Icons.phone_iphone_rounded,
            keyboard: TextInputType.phone,
            autofill: AutofillHints.telephoneNumber,
            action: TextInputAction.next,
            error: _fields['phone'],
            trailing: _tick(_phoneOk),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          AppField(
            controller: _password,
            label: s.t('Password'),
            hint: s.t('Angalau herufi 8'),
            icon: Icons.lock_outline_rounded,
            obscure: _hide,
            autofill: AutofillHints.newPassword,
            error: _fields['password'],
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _submit(),
            trailing: IconButton(
              splashRadius: 20,
              icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: Brand.muted, size: 21),
              onPressed: () => setState(() => _hide = !_hide),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            child: strength == 0
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            for (var i = 1; i <= 4; i++) ...[
                              if (i > 1) const SizedBox(width: 5),
                              Expanded(
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  height: 4,
                                  decoration: BoxDecoration(color: i <= strength ? colors[strength] : Brand.line, borderRadius: BorderRadius.circular(4)),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          labels[strength],
                          style: TextStyle(fontSize: 12.5, color: colors[strength], fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            child: _error == null
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Notice(kind: NoticeKind.error, title: _error!),
                  ),
          ),
          const SizedBox(height: 20),
          GoldButton(label: s.t('Fungua akaunti'), icon: null, busy: _busy, onTap: _nameOk && _phoneOk && strength > 1 ? _submit : null),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: () => launchUrl(Uri.parse('$apiBase/masharti/'), mode: LaunchMode.externalApplication),
              child: Text.rich(
                TextSpan(
                  text: '${s.t('Ukiendelea unakubali')} ',
                  style: TextStyle(color: Brand.muted, fontSize: 12.5),
                  children: [
                    TextSpan(
                      text: s.t('Masharti'),
                      style: TextStyle(color: Brand.text, decoration: TextDecoration.underline),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
