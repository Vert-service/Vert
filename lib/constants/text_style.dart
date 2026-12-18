import 'package:flutter/material.dart';

import 'color.dart';

class AppFont {
  static const title = 'TwaySky';
  static const body = 'OneMobile';
}

class AppTextStyle {
  static TextStyle get title => TextStyle(fontFamily: AppFont.title, fontSize: 20, color: AppColor.textPrimary);
  static TextStyle get body => TextStyle(fontFamily: AppFont.body, fontSize: 14, color: AppColor.textPrimary);
  static TextStyle get caption => TextStyle(fontFamily: AppFont.body, fontSize: 12, color: AppColor.textSecondary);
  static TextStyle get number => TextStyle(fontFamily: AppFont.body, fontSize: 14, fontWeight: FontWeight.w700, color: AppColor.textPrimary);
}
