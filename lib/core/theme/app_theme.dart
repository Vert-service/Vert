import 'package:flutter/material.dart';

import '../../constants/color.dart';
import '../../constants/text_style.dart';

class AppTheme {
  static const radius = 16.0;

  static ThemeData get current {
    final brightness = AppColor.light ? Brightness.light : Brightness.dark;
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: AppFont.body,
      scaffoldBackgroundColor: AppColor.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColor.primary,
        brightness: brightness,
        primary: AppColor.primary,
        onPrimary: AppColor.background,
        secondaryContainer: AppColor.selected,
        onSecondaryContainer: AppColor.primary, // 선택된 탭·세그먼트 글씨
        surface: AppColor.surface,
        error: AppColor.danger,
      ),
    );
    final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));
    TextStyle? title(TextStyle? s) => s?.copyWith(fontFamily: AppFont.title);
    final t = base.textTheme;

    return base.copyWith(
      textTheme: t.copyWith(
        headlineLarge: title(t.headlineLarge),
        headlineMedium: title(t.headlineMedium),
        headlineSmall: title(t.headlineSmall),
        titleLarge: title(t.titleLarge),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColor.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppTextStyle.title,
      ),
      navigationBarTheme: NavigationBarThemeData(backgroundColor: AppColor.surface),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColor.field,
        elevation: 12,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: AppColor.border),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColor.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        titleTextStyle: AppTextStyle.title,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: AppColor.surface,
        showDragHandle: true,
        dragHandleColor: AppColor.border,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: AppColor.field, // 배경·다이얼로그 양쪽에서 구분되는 색
        hintStyle: AppTextStyle.body.copyWith(color: AppColor.textSecondary),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(radius), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: AppColor.primary, width: 1.4),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(64, 48), shape: buttonShape),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(minimumSize: const Size(64, 48), shape: buttonShape),
      ),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(shape: buttonShape)),
      chipTheme: base.chipTheme.copyWith(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
      snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, shape: buttonShape),
    );
  }
}
