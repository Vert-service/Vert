import 'package:flutter/material.dart';

import '../../constants/text_style.dart';

/// 아래로 당겨 새로고침하는 목록. 내용이 짧아도 당길 수 있다.
class RefreshList extends StatelessWidget {
  final Future<Object?> Function() onRefresh;
  final List<Widget> children;
  final EdgeInsets padding;
  const RefreshList({
    super.key,
    required this.onRefresh,
    required this.children,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: () async {
      try {
        await onRefresh();
      } catch (_) {
        // 오류는 화면이 이미 보여 준다
      }
    },
    child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: padding, children: children),
  );
}

/// 불러오기에 실패한 화면. 다시 시도할 수 있다.
class RetryView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const RetryView({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(message, style: AppTextStyle.body, textAlign: TextAlign.center),
          TextButton(onPressed: onRetry, child: const Text('다시 시도')),
        ]),
      );
}
