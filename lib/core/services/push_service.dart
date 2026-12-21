import 'dart:async';
import 'dart:io' show Platform;

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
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
  static VoidCallback? _onOpen;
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
        // 포그라운드에서 띄운 로컬 알림을 탭한 경우
        onDidReceiveNotificationResponse: (_) => _onOpen?.call(),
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

  /// 로그인 후 호출. 알림 리스너를 먼저 붙이고, 권한 요청 + 토큰 등록은 그 뒤에 한다(실패해도 리스너는 유지).
  /// [onMessage] 는 알림 수신/탭 시(알림함 갱신용), [onOpen] 은 알림을 탭했을 때 호출한다.
  /// 반환된 함수로 모든 구독·재시도를 해제하며, 해제 뒤에는 콜백이 호출되지 않는다.
  static VoidCallback register(Dio dio, {required VoidCallback onMessage, required VoidCallback onOpen}) {
    if (!_ready) return () {};
    final fcm = FirebaseMessaging.instance;
    final subs = <StreamSubscription<dynamic>>[];
    Timer? retry;
    String? pending; // 서버 등록에 실패해 다시 보내야 하는 토큰
    var attempts = 0;
    var registered = false;
    var disposed = false;

    void safe(VoidCallback f) {
      if (!disposed) f();
    }

    void open() => safe(onOpen);
    _onOpen = open;

    Future<void> send(String token) async {
      pending = token;
      try {
        await dio.post('/devices/', data: {'token': token, 'platform': Platform.isIOS ? 'ios' : 'android'});
        pending = null;
        attempts = 0;
      } catch (e) {
        debugPrint('토큰 등록 실패: $e');
        if (!disposed && attempts < 5) {
          retry?.cancel();
          retry = Timer(Duration(seconds: 30 * ++attempts), () => send(pending!));
        }
      }
    }

    // [ask] 가 false 면 이미 허용된 경우에만 진행한다(앱 복귀 시 설정에서 허용했는지 확인).
    Future<void> acquire({required bool ask}) async {
      try {
        final settings = ask ? await fcm.requestPermission() : await fcm.getNotificationSettings();
        final status = settings.authorizationStatus;
        if (status == AuthorizationStatus.denied || status == AuthorizationStatus.notDetermined) return;
        // iOS 는 APNs 토큰이 준비돼야 FCM 토큰을 받을 수 있다
        if (Platform.isIOS && await fcm.getAPNSToken() == null) {
          await Future<void>.delayed(const Duration(seconds: 2));
        }
        // ignore: deprecated_member_use -- 서버가 FCM 등록 토큰(firebase-admin)으로 발송하므로 기존 방식 유지
        final token = await fcm.getToken();
        if (token == null || disposed) return;
        registered = true;
        await send(token);
      } catch (e) {
        debugPrint('푸시 토큰 획득 실패: $e');
      }
    }

    // ignore: deprecated_member_use
    subs.add(fcm.onTokenRefresh.listen((t) => safe(() => send(t))));
    subs.add(FirebaseMessaging.onMessage.listen((m) {
      safe(onMessage);
      final n = m.notification;
      if (!disposed && n != null && Platform.isAndroid) {
        _local.show(
          m.hashCode,
          n.title,
          n.body,
          NotificationDetails(
            android: AndroidNotificationDetails(_channel.id, _channel.name,
                importance: Importance.high, priority: Priority.high, icon: '@mipmap/ic_launcher'),
          ),
          payload: 'open',
        );
      }
    }));
    subs.add(FirebaseMessaging.onMessageOpenedApp.listen((_) {
      safe(onMessage);
      open();
    }));
    // 앱으로 돌아왔을 때: 권한을 뒤늦게 허용했거나 등록에 실패했던 경우 다시 시도
    final lifecycle = AppLifecycleListener(onResume: () {
      if (disposed) return;
      if (!registered) {
        acquire(ask: false);
      } else if (pending != null) {
        send(pending!);
      }
    });

    // 종료 상태에서 알림을 탭해 실행된 경우
    fcm.getInitialMessage().then((m) {
      if (m != null) open();
    }, onError: (Object e) {
      debugPrint('초기 메시지 확인 실패: $e');
    });
    acquire(ask: true);

    return () {
      disposed = true;
      retry?.cancel();
      lifecycle.dispose();
      for (final s in subs) {
        s.cancel();
      }
      if (_onOpen == open) _onOpen = null;
    };
  }
}
