import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../lock.dart';
import '../session.dart';
import '../theme.dart';
import '../widgets/kit.dart';
import '../widgets/ui.dart';

/// Skrini ya kufuli: app ikifunguliwa (au ikirudi baada ya muda), mmiliki athibitishe kwa kidole au PIN.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key, required this.lock, this.startWithPin = false});

  final AppLock lock;
  final bool startWithPin;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> with TickerProviderStateMixin {
  late final _spin = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
  late final _breathe = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat(reverse: true);
  late bool _pin = widget.startWithPin || !widget.lock.biometric;
  bool _asking = false;

  AppLock get _lock => widget.lock;

  @override
  void initState() {
    super.initState();
    // Alama ya kidole inaombwa yenyewe skrini ikifunguka.
    if (!_pin) WidgetsBinding.instance.addPostFrameCallback((_) => _biometric());
  }

  @override
  void dispose() {
    _spin.dispose();
    _breathe.dispose();
    super.dispose();
  }

  Future<void> _biometric() async {
    if (_asking || !mounted) return;
    _asking = true;
    final ok = await _lock.authenticate(AppScope.of(context).t('Fungua JamiiLite 5G'));
    _asking = false;
    if (ok) {
      HapticFeedback.lightImpact();
      _lock.unlock();
    }
  }

  Future<bool> _check(String pin) async {
    final s = AppScope.of(context);
    if (await _lock.checkPin(pin)) {
      _lock.unlock();
      return true;
    }
    if (_lock.triesLeft <= 0) {
      // Majaribio yameisha: ingia upya kwa password.
      await _lock.clear();
      await s.signOut();
    }
    return false;
  }

  Future<void> _forgot() async {
    final s = AppScope.of(context);
    final ok = await confirmSheet(
      context,
      title: s.t('Umesahau PIN?'),
      message: s.t('Utatoka kwenye app. Ingia tena kwa namba ya simu na password, kisha weka PIN mpya.'),
      confirm: s.t('Toka na uingie tena'),
      cancel: s.t('Ghairi'),
      icon: Icons.logout_rounded,
      danger: true,
    );
    if (!ok) return;
    await _lock.clear();
    await s.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      backgroundColor: Brand.bg,
      body: Stack(
        children: [
          Positioned.fill(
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
                    colors: [Brand.accent.withValues(alpha: .16), Brand.accent.withValues(alpha: 0)],
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(1, -1.2),
                  radius: 1,
                  colors: [
                    Brand.violet.withValues(alpha: Brand.dark ? .18 : .08),
                    Brand.violet.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 36),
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
                      child: _pin
                          ? Center(
                              key: const ValueKey('pin'),
                              child: SingleChildScrollView(
                                child: PinPad(
                                  title: s.t('Weka PIN'),
                                  onComplete: _check,
                                  errorText: (_) => _lock.triesLeft <= 2
                                      ? s.t('PIN si sahihi. Majaribio %n yamebaki.').replaceAll('%n', '${_lock.triesLeft}')
                                      : s.t('PIN si sahihi, jaribu tena'),
                                  onBiometric: _lock.biometric ? () => setState(() => _pin = false) : null,
                                ),
                              ),
                            )
                          : _fingerprint(s),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 22),
                    child: _pin
                        ? TextButton(
                            onPressed: _forgot,
                            child: Text(
                              s.t('Umesahau PIN?'),
                              style: TextStyle(color: Brand.muted, fontWeight: FontWeight.w600),
                            ),
                          )
                        : _GlassPill(icon: Icons.dialpad_rounded, label: s.t('Tumia PIN'), onTap: () => setState(() => _pin = true)),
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
          onTap: _biometric,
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
                            Brand.accent.withValues(alpha: 0),
                            Brand.accent.withValues(alpha: 0),
                            Brand.accent.withValues(alpha: .9),
                            Brand.violet,
                            Brand.accent.withValues(alpha: 0),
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
                  decoration: BoxDecoration(shape: BoxShape.circle, color: Brand.bg),
                ),
                Container(
                  width: 128,
                  height: 128,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Brand.fg.withValues(alpha: .10), Brand.fg.withValues(alpha: .02)],
                    ),
                    border: Border.all(color: Brand.fg.withValues(alpha: .10)),
                    boxShadow: [BoxShadow(color: Brand.accent.withValues(alpha: .25), blurRadius: 40, spreadRadius: -6)],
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
}

/// Kibodi ya PIN ya tarakimu 4: vitone, kutikisika na mtetemo PIN ikiwa si sahihi.
class PinPad extends StatefulWidget {
  const PinPad({super.key, required this.title, required this.onComplete, this.subtitle, this.errorText, this.onBiometric});

  final String title;
  final String? subtitle;

  /// Inaitwa tarakimu 4 zikikamilika. false = kosa (tikisa na safisha).
  final Future<bool> Function(String pin) onComplete;

  /// Maandishi ya kosa (yanapewa PIN iliyokosewa).
  final String Function(String pin)? errorText;
  final VoidCallback? onBiometric;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> with SingleTickerProviderStateMixin {
  late final _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  String _entered = '';
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  Future<void> _tap(String d) async {
    if (_busy || _entered.length >= 4) return;
    HapticFeedback.selectionClick();
    setState(() {
      _entered += d;
      _error = null;
    });
    if (_entered.length < 4) return;
    _busy = true;
    final pin = _entered;
    await Future<void>.delayed(const Duration(milliseconds: 120));
    final ok = await widget.onComplete(pin);
    _busy = false;
    if (!mounted) return;
    if (ok) {
      setState(() => _entered = '');
      return;
    }
    HapticFeedback.heavyImpact();
    _shake.forward(from: 0);
    setState(() {
      _error = widget.errorText?.call(pin);
      _entered = '';
    });
  }

  void _back() {
    if (_entered.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _entered = _entered.substring(0, _entered.length - 1));
  }

  Widget _key(String label, {Widget? child, VoidCallback? onTap}) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    child: Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap ?? () => _tap(label),
        child: Ink(
          width: 72,
          height: 72,
          decoration: child != null
              ? null
              : BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Brand.fg.withValues(alpha: .09), Brand.fg.withValues(alpha: .03)],
                  ),
                  border: Border.all(color: Brand.fg.withValues(alpha: .09)),
                ),
          child: Center(
            child: child ?? Text(label, style: headline.copyWith(fontSize: 27, fontWeight: FontWeight.w700, letterSpacing: 0)),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Text(
            error ?? widget.title,
            key: ValueKey(error ?? widget.title),
            textAlign: TextAlign.center,
            style: headline.copyWith(fontSize: 17, letterSpacing: 0, color: error != null ? Brand.red : Brand.text),
          ),
        ),
        if (widget.subtitle != null && error == null) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              widget.subtitle!,
              textAlign: TextAlign.center,
              style: TextStyle(color: Brand.muted, fontSize: 13.5, height: 1.4),
            ),
          ),
        ],
        const SizedBox(height: 20),
        AnimatedBuilder(
          animation: _shake,
          builder: (_, child) => Transform.translate(offset: Offset(math.sin(_shake.value * math.pi * 6) * 12 * (1 - _shake.value), 0), child: child),
          child: Row(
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
                    color: i < _entered.length ? null : (error != null ? const Color(0x66FF6B6B) : Brand.fg.withValues(alpha: .14)),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 30),
        for (final row in [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (final d in row) _key(d)]),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.onBiometric != null)
              _key(
                '',
                child: ShaderMask(
                  shaderCallback: (r) => Brand.grad.createShader(r),
                  child: const Icon(Icons.fingerprint_rounded, size: 34, color: Colors.white),
                ),
                onTap: widget.onBiometric,
              )
            else
              const SizedBox(width: 100),
            _key('0'),
            _key(
              '',
              child: Icon(Icons.backspace_outlined, size: 26, color: Brand.muted),
              onTap: _back,
            ),
          ],
        ),
      ],
    );
  }
}

