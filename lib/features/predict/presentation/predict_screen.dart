import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/color.dart';
import '../../../constants/text_style.dart';
import '../../../core/components/app_modal.dart';
import '../../../core/network/api_client.dart';
import '../../../core/components/league_picker.dart';
import '../../../core/components/refresh_list.dart';
import '../../dashboard/data/league_models.dart';
import '../../dashboard/data/league_repository.dart';
import '../../simulator/presentation/share_card.dart';
import '../data/community_repository.dart';

class PredictScreen extends StatelessWidget {
  const PredictScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('예측'),
          actions: const [LeaguePicker()],
          bottom: const TabBar(tabs: [Tab(text: 'AI vs 인간'), Tab(text: '경기 예측'), Tab(text: '랭킹'), Tab(text: '하입')]),
        ),
        body: const TabBarView(children: [_CrowdTab(), _MatchTab(), _RankingTab(), _OverconfidenceTab()]),
      ),
    );
  }
}

class _CrowdTab extends ConsumerWidget {
  const _CrowdTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider).value;
    final crowd = ref.watch(crowdProvider);
    final mine = ref.watch(myPredictionsProvider).value ?? const [];
    final nickname = me?['nickname'] as String?;
    return RefreshList(onRefresh: () {
      ref
        ..invalidate(meProvider)
        ..invalidate(myPredictionsProvider);
      return ref.refresh(crowdProvider.future);
    }, children: [
      if (me != null)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColor.surface, borderRadius: BorderRadius.circular(12)),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(me['nickname'], style: AppTextStyle.title),
                Text('${me['points']}P  ·  적중률 ${me['hit_rate'] == null ? '-' : '${me['hit_rate']}%'}', style: AppTextStyle.caption),
              ]),
            ),
            TextButton(onPressed: () => _pickFavorite(context, ref), child: const Text('응원팀')),
          ]),
        ),
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed: () => _predictDialog(context, ref),
        icon: const Icon(Icons.emoji_events),
        label: const Text('우승팀 예측하기 (가상 포인트)'),
      ),
      const SizedBox(height: 16),
      crowd.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Text('불러오지 못했습니다', style: AppTextStyle.body),
        data: (c) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if ((c['headline'] as String).isNotEmpty) Text(c['headline_ko'] ?? c['headline'], style: AppTextStyle.title),
          Text('참여 ${c['participants']}명', style: AppTextStyle.caption),
          const SizedBox(height: 8),
          for (final t in (c['teams'] as List).cast<Json>())
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t['name_ko'] ?? t['name'], style: AppTextStyle.body),
                _Bar(label: 'AI', value: (t['ai'] as num).toDouble(), color: AppColor.primary),
                _Bar(label: '유저', value: (t['crowd'] as num).toDouble(), color: AppColor.warning),
              ]),
            ),
        ]),
      ),
      if (mine.isNotEmpty) ...[
        const SizedBox(height: 16),
        Text('내 예측', style: AppTextStyle.title),
        for (final p in mine)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text('${p['team_ko'] ?? p['team']} (${p['kind'] == 'champion' ? '우승' : '4강'}) · ${p['confidence']}%', style: AppTextStyle.body),
            subtitle: Text('베팅 ${p['stake']}P · 예측 시점 AI ${p['ai_prob']}%', style: AppTextStyle.caption),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(p['settled'] ? '${p['payout']}P' : '진행 중', style: AppTextStyle.number),
              IconButton(
                icon: const Icon(Icons.ios_share, size: 20),
                tooltip: '예측 인증 카드',
                // 닉네임을 아직 못 불러왔으면 "의 예측"으로 나가지 않도록 잠시 막는다
                onPressed: nickname == null
                    ? null
                    : () async {
                        final league = await ref.read(currentLeagueProvider.future);
                        if (context.mounted) showProofCard(context, league.name, nickname, p);
                      },
              ),
            ]),
          ),
      ],
    ]);
  }

  Future<void> _pickFavorite(BuildContext context, WidgetRef ref) async {
    final teams = await ref.read(probabilitiesProvider.future);
    if (!context.mounted) return;
    final picked = await showPickerSheet<TeamProb>(context, title: '응원팀 선택', items: teams, label: (t) => t.name);
    if (picked != null) {
      await ref.read(communityRepositoryProvider).updateMe(favoriteTeamId: picked.id);
      ref.invalidate(meProvider);
    }
  }

  Future<void> _predictDialog(BuildContext context, WidgetRef ref) async {
    final teams = await ref.read(probabilitiesProvider.future);
    if (!context.mounted) return;
    TeamProb team = teams.first;
    double conf = 30, stake = 100;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AppDialog(
          icon: Icons.emoji_events,
          title: '우승팀 예측',
          subtitle: '가상 포인트로만 진행돼요',
          confirmLabel: '예측 확정',
          onConfirm: () => Navigator.pop(ctx, true),
          child: Column(children: [
            DropdownButtonFormField<TeamProb>(
              initialValue: team,
              isExpanded: true,
              borderRadius: BorderRadius.circular(18),
              menuMaxHeight: 320,
              items: [for (final t in teams) DropdownMenuItem(value: t, child: Text('${t.name} (AI ${t.title}%)'))],
              onChanged: (v) => setState(() => team = v!),
            ),
            const SizedBox(height: 16),
            Text('내가 믿는 우승 확률 ${conf.round()}%', style: AppTextStyle.body),
            Slider(value: conf, min: 1, max: 99, onChanged: (v) => setState(() => conf = v)),
            Text('베팅 ${stake.round()}P', style: AppTextStyle.body),
            Slider(value: stake, min: 10, max: 500, divisions: 49, onChanged: (v) => setState(() => stake = v)),
          ]),
        ),
      ),
    );
    if (ok != true) return;
    final league = await ref.read(currentLeagueProvider.future);
    try {
      await ref.read(communityRepositoryProvider).predict(league.id,
          team: team.id, kind: 'champion', confidence: conf.round(), stake: stake.round());
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiError(e))));
      return;
    }
    ref
      ..invalidate(myPredictionsProvider)
      ..invalidate(crowdProvider)
      ..invalidate(meProvider);
  }
}

