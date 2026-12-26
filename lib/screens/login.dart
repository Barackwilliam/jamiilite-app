import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/kit.dart';
import '../widgets/ui.dart';
import 'signup.dart';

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

  bool _form = false;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return PopScope(
      canPop: !_form,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && _form) setState(() => _form = false);
      },
      child: Scaffold(
        backgroundColor: Brand.bg,
        resizeToAvoidBottomInset: true,
        body: Stack(
          children: [
            const Positioned.fill(child: _Glow()),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              if (_form)
                                GlassIcon(icon: Icons.arrow_back_rounded, size: 42, onTap: () => setState(() => _form = false))
                              else ...[
                                const BrandLogo(size: 38, glow: false),
                                const SizedBox(width: 10),
                                Text('JamiiLite 5G', style: headline.copyWith(fontSize: 18, color: Brand.text)),
                              ],
                              const Spacer(),
                              _LangPill(lang: s.lang, onChanged: s.setLang),
                            ],
                          ),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 380),
                            switchInCurve: Curves.easeOutCubic,
                            transitionBuilder: (child, anim) => FadeTransition(
                              opacity: anim,
                              child: SlideTransition(
                                position: Tween(begin: const Offset(0, .04), end: Offset.zero).animate(anim),
                                child: child,
                              ),
                            ),
                            child: _form ? _signIn(s, box.maxHeight) : _welcome(s, box.maxHeight),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _welcome(Session s, double h) {
    return Column(
      key: const ValueKey('welcome'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: h * .03),
        const _LogoArt(),
        SizedBox(height: h * .03),
        Text(
          s.t('Biashara yako ya WiFi, mfukoni mwako.'),
          textAlign: TextAlign.center,
          style: headline.copyWith(fontSize: 32, color: Brand.text, height: 1.12, letterSpacing: -.8),
        ),
        const SizedBox(height: 10),
        Text(
          s.t('Uza. Unganisha. Lipwa. Rudia.'),
          textAlign: TextAlign.center,
          style: TextStyle(color: Brand.muted, fontSize: 15),
        ),
        SizedBox(height: h * .05),
        GoldButton(label: s.t('Ingia'), icon: null, onTap: () => setState(() => _form = true)),
        const SizedBox(height: 12),
        GhostButton(label: s.t('Fungua akaunti'), height: 58, onTap: () => showSignupSheet(context)),
        const SizedBox(height: 14),
        Text(
          s.t('Siku za bure kwanza · Lipa kwa simu'),
          textAlign: TextAlign.center,
          style: TextStyle(color: Brand.muted, fontSize: 12.5),
        ),
      ],
    );
  }

  Widget _signIn(Session s, double h) {
    return Column(
      key: const ValueKey('form'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: h * .05),
        Text(s.t('Karibu tena'), style: headline.copyWith(fontSize: 34, color: Brand.text, letterSpacing: -.8)),
        const SizedBox(height: 6),
        Text(s.t('Ingia kuona mauzo ya WiFi yako'), style: TextStyle(color: Brand.muted, fontSize: 15)),
        const SizedBox(height: 28),
        AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppField(
                controller: _phone,
                label: s.t('Namba ya simu'),
                hint: '0712 345 678',
                icon: Icons.phone_iphone_rounded,
                keyboard: TextInputType.phone,
                autofill: AutofillHints.telephoneNumber,
                action: TextInputAction.next,
                autofocus: true,
              ),
              const SizedBox(height: 14),
              AppField(
                controller: _password,
                label: s.t('Password'),
                hint: '••••••••',
                icon: Icons.lock_outline_rounded,
                obscure: _hide,
                autofill: AutofillHints.password,
                onSubmitted: (_) => _submit(),
                trailing: IconButton(
                  splashRadius: 20,
                  icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: Brand.muted, size: 21),
                  onPressed: () => setState(() => _hide = !_hide),
                ),
              ),
            ],
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          child: _error == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Notice(kind: NoticeKind.error, title: _error!),
                ),
        ),
        const SizedBox(height: 24),
        GoldButton(label: s.t('Ingia'), busy: _busy, onTap: _submit),
        const SizedBox(height: 18),
        Center(
          child: TextButton(
            onPressed: () => showSignupSheet(context),
            child: Text.rich(
              TextSpan(
                text: '${s.t('Mgeni?')} ',
                style: TextStyle(color: Brand.muted, fontSize: 14),
                children: [
                  TextSpan(
                    text: s.t('Fungua akaunti'),
                    style: TextStyle(color: Brand.text, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Mwanga wa "sayari" chini ya skrini ya kukaribisha.
class _Glow extends StatelessWidget {
  const _Glow();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _GlowPainter(Brand.accent, Brand.violet, Brand.dark));
  }
}

class _GlowPainter extends CustomPainter {
  _GlowPainter(this.a, this.b, this.dark);

  final Color a, b;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final center = Offset(w / 2, h * 1.32);
    final r = w * 1.05;
    canvas.drawCircle(
      center,
      r * 1.25,
      Paint()
        ..shader = RadialGradient(
          colors: [
            a.withValues(alpha: dark ? .28 : .14),
            a.withValues(alpha: 0),
          ],
          stops: const [.6, 1],
        ).createShader(Rect.fromCircle(center: center, radius: r * 1.25)),
    );
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..shader = LinearGradient(
          colors: [
            a.withValues(alpha: 0),
            b.withValues(alpha: dark ? .9 : .6),
            a.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );
    final top = Offset(w * .8, -h * .05);
    canvas.drawCircle(
      top,
      w * .7,
      Paint()
        ..shader = RadialGradient(
          colors: [
            b.withValues(alpha: dark ? .12 : .06),
            b.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: top, radius: w * .7)),
    );
  }

  @override
  bool shouldRepaint(_GlowPainter old) => old.dark != dark || old.a != a;
}

/// Picha ya kukaribisha: logo kubwa ya Muhuri ndani ya duara la vistari, na nukta inayozunguka polepole.
class _LogoArt extends StatefulWidget {
  const _LogoArt();

  @override
  State<_LogoArt> createState() => _LogoArtState();
}

class _LogoArtState extends State<_LogoArt> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 14))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 320,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, _) => CustomPaint(painter: _OrbitPainter(_c.value, Brand.fg, Brand.accent)),
            ),
          ),
          Container(
            width: 210,
            height: 210,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: Brand.accent.withValues(alpha: Brand.dark ? .22 : .16), blurRadius: 60, spreadRadius: 6),
                BoxShadow(
                  color: Colors.black.withValues(alpha: Brand.dark ? .45 : .12),
                  blurRadius: 34,
                  offset: const Offset(0, 18),
                ),
              ],
            ),
            child: const BrandLogo(size: 210, glow: false),
          ),
        ],
      ),
    );
  }
}

