import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/color.dart';
import '../../../constants/text_style.dart';
import '../../../core/components/app_modal.dart';
import '../../../core/network/api_client.dart';
import '../../predict/data/community_repository.dart';
import '../data/league_models.dart';
import '../data/league_repository.dart';
import 'rooting_section.dart';

/// 확률 탭 상단의 "내 팀 운명 카드". 응원팀의 확률과 가장 큰 승부처를 한눈에 보여 준다.
class MyTeamCard extends ConsumerWidget {
  final List<TeamProb> teams;
  final void Function(TeamProb team) onTap;
  const MyTeamCard({super.key, required this.teams, required this.onTap});

  Future<void> _pick(BuildContext context, WidgetRef ref) async {
    // 선택하는 동안 카드가 사라져도 저장·갱신은 끝낼 수 있게 미리 잡아 둔다
    final container = ProviderScope.containerOf(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);
    final picked = await showPickerSheet<TeamProb>(context, title: '응원팀 선택', items: teams, label: (t) => t.name);
    if (picked == null) return;
    try {
      await container.read(communityRepositoryProvider).updateMe(favoriteTeamId: picked.id);
      container.invalidate(meProvider);
    } catch (e) {
      if (context.mounted) messenger.showSnackBar(SnackBar(content: Text(apiError(e))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider).value;
    if (me == null) return const SizedBox.shrink();
    final favoriteId = me['favorite_team_id'] as int?;
    final team = teams.where((t) => t.id == favoriteId).firstOrNull;

    // 응원팀이 없으면 고르도록 안내한다 (다른 리그 팀이면 이 리그에서는 숨긴다)
    if (favoriteId == null) {
      return _Frame(
        onTap: () => _pick(context, ref),
        child: Row(children: [
          Icon(Icons.favorite_border, color: AppColor.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('응원팀을 정해보세요', style: AppTextStyle.title),
              Text('우리 팀의 우승·4강 확률과 승부처를 바로 보여드려요', style: AppTextStyle.caption),
            ]),
          ),
          Icon(Icons.chevron_right, color: AppColor.textSecondary),
        ]),
      );
    }
    if (team == null) return const SizedBox.shrink();

    final match = ref.watch(keyMatchesProvider(team.id)).value?.firstOrNull;
    return _Frame(
      onTap: () => onTap(team),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.favorite, size: 18, color: AppColor.primary),
          const SizedBox(width: 8),
          Expanded(child: Text('${team.name}의 운명', style: AppTextStyle.title)),
          TextButton(onPressed: () => _pick(context, ref), child: const Text('변경')),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          _Stat('우승', team.title, AppColor.primary),
          _Stat('4강', team.top, AppColor.warning),
          _Stat('강등', team.relegation, AppColor.danger),
        ]),
        if (match != null) ...[
          const SizedBox(height: 12),
          Divider(height: 1, color: AppColor.border),
          const SizedBox(height: 12),
          Text('가장 큰 승부처 · R${match.round} ${match.home} vs ${match.away}', style: AppTextStyle.caption),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(child: _Outcome('이기면', match.titleIfWin, match.titleIfWin - team.title, AppColor.primary)),
            Expanded(child: _Outcome('지면', match.titleIfLose, match.titleIfLose - team.title, AppColor.danger)),
          ]),
        ],
        RootingSection(teamId: team.id),
      ]),
    );
  }
}

class _Frame extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;
  const _Frame({required this.onTap, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColor.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColor.border),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final double value;
  final Color color;
  const _Stat(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: AppTextStyle.caption),
        Text('${value.toStringAsFixed(1)}%', style: AppTextStyle.title.copyWith(color: color)),
      ]),
    );
  }
}

class _Outcome extends StatelessWidget {
  final String label;
  final double value, delta;
  final Color color;
  const _Outcome(this.label, this.value, this.delta, this.color);

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('$label 우승', style: AppTextStyle.caption),
      Text.rich(TextSpan(children: [
        TextSpan(text: '${value.toStringAsFixed(1)}% ', style: AppTextStyle.number),
        TextSpan(
          text: '(${delta >= 0 ? '+' : ''}${delta.toStringAsFixed(1)}%p)',
          style: AppTextStyle.caption.copyWith(color: color),
        ),
      ])),
    ]);
  }
}
