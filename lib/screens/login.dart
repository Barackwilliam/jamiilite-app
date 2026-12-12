import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/kit.dart';
import '../widgets/ui.dart';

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
        const _TicketArt(),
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
        GhostButton(
          label: s.t('Fungua akaunti'),
          height: 58,
          onTap: () => launchUrl(Uri.parse('$apiBase/jisajili/'), mode: LaunchMode.externalApplication),
        ),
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
            onPressed: () => launchUrl(Uri.parse('$apiBase/jisajili/'), mode: LaunchMode.externalApplication),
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

/// Picha ya kukaribisha: nembo ya WiFi juu ya tao, na vocha mbili zinazoelea.
class _TicketArt extends StatefulWidget {
  const _TicketArt();

  @override
  State<_TicketArt> createState() => _TicketArtState();
}

class _TicketArtState extends State<_TicketArt> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 5))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return SizedBox(
      height: 300,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) {
          final f = math.sin(_c.value * 2 * math.pi);
          return Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Positioned.fill(child: CustomPaint(painter: _ArcPainter(Brand.fg))),
              Positioned(
                top: 6 + f * 3,
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Brand.pill,
                    boxShadow: [BoxShadow(color: Brand.accent.withValues(alpha: .35), blurRadius: 34, spreadRadius: -4)],
                  ),
                  child: Icon(Icons.wifi_rounded, color: Brand.onPill, size: 32),
                ),
              ),
              Positioned(
                top: 74 - f * 4,
                right: -6,
                child: Transform.rotate(
                  angle: -.16,
                  child: _Ticket(place: 'Kariakoo Hotspot', code: 'P4XN-2HD', price: 'Tsh 500', time: s.t('Saa 1'), faded: true),
                ),
              ),
              Positioned(
                top: 128 + f * 4,
                left: 4,
                child: Transform.rotate(
                  angle: -.16,
                  child: _Ticket(place: 'Kariakoo Hotspot', code: 'K7Q2-M9AB', price: 'Tsh 1,000', time: s.t('Saa 24')),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  _ArcPainter(this.fg);

  final Color fg;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCenter(center: Offset(size.width / 2, size.height * .78), width: size.width * .95, height: size.height * 1.25);
    final paint = Paint()
      ..color = fg.withValues(alpha: .22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    // Tao la vistari (dashed) kutoka kushoto kwenda kulia, juu ya vocha.
    const dashes = 34;
    for (var i = 0; i < dashes; i++) {
      final start = math.pi + i * math.pi / dashes;
      canvas.drawArc(rect, start, math.pi / dashes * .55, false, paint);
    }
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.fg != fg;
}

class _Ticket extends StatelessWidget {
  const _Ticket({required this.place, required this.code, required this.price, required this.time, this.faded = false});

  final String place;
  final String code;
  final String price;
  final String time;
  final bool faded;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: 1,
      child: Container(
        width: 236,
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: Brand.dark ? const Color(0xE6151B26) : const Color(0xF2FFFFFF),
          border: Border.all(color: Brand.fg.withValues(alpha: Brand.dark ? .1 : .08)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: Brand.dark ? .45 : .1),
              blurRadius: 30,
              offset: const Offset(0, 16),
              spreadRadius: -8,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(place, style: TextStyle(color: Brand.muted, fontSize: 11)),
                const Spacer(),
                Text('JamiiLite', style: TextStyle(color: Brand.muted, fontSize: 11)),
              ],
            ),
            const SizedBox(height: 10),
            Text(code, style: headline.copyWith(fontSize: 24, color: Brand.text, letterSpacing: .5)),
            Text('Voucher · WiFi', style: TextStyle(color: Brand.muted, fontSize: 11)),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: Brand.green),
                ),
                const SizedBox(width: 6),
                Text(time, style: TextStyle(color: Brand.text2, fontSize: 12)),
                const Spacer(),
                Text(price, style: headline.copyWith(fontSize: 18, color: Brand.text)),
              ],
            ),
          ],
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