class _OrbitPainter extends CustomPainter {
  _OrbitPainter(this.t, this.fg, this.accent);

  final double t;
  final Color fg, accent;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final outer = math.min(size.width, size.height) / 2 - 4;
    final inner = outer - 32;
    // duara la nje la vistari
    final dash = Paint()
      ..color = fg.withValues(alpha: .22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    const n = 56;
    for (var i = 0; i < n; i++) {
      canvas.drawArc(Rect.fromCircle(center: c, radius: outer), i * 2 * math.pi / n, math.pi / n * .9, false, dash);
    }
    // pete nyembamba ya rangi ya chapa
    canvas.drawCircle(
      c,
      inner,
      Paint()
        ..color = accent.withValues(alpha: .22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    // nukta inayozunguka kwenye pete ya ndani
    final a = t * 2 * math.pi - math.pi / 8;
    final o = c + Offset(math.cos(a), math.sin(a)) * inner;
    canvas.drawCircle(o, 10, Paint()..color = accent.withValues(alpha: .18));
    canvas.drawCircle(o, 4, Paint()..color = accent);
  }

  @override
  bool shouldRepaint(_OrbitPainter old) => old.t != t || old.accent != accent || old.fg != fg;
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
        decoration: BoxDecoration(color: lang == code ? Brand.pill : Colors.transparent, borderRadius: BorderRadius.circular(99)),
        child: Text(
          code.toUpperCase(),
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: lang == code ? Brand.onPill : Brand.muted),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        color: Brand.card,
        border: Border.all(color: Brand.line),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [chip('en'), chip('sw')]),
    );
  }
}

class LangPill extends _LangPill {
  const LangPill({required super.lang, required super.onChanged});
}
