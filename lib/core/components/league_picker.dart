import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../constants/color.dart';
import '../../constants/text_style.dart';
import '../../features/dashboard/data/league_repository.dart';

/// AppBar 우측 리그 선택 (멀티 리그). 현재 선택한 리그 이름을 보여 준다.
class LeaguePicker extends ConsumerWidget {
  const LeaguePicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final leagues = ref.watch(leaguesProvider).value ?? const [];
    final current = ref.watch(currentLeagueProvider).value;
    if (leagues.length < 2 || current == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: PopupMenuButton<int>(
        tooltip: '리그 선택',
        position: PopupMenuPosition.under,
        offset: const Offset(0, 8),
        constraints: const BoxConstraints(minWidth: 200),
        onSelected: ref.read(selectedLeagueIdProvider.notifier).select,
        itemBuilder: (_) => [
          for (final l in leagues)
            PopupMenuItem(
              value: l.id,
              child: Row(children: [
                Expanded(
                  child: Text(l.name,
                      style: AppTextStyle.body.copyWith(color: l.id == current.id ? AppColor.primary : null)),
                ),
                if (l.id == current.id) const Icon(Icons.check_circle, size: 18, color: AppColor.primary),
              ]),
            ),
        ],
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
          decoration: BoxDecoration(color: AppColor.surface, borderRadius: BorderRadius.circular(24)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.public, size: 16, color: AppColor.primary),
            const SizedBox(width: 6),
            Text(current.name, style: AppTextStyle.body),
            const Icon(Icons.keyboard_arrow_down, size: 18, color: AppColor.textSecondary),
          ]),
        ),
      ),
    );
  }
}
