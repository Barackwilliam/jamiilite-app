import 'package:material_ui/material_ui.dart';

import '../session.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Kufuli: app ikifunguliwa (au ikirudi baada ya muda), mmiliki athibitishe kwa kidole au PIN.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key, required this.onUnlock, this.startWithPin = false, this.onBiometric});

  final VoidCallback onUnlock;
  final bool startWithPin;
  final Future<bool> Function()? onBiometric;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat();
  late bool _pin = widget.startWithPin;
  String _entered = '';

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  void _tap(String d) {
    if (_entered.length >= 4) return;
    setState(() => _entered += d);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final name = '${s.owner?['business_name'] ?? 'JamiiLite'}';
    return Scaffold(
      body: NightBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 26),
            child: Column(children: [
              const SizedBox(height: 40),
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  gradient: Brand.grad,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: Brand.orange.withValues(alpha: .35), blurRadius: 30, offset: const Offset(0, 10))],
                ),
                child: const Icon(Icons.wifi_rounded, color: Color(0xFF2A1702), size: 34),
              ),
              const SizedBox(height: 22),
              Text(s.t('Karibu tena'), style: const TextStyle(color: Brand.muted, fontSize: 15)),
              const SizedBox(height: 4),
              Text(name, style: headline.copyWith(fontSize: 26)),
              const Spacer(),
              AnimatedSwitcher(duration: const Duration(milliseconds: 280), child: _pin ? _pinPad(s) : _fingerprint(s)),
              const Spacer(),
              TextButton(
                onPressed: () => setState(() {
                  _pin = !_pin;
                  _entered = '';
                }),
                child: Text(_pin ? s.t('Tumia alama ya kidole') : s.t('Tumia PIN badala yake'),
                    style: const TextStyle(color: Brand.orange, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 6),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.lock_rounded, size: 13, color: Brand.muted),
                const SizedBox(width: 6),
                Text(s.t('Data yako imesimbwa kwenye simu hii'), style: const TextStyle(color: Brand.muted, fontSize: 12)),
              ]),
              const SizedBox(height: 18),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _fingerprint(Session s) {
    return Column(key: const ValueKey('fp'), children: [
      GestureDetector(
        onTap: () async {
          final ok = await (widget.onBiometric?.call() ?? Future.value(false));
          if (ok) widget.onUnlock();
        },
        child: SizedBox(
          width: 190,
          height: 190,
          child: AnimatedBuilder(
            animation: _pulse,
            builder: (_, _) => Stack(alignment: Alignment.center, children: [
              for (final shift in [0.0, .5])
                Builder(builder: (_) {
                  final v = (_pulse.value + shift) % 1;
                  return Container(
                    width: 110 + 80 * v,
                    height: 110 + 80 * v,
                    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Brand.orange.withValues(alpha: .5 * (1 - v)), width: 2)),
                  );
                }),
              Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Brand.orange.withValues(alpha: .28), Brand.orange.withValues(alpha: .08)]),
                  border: Border.all(color: Brand.orange.withValues(alpha: .6), width: 1.5),
                ),
                child: const Icon(Icons.fingerprint_rounded, size: 62, color: Brand.orange),
              ),
            ]),
          ),
        ),
      ),
      const SizedBox(height: 18),
      Text(s.t('Gusa kidole kufungua'), style: headline.copyWith(fontSize: 17)),
      const SizedBox(height: 6),
      Text(s.t('Salio na mauzo yako yanalindwa'), style: const TextStyle(color: Brand.muted)),
    ]);
  }

  Widget _pinPad(Session s) {
    Widget key(String label, {IconData? icon, VoidCallback? onTap}) => Expanded(
          child: Padding(
            padding: const EdgeInsets.all(7),
            child: Material(
              color: Colors.white.withValues(alpha: icon == null ? .06 : 0),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTap ?? () => _tap(label),
                child: SizedBox(
                  height: 66,
                  child: Center(child: icon != null ? Icon(icon, color: Brand.text) : Text(label, style: headline.copyWith(fontSize: 24))),
                ),
              ),
            ),
          ),
        );
    return Column(key: const ValueKey('pin'), children: [
      Text(s.t('Weka PIN yako'), style: headline.copyWith(fontSize: 17)),
      const SizedBox(height: 18),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < 4; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            margin: const EdgeInsets.symmetric(horizontal: 9),
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: i < _entered.length ? Brand.grad : null,
              border: Border.all(color: i < _entered.length ? Colors.transparent : Brand.muted, width: 1.5),
            ),
          ),
      ]),
      const SizedBox(height: 26),
      for (final row in [
        ['1', '2', '3'],
        ['4', '5', '6'],
        ['7', '8', '9'],
      ])
        Row(children: [for (final d in row) key(d)]),
      Row(children: [
        key('', icon: Icons.fingerprint_rounded, onTap: () => setState(() => _pin = false)),
        key('0'),
        key('', icon: Icons.backspace_outlined, onTap: () => setState(() => _entered = _entered.isEmpty ? '' : _entered.substring(0, _entered.length - 1))),
      ]),
    ]);
  }
}
