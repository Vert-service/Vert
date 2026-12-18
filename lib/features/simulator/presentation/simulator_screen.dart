import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/color.dart';
import '../../../core/components/league_picker.dart';
import '../../../core/components/refresh_list.dart';
import '../../../core/network/api_client.dart';
import 'share_card.dart';
import '../../../constants/text_style.dart';
import '../../dashboard/data/league_models.dart';
import '../../dashboard/data/league_repository.dart';

class SimState {
  final Map<int, String> overrides;
  final Set<String> modifiers;
  const SimState({this.overrides = const {}, this.modifiers = const {}});
}

class SimNotifier extends Notifier<SimState> {
  @override
  SimState build() {
    ref.watch(selectedLeagueIdProvider); // 리그가 바뀌면 선택 초기화
    return const SimState();
  }

  SimState _previous = const SimState();

  /// 서버가 거절한 선택은 되돌린다 (멤버쉽 제한)
  void undo() => state = _previous;

  /// 같은 결과를 다시 누르면 해제
  void setResult(int fixtureId, String result) {
    final next = {...state.overrides};
    _previous = state;
    next[fixtureId] == result ? next.remove(fixtureId) : next[fixtureId] = result;
    state = SimState(overrides: next, modifiers: state.modifiers);
  }

  void toggleModifier(String key, bool on) {
    final next = {...state.modifiers};
    _previous = state;
    on ? next.add(key) : next.remove(key);
    state = SimState(overrides: state.overrides, modifiers: next);
  }

  void reset() => state = const SimState();
}

final simProvider = NotifierProvider<SimNotifier, SimState>(SimNotifier.new);

final fixturesProvider = FutureProvider<List<Fixture>>((ref) async {
  final league = await ref.watch(currentLeagueProvider.future);
  return ref.watch(leagueRepositoryProvider).fixtures(league.id, limit: 20);
});

final scenariosProvider = FutureProvider<List<Scenario>>((ref) async {
  final league = await ref.watch(currentLeagueProvider.future);
  return ref.watch(leagueRepositoryProvider).scenarios(league.id);
});

/// 선택이 바뀔 때마다 몬테카를로 1만 회 재실행
final simResultProvider = FutureProvider<List<TeamProb>>((ref) async {
  final league = await ref.watch(currentLeagueProvider.future);
  final s = ref.watch(simProvider);
  return ref.watch(leagueRepositoryProvider).simulate(
        league.id,
        overrides: s.overrides,
        modifiers: s.modifiers.toList(),
      );
});

class SimulatorScreen extends ConsumerWidget {
  const SimulatorScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sim = ref.watch(simProvider);
    final fixtures = ref.watch(fixturesProvider);
    final scenarios = ref.watch(scenariosProvider);
    final result = ref.watch(simResultProvider);
    final base = ref.watch(probabilitiesProvider).value;
    ref.listen(simResultProvider, (_, next) {
      final error = next.error;
      if (next.isLoading || error is! DioException || error.response?.statusCode != 403) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiError(error))));
      ref.read(simProvider.notifier).undo();
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('시뮬레이터'),
        actions: [
          const LeaguePicker(),
          IconButton(
            icon: const Icon(Icons.ios_share),
            tooltip: '카드로 공유',
            onPressed: () {
              final teams = result.value;
              final league = ref.read(currentLeagueProvider).value;
              if (teams != null && league != null) {
                showShareCard(context, league.name, teams, base, sim.overrides.length, sim.modifiers.length);
              }
            },
          ),
          TextButton(onPressed: ref.read(simProvider.notifier).reset, child: const Text('초기화')),
        ],
      ),
      body: Column(children: [
        SizedBox(height: 210, child: _ResultTable(result: result, base: base)),
        const Divider(height: 1),
        Expanded(
          child: RefreshList(
            onRefresh: () {
              ref
                ..invalidate(scenariosProvider)
                ..invalidate(probabilitiesProvider)
                ..invalidate(simResultProvider);
              return ref.refresh(fixturesProvider.future);
            },
            children: [
            Text('Scenario Lab', style: AppTextStyle.title),
            scenarios.when(
              data: (list) => Column(children: [
                for (final s in list)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.label, style: AppTextStyle.body),
                    value: sim.modifiers.contains(s.key),
                    onChanged: (v) => ref.read(simProvider.notifier).toggleModifier(s.key, v),
                  ),
              ]),
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
            ),
            const SizedBox(height: 12),
            Text('남은 경기 결과 찍기', style: AppTextStyle.title),
            const SizedBox(height: 8),
            fixtures.when(
              data: (list) => Column(children: [for (final f in list) _FixtureTile(fixture: f, picked: sim.overrides[f.id])]),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Text('경기를 불러오지 못했습니다', style: AppTextStyle.body),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _ResultTable extends StatelessWidget {
  final AsyncValue<List<TeamProb>> result;
  final List<TeamProb>? base;
  const _ResultTable({required this.result, required this.base});

  @override
  Widget build(BuildContext context) {
    final teams = result.value;
    if (teams == null) {
      return result.hasError
          ? Center(child: Text('시뮬레이션 실패', style: AppTextStyle.body))
          : const Center(child: CircularProgressIndicator());
    }
    final baseMap = {for (final t in base ?? <TeamProb>[]) t.id: t.title};
    final top = ([...teams]..sort((a, b) => b.title.compareTo(a.title))).take(5).toList();
    return Stack(children: [
      ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 8), children: [
        for (final t in top)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              Expanded(child: Text(t.name, style: AppTextStyle.body)),
              Text('${t.title.toStringAsFixed(1)}%', style: AppTextStyle.number),
              SizedBox(width: 64, child: _Delta(delta: t.title - (baseMap[t.id] ?? t.title))),
            ]),
          ),
      ]),
      if (result.isLoading) const Align(alignment: Alignment.topCenter, child: LinearProgressIndicator(minHeight: 2)),
    ]);
  }
}

class _Delta extends StatelessWidget {
  final double delta;
  const _Delta({required this.delta});

  @override
  Widget build(BuildContext context) {
    if (delta.abs() < 0.05) return Text('–', textAlign: TextAlign.right, style: AppTextStyle.caption);
    final up = delta > 0;
    return Text('${up ? '▲' : '▼'}${delta.abs().toStringAsFixed(1)}',
        textAlign: TextAlign.right,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: up ? AppColor.primary : AppColor.danger));
  }
}

class _FixtureTile extends ConsumerWidget {
  final Fixture fixture;
  final String? picked;
  const _FixtureTile({required this.fixture, required this.picked});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget btn(String code, String label) => Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: ChoiceChip(
              // 긴 팀 이름은 칸에 맞게 줄인다
              label: SizedBox(
                  width: double.infinity, child: FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1))),
              selected: picked == code,
              onSelected: (_) => ref.read(simProvider.notifier).setResult(fixture.id, code),
            ),
          ),
        );
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColor.surface, borderRadius: BorderRadius.circular(12)),
      child: Column(children: [
        Text('R${fixture.round}  ${fixture.home.shortName} vs ${fixture.away.shortName}', style: AppTextStyle.body),
        const SizedBox(height: 8),
        Row(children: [btn('H', '${fixture.home.shortName} 승'), btn('D', '무'), btn('A', '${fixture.away.shortName} 승')]),
      ]),
    );
  }
}
