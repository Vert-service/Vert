import 'package:flutter/foundation.dart';

class AppConfig {
  /// `--dart-define=API_BASE_URL=https://...` 로 덮어쓸 수 있음.
  static String get baseUrl {
    const env = String.fromEnvironment('API_BASE_URL');
    if (env.isNotEmpty) return env;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api'; // Android 에뮬레이터 → 호스트
    }
    return 'http://localhost:8000/api';
  }
}