/// Ukurasa wa PIN uliofunguliwa juu ya app (kuweka mpya au kuthibitisha ya sasa).
class _PinPage extends StatelessWidget {
  const _PinPage({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Brand.bg,
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: Brand.background),
        child: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: GlassIcon(icon: Icons.close_rounded, onTap: () => Navigator.pop(context)),
                ),
              ),
              const BrandLogo(size: 92),
              Expanded(
                child: Center(child: SingleChildScrollView(child: child)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Weka PIN mpya (mara mbili), kisha pendekeza alama ya kidole. Inarudisha true ikikamilika.
Future<bool> setupPin(BuildContext context, AppLock lock) async {
  final s = AppScope.of(context);
  final done = await Navigator.of(context).push<bool>(MaterialPageRoute(fullscreenDialog: true, builder: (_) => _PinSetup(lock: lock)));
  if (done != true || !context.mounted) return false;
  if (lock.biometricAvailable && !lock.biometric) {
    final use = await confirmSheet(
      context,
      title: s.t('Tumia alama ya kidole?'),
      message: s.t('Fungua app kwa kidole au uso badala ya kuandika PIN kila mara. PIN inabaki kama njia mbadala.'),
      confirm: s.t('Washa alama ya kidole'),
      cancel: s.t('Baadaye'),
      icon: Icons.fingerprint_rounded,
    );
    if (use && await lock.authenticate(s.t('Thibitisha alama ya kidole'))) await lock.setBiometric(true);
  }
  if (context.mounted) showNotice(context, NoticeKind.success, s.t('Kufuli imewashwa'), message: s.t('App itaomba PIN au kidole kila inapofunguliwa.'));
  return true;
}

class _PinSetup extends StatefulWidget {
  const _PinSetup({required this.lock});

  final AppLock lock;

  @override
  State<_PinSetup> createState() => _PinSetupState();
}

class _PinSetupState extends State<_PinSetup> {
  String? _first;

  // PIN zilizo rahisi kubahatisha hazikubaliwi.
  static bool _weak(String p) => {'0000', '1111', '2222', '3333', '4444', '5555', '6666', '7777', '8888', '9999', '1234', '4321', '0123', '9876'}.contains(p);

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final confirming = _first != null;
    return _PinPage(
      child: PinPad(
        key: ValueKey(confirming),
        title: confirming ? s.t('Rudia PIN kuthibitisha') : s.t('Chagua PIN ya tarakimu 4'),
        subtitle: confirming ? null : s.t('Utaitumia kufungua app. Usitumie mwaka wako wa kuzaliwa.'),
        errorText: (p) => confirming ? s.t('PIN hazifanani. Anza upya.') : s.t('PIN hii ni rahisi kubahatisha. Chagua nyingine.'),
        onComplete: (pin) async {
          if (!confirming) {
            if (_weak(pin)) return false;
            setState(() => _first = pin);
            return true;
          }
          if (pin != _first) {
            Future<void>.delayed(const Duration(milliseconds: 900), () {
              if (mounted) setState(() => _first = null);
            });
            return false;
          }
          await widget.lock.setPin(pin);
          if (context.mounted) Navigator.pop(context, true);
          return true;
        },
      ),
    );
  }
}

/// Thibitisha ni mmiliki (kidole au PIN ya sasa) kabla ya kuzima au kubadilisha kufuli.
Future<bool> verifyOwner(BuildContext context, AppLock lock) async {
  final s = AppScope.of(context);
  if (lock.biometric && await lock.authenticate(s.t('Thibitisha ni wewe'))) return true;
  if (!context.mounted) return false;
  final ok = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (ctx) => _PinPage(
        child: PinPad(
          title: s.t('Weka PIN yako ya sasa'),
          errorText: (_) => s.t('PIN si sahihi, jaribu tena'),
          onComplete: (pin) async {
            final good = await lock.checkPin(pin);
            if (good && ctx.mounted) Navigator.pop(ctx, true);
            if (!good && lock.triesLeft <= 0) {
              await lock.clear();
              await s.signOut();
              if (ctx.mounted) Navigator.pop(ctx, false);
            }
            return good;
          },
        ),
      ),
    ),
  );
  return ok == true;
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
            color: Brand.fg.withValues(alpha: .07),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: Brand.fg.withValues(alpha: .12)),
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
