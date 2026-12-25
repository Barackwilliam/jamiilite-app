import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

const _channel = MethodChannel('tz.co.jamiitek.jamiilite/installer');

/// Inapakua APK kwenye cache/updates/ (FileProvider inaruhusu folda hii tu) na kurudisha path.
Future<String> downloadApk(String url, void Function(double progress) onProgress) async {
  final dir = Directory('${(await getTemporaryDirectory()).path}/updates');
  await dir.create(recursive: true);
  final file = File('${dir.path}/jamiilite-update.apk');
  final client = http.Client();
  try {
    final response = await client.send(http.Request('GET', Uri.parse(url))).timeout(const Duration(seconds: 60));
    if (response.statusCode != 200) throw HttpException('HTTP ${response.statusCode}');
    final total = response.contentLength ?? 0;
    final sink = file.openWrite();
    var received = 0;
    try {
      await for (final chunk in response.stream.timeout(const Duration(seconds: 60))) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) onProgress(received / total);
      }
    } finally {
      await sink.close();
    }
    if (total > 0 && received != total) throw const HttpException('Upakuaji haukukamilika');
    return file.path;
  } finally {
    client.close();
  }
}

/// 'started' installer imefunguka; 'permission' mmiliki aruhusu kwanza "app zisizojulikana".
Future<String> installApk(String path) async {
  final result = await _channel.invokeMethod<String>('install', {'path': path});
  return result ?? 'started';
}

/// Aina za processor (ABI) za simu hii, bora kwanza, mfano ['arm64-v8a', 'armeabi-v7a'].
Future<List<String>> supportedAbis() async {
  try {
    final list = await _channel.invokeMethod<List<Object?>>('abis');
    return (list ?? const []).map((e) => '$e').toList();
  } catch (_) {
    return const [];
  }
}
