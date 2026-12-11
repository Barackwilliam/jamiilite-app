import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../session.dart';
import '../theme.dart';
import '../widgets/ui.dart';

/// Kufuli: app ikifunguliwa (au ikirudi baada ya muda), mmiliki athibitishe kwa kidole au PIN.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key, required this.onUnlock, this.startWithPin = false, this.onBiometric, this.onPin});

  final VoidCallback onUnlock;
  final bool startWithPin;
  final Future<bool> Function()? onBiometric;
  final Future<bool> Function(String pin)? onPin;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> with TickerProviderStateMixin {
  late final _spin = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
  late final _breathe = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat(reverse: true);
  late bool _pin = widget.startWithPin;
  String _entered = '';
  bool _wrong = false;

  @override
  void dispose() {
    _spin.dispose();
    _breathe.dispose();
    super.dispose();
  }

  Future<void> _tap(String d) async {
    if (_entered.length >= 4) return;
    setState(() {
      _entered += d;
      _wrong = false;
    });
    if (_entered.length == 4 && widget.onPin != null) {
      final ok = await widget.onPin!(_entered);
      if (!mounted) return;
      if (ok) {
        widget.onUnlock();
      } else {
        setState(() {
          _wrong = true;
          _entered = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      backgroundColor: Brand.night,
      body: Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(decoration: BoxDecoration(gradient: Brand.background)),
          ),
          // Mwanga laini nyuma ya sensor
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _breathe,
              builder: (_, _) => DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, .15),
                    radius: .75 + .08 * _breathe.value,
                    colors: [Brand.orange.withValues(alpha: .16), Brand.orange.withValues(alpha: 0)],
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(center: const Alignment(1, -1.2), radius: 1, colors: [const Color(0x55005AC8), const Color(0x00005AC8)]),
              ),
            ),
          ),
          Positioned.fill(
            child: SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 48),
                  const _Brandmark(),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 320),
                      switchInCurve: Curves.easeOutCubic,
                      transitionBuilder: (child, a) => FadeTransition(
                        opacity: a,
                        child: SlideTransition(
                          position: Tween(begin: const Offset(0, .04), end: Offset.zero).animate(a),
                          child: child,
                        ),
                      ),
                      child: _pin ? _pinPad(s) : _fingerprint(s),
                    ),
                  ),
                  if (!_pin)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 28),
                      child: _GlassPill(
                        icon: Icons.dialpad_rounded,
                        label: s.t('Tumia PIN'),
                        onTap: () => setState(() {
                          _pin = true;
                          _entered = '';
                        }),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fingerprint(Session s) {
    return Column(
      key: const ValueKey('fp'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: () async {
            final ok = await (widget.onBiometric?.call() ?? Future.value(false));
            if (ok) widget.onUnlock();
          },
          child: SizedBox(
            width: 210,
            height: 210,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Pete ya mwanga inayozunguka
                AnimatedBuilder(
                  animation: _spin,
                  builder: (_, _) => Transform.rotate(
                    angle: _spin.value * 2 * math.pi,
                    child: Container(
                      width: 176,
                      height: 176,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: SweepGradient(
                          colors: [
                            Brand.orange.withValues(alpha: 0),
                            Brand.orange.withValues(alpha: 0),
                            Brand.yellow.withValues(alpha: .9),
                            Brand.orange2,
                            Brand.orange.withValues(alpha: 0),
                          ],
                          stops: const [0, .45, .75, .9, 1],
                        ),
                      ),
                    ),
                  ),
                ),
                Container(
                  width: 170,
                  height: 170,
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF071530)),
                ),
                Container(
                  width: 128,
                  height: 128,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Colors.white.withValues(alpha: .10), Colors.white.withValues(alpha: .02)],
                    ),
                    border: Border.all(color: Colors.white.withValues(alpha: .10)),
                    boxShadow: [BoxShadow(color: Brand.orange.withValues(alpha: .25), blurRadius: 40, spreadRadius: -6)],
                  ),
                  child: ShaderMask(
                    shaderCallback: (r) => Brand.grad.createShader(r),
                    child: const Icon(Icons.fingerprint_rounded, size: 76, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 26),
        Text(s.t('Gusa kufungua'), style: headline.copyWith(fontSize: 18, letterSpacing: 0)),
      ],
    );
  }

  Widget _pinPad(Session s) {
    Widget key(String label, {Widget? child, VoidCallback? onTap}) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap ?? () => _tap(label),
          child: Ink(
            width: 74,
            height: 74,
            decoration: child != null
                ? null
                : BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Colors.white.withValues(alpha: .09), Colors.white.withValues(alpha: .03)],
                    ),
                    border: Border.all(color: Colors.white.withValues(alpha: .09)),
                  ),
            child: Center(
              child: child ?? Text(label, style: headline.copyWith(fontSize: 27, fontWeight: FontWeight.w700, letterSpacing: 0)),
            ),
          ),
        ),
      ),
    );
    return Column(
      key: const ValueKey('pin'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          _wrong ? s.t('PIN si sahihi, jaribu tena') : s.t('Weka PIN'),
          style: headline.copyWith(fontSize: 17, letterSpacing: 0, color: _wrong ? const Color(0xFFFF6B6B) : Brand.text),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < 4; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutBack,
                margin: const EdgeInsets.symmetric(horizontal: 7),
                width: i < _entered.length ? 34 : 14,
                height: 14,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  gradient: i < _entered.length ? Brand.grad : null,
                  color: i < _entered.length ? null : Colors.white.withValues(alpha: .14),
                ),
              ),
          ],
        ),
        const SizedBox(height: 34),
        for (final row in [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (final d in row) key(d)]),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            key(
              '',
              child: ShaderMask(
                shaderCallback: (r) => Brand.grad.createShader(r),
                child: const Icon(Icons.fingerprint_rounded, size: 34, color: Colors.white),
              ),
              onTap: () => setState(() => _pin = false),
            ),
            key('0'),
            key(
              '',
              child: const Icon(Icons.backspace_outlined, size: 26, color: Brand.muted),
              onTap: () => setState(() => _entered = _entered.isEmpty ? '' : _entered.substring(0, _entered.length - 1)),
            ),
          ],
        ),
      ],
    );
  }
}

/// Nembo na jina la app: JamiiLite 5G.
class _Brandmark extends StatelessWidget {
  const _Brandmark();

  @override
  Widget build(BuildContext context) => const BrandLogo(size: 132);
}

class _GlassPill extends StatelessWidget {
  const _GlassPill({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(99),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .07),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: Colors.white.withValues(alpha: .12)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 19, color: Brand.text),
              const SizedBox(width: 9),
              Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
            ],
          ),
        ),
      ),
    );
  }
}
