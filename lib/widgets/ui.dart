import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../theme.dart';

/// Kadi: msingi wa kila kipande cha UI (rangi ya kadi, mpaka mwembamba, kivuli laini mwangani).
class Glass extends StatelessWidget {
  const Glass({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.onTap, this.radius = 24, this.glow});

  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final double radius;
  final Color? glow;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: Brand.card,
        border: Border.all(color: Brand.line),
        boxShadow: [
          ...Brand.shadow,
          if (glow != null)
            BoxShadow(
              color: glow!.withValues(alpha: Brand.dark ? .16 : .12),
              blurRadius: 40,
              spreadRadius: -14,
              offset: const Offset(0, 18),
            ),
        ],
      ),
      child: child,
    );
    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      child: InkWell(borderRadius: BorderRadius.circular(radius), onTap: onTap, child: box),
    );
  }
}

/// Namba inayohesabu kwenda juu (salio, mapato).
class CountUp extends StatelessWidget {
  const CountUp({super.key, required this.value, required this.style, this.prefix = ''});

  final num value;
  final TextStyle style;
  final String prefix;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (_, v, _) => Text('$prefix${number(v.round())}', style: style.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
    );
  }
}

/// Nukta ya kijani inayopiga: data ni ya sasa hivi.
class LivePill extends StatefulWidget {
  const LivePill({super.key, required this.label, this.color});

  final String label;
  final Color? color;

  @override
  State<LivePill> createState() => _LivePillState();
}

class _LivePillState extends State<LivePill> with SingleTickerProviderStateMixin {
  Color get _color => widget.color ?? Brand.green;
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(9, 6, 12, 6),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: _color.withValues(alpha: .3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 14,
            height: 14,
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, _) => Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 6 + 8 * _c.value,
                    height: 6 + 8 * _c.value,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _color.withValues(alpha: .45 * (1 - _c.value)),
                    ),
                  ),
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: _color),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            widget.label,
            style: TextStyle(color: _color, fontWeight: FontWeight.w700, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}

/// Grafu ya eneo laini kwa mapato ya siku 7.
class AreaChart extends StatelessWidget {
  const AreaChart({super.key, required this.values, required this.labels, this.height = 150});

  final List<num> values;
  final List<String> labels;
  final double height;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (_, t, _) => Column(
        children: [
          SizedBox(
            height: height,
            width: double.infinity,
            child: CustomPaint(painter: _AreaPainter(values, t)),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (var i = 0; i < labels.length; i++)
                Expanded(
                  child: Text(
                    labels[i],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: i == labels.length - 1 ? Brand.text : Brand.muted,
                      fontWeight: i == labels.length - 1 ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AreaPainter extends CustomPainter {
  _AreaPainter(this.values, this.t);

  final List<num> values;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final maxV = math.max(1, values.fold<num>(0, (a, b) => math.max(a, b))).toDouble();
    final step = size.width / values.length;
    final pts = [for (var i = 0; i < values.length; i++) Offset(step * (i + .5), size.height - 8 - (size.height - 24) * (values[i] / maxV) * t)];
    final grid = Paint()
      ..color = Brand.fg.withValues(alpha: .06)
      ..strokeWidth = 1;
    for (var g = 0; g < 3; g++) {
      final y = 8 + (size.height - 16) * g / 2;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final line = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      final a = pts[i - 1], b = pts[i];
      final mx = (a.dx + b.dx) / 2;
      line.cubicTo(mx, a.dy, mx, b.dy, b.dx, b.dy);
    }
    final fill = Path.from(line)
      ..lineTo(pts.last.dx, size.height)
      ..lineTo(pts.first.dx, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Brand.accent.withValues(alpha: .38), Brand.accent.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      line,
      Paint()
        ..shader = LinearGradient(colors: [Brand.accent, Brand.violet]).createShader(Offset.zero & size)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    final last = pts.last;
    canvas.drawCircle(last, 9, Paint()..color = Brand.accent.withValues(alpha: .25));
    canvas.drawCircle(last, 5, Paint()..color = Brand.accent);
    canvas.drawCircle(last, 2.2, Paint()..color = Brand.card);
  }

  @override
  bool shouldRepaint(_AreaPainter old) => old.t != t || old.values != values;
}

enum NoticeKind { error, offline, success, info }

/// Ujumbe ulio wazi: kichwa, maelezo, na hatua ya kuchukua.
class Notice extends StatelessWidget {
  const Notice({super.key, required this.kind, required this.title, this.message, this.action, this.onAction, this.onClose});

  final NoticeKind kind;
  final String title;
  final String? message;
  final String? action;
  final VoidCallback? onAction;
  final VoidCallback? onClose;

  static (Color, IconData) style(NoticeKind kind) => switch (kind) {
    NoticeKind.error => (Brand.red, Icons.error_rounded),
    NoticeKind.offline => (Brand.gold, Icons.cloud_off_rounded),
    NoticeKind.success => (Brand.green, Icons.check_circle_rounded),
    NoticeKind.info => (Brand.cyan, Icons.info_rounded),
  };

  @override
  Widget build(BuildContext context) {
    final (color, icon) = style(kind);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
      decoration: BoxDecoration(
        color: Color.alphaBlend(color.withValues(alpha: Brand.dark ? .10 : .06), Brand.card),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: .35)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: Brand.dark ? .4 : .12),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: color.withValues(alpha: .18), borderRadius: BorderRadius.circular(11)),
            child: Icon(icon, color: color, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: Brand.text),
                ),
                if (message != null) ...[const SizedBox(height: 3), Text(message!, style: TextStyle(color: Brand.text2, fontSize: 13, height: 1.35))],
                if (action != null) ...[
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: onAction,
                    child: Text(
                      action!,
                      style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 13.5),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (onClose != null)
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: onClose,
              icon: Icon(Icons.close_rounded, size: 18, color: Brand.muted),
            ),
        ],
      ),
    );
  }
}

