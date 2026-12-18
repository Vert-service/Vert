import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../constants/color.dart';
import '../../constants/sports.dart';
import '../../constants/text_style.dart';
import '../../features/dashboard/data/league_repository.dart';

/// 관심 종목이 여러 개면 위에 종목 선택을 보여 주고, 데이터가 없는 종목은 '준비 중'으로 바꾼다.
class SportScaffold extends ConsumerWidget {
  final Widget child;
  final bool enabled;
  const SportScaffold({super.key, required this.child, required this.enabled});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sports = ref.watch(sportsProvider);
    final sport = ref.watch(currentSportProvider);
    final picker = enabled && sports.length > 1;
    final ready = !enabled || sport == 'football';
    // 트리 모양을 바꾸지 않아야 child(탭 셸)의 상태가 남는다
    return Column(
      children: [
        if (picker)
          SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  for (final s in sports)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(sportNames[s] ?? s),
                        selected: s == sport,
                        onSelected: (_) => ref.read(selectedSportProvider.notifier).select(s),
                      ),
                    ),
                ],
              ),
            ),
          ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: picker,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Offstage(offstage: !ready, child: child),
                if (!ready) _ComingSoon(name: sportNames[sport] ?? sport),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ComingSoon extends StatelessWidget {
  final String name;
  const _ComingSoon({required this.name});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.hourglass_empty, size: 40, color: AppColor.textSecondary),
          const SizedBox(height: 12),
          Text('$name 데이터는 준비 중이에요', style: AppTextStyle.title),
          const SizedBox(height: 6),
          Text('내 프로필의 관심 종목에 축구를 더하면 축구를 볼 수 있어요', style: AppTextStyle.caption),
        ],
      ),
    ),
  );
}
