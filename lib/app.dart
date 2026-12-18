import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/network/auth_token.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/login_screen.dart';

class VertApp extends ConsumerWidget {
  const VertApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 로그인 전에는 로그인/회원가입만 접근
    if (ref.watch(authTokenProvider) == null) {
      return MaterialApp(
        key: const ValueKey('guest'),
        title: 'Vert',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        home: const LoginScreen(),
      );
    }
    return MaterialApp.router(
      key: const ValueKey('member'),
      title: 'Vert',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      routerConfig: appRouter,
    );
  }
}