/// Inaonyesha Notice juu ya skrini kwa sekunde chache.
void showNotice(BuildContext context, NoticeKind kind, String title, {String? message, String? action, VoidCallback? onAction}) {
  final overlay = Overlay.of(context);
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) => Positioned(
      left: 14,
      right: 14,
      top: MediaQuery.of(context).padding.top + 10,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: -1, end: 0),
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutBack,
        builder: (_, v, child) => Transform.translate(
          offset: Offset(0, 80 * v),
          child: Opacity(opacity: (1 + v).clamp(0, 1), child: child),
        ),
        child: Material(
          color: Colors.transparent,
          child: Notice(kind: kind, title: title, message: message, action: action, onAction: onAction, onClose: () => entry.remove()),
        ),
      ),
    ),
  );
  overlay.insert(entry);
  Future.delayed(const Duration(seconds: 6), () {
    if (entry.mounted) entry.remove();
  });
}

/// Kipande kinachong'aa wakati data inapakia (badala ya spinner).
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.height = 16, this.width = double.infinity, this.radius = 10});

  final double height;
  final double width;
  final double radius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) => Container(
        height: widget.height,
        width: widget.width,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          gradient: LinearGradient(
            begin: Alignment(-1 + 2.5 * _c.value - 1, 0),
            end: Alignment(-1 + 2.5 * _c.value, 0),
            colors: [Brand.fg.withValues(alpha: .05), Brand.fg.withValues(alpha: .12), Brand.fg.withValues(alpha: .05)],
          ),
        ),
      ),
    );
  }
}

/// Kitufe cha mviringo cha hatua za haraka.
class QuickAction extends StatelessWidget {
  const QuickAction({super.key, required this.icon, required this.label, required this.color, this.onTap});

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Brand.card,
                border: Border.all(color: Brand.line),
                boxShadow: Brand.shadow,
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, height: 1.2, color: Brand.text2),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kichwa kidogo cha sehemu chenye kiungo upande wa kulia.
class SectionHead extends StatelessWidget {
  const SectionHead(this.title, {super.key, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 24, 4, 12),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: headline.copyWith(fontSize: 18, color: Brand.text)),
          ),
          if (action != null)
            GestureDetector(
              onTap: onAction,
              child: Text(
                action!,
                style: TextStyle(color: Brand.accent, fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
        ],
      ),
    );
  }
}

