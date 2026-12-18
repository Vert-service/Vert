import 'package:flutter/material.dart';

import '../../constants/color.dart';
import '../../constants/text_style.dart';

/// 공용 다이얼로그: 아이콘 + 제목 + 내용 + 전체 폭 버튼
class AppDialog extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget child;
  final String confirmLabel;
  final VoidCallback? onConfirm;

  const AppDialog({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
    required this.confirmLabel,
    required this.onConfirm,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: AppColor.primary.withValues(alpha: 0.15),
              child: Icon(icon, color: AppColor.primary, size: 28),
            ),
            const SizedBox(height: 14),
            Text(title, style: AppTextStyle.title, textAlign: TextAlign.center),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(subtitle!, style: AppTextStyle.caption, textAlign: TextAlign.center),
            ],
            const SizedBox(height: 20),
            child,
            const SizedBox(height: 20),
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context, false), child: const Text('취소'))),
              const SizedBox(width: 10),
              Expanded(child: FilledButton(onPressed: onConfirm, child: Text(confirmLabel))),
            ]),
          ]),
        ),
      ),
    );
  }
}

/// 검색 가능한 선택 시트. 선택한 항목을 반환.
Future<T?> showPickerSheet<T>(
  BuildContext context, {
  required String title,
  required List<T> items,
  required String Function(T) label,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    builder: (sheetContext) => FractionallySizedBox(
      heightFactor: 0.7,
      child: Column(children: [
        Text(title, style: AppTextStyle.title),
        const SizedBox(height: 8),
        Expanded(
          child: ListView(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 24 + MediaQuery.paddingOf(sheetContext).bottom),
              children: [
              for (final item in items)
                ListTile(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  title: Text(label(item), style: AppTextStyle.body),
                  trailing: const Icon(Icons.chevron_right, color: AppColor.textSecondary),
                  onTap: () => Navigator.pop(sheetContext, item),
                ),
          ]),
        ),
      ]),
    ),
  );
}
