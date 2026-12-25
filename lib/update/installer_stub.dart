import 'package:url_launcher/url_launcher.dart';

/// Kwenye web (majaribio tu) hatuwezi kusakinisha: tunafungua kiungo cha APK.
Future<String> downloadApk(String url, void Function(double progress) onProgress) async {
  await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  return '';
}

Future<String> installApk(String path) async => 'started';

Future<List<String>> supportedAbis() async => const [];
