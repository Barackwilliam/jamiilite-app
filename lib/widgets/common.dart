import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../api.dart';
import '../format.dart';
import '../session.dart';
import '../theme.dart';

/// Mandhari ya usiku ya chapa nyuma ya kila skrini.
class NightBackground extends StatelessWidget {
  const NightBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: Brand.background),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(center: Alignment(.9, -1.1), radius: 1.1, colors: [Color(0x66005AC8), Color(0x00005AC8)]),
        ),
        child: child,
      ),
    );
  }
}

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.onTap, this.highlight = false});

  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: highlight ? const [Color(0xFF163566), Color(0xFF0C2148)] : [Colors.white.withValues(alpha: .06), Colors.white.withValues(alpha: .025)],
        ),
        border: Border.all(color: highlight ? Brand.orange.withValues(alpha: .7) : Brand.line),
      ),
      child: child,
    );
    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      child: InkWell(borderRadius: BorderRadius.circular(22), onTap: onTap, child: box),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 22, 4, 12),
      child: Row(
        children: [
          Expanded(child: Text(text, style: headline.copyWith(fontSize: 18))),
          ?trailing,
        ],
      ),
    );
  }
}

/// Kitufe kikuu cha machungwa (gradient), kama "Lipa sasa" ya website.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({super.key, required this.label, required this.onPressed, this.busy = false, this.icon});

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    return Opacity(
      opacity: enabled || busy ? 1 : .5,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: Brand.grad,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Brand.orange.withValues(alpha: .45), blurRadius: 24, offset: const Offset(0, 10), spreadRadius: -10)],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: enabled ? onPressed : null,
            child: SizedBox(
              height: 56,
              child: Center(
                child: busy
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Color(0xFF2A1702)))
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (icon != null) ...[Icon(icon, color: const Color(0xFF2A1702), size: 20), const SizedBox(width: 8)],
                          Text(label, style: headline.copyWith(fontSize: 16, color: const Color(0xFF2A1702))),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class StatusDot extends StatelessWidget {
  const StatusDot({super.key, required this.online, this.size = 9});

  final bool online;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = online ? Brand.green : Brand.muted;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        boxShadow: online ? [BoxShadow(color: color.withValues(alpha: .7), blurRadius: 8)] : null,
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.text, this.action});

  final IconData icon;
  final String title;
  final String? text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(shape: BoxShape.circle, color: Brand.cyan.withValues(alpha: .1)),
            child: Icon(icon, color: Brand.cyan, size: 30),
          ),
          const SizedBox(height: 14),
          Text(title, style: headline.copyWith(fontSize: 17), textAlign: TextAlign.center),
          if (text != null) ...[
            const SizedBox(height: 6),
            Text(
              text!,
              style: const TextStyle(color: Brand.muted),
              textAlign: TextAlign.center,
            ),
          ],
          if (action != null) ...[const SizedBox(height: 18), action!],
        ],
      ),
    );
  }
}

/// Inapakia data, inaonyesha kosa na kitufe cha "Jaribu tena", na inavuta kuonyesha upya.
class Loader<T> extends StatefulWidget {
  const Loader({super.key, required this.load, required this.builder, this.refreshToken});

  final Future<T> Function() load;

  /// Ikibadilika (mfano toleo la LiveFeed), data inapakiwa upya kimya kimya bila spinner.
  final Object? refreshToken;
  final Widget Function(BuildContext context, T data, Future<void> Function() reload) builder;

  @override
  State<Loader<T>> createState() => LoaderState<T>();
}

