import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Picha iliyochaguliwa (tayari imepunguzwa ukubwa na Android).
class PickedImage {
  const PickedImage(this.bytes, this.filename);

  final Uint8List bytes;
  final String filename;
}

const _channel = MethodChannel('tz.co.jamiitek.jamiilite/picker');

/// Inafungua galeria ya simu (bila package mpya: Kotlin ndogo kwenye MainActivity).
/// Inarudisha null mmiliki akighairi au simu isipoweza.
Future<PickedImage?> pickImage() async {
  if (kIsWeb) return null;
  try {
    final data = await _channel.invokeMapMethod<String, dynamic>('pickImage');
    final bytes = data?['bytes'];
    if (bytes is! Uint8List || bytes.isEmpty) return null;
    return PickedImage(bytes, '${data?['name'] ?? 'logo.png'}');
  } on PlatformException {
    return null;
  } on MissingPluginException {
    return null;
  }
}
