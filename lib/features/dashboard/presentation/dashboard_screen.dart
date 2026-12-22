import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/color.dart';
import '../../../core/components/league_picker.dart';
import '../../../core/components/refresh_list.dart';
import '../../../constants/text_style.dart';
import '../data/league_models.dart';
import '../data/league_repository.dart';
import 'my_team_card.dart';
import 'path_calc_screen.dart';
import 'timeline_screen.dart';

enum ProbMetric { standings, title, top, relegation }

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  ProbMetric _metric = ProbMetric.title;

  Future<void> _refresh() async {
    ref
      ..invalidate(leaguesProvider)
      ..invalidate(standingsProvider);
    ref.invalidate(probabilitiesProvider);
    try {
      await (_metric == ProbMetric.standings
          ? ref.read(standingsProvider.future)
          : ref.read(probabilitiesProvider.future));
    } catch (_) {
      // 오류는 화면이 보여 준다
    }
  }

  double _value(TeamProb t) => switch (_metric) {
        ProbMetric.standings || ProbMetric.title => t.title,
        ProbMetric.top => t.top,
        ProbMetric.relegation => t.relegation,
      };

  Color get _color => switch (_metric) {
        ProbMetric.standings || ProbMetric.title => AppColor.primary,
        ProbMetric.top => AppColor.warning,
        ProbMetric.relegation => AppColor.danger,
      };

  @override
  Widget build(BuildContext context) {
    final probs = ref.watch(probabilitiesProvider);
    final league = ref.watch(currentLeagueProvider).value;
    return Scaffold(
      appBar: AppBar(
        title: Text(league == null ? 'Vert' : '${league.season} ${_metric == ProbMetric.standings ? '순위' : '확률'}'),
        actions: const [LeaguePicker()],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: SegmentedButton<ProbMetric>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: ProbMetric.standings, label: Text('순위')),
              ButtonSegment(value: ProbMetric.title, label: Text('우승')),
              ButtonSegment(value: ProbMetric.top, label: Text('4강')),
              ButtonSegment(value: ProbMetric.relegation, label: Text('강등')),
            ],
            selected: {_metric},
            onSelectionChanged: (s) => setState(() => _metric = s.first),
          ),
        ),
        if (league != null && !league.live)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('예시 데이터예요 · 실제 순위와 다를 수 있어요', style: AppTextStyle.caption),
          ),
        Expanded(
          // 순위표는 확률 계산과 무관하게 보여 준다
          child: _metric == ProbMetric.standings
              ? RefreshIndicator(onRefresh: _refresh, child: const _Standings())
              : probs.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (_, _) => RetryView(
                    message: '서버에 연결할 수 없습니다',
                    onRetry: () => ref
                      ..invalidate(leaguesProvider)
                      ..invalidate(probabilitiesProvider),
                  ),
                  data: (teams) {
                    final sorted = [...teams]..sort((a, b) => _value(b).compareTo(_value(a)));
                    return RefreshIndicator(
                      onRefresh: _refresh,
                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: 16),
                        itemCount: sorted.length + 1,
                        // 카드는 자체 아래 여백이 있어서, 숨겨져도 첫 행 앞에 틈이 생기지 않게 한다
                        separatorBuilder: (_, i) => SizedBox(height: i == 0 ? 0 : 8),
                        itemBuilder: (_, i) {
                          if (i == 0) return MyTeamCard(teams: teams, onTap: (t) => _showPath(context, t));
                          final team = sorted[i - 1];
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: _TeamRow(
                              team: team,
                              value: _value(team),
                              color: _color,
                              onTap: () => _showPath(context, team),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
        ),
      ]),
    );
  }

  void _showPath(BuildContext context, TeamProb team) {
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      builder: (_) => _PathToGlory(team: team),
    );
  }
}

/// 공식 순위표
class _Standings extends ConsumerWidget {
  const _Standings();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = ref.watch(standingsProvider);
    Widget cell(String text, TextStyle style, [double width = 40]) =>
        SizedBox(width: width, child: Text(text, textAlign: TextAlign.right, style: style));
    Widget line(String rank, String name, String played, String diff, String points, TextStyle style) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(children: [
            SizedBox(width: 28, child: Text(rank, style: style)),
            Expanded(child: Text(name, style: style, overflow: TextOverflow.ellipsis)),
            cell(played, style),
            cell(diff, style, 48),
            cell(points, style, 48),
          ]),
        );
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: rows.when(
        loading: () => const [Center(child: CircularProgressIndicator())],
        error: (_, _) => [
          RetryView(message: '순위를 불러오지 못했습니다', onRetry: () => ref.invalidate(standingsProvider)),
        ],
        data: (list) => [
          line('#', '팀', '경기', '득실', '승점', AppTextStyle.caption),
          for (final t in list)
            line('${t['rank']}', t['name_ko'] ?? t['name'], (t['played'] ?? 0) == 0 ? '-' : '${t['played']}',
                '${t['goal_diff']}', '${t['points']}', AppTextStyle.body),
        ],
      ),
    );
  }
}

class _TeamRow extends StatelessWidget {
  final TeamProb team;
  final double value;
  final Color color;
  final VoidCallback onTap;
  const _TeamRow({required this.team, required this.value, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: AppColor.surface, borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          SizedBox(width: 120, child: Text(team.name, style: AppTextStyle.body, overflow: TextOverflow.ellipsis)),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (value / 100).clamp(0, 1),
                minHeight: 8,
                color: color,
                backgroundColor: AppColor.background,
              ),
            ),
          ),
          SizedBox(width: 56, child: Text('${value.toStringAsFixed(1)}%', textAlign: TextAlign.right, style: AppTextStyle.number)),
        ]),
      ),
    );
  }
}

class _PathToGlory extends ConsumerWidget {
  final TeamProb team;
  const _PathToGlory({required this.team});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matches = ref.watch(keyMatchesProvider(team.id));
    // 시트 높이는 화면의 9/16 까지라, 작은 화면에서는 내용을 스크롤해야 버튼에 닿는다
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${team.name} · Path to Glory', style: AppTextStyle.title),
        const SizedBox(height: 4),
        Text('우승 확률을 가장 크게 흔드는 승부처 3경기', style: AppTextStyle.caption),
        const SizedBox(height: 16),
        matches.when(
          loading: () => const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
          error: (_, _) => Text('불러오지 못했습니다', style: AppTextStyle.body),
          data: (list) => Column(
            children: [
              for (final m in list)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('R${m.round} ${m.home} vs ${m.away}', style: AppTextStyle.body),
                  subtitle: Text('승 ${m.titleIfWin}% / 패 ${m.titleIfLose}%', style: AppTextStyle.caption),
                  trailing: Text('±${m.swing.toStringAsFixed(1)}%p', style: AppTextStyle.number),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () {
              final nav = Navigator.of(context, rootNavigator: true);
              nav
                ..pop()
                ..push(MaterialPageRoute(builder: (_) => PathCalcScreen(team: team)));
            },
            icon: const Icon(Icons.calculate_outlined),
            label: const Text('몇 승이 필요할까? 경로 계산기'),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () {
              final nav = Navigator.of(context, rootNavigator: true);
              nav
                ..pop()
                ..push(MaterialPageRoute(builder: (_) => TimelineScreen(team: team)));
            },
            icon: const Icon(Icons.timeline),
            label: const Text('확률 타임라인'),
          ),
        ),
      ]),
    );
  }
}
