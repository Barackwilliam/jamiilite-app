import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'installer_stub.dart' if (dart.library.io) 'installer_io.dart' as installer;

/// Toleo jipya kutoka `/api/v1/app/version/` (Codemagic inaliweka Supabase Storage).
class Release {
  Release(this.version, this.build, this.minVersion, this.apkUrl, this.sizeBytes);

  final String version;
  final int build;
  final String minVersion;
  final String apkUrl;
  final int sizeBytes;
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
    final release = Release(
      '${data['latest_version'] ?? ''}',
      (data['latest_build'] as num?)?.toInt() ?? 0,
      '${data['min_version'] ?? ''}',
      '${data['apk_url'] ?? ''}',
      (data['size_bytes'] as num?)?.toInt() ?? 0,
    );
    final build = int.tryParse(info.buildNumber) ?? 0;
    if (release.version.isEmpty || release.apkUrl.isEmpty || !isNewer(release, info.version, build)) return false;
    final required = release.minVersion.isNotEmpty && compareVersions(info.version, release.minVersion) < 0;
    if (!context.mounted) return false;
    _showing = true;
    await showModalBottomSheet<void>(
      context: context,
      isDismissible: !required,
      enableDrag: !required,
      backgroundColor: Brand.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => PopScope(
        canPop: !required,
        child: UpdateSheet(s: s, release: release, required: required),
      ),
    );
    return true;
  } catch (_) {
    // Bila mtandao au seva imelala: tutajaribu tena baadaye.
    return null;
  } finally {
    _showing = false;
  }
}

class UpdateSheet extends StatefulWidget {
  const UpdateSheet({super.key, required this.s, required this.release, required this.required});

  final Session s;
  final Release release;
  final bool required;

  @override
  State<UpdateSheet> createState() => _UpdateSheetState();
}

class _UpdateSheetState extends State<UpdateSheet> {
  double? _progress;
  String? _path;
  String? _message;
  bool _busy = false;

  Future<void> _go() async {
    final s = widget.s;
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

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final r = widget.release;
    final size = r.sizeBytes > 0 ? ' · ${(r.sizeBytes / 1048576).toStringAsFixed(1)} MB' : '';
    final downloading = _busy && _path == null;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(gradient: Brand.grad, borderRadius: BorderRadius.circular(16)),
                  child: Icon(Icons.system_update_rounded, color: Brand.onAccent, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.t('Toleo jipya la app'), style: headline.copyWith(fontSize: 18)),
                      const SizedBox(height: 2),
                      Text('${r.version}$size', style: TextStyle(color: Brand.muted)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              widget.required
                  ? s.t('Toleo hili ni la lazima ili app iendelee kufanya kazi vizuri.')
                  : s.t('Kuna toleo jipya lenye maboresho. Sasisha sasa, data yako haipotei.'),
              style: TextStyle(color: Brand.muted, height: 1.4),
            ),
            if (downloading) ...[
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(value: _progress, minHeight: 8, color: Brand.accent, backgroundColor: Brand.line),
              ),
              const SizedBox(height: 6),
              Text(
                _progress == null ? s.t('Inapakua…') : '${s.t('Inapakua…')} ${(_progress! * 100).round()}%',
                style: TextStyle(color: Brand.muted, fontSize: 12.5),
              ),
            ],
            if (_message != null) ...[const SizedBox(height: 14), Text(_message!, style: TextStyle(color: Brand.accent))],
            const SizedBox(height: 18),
            PrimaryButton(label: _path == null ? s.t('Sasisha sasa') : s.t('Sakinisha'), icon: Icons.download_rounded, busy: _busy, onPressed: _go),
            if (!widget.required) TextButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), child: Text(s.t('Baadaye'))),
          ],
        ),
      ),
    );
  }
}
