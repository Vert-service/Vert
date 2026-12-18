import 'package:flutter/material.dart';

/// 내용은 위에, 버튼은 화면 아래에 붙인다. 내용이 길거나 키보드가 올라오면 함께 스크롤된다.
class BottomActionView extends StatelessWidget {
  final List<Widget> children;
  final List<Widget> actions;
  final double padding;

  /// 남는 공간에서 내용을 세로 가운데에 둔다.
  final bool center;

  const BottomActionView({
    super.key,
    required this.children,
    required this.actions,
    this.padding = 20,
    this.center = false,
  });

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(slivers: [
      SliverFillRemaining(
        hasScrollBody: false,
        child: Padding(
          padding: EdgeInsets.all(padding),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (center) const Spacer(),
            ...children,
            const Spacer(),
            const SizedBox(height: 24),
            ...actions,
          ]),
        ),
      ),
    ]);
  }
}
