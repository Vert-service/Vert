import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/color.dart';
import '../../../constants/text_style.dart';
import '../../../core/components/refresh_list.dart';
import '../../../core/network/api_client.dart';
import '../../predict/data/community_repository.dart';
import '../data/league_models.dart';
import '../data/league_repository.dart';

const _goalLabel = {'title': '우승', 'top': '4강', 'survive': '잔류'};

String _pct(num v) => '${v.toStringAsFixed(1)}%';

/// 한 줄 요약: "다음 5경기에서 최소 3승이면 4강 80% 도달"
String _headline(Json r) {
  final goal = _goalLabel[r['goal']] ?? '';
  final games = r['games'] as int;
  if (games == 0) return '남은 경기가 없어요';
  final min = r['min_wins'] as int?;
  if (min == null) return '다음 $games경기를 모두 이겨도 $goal ${r['target']}%에는 닿기 어려워요';
  if (min == 0) return '다음 $games경기를 모두 져도 $goal ${r['target']}%를 넘어요';
  return '다음 $games경기에서 최소 $min승이면 $goal ${r['target']}% 도달';
}

/// 응원팀이 다음 N경기에서 몇 승을 해야 목표 확률에 닿는지 계산한다.
class PathCalcScreen extends ConsumerStatefulWidget {
  final TeamProb team;
  const PathCalcScreen({super.key, required this.team});

  @override
  ConsumerState<PathCalcScreen> createState() => _PathCalcScreenState();
}

class _PathCalcScreenState extends ConsumerState<PathCalcScreen> {
  String _goal = 'title';
  int _target = 80;
  double _games = 5;
  Json? _result;
  bool _busy = false;

  void _snack(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _run() async {
    setState(() => _busy = true);
    try {
      final league = await ref.read(currentLeagueProvider.future);
      final r = await ref.read(communityRepositoryProvider).pathCalc(
            league.id,
            team: widget.team.id,
            goal: _goal,
            target: _target,
            games: _games.round(),
          );
      if (!mounted) return;
      setState(() => _result = r);
      ref.invalidate(savedPathsProvider); // 남은 횟수를 새로 읽는다
    } catch (e) {
      if (mounted) _snack(apiError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final result = _result;
    if (result == null) return;
    try {
      final league = await ref.read(currentLeagueProvider.future);
      await ref.read(communityRepositoryProvider).savePath(league.id, result);
      ref.invalidate(savedPathsProvider);
      if (mounted) _snack('저장했어요');
    } catch (e) {
      if (mounted) _snack(apiError(e));
    }
  }

  Future<void> _delete(int id) async {
    try {
      await ref.read(communityRepositoryProvider).deletePath(id);
      ref.invalidate(savedPathsProvider);
    } catch (e) {
      if (mounted) _snack(apiError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final savedAsync = ref.watch(savedPathsProvider);
    final saved = savedAsync.value; // 새로고침이 실패해도 이전에 불러온 값은 유지된다
    final remaining = saved?['runs_remaining'] as int?;
    final exhausted = saved != null && remaining == 0;
    return Scaffold(
      appBar: AppBar(title: const Text('경로 계산기')),
      body: RefreshList(
        onRefresh: () => ref.refresh(savedPathsProvider.future),
        children: [
          Text(widget.team.name, style: AppTextStyle.title),
          Text('목표 확률에 닿으려면 몇 승이 필요한지 계산해요', style: AppTextStyle.caption),
          const SizedBox(height: 16),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: [for (final e in _goalLabel.entries) ButtonSegment(value: e.key, label: Text(e.value))],
            selected: {_goal},
            onSelectionChanged: (s) => setState(() => _goal = s.first),
          ),
          const SizedBox(height: 12),
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 50, label: Text('50%')),
              ButtonSegment(value: 80, label: Text('80%')),
              ButtonSegment(value: 90, label: Text('90%')),
            ],
            selected: {_target},
            onSelectionChanged: (s) => setState(() => _target = s.first),
          ),
          const SizedBox(height: 8),
          Text('다음 ${_games.round()}경기 기준', style: AppTextStyle.body),
          Slider(value: _games, min: 1, max: 8, divisions: 7, onChanged: (v) => setState(() => _games = v)),
          FilledButton(
            onPressed: _busy || exhausted ? null : _run,
            child: _busy
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(exhausted ? '오늘 계산 횟수를 모두 썼어요' : '계산하기'),
          ),
          if (saved != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                remaining == null ? '계산 무제한' : '오늘 $remaining회 남음 · 플러스부터 무제한',
                textAlign: TextAlign.center,
                style: AppTextStyle.caption,
              ),
            ),
          if (savedAsync.hasError)
            Center(
              child: TextButton(
                onPressed: () => ref.invalidate(savedPathsProvider),
                child: const Text('남은 횟수와 저장한 경로를 불러오지 못했어요 · 다시 시도'),
              ),
            ),
          if (_result != null) ...[const SizedBox(height: 16), _ResultCard(result: _result!, onSave: _save)],
          if (saved != null) ...[
            const SizedBox(height: 24),
            _SavedSection(saved: saved, onDelete: _delete),
          ],
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  final Json result;
  final VoidCallback onSave;
  const _ResultCard({required this.result, required this.onSave});

  @override
  Widget build(BuildContext context) {
    final rows = (result['rows'] as List).cast<Json>();
    final min = result['min_wins'] as int?;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColor.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColor.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(_headline(result), style: AppTextStyle.title),
        const SizedBox(height: 4),
        Text('지금은 ${_pct(result['base'])} · 지정한 승수 외 경기는 패배로 가정해요', style: AppTextStyle.caption),
        const SizedBox(height: 12),
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              SizedBox(width: 36, child: Text('${r['wins']}승', style: AppTextStyle.body)),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: ((r['prob'] as num) / 100).clamp(0, 1).toDouble(),
                    minHeight: 8,
                    color: r['wins'] == min ? AppColor.primary : AppColor.textSecondary,
                    backgroundColor: AppColor.background,
                  ),
                ),
              ),
              SizedBox(
                width: 60,
                child: Text(_pct(r['prob']), textAlign: TextAlign.right, style: AppTextStyle.number),
              ),
            ]),
          ),
        if ((result['games'] as int) > 0) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(onPressed: onSave, icon: const Icon(Icons.bookmark_add_outlined), label: const Text('저장')),
          ),
        ],
      ]),
    );
  }
}

