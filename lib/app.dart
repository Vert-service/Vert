import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'constants/color.dart';
import 'core/network/auth_token.dart';
import 'core/router/app_router.dart';
import 'core/services/push_provider.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode.dart';
import 'features/auth/presentation/login_screen.dart';

class VertApp extends ConsumerWidget {
  const VertApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 색을 쓰는 화면이 모두 다시 그려지도록 모드가 바뀌면 key 를 바꾼다
    final light = ref.watch(lightModeProvider);
    AppColor.light = light;
    // 로그인 전에는 로그인/회원가입만 접근
    if (ref.watch(authTokenProvider) == null) {
      return MaterialApp(
        key: ValueKey('guest-$light'),
        title: 'Vert',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.current,
        home: const LoginScreen(),
      );
    }
    ref.watch(pushProvider);
    return MaterialApp.router(
      key: ValueKey('member-$light'),
      title: 'Vert',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.current,
      routerConfig: appRouter,
    );
  }
}