class LoaderState<T> extends State<Loader<T>> {
  T? _data;
  Object? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    reload();
  }

  @override
  void didUpdateWidget(covariant Loader<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken && _data != null) reload();
  }

  Future<void> reload() async {
    setState(() => _loading = _data == null);
    try {
      final data = await widget.load();
      if (!mounted) return;
      setState(() {
        _data = data;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      if (e is ApiException && e.unauthorized) {
        AppScope.of(context).signOut(remote: false);
        return;
      }
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    if (_loading && _data == null) return const Center(child: CircularProgressIndicator(color: Brand.orange));
    if (_data == null) {
      return Center(
        child: EmptyState(
          icon: Icons.wifi_off_rounded,
          title: _error?.toString() ?? s.t('Kuna tatizo. Jaribu tena.'),
          action: OutlinedButton(onPressed: reload, child: Text(s.t('Jaribu tena'))),
        ),
      );
    }
    return RefreshIndicator(color: Brand.orange, onRefresh: reload, child: widget.builder(context, _data as T, reload));
  }
}

/// Chati ndogo ya mauzo ya siku 7.
class WeekBars extends StatelessWidget {
  const WeekBars({super.key, required this.days, required this.lang});

  final List<dynamic> days;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final values = days.map((d) => ((d as Map)['amount'] as num).toDouble()).toList();
    final top = values.fold<double>(0, (a, b) => b > a ? b : a);
    return SizedBox(
      height: 96,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < days.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Flexible(
                      child: FractionallySizedBox(
                        heightFactor: top == 0 ? .04 : (values[i] / top).clamp(.04, 1),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(7),
                            gradient: i == days.length - 1
                                ? Brand.grad
                                : LinearGradient(
                                    begin: Alignment.bottomCenter,
                                    end: Alignment.topCenter,
                                    colors: [Brand.cyan.withValues(alpha: .25), Brand.cyan.withValues(alpha: .7)],
                                  ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(dayLabel((days[i] as Map)['date'] as String, lang), style: const TextStyle(fontSize: 11, color: Brand.muted)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Tangazo la Super Admin: utepe wa dhahabu, maandishi yanapita (au fremu, kufuata mipangilio).
class GoldAnnouncement extends StatefulWidget {
  const GoldAnnouncement({super.key, required this.text, this.style = 'ticker'});

  final String text;
  final String style;

  @override
  State<GoldAnnouncement> createState() => _GoldAnnouncementState();
}

class _GoldAnnouncementState extends State<GoldAnnouncement> with SingleTickerProviderStateMixin {
  late final AnimationController _shine = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
  final _scroll = ScrollController();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.style != 'frame') {
      _timer = Timer.periodic(const Duration(milliseconds: 30), (_) {
        if (!_scroll.hasClients) return;
        final max = _scroll.position.maxScrollExtent;
        if (max <= 0) return;
        final next = _scroll.offset + 1.6;
        _scroll.jumpTo(next >= max / 2 ? next - max / 2 : next);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _shine.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Widget _goldText(String text, {TextAlign align = TextAlign.start}) {
    return AnimatedBuilder(
      animation: _shine,
      builder: (context, child) => ShaderMask(
        shaderCallback: (rect) => LinearGradient(
          colors: Brand.goldGrad.colors,
          begin: Alignment(-3 + _shine.value * 4, 0),
          end: Alignment(-1 + _shine.value * 4, 0),
          tileMode: TileMode.mirror,
        ).createShader(rect),
        child: child,
      ),
      child: Text(
        text,
        textAlign: align,
        style: headline.copyWith(fontSize: 17, color: Colors.white, height: 1.3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.style == 'frame') {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: const Color(0xFF0D1834),
          border: Border.all(color: Brand.gold.withValues(alpha: .8), width: 1.6),
          boxShadow: [BoxShadow(color: Brand.gold.withValues(alpha: .35), blurRadius: 30, spreadRadius: -10)],
        ),
        child: Column(
          children: [
            const Icon(Icons.campaign_rounded, color: Brand.gold),
            const SizedBox(height: 8),
            _goldText(widget.text, align: TextAlign.center),
          ],
        ),
      );
    }
    return Container(
      height: 58,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF14100A), Color(0xFF0B0905)]),
        border: Border.all(color: const Color(0xFFC9962E)),
        boxShadow: [BoxShadow(color: const Color(0xFFE7B84A).withValues(alpha: .35), blurRadius: 26, spreadRadius: -12)],
      ),
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 14),
            child: Icon(Icons.campaign_rounded, color: Brand.gold, size: 22),
          ),
          Expanded(
            child: ShaderMask(
              shaderCallback: (rect) => const LinearGradient(
                colors: [Colors.transparent, Colors.white, Colors.white, Colors.transparent],
                stops: [0, .06, .94, 1],
              ).createShader(rect),
              blendMode: BlendMode.dstIn,
              child: SingleChildScrollView(
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                physics: const NeverScrollableScrollPhysics(),
                child: Row(
                  children: [
                    for (var i = 0; i < 2; i++) ...[
                      _goldText(widget.text),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 36),
                        child: Text('✦', style: TextStyle(color: Color(0xFFE7B84A))),
                      ),
                    ],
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

void toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

String errorText(Object error) => error is ApiException ? error.message : '$error';

String clientsLabel(Session s, int n) => '$n ${n == 1 ? s.t('mteja') : s.t('wateja')}';

Widget moneyText(num? value, {double size = 16, Color color = Brand.text}) => Text(
  tsh(value),
  style: headline.copyWith(fontSize: size, color: color, fontFeatures: const [FontFeature.tabularFigures()]),
);
