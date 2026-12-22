import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/text_style.dart';
import '../../../core/components/app_modal.dart';
import '../../../core/network/api_client.dart';
import '../../dashboard/data/league_models.dart';
import '../../dashboard/data/league_repository.dart';
import '../../predict/data/community_repository.dart';

// 서버의 확률 조건 알림 kind 는 prob_(title|top|rel)_(over|under)
const _metricLabel = {'title': '우승', 'top': '4강', 'rel': '강등'};

bool isProbRule(Json rule) => (rule['kind'] as String).startsWith('prob_');

/// "아스널 우승 확률 10% 이하"
String probRuleLabel(Json rule) {
  final parts = (rule['kind'] as String).split('_');
  final threshold = (rule['threshold'] as num).round();
  return '${rule['team_ko'] ?? rule['team']} ${_metricLabel[parts[1]]} 확률 $threshold% ${parts[2] == 'over' ? '이상' : '이하'}';
}

/// 팀·지표·기준을 골라 확률 조건 알림을 추가한다.
Future<void> addProbAlert(BuildContext context, WidgetRef ref) async {
  // 선택하는 동안 화면이 닫혀도 저장·갱신은 끝낼 수 있게 미리 잡아 둔다
  final container = ProviderScope.containerOf(context, listen: false);
  final messenger = ScaffoldMessenger.of(context);
  final List<TeamProb> teams;
  final League league;
  try {
    teams = await container.read(probabilitiesProvider.future);
    league = await container.read(currentLeagueProvider.future);
  } catch (e) {
    if (context.mounted) messenger.showSnackBar(SnackBar(content: Text(apiError(e))));
    return;
  }
  Object? favoriteId;
  try {
    favoriteId = (await container.read(meProvider.future))['favorite_team_id'];
  } catch (_) {
    // 응원팀을 몰라도 알림은 만들 수 있다 (첫 팀이 선택된다)
  }
  if (!context.mounted || teams.isEmpty) return;

  var team = teams.where((t) => t.id == favoriteId).firstOrNull ?? teams.first;
  var metric = 'title';
  var direction = 'under';
  var threshold = 10.0;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AppDialog(
        icon: Icons.notifications_active,
        title: '확률 조건 알림',
        subtitle: '${league.name} · 조건을 새로 만족하면 알려드려요',
        confirmLabel: '추가',
        onConfirm: () => Navigator.pop(ctx, true),
        child: Column(children: [
          DropdownButtonFormField<TeamProb>(
            initialValue: team,
            isExpanded: true,
            borderRadius: BorderRadius.circular(18),
            menuMaxHeight: 320,
            items: [for (final t in teams) DropdownMenuItem(value: t, child: Text(t.name))],
            onChanged: (v) => setState(() => team = v!),
          ),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: [for (final e in _metricLabel.entries) ButtonSegment(value: e.key, label: Text(e.value))],
            selected: {metric},
            onSelectionChanged: (s) => setState(() => metric = s.first),
          ),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 'over', label: Text('이상')),
              ButtonSegment(value: 'under', label: Text('이하')),
            ],
            selected: {direction},
            onSelectionChanged: (s) => setState(() => direction = s.first),
          ),
          const SizedBox(height: 8),
          Text(
            '${team.name} ${_metricLabel[metric]} 확률 ${threshold.round()}% ${direction == 'over' ? '이상' : '이하'}',
            style: AppTextStyle.body,
            textAlign: TextAlign.center,
          ),
          Slider(value: threshold, min: 1, max: 99, divisions: 98, onChanged: (v) => setState(() => threshold = v)),
        ]),
      ),
    ),
  );
  if (ok != true) return;
  try {
    await container.read(communityRepositoryProvider).addRule(
          league.id,
          'prob_${metric}_$direction',
          threshold.roundToDouble(),
          team: team.id,
        );
    container.invalidate(rulesProvider);
  } catch (e) {
    if (context.mounted) messenger.showSnackBar(SnackBar(content: Text(apiError(e))));
  }
}
