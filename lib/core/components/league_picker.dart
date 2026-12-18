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
    if (current == null) return const SizedBox.shrink();
    // 리그가 하나뿐이면 고를 수 없으므로 이름만 보여 준다
    final selectable = leagues.length > 1;
    final chip = Container(
      padding: EdgeInsets.fromLTRB(14, 8, selectable ? 8 : 14, 8),
      decoration: BoxDecoration(color: AppColor.surface, borderRadius: BorderRadius.circular(24)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.public, size: 16, color: AppColor.primary),
        const SizedBox(width: 6),
        // AppBar actions 는 폭 제한이 없어서 긴 이름은 직접 제한한다
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.35),
          child: Text(current.name, style: AppTextStyle.body, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        if (selectable) const Icon(Icons.keyboard_arrow_down, size: 18, color: AppColor.textSecondary),
      ]),
    );
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: !selectable
          ? Center(child: chip)
          : PopupMenuButton<int>(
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
            child: chip,
      ),
    );
  }
}
