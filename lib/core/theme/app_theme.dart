import 'package:flutter/material.dart';

import '../../constants/color.dart';

class AppTheme {
  static ThemeData get dark => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColor.background,
        colorScheme: const ColorScheme.dark(
          primary: AppColor.primary,
          surface: AppColor.surface,
          error: AppColor.danger,
        ),
        appBarTheme: const AppBarTheme(backgroundColor: AppColor.background, elevation: 0),
        navigationBarTheme: const NavigationBarThemeData(backgroundColor: AppColor.surface),
      );
}
