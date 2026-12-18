import 'package:flutter/material.dart';

import 'color.dart';

class AppFont {
  static const title = 'TwaySky';
  static const body = 'OneMobile';
}

class AppTextStyle {
  static const title = TextStyle(fontFamily: AppFont.title, fontSize: 20, color: AppColor.textPrimary);
  static const body = TextStyle(fontFamily: AppFont.body, fontSize: 14, color: AppColor.textPrimary);
  static const caption = TextStyle(fontFamily: AppFont.body, fontSize: 12, color: AppColor.textSecondary);
  static const number = TextStyle(fontFamily: AppFont.body, fontSize: 14, fontWeight: FontWeight.w700, color: AppColor.textPrimary);
}
