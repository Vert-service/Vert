import 'dart:async';
import 'dart:io' show Platform;

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// 백그라운드/종료 상태 수신 핸들러 (최상위 함수여야 한다). 알림 메시지는 OS 가 직접 표시한다.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {}

/// FCM 푸시: 권한 요청 → 토큰을 서버(/devices/)에 등록 → 포그라운드 알림 표시.
/// Firebase 설정 파일(google-services.json / GoogleService-Info.plist)이 없으면 조용히 비활성화된다.
class PushService {
  PushService._();

  static bool _ready = false;
  static final _local = FlutterLocalNotificationsPlugin();
  static const _channel = AndroidNotificationChannel('vert_default', '알림', importance: Importance.high);

  static bool get isSupported =>
      !kIsWeb && (defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.android);

  /// main() 에서 한 번 호출.
  static Future<void> init() async {
    if (!isSupported) return;
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      await _local.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
              requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
        ),
      );
      await _local
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(_channel);
      // iOS 는 포그라운드에서도 OS 가 알림을 보여주도록 설정
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(alert: true, badge: true, sound: true);
      _ready = true;
    } catch (e) {
      debugPrint('푸시 비활성화 (Firebase 설정 없음): $e');
    }
  }

  /// 로그인 후 호출. 권한 요청 + 토큰 등록. [onMessage] 는 알림 수신/탭 시 호출(알림함 갱신용).
  /// 반환된 함수로 구독을 해제한다.
  static Future<VoidCallback> register(Dio dio, {required VoidCallback onMessage, required VoidCallback onOpen}) async {
    if (!_ready) return () {};
    final fcm = FirebaseMessaging.instance;
    final subs = <StreamSubscription<dynamic>>[];
    try {
      final settings = await fcm.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return () {};
      // iOS 는 APNs 토큰이 준비돼야 FCM 토큰을 받을 수 있다
      if (Platform.isIOS && await fcm.getAPNSToken() == null) {
        await Future<void>.delayed(const Duration(seconds: 2));
      }
      // ignore: deprecated_member_use -- 서버가 FCM 등록 토큰(firebase-admin)으로 발송하므로 기존 방식 유지
      final token = await fcm.getToken();
      if (token != null) await _send(dio, token);
      // ignore: deprecated_member_use
      subs.add(fcm.onTokenRefresh.listen((t) => _send(dio, t)));
      subs.add(FirebaseMessaging.onMessage.listen((m) {
        onMessage();
        final n = m.notification;
        if (n != null && Platform.isAndroid) {
          _local.show(
            m.hashCode,
            n.title,
            n.body,
            NotificationDetails(
              android: AndroidNotificationDetails(_channel.id, _channel.name,
                  importance: Importance.high, priority: Priority.high, icon: '@mipmap/ic_launcher'),
            ),
          );
        }
      }));
      subs.add(FirebaseMessaging.onMessageOpenedApp.listen((_) {
        onMessage();
        onOpen();
      }));
      // 종료 상태에서 알림을 탭해 실행된 경우
      if (await fcm.getInitialMessage() != null) onOpen();
    } catch (e) {
      debugPrint('푸시 등록 실패: $e');
    }
    return () {
      for (final s in subs) {
        s.cancel();
      }
    };
  }

  static Future<void> _send(Dio dio, String token) async {
    try {
      await dio.post('/devices/', data: {'token': token, 'platform': Platform.isIOS ? 'ios' : 'android'});
    } catch (e) {
      debugPrint('토큰 등록 실패: $e');
    }
  }
}
