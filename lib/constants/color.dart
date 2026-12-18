import 'package:flutter/material.dart';

/// 화면 모드에 따라 값이 바뀌므로 const 로 쓸 수 없다. 모드는 [VertApp] 에서 정한다.
class AppColor {
  static bool light = false;

  static Color _pick(int dark, int bright) => Color(light ? bright : dark);

  static Color get background => _pick(0xFF0E1116, 0xFFF4F6F9);
  static Color get surface => _pick(0xFF181C24, 0xFFFFFFFF);
  static Color get field => _pick(0xFF222835, 0xFFE9EDF3); // 입력칸·팝업
  static Color get border => _pick(0xFF2E3544, 0xFFD8DEE8);
  static Color get selected => _pick(0xFF1F4A3C, 0xFFD3F3E6);
  static Color get primary => _pick(0xFF2EE6A6, 0xFF0B8A61);
  static Color get warning => _pick(0xFFFFB84D, 0xFFB86E00);
  static Color get danger => _pick(0xFFFF5C6C, 0xFFD32F45);
  static Color get textPrimary => _pick(0xFFF2F4F8, 0xFF151A22);
  static Color get textSecondary => _pick(0xFF8B93A5, 0xFF5F6879);
}
