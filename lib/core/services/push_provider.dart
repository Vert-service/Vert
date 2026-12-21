import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/predict/data/community_repository.dart';
import '../network/api_client.dart';
import '../router/app_router.dart';
import 'push_service.dart';

/// 로그인한 동안 푸시 토큰을 서버에 등록하고, 알림 수신 시 알림함을 갱신한다.
/// autoDispose: 로그아웃으로 더 이상 watch 하지 않으면 FCM 리스너가 해제된다.
final pushProvider = Provider.autoDispose<void>((ref) {
  final cancel = PushService.register(
    ref.watch(dioProvider),
    onMessage: () => ref.invalidate(notificationsProvider),
    onOpen: () => appRouter.go('/more'),
  );
  ref.onDispose(cancel);
});
