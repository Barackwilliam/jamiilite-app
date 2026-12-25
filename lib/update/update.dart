import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../session.dart';
import '../theme.dart';
import '../widgets/kit.dart';
import 'installer_stub.dart' if (dart.library.io) 'installer_io.dart' as installer;

/// Toleo jipya kutoka `/api/v1/app/version/` (Codemagic inaliweka Supabase Storage).
class Release {
  Release(this.version, this.build, this.minVersion, this.apkUrl, this.sizeBytes, {this.notes = const []});

  final String version;
  final int build;
  final String minVersion;
  final String apkUrl;
  final int sizeBytes;

  /// "Nini kipya" kwa lugha ya mmiliki (kutoka release_notes.json ya toleo hilo).
  final List<String> notes;
}

List<int> _parts(String v) => v.split('+').first.split('.').map((x) => int.tryParse(x) ?? 0).toList();

/// -1, 0 au 1 kama `a` ni ndogo, sawa au kubwa kuliko `b`.
int compareVersions(String a, String b) {
  final x = _parts(a), y = _parts(b);
  for (var i = 0; i < 3; i++) {
    final p = i < x.length ? x[i] : 0, q = i < y.length ? y[i] : 0;
    if (p != q) return p > q ? 1 : -1;
  }
  return 0;
}

/// APK ndogo inayolingana na simu (`apks` ya `app/version/`), au APK ya pamoja (`apk_url`) kama hakuna.
/// Inarudisha (url, ukubwa).
(String, int) pickApk(Map<String, dynamic> data, List<String> abis) {
  final apks = data['apks'];
  if (apks is Map) {
    for (final abi in abis) {
      final item = apks[abi];
      if (item is Map && '${item['url'] ?? ''}'.isNotEmpty) {
        return ('${item['url']}', (item['size_bytes'] as num?)?.toInt() ?? 0);
      }
    }
  }
  return ('${data['apk_url'] ?? ''}', (data['size_bytes'] as num?)?.toInt() ?? 0);
}

/// Je, toleo `release` ni jipya kuliko lililosakinishwa (`version` + `build`)?
bool isNewer(Release release, String version, int build) {
  final c = compareVersions(release.version, version);
  return c > 0 || (c == 0 && release.build > build);
}

DateTime? _lastCheck;
bool _showing = false;

/// Inaangalia toleo jipya (si zaidi ya mara moja kila saa 6) na kuonyesha karatasi ya kusasisha.
/// Inarudisha true karatasi ikionyeshwa, false kama hakuna toleo jipya, null kosa la mtandao.
Future<bool?> checkForUpdate(BuildContext context, Session s, {bool force = false}) async {
  final now = DateTime.now();
  if (_showing || (!force && _lastCheck != null && now.difference(_lastCheck!) < const Duration(hours: 6))) return false;
  _lastCheck = now;
  try {
    final info = await PackageInfo.fromPlatform();
    final data = await s.api.get('app/version/');
    final (apkUrl, apkSize) = pickApk(data, await installer.supportedAbis());
    final release = Release(
      '${data['latest_version'] ?? ''}',
      (data['latest_build'] as num?)?.toInt() ?? 0,
      '${data['min_version'] ?? ''}',
      apkUrl,
      apkSize,
      notes: ((data['notes'] as List?) ?? const []).map((e) => '$e').where((e) => e.isNotEmpty).toList(),
    );
    final build = int.tryParse(info.buildNumber) ?? 0;
    if (release.version.isEmpty || release.apkUrl.isEmpty || !isNewer(release, info.version, build)) return false;
    final required = release.minVersion.isNotEmpty && compareVersions(info.version, release.minVersion) < 0;
    if (!context.mounted) return false;
    _showing = true;
    await showUpdateSheet(context, s, release, required: required);
    return true;
  } catch (_) {
    // Bila mtandao au seva imelala: tutajaribu tena baadaye.
    return null;
  } finally {
    _showing = false;
  }
}

/// Karatasi ya toleo jipya (inaweza kuzuiwa isifungwe kama sasisho ni la lazima).
Future<void> showUpdateSheet(BuildContext context, Session s, Release release, {bool required = false}) {
  return showModalBottomSheet<void>(
    context: context,
    isDismissible: !required,
    enableDrag: !required,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: .7),
    builder: (_) => PopScope(
      canPop: !required,
      child: UpdateSheet(s: s, release: release, required: required),
    ),
  );
}

class UpdateSheet extends StatefulWidget {
  const UpdateSheet({super.key, required this.s, required this.release, required this.required});

  final Session s;
  final Release release;
  final bool required;

  @override
  State<UpdateSheet> createState() => _UpdateSheetState();
}

