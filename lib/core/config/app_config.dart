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

  /// RevenueCat 공개 SDK 키 (`--dart-define=REVENUECAT_IOS_KEY=...`). 비우면 결제를 열지 않는다.
  static String get revenueCatKey {
    if (kIsWeb) return '';
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS => const String.fromEnvironment('REVENUECAT_IOS_KEY'),
      TargetPlatform.android => const String.fromEnvironment('REVENUECAT_ANDROID_KEY'),
      _ => '',
    };
  }

  /// 구독 화면의 약관 링크. 기본값은 Apple 표준 이용약관.
  static const termsUrl = String.fromEnvironment('TERMS_URL',
      defaultValue: 'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/');
  static const privacyUrl = String.fromEnvironment('PRIVACY_URL');

  static String get manageSubscriptionUrl => defaultTargetPlatform == TargetPlatform.android
      ? 'https://play.google.com/store/account/subscriptions?package=com.app.vert'
      : 'https://apps.apple.com/account/subscriptions';
}
