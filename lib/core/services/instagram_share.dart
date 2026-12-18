import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// 인스타그램 스토리/게시글로 이미지를 바로 보낸다 (iOS·Android).
class InstagramShare {
  static const _channel = MethodChannel('vert/instagram');

  /// 스토리 공유에는 Meta 앱 ID 가 필요: `--dart-define=INSTAGRAM_APP_ID=...`
  static const appId = String.fromEnvironment('INSTAGRAM_APP_ID');

  static bool get isSupported =>
      !kIsWeb && (defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.android);

  /// 인스타그램이 없거나 실패하면 false
  static Future<bool> story(Uint8List png) => _invoke('story', {'image': png, 'appId': appId});

  static Future<bool> post(Uint8List png) => _invoke('post', {'image': png});

  static Future<bool> _invoke(String method, Map<String, Object> args) async {
    try {
      return await _channel.invokeMethod<bool>(method, args) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