class _UpdateSheetState extends State<UpdateSheet> with TickerProviderStateMixin {
  // Roketi inaelea na mawimbi ya mwanga (kila wakati), na "Nini kipya" inaingia moja moja (mara moja).
  late final _loop = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..repeat();
  late final _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..forward();
  double? _progress;
  String? _path;
  String? _message;
  bool _busy = false;

  @override
  void dispose() {
    _loop.dispose();
    _intro.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    final s = widget.s;
    HapticFeedback.mediumImpact();
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      _path ??= await installer.downloadApk(widget.release.apkUrl, (p) {
        if (mounted) setState(() => _progress = p);
      });
      if (_path!.isEmpty) {
        if (mounted) Navigator.of(context).pop();
        return;
      }
      final result = await installer.installApk(_path!);
      if (!mounted) return;
      setState(
        () => _message = result == 'permission'
            ? s.t('Ruhusu JamiiLite kusakinisha app, kisha rudi ubonyeze Sakinisha.')
            : s.t('Fuata maelekezo ya simu kumaliza kusasisha.'),
      );
    } catch (_) {
      _path = null;
      if (mounted) setState(() => _message = s.t('Imeshindikana kupakua. Hakikisha una mtandao, kisha jaribu tena.'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Kipengele kinachoingia kwa kufifia na kupanda, kuanzia sehemu [start] ya utangulizi.
  Widget _enter(double start, Widget child) {
    final curve = CurvedAnimation(
      parent: _intro,
      curve: Interval(start, (start + .35).clamp(0, 1), curve: Curves.easeOutCubic),
    );
    return AnimatedBuilder(
      animation: curve,
      builder: (_, c) => Opacity(
        opacity: curve.value,
        child: Transform.translate(offset: Offset(0, 18 * (1 - curve.value)), child: c),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final r = widget.release;
    final size = r.sizeBytes > 0 ? '${(r.sizeBytes / 1048576).toStringAsFixed(1)} MB' : '';
    final downloading = _busy && _path == null;
    final notes = r.notes.isNotEmpty ? r.notes : [s.t('Muonekano mzuri zaidi'), s.t('Kasi na uimara zaidi'), s.t('Data yako yote inabaki salama')];

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * .92),
      decoration: BoxDecoration(
        color: Brand.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: Border(top: BorderSide(color: Brand.line)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Hero(loop: _loop, version: r.version, size: size, label: s.t('MPYA')),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _enter(
                      .05,
                      Text(
                        widget.required ? s.t('Sasisho muhimu limefika') : s.t('Toleo jipya limefika!'),
                        textAlign: TextAlign.center,
                        style: headline.copyWith(fontSize: 26, color: Brand.text, height: 1.15),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _enter(
                      .12,
                      Text(
                        widget.required
                            ? s.t('Sasisha ili app iendelee kufanya kazi vizuri. Data yako haipotei.')
                            : s.t('Tumeiboresha JamiiLite 5G kwa ajili yako. Sasisha sasa, data yako haipotei.'),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Brand.muted, height: 1.45, fontSize: 14),
                      ),
                    ),
                    const SizedBox(height: 20),
                    _enter(
                      .2,
                      Text(
                        s.t('Nini kipya').toUpperCase(),
                        style: TextStyle(color: Brand.muted, fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 1.4),
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (var i = 0; i < notes.length; i++) _enter(.25 + i * .1, _Note(text: notes[i])),
                    if (downloading) ...[const SizedBox(height: 18), _Progress(value: _progress, label: s.t('Inapakua…'))],
                    if (_message != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        _message!,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Brand.accent, fontWeight: FontWeight.w600),
                      ),
                    ],
                    const SizedBox(height: 20),
                    _enter(
                      .55,
                      GoldButton(
                        label: _path == null ? s.t('Sasisha sasa') : s.t('Sakinisha'),
                        icon: _path == null ? Icons.rocket_launch_rounded : Icons.install_mobile_rounded,
                        busy: _busy,
                        onTap: _go,
                      ),
                    ),
                    if (!widget.required)
                      TextButton(
                        onPressed: _busy ? null : () => Navigator.of(context).pop(),
                        child: Text(s.t('Baadaye'), style: TextStyle(color: Brand.muted)),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Juu ya karatasi: anga yenye nyota, roketi inayoelea na mawimbi ya mwanga, na toleo.
class _Hero extends StatelessWidget {
  const _Hero({required this.loop, required this.version, required this.size, required this.label});

  final Animation<double> loop;
  final String version;
  final String size;
  final String label;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      child: SizedBox(
        height: 210,
        child: AnimatedBuilder(
          animation: loop,
          builder: (_, _) {
            final t = loop.value;
            final float = math.sin(t * math.pi * 2) * 6;
            return Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: DecoratedBox(decoration: BoxDecoration(gradient: Brand.hero)),
                ),
                Positioned.fill(child: CustomPaint(painter: _SkyPainter(t, Brand.accent, Brand.violet))),
                // Kishikio cha kuvuta karatasi
                Positioned(
                  top: 10,
                  child: Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .3), borderRadius: BorderRadius.circular(9)),
                  ),
                ),
                Positioned(
                  top: 22,
                  left: 18,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(gradient: Brand.grad, borderRadius: BorderRadius.circular(99)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.auto_awesome_rounded, size: 13, color: Brand.onAccent),
                        const SizedBox(width: 5),
                        Text(
                          label,
                          style: TextStyle(color: Brand.onAccent, fontWeight: FontWeight.w800, fontSize: 11.5, letterSpacing: 1),
                        ),
                      ],
                    ),
                  ),
                ),
                // Roketi
                Transform.translate(
                  offset: Offset(0, -14 + float),
                  child: Container(
                    width: 86,
                    height: 86,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: Brand.grad,
                      boxShadow: [BoxShadow(color: Brand.accent.withValues(alpha: .55), blurRadius: 34, spreadRadius: 2)],
                    ),
                    child: Icon(Icons.rocket_launch_rounded, size: 42, color: Brand.onAccent),
                  ),
                ),
                Positioned(
                  bottom: 18,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .1),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: Colors.white.withValues(alpha: .18)),
                    ),
                    child: Text(
                      size.isEmpty ? 'JamiiLite 5G $version' : 'JamiiLite 5G $version  ·  $size',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Nyota zinazometameta na mawimbi ya mwanga yanayotoka kwenye roketi.
class _SkyPainter extends CustomPainter {
  _SkyPainter(this.t, this.a, this.b);

  final double t;
  final Color a;
  final Color b;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 - 14);
    // Mwanga mkubwa nyuma ya roketi
    canvas.drawCircle(
      center,
      size.height * .62,
      Paint()
        ..shader = RadialGradient(colors: [a.withValues(alpha: .35), b.withValues(alpha: .12), Colors.transparent])
            .createShader(Rect.fromCircle(center: center, radius: size.height * .62)),
    );
    // Mawimbi matatu yanayopanuka
    for (var i = 0; i < 3; i++) {
      final p = (t + i / 3) % 1;
      canvas.drawCircle(
        center,
        46 + p * 70,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = Colors.white.withValues(alpha: (1 - p) * .28),
      );
    }
    // Nyota (nafasi za kudumu, mwanga unabadilika)
    final rnd = math.Random(7);
    for (var i = 0; i < 34; i++) {
      final x = rnd.nextDouble() * size.width, y = rnd.nextDouble() * size.height;
      final phase = rnd.nextDouble();
      final glow = .25 + .75 * (.5 + .5 * math.sin((t + phase) * math.pi * 2));
      canvas.drawCircle(Offset(x, y), .6 + rnd.nextDouble() * 1.3, Paint()..color = Colors.white.withValues(alpha: glow * .8));
    }
  }

  @override
  bool shouldRepaint(_SkyPainter old) => old.t != t || old.a != a;
}

class _Note extends StatelessWidget {
  const _Note({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 11, 14, 11),
      decoration: BoxDecoration(
        color: Brand.well,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Brand.line),
      ),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(shape: BoxShape.circle, gradient: Brand.grad),
            child: Icon(Icons.check_rounded, size: 16, color: Brand.onAccent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: Brand.text, fontWeight: FontWeight.w600, fontSize: 14, height: 1.3),
            ),
          ),
        ],
      ),
    );
  }
}

/// Mstari wa kupakua wenye rangi ya chapa na asilimia kubwa.
class _Progress extends StatelessWidget {
  const _Progress({required this.value, required this.label});

  final double? value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final v = value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              label,
              style: TextStyle(color: Brand.muted, fontWeight: FontWeight.w600),
            ),
            const Spacer(),
            Text(v == null ? '' : '${(v * 100).round()}%', style: headline.copyWith(fontSize: 18, color: Brand.text)),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: Container(
            height: 10,
            color: Brand.line,
            alignment: Alignment.centerLeft,
            child: v == null
                ? LinearProgressIndicator(minHeight: 10, color: Brand.accent, backgroundColor: Colors.transparent)
                : FractionallySizedBox(
                    widthFactor: v.clamp(.02, 1),
                    child: DecoratedBox(decoration: BoxDecoration(gradient: Brand.grad)),
                  ),
          ),
        ),
      ],
    );
  }
}
