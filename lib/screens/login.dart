import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/common.dart';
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

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final h = MediaQuery.sizeOf(context).height;
    return Scaffold(
      backgroundColor: const Color(0xFF01061C),
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          const Positioned.fill(child: _Aurora()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                        child: Row(
                          children: [
                            const Spacer(),
                            _LangPill(lang: s.lang, onChanged: s.setLang),
                          ],
                        ),
                      ),
                      SizedBox(height: h * .035),
                      const _HaloLogo(),
                      SizedBox(height: h * .04),
                      _card(s),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(Session s) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.white.withValues(alpha: .085), Colors.white.withValues(alpha: .025)],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: .10)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(s.t('Karibu tena'), style: headline.copyWith(fontSize: 26, color: Colors.white)),
                const SizedBox(height: 6),
                Text(s.t('Ingia kuona mauzo ya WiFi yako'), style: const TextStyle(color: Color(0xFF9AA8C7), fontSize: 14.5)),
                const SizedBox(height: 24),
                _Field(
                  controller: _phone,
                  label: s.t('Namba ya simu'),
                  hint: '0712 345 678',
                  icon: Icons.phone_iphone_rounded,
                  keyboard: TextInputType.phone,
                  autofill: AutofillHints.telephoneNumber,
                  action: TextInputAction.next,
                ),
                const SizedBox(height: 14),
                _Field(
                  controller: _password,
                  label: s.t('Password'),
                  hint: '••••••••',
                  icon: Icons.lock_outline_rounded,
                  obscure: _hide,
                  autofill: AutofillHints.password,
                  onSubmitted: (_) => _submit(),
                  trailing: IconButton(
                    splashRadius: 20,
                    icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: const Color(0xFF9AA8C7), size: 21),
                    onPressed: () => setState(() => _hide = !_hide),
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
                const SizedBox(height: 22),
                _GoldButton(label: s.t('Ingia'), busy: _busy, onTap: _submit),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(child: Divider(color: Colors.white.withValues(alpha: .08))),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(s.t('Mgeni?'), style: const TextStyle(color: Color(0xFF7D8BAA), fontSize: 12.5)),
                    ),
                    Expanded(child: Divider(color: Colors.white.withValues(alpha: .08))),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 52,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(color: Colors.white.withValues(alpha: .16)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      backgroundColor: Colors.white.withValues(alpha: .03),
                    ),
                    onPressed: () => launchUrl(Uri.parse('$apiBase/jisajili/'), mode: LaunchMode.externalApplication),
                    child: Text(s.t('Fungua akaunti'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Mandharinyuma: navy ya usiku, mawingu ya bluu na dhahabu yanayoelea polepole (rangi za logo).
class _Aurora extends StatefulWidget {
  const _Aurora();

  @override
  State<_Aurora> createState() => _AuroraState();
}

class _AuroraState extends State<_Aurora> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 14))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) => CustomPaint(painter: _AuroraPainter(_c.value)),
      ),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF041140), Color(0xFF020928), Color(0xFF01051A)],
        ).createShader(rect),
    );
    final a = t * 2 * math.pi;
    void blob(Offset c, double r, Color color) {
      canvas.drawCircle(
        c,
        r,
        Paint()..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    final w = size.width, h = size.height;
    blob(Offset(w * (.5 + .12 * math.sin(a)), h * (.2 + .03 * math.cos(a))), w * .85, const Color(0x661E6BFF));
    blob(Offset(w * (.95 + .06 * math.cos(a)), h * (.05 + .03 * math.sin(a))), w * .55, const Color(0x3322D3FF));
    blob(Offset(w * (.05 + .08 * math.sin(a + 2)), h * (.62 + .04 * math.cos(a + 1))), w * .7, const Color(0x24FFB627));
    // nyota ndogo
    final dot = Paint()..color = Colors.white;
    final rnd = math.Random(7);
    for (var i = 0; i < 46; i++) {
      final x = rnd.nextDouble() * w, y = rnd.nextDouble() * h * .55;
      final tw = .25 + .55 * (.5 + .5 * math.sin(a * 2 + i));
      dot.color = Colors.white.withValues(alpha: .10 + .25 * tw * rnd.nextDouble());
      canvas.drawCircle(Offset(x, y), rnd.nextDouble() * 1.1 + .3, dot);
    }
  }

  @override
  bool shouldRepaint(_AuroraPainter old) => old.t != t;
}

/// Logo yenye pete za mawimbi zinazotoka nje kama ishara ya WiFi.
class _HaloLogo extends StatefulWidget {
  const _HaloLogo();

  @override
  State<_HaloLogo> createState() => _HaloLogoState();
}