class _Bar extends StatelessWidget {
  final String label;
  final double value;
  final Color color;
  const _Bar({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => Row(children: [
        SizedBox(width: 36, child: Text(label, style: AppTextStyle.caption)),
        Expanded(child: LinearProgressIndicator(value: (value / 100).clamp(0, 1), color: color, backgroundColor: AppColor.surface, minHeight: 6)),
        SizedBox(width: 52, child: Text('${value.toStringAsFixed(1)}%', textAlign: TextAlign.right, style: AppTextStyle.caption)),
      ]);
}

class _RankingTab extends ConsumerWidget {
  const _RankingTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = ref.watch(leaderboardProvider);
    return rows.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => RetryView(message: '불러오지 못했습니다', onRetry: () => ref.invalidate(leaderboardProvider)),
      data: (list) => RefreshList(onRefresh: () => ref.refresh(leaderboardProvider.future), children: [
        Text('매일 낮 12시에 새로 집계해요', style: AppTextStyle.caption),
        if (list.isEmpty) Text('아직 순위에 오른 사람이 없어요', style: AppTextStyle.body),
        for (final (i, r) in list.indexed)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Text('${i + 1}', style: AppTextStyle.title),
            title: Text(r['nickname'], style: AppTextStyle.body),
            subtitle: Text(
                r['settled'] == 0 ? '아직 결과가 없어요' : '적중률 ${r['hit_rate']}% (${r['hits']}/${r['settled']})',
                style: AppTextStyle.caption),
            trailing: Text('${r['points']}P', style: AppTextStyle.number),
          ),
      ]),
    );
  }
}

class _OverconfidenceTab extends ConsumerWidget {
  const _OverconfidenceTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = ref.watch(overconfidenceProvider);
    return rows.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => RetryView(message: '불러오지 못했습니다', onRetry: () => ref.invalidate(overconfidenceProvider)),
      data: (list) => RefreshList(onRefresh: () => ref.refresh(overconfidenceProvider.future), children: [
        Text('하입 지수 · 팬들이 자기 팀 우승 확률을 AI보다 얼마나 높게 보는지', style: AppTextStyle.caption),
        if (list.isEmpty) Text('아직 응원팀을 설정한 팬 예측이 없습니다', style: AppTextStyle.body),
        for (final r in list)
          ListTile(
            title: Text(r['team_ko'] ?? r['team'], style: AppTextStyle.body),
            subtitle: Text('팬 ${r['fans']}명', style: AppTextStyle.caption),
            trailing: Text('${(r['index'] as num) > 0 ? '+' : ''}${r['index']}%p', style: AppTextStyle.number),
          ),
      ]),
    );
  }
}

class _MatchTab extends ConsumerWidget {
  const _MatchTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matches = ref.watch(matchPredictionsProvider);

    Future<void> pick(int match, String value) async {
      try {
        final league = await ref.read(currentLeagueProvider.future);
        await ref.read(communityRepositoryProvider).predictMatch(league.id, match, value);
        ref.invalidate(matchPredictionsProvider);
      } catch (e) {
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiError(e))));
      }
    }

    return matches.when(
      skipLoadingOnRefresh: true,
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => RetryView(message: apiError(e), onRetry: () => ref.invalidate(matchPredictionsProvider)),
      data: (list) => RefreshList(onRefresh: () => ref.refresh(matchPredictionsProvider.future), children: [
        Text('모레 경기까지 예측할 수 있어요 · 결과는 알림으로 알려드려요', style: AppTextStyle.caption),
        const SizedBox(height: 12),
        if (list.isEmpty) Text('모레까지 예정된 경기가 없어요', style: AppTextStyle.body),
        for (final (i, m) in list.indexed) ...[
          if (i == 0 || _day(m['kickoff']) != _day(list[i - 1]['kickoff']))
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 10),
              child: Text(_day(m['kickoff']), style: AppTextStyle.title),
            ),
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColor.surface, borderRadius: BorderRadius.circular(16)),
            child: Column(children: [
              Text('${_time(m['kickoff'])} · R${m['round']}', style: AppTextStyle.caption),
              const SizedBox(height: 4),
              Text('${m['home_ko'] ?? m['home']} vs ${m['away_ko'] ?? m['away']}', style: AppTextStyle.body),
              const SizedBox(height: 10),
              SegmentedButton<String>(
                emptySelectionAllowed: true,
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 'H', label: Text('홈 승')),
                  ButtonSegment(value: 'D', label: Text('무')),
                  ButtonSegment(value: 'A', label: Text('원정 승')),
                ],
                selected: {if (m['pick'] != null) m['pick'] as String},
                onSelectionChanged: (s) {
                  if (s.isNotEmpty) pick(m['id'], s.first);
                },
              ),
            ]),
          ),
        ],
      ]),
    );
  }
}

/// 경기 시각은 한국 시간으로 보여 준다
DateTime _kst(String iso) => DateTime.parse(iso).toUtc().add(const Duration(hours: 9));

String _day(String iso) {
  final d = _kst(iso);
  return '${d.month}월 ${d.day}일 (${'월화수목금토일'[d.weekday - 1]})';
}

String _time(String iso) {
  final d = _kst(iso);
  return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}
