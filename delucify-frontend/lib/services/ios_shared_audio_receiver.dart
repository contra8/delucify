import 'package:flutter/services.dart';

class IosSharedAudioReceiver {
  static const MethodChannel _channel = MethodChannel('delucify/ios_share');

  static Future<String?> consumeInitialSharedPath() async {
    return _channel.invokeMethod<String>('consumeInitialSharedPath');
  }

  static Future<String?> consumeInitialSharedFilename() async {
    return _channel.invokeMethod<String>('consumeInitialSharedFilename');
  }
}
