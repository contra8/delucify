import 'package:flutter/services.dart';

class SharedAudioReceiver {
  static const MethodChannel _channel = MethodChannel('delucify/share');

  static Future<String?> consumeInitialSharedPath() async {
    final String? path = await _channel.invokeMethod<String>('consumeInitialSharedPath');
    return path;
  }

  static Future<String?> consumeInitialSharedFilename() async {
    final String? filename =
        await _channel.invokeMethod<String>('consumeInitialSharedFilename');
    return filename;
  }
}
