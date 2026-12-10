import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/common.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _hide = true;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final s = AppScope.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await s.signIn(_phone.text.trim(), _password.text);
    } catch (e) {
      setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      body: NightBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
            children: [
              Row(children: [
                const Spacer(),
                _LangPill(lang: s.lang, onChanged: s.setLang),
              ]),
              const SizedBox(height: 36),
              Center(
                child: Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    gradient: Brand.grad,
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: [BoxShadow(color: Brand.orange.withValues(alpha: .5), blurRadius: 40, spreadRadius: -6)],
                  ),
                  child: const Icon(Icons.wifi_rounded, size: 46, color: Color(0xFF2A1702)),
                ),
              ),
              const SizedBox(height: 18),
              Center(
                child: Text.rich(TextSpan(children: [
                  TextSpan(text: 'JamiiLite ', style: headline.copyWith(fontSize: 26)),
                  TextSpan(text: '5G', style: headline.copyWith(fontSize: 26, color: Brand.orange)),
                ])),
              ),
              const SizedBox(height: 34),
              Text(s.t('Karibu tena'), style: headline.copyWith(fontSize: 28)),
              const SizedBox(height: 6),
              Text(s.t('Ingia kuona mauzo ya WiFi yako'), style: const TextStyle(color: Brand.muted, fontSize: 15)),
              const SizedBox(height: 26),
              TextField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                autofillHints: const [AutofillHints.telephoneNumber],
                textInputAction: TextInputAction.next,
                style: const TextStyle(fontSize: 17, letterSpacing: .5),
                decoration: InputDecoration(labelText: s.t('Namba ya simu'), hintText: '0712 345 678', prefixIcon: const Icon(Icons.phone_iphone_rounded)),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _password,
                obscureText: _hide,
                autofillHints: const [AutofillHints.password],
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: s.t('Password'),
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _hide = !_hide),
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Brand.red.withValues(alpha: .12), borderRadius: BorderRadius.circular(14)),
                  child: Text(_error!, style: const TextStyle(color: Brand.red)),
                ),
              ],
              const SizedBox(height: 22),
              PrimaryButton(label: s.t('Ingia'), busy: _busy, icon: Icons.arrow_forward_rounded, onPressed: _submit),
              const SizedBox(height: 18),
              Center(
                child: TextButton(
                  onPressed: () => launchUrl(Uri.parse('$apiBase/jisajili/'), mode: LaunchMode.externalApplication),
                  child: Text(s.t('Huna akaunti? Jisajili kwenye website'), style: const TextStyle(color: Brand.cyan)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LangPill extends StatelessWidget {
  const _LangPill({required this.lang, required this.onChanged});

  final String lang;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget chip(String code) => GestureDetector(
          onTap: () => onChanged(code),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(color: lang == code ? Colors.white.withValues(alpha: .14) : Colors.transparent, borderRadius: BorderRadius.circular(99)),
            child: Text(code.toUpperCase(), style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: lang == code ? Brand.orange : Brand.muted)),
          ),
        );
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(99), border: Border.all(color: Brand.line)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [chip('en'), chip('sw')]),
    );
  }
}

class LangPill extends _LangPill {
  const LangPill({required super.lang, required super.onChanged});
}
