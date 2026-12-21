import 'dart:ui' show VoidCallback;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/predict/data/community_repository.dart';
import '../network/api_client.dart';
import '../router/app_router.dart';
import 'push_service.dart';

/// 로그인한 동안 푸시 토큰을 서버에 등록하고, 알림 수신 시 알림함을 갱신한다.
final pushProvider = Provider<void>((ref) {
  final dio = ref.watch(dioProvider);
  var disposed = false;
  VoidCallback? cancel;
  PushService.register(
    dio,
    onMessage: () => ref.invalidate(notificationsProvider),
    onOpen: () => appRouter.go('/more'),
  ).then((c) => disposed ? c() : cancel = c);
  ref.onDispose(() {
    disposed = true;
    cancel?.call();
  });
});