class _SavedSection extends StatelessWidget {
  final Json saved;
  final void Function(int id) onDelete;
  const _SavedSection({required this.saved, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final list = (saved['saved'] as List).cast<Json>();
    final limit = saved['saved_limit'] as int?;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text('저장한 경로', style: AppTextStyle.title)),
        Text('${list.length}/${limit ?? '무제한'}', style: AppTextStyle.caption),
      ]),
      if (list.isEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text('아직 저장한 경로가 없어요', style: AppTextStyle.body)),
      for (final p in list)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('${p['team_ko']} · ${_goalLabel[p['goal']]} ${p['target']}%', style: AppTextStyle.body),
          subtitle: Text(
            '다음 ${p['games']}경기 · ${p['result']['min_wins'] == null ? '도달 어려움' : '최소 ${p['result']['min_wins']}승'}',
            style: AppTextStyle.caption,
          ),
          trailing: IconButton(icon: const Icon(Icons.delete_outline), tooltip: '삭제', onPressed: () => onDelete(p['id'])),
        ),
      if (list.length >= 2)
        OutlinedButton.icon(
          onPressed: () => showModalBottomSheet(
            context: context,
            useRootNavigator: true,
            isScrollControlled: true,
            builder: (_) => _CompareSheet(list: list),
          ),
          icon: const Icon(Icons.compare_arrows),
          label: const Text('나란히 비교'),
        )
      else if (limit != null && limit <= 1)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text('플러스부터 여러 경로를 저장해서 비교할 수 있어요', style: AppTextStyle.caption),
        ),
    ]);
  }
}

/// 저장한 경로를 승수별 확률로 나란히 놓는다.
class _CompareSheet extends StatelessWidget {
  final List<Json> list;
  const _CompareSheet({required this.list});

  @override
  Widget build(BuildContext context) {
    final rowsOf = [for (final p in list) (p['result']['rows'] as List).cast<Json>()];
    final count = rowsOf.map((r) => r.length).reduce((a, b) => a > b ? a : b);
    Widget cell(String text, TextStyle style, {double width = 84}) =>
        SizedBox(width: width, child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(text, style: style)));
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('경로 비교', style: AppTextStyle.title),
          const SizedBox(height: 4),
          Text('승수별 목표 달성 확률이에요', style: AppTextStyle.caption),
          const SizedBox(height: 12),
          Flexible(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SingleChildScrollView(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    cell('', AppTextStyle.caption, width: 36),
                    for (final p in list) cell('${p['team_ko']}\n${_goalLabel[p['goal']]} ${p['target']}%', AppTextStyle.caption),
                  ]),
                  for (var k = 0; k < count; k++)
                    Row(children: [
                      cell('$k승', AppTextStyle.body, width: 36),
                      for (var i = 0; i < list.length; i++)
                        cell(k < rowsOf[i].length ? _pct(rowsOf[i][k]['prob']) : '-', AppTextStyle.number),
                    ]),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