class _HaloLogoState extends State<_HaloLogo> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const size = 150.0;
    return SizedBox(
      width: 260,
      height: 230,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, child) {
          final float = math.sin(_c.value * 2 * math.pi) * 4;
          return Stack(
            alignment: Alignment.center,
            children: [
              for (var i = 0; i < 3; i++) _ring(((_c.value + i / 3) % 1)),
              Transform.translate(offset: Offset(0, float), child: child),
            ],
          );
        },
        child: const BrandLogo(size: size),
      ),
    );
  }

  Widget _ring(double p) {
    final d = 150 + 110 * p;
    return IgnorePointer(
      child: Container(
        width: d,
        height: d,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(d * .26),
          border: Border.all(color: const Color(0xFF3FA2FF).withValues(alpha: (1 - p) * .35), width: 1.2),
        ),
      ),
    );
  }
}

/// Sehemu ya kuandika: kioo, na mpaka wa dhahabu unaowaka ukiigusa.
class _Field extends StatefulWidget {
  const _Field({
    required this.controller,
    required this.label,
    required this.icon,
    this.hint,
    this.keyboard,
    this.autofill,
    this.action,
    this.obscure = false,
    this.onSubmitted,
    this.trailing,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final IconData icon;
  final TextInputType? keyboard;
  final String? autofill;
  final TextInputAction? action;
  final bool obscure;
  final ValueChanged<String>? onSubmitted;
  final Widget? trailing;

  @override
  State<_Field> createState() => _FieldState();
}

class _FieldState extends State<_Field> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final on = _focus.hasFocus;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            widget.label,
            style: TextStyle(color: on ? Brand.yellow : const Color(0xFFB4C0DA), fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          height: 58,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: on ? .30 : .22),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: on ? Brand.yellow.withValues(alpha: .85) : Colors.white.withValues(alpha: .09), width: on ? 1.4 : 1),
            boxShadow: on ? [BoxShadow(color: Brand.orange.withValues(alpha: .22), blurRadius: 18, spreadRadius: -4)] : null,
          ),
          child: Row(
            children: [
              const SizedBox(width: 16),
              Icon(widget.icon, size: 21, color: on ? Brand.yellow : const Color(0xFF8A98B3)),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  obscureText: widget.obscure,
                  keyboardType: widget.keyboard,
                  textInputAction: widget.action,
                  autofillHints: widget.autofill == null ? null : [widget.autofill!],
                  onSubmitted: widget.onSubmitted,
                  cursorColor: Brand.yellow,
                  style: const TextStyle(fontSize: 16.5, color: Colors.white, letterSpacing: .4),
                  decoration: InputDecoration(
                    isCollapsed: true,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    hintText: widget.hint,
                    hintStyle: TextStyle(color: Colors.white.withValues(alpha: .28)),
                  ),
                ),
              ),
              if (widget.trailing != null) widget.trailing! else const SizedBox(width: 16),
            ],
          ),
        ),
      ],
    );
  }
}

/// Kitufe cha dhahabu chenye mng'ao unaopita juu yake.
class _GoldButton extends StatefulWidget {
  const _GoldButton({required this.label, required this.onTap, this.busy = false});

  final String label;
  final VoidCallback onTap;
  final bool busy;

  @override
  State<_GoldButton> createState() => _GoldButtonState();
}

class _GoldButtonState extends State<_GoldButton> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..repeat();
  bool _down = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF2A1702);
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.busy ? null : widget.onTap,
      child: AnimatedScale(
        scale: _down ? .97 : 1,
        duration: const Duration(milliseconds: 120),
        child: Container(
          height: 58,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(colors: [Color(0xFFFFD45C), Brand.yellow, Brand.orange2], stops: [0, .45, 1]),
            boxShadow: [BoxShadow(color: Brand.orange.withValues(alpha: .5), blurRadius: 28, offset: const Offset(0, 12), spreadRadius: -12)],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            alignment: Alignment.center,
            children: [
              AnimatedBuilder(
                animation: _c,
                builder: (_, _) => Positioned.fill(
                  child: FractionalTranslation(
                    translation: Offset(-1.2 + 2.4 * Curves.easeInOut.transform((_c.value * 1.6).clamp(0, 1)), 0),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.white.withValues(alpha: 0), Colors.white.withValues(alpha: .35), Colors.white.withValues(alpha: 0)],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              widget.busy
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: ink))
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(widget.label, style: headline.copyWith(fontSize: 17, color: ink)),
                        const SizedBox(width: 10),
                        const Icon(Icons.arrow_forward_rounded, color: ink, size: 20),
                      ],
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
        child: Text(
          code.toUpperCase(),
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: lang == code ? Brand.orange : Brand.muted),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        color: Colors.white.withValues(alpha: .05),
        border: Border.all(color: Colors.white.withValues(alpha: .12)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [chip('en'), chip('sw')]),
    );
  }
}

class LangPill extends _LangPill {
  const LangPill({required super.lang, required super.onChanged});
}