/// Logo rasmi ya JamiiLite 5G (`assets/brand/logo.webp`), na mng'ao wa bluu kwa nyuma.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 64, this.glow = true});

  final double size;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle, // logo ya Muhuri ni duara
        boxShadow: glow
            ? [
                BoxShadow(
                  color: const Color(0xFF1E6BFF).withValues(alpha: Brand.dark ? .4 : .2),
                  blurRadius: size * .45,
                  spreadRadius: -size * .08,
                  offset: Offset(0, size * .1),
                ),
              ]
            : null,
      ),
      child: Image.asset('assets/brand/logo.webp', width: size, height: size, filterQuality: FilterQuality.medium, semanticLabel: 'JamiiLite 5G'),
    );
  }
}

/// Pete ya kipimo (mauzo ya leo): mstari wa rangi unajaa, na alama ndogo kuzunguka.
class RingGauge extends StatelessWidget {
  const RingGauge({super.key, required this.value, required this.child, this.size = 240});

  final double value;
  final Widget child;
  final double size;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0, 1)),
      duration: const Duration(milliseconds: 1200),
      curve: Curves.easeOutCubic,
      builder: (_, v, inner) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RingPainter(v, Brand.accent, Brand.violet, Brand.fg, Brand.dark),
          child: Center(child: inner),
        ),
      ),
      child: child,
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.v, this.a, this.b, this.fg, this.dark);

  final double v;
  final Color a, b, fg;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 12;
    // Alama ndogo kuzunguka pete.
    final tick = Paint()
      ..color = fg.withValues(alpha: dark ? .16 : .14)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 60; i++) {
      final t = -math.pi / 2 + i * 2 * math.pi / 60;
      final d = Offset(math.cos(t), math.sin(t));
      canvas.drawLine(c + d * (r + 6), c + d * (r + (i % 5 == 0 ? 11 : 8)), tick);
    }
    final rect = Rect.fromCircle(center: c, radius: r - 8);
    canvas.drawArc(
      rect,
      0,
      2 * math.pi,
      false,
      Paint()
        ..color = fg.withValues(alpha: dark ? .07 : .07)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14,
    );
    // Kiini cha ndani chenye rangi hafifu.
    canvas.drawCircle(
      c,
      r - 22,
      Paint()
        ..shader = RadialGradient(
          colors: [
            a.withValues(alpha: dark ? .10 : .06),
            a.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r - 22)),
    );
    if (v <= 0) return;
    final sweep = 2 * math.pi * v;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..shader = SweepGradient(startAngle: 0, endAngle: 2 * math.pi, colors: [a, b, a], transform: const GradientRotation(-math.pi / 2)).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 14,
    );
    final end = -math.pi / 2 + sweep;
    final dot = c + Offset(math.cos(end), math.sin(end)) * (r - 8);
    canvas.drawCircle(dot, 10, Paint()..color = b.withValues(alpha: .25));
    canvas.drawCircle(dot, 5, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.v != v || old.a != a || old.dark != dark;
}

/// Picha ya mmiliki: herufi ya kwanza ya biashara ndani ya duara.
/// Picha ya biashara: logo ya mmiliki ikiwepo, la sivyo herufi ya kwanza ya jina.
class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.name, this.logo, this.size = 46, this.filled = false});

  final String name;
  final String? logo;
  final double size;

  /// Herufi juu ya rangi ya kitufe kikuu (kwa wasifu); vinginevyo juu ya kadi.
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final letter = name.trim().isEmpty ? 'J' : name.trim()[0].toUpperCase();
    final initial = Text(
      letter,
      style: headline.copyWith(fontSize: size * .42, color: filled ? Brand.onPill : Brand.text),
    );
    final url = logo ?? '';
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: url.isNotEmpty ? Colors.white : (filled ? Brand.pill : Brand.card),
        border: Border.all(color: Brand.line),
        boxShadow: Brand.shadow,
      ),
      child: url.isEmpty
          ? initial
          // Picha inajaza duara lote (cover): logo ya mraba au mstatili isionekane kama kisanduku ndani ya duara.
          : Image.network(
              url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, _, _) => DecoratedBox(
                decoration: BoxDecoration(shape: BoxShape.circle, color: filled ? Brand.pill : Brand.card),
                child: Center(child: initial),
              ),
            ),
    );
  }
}
