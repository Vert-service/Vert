import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/color.dart';
import '../../../core/components/league_picker.dart';
import '../../../constants/text_style.dart';
import '../data/league_models.dart';
import '../data/league_repository.dart';

enum ProbMetric { title, top, relegation }

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  ProbMetric _metric = ProbMetric.title;

  double _value(TeamProb t) => switch (_metric) {
        ProbMetric.title => t.title,
        ProbMetric.top => t.top,
        ProbMetric.relegation => t.relegation,
      };

  Color get _color => switch (_metric) {
        ProbMetric.title => AppColor.primary,
        ProbMetric.top => AppColor.warning,
        ProbMetric.relegation => AppColor.danger,
      };

  @override
  Widget build(BuildContext context) {
    final probs = ref.watch(probabilitiesProvider);
    final league = ref.watch(currentLeagueProvider).value;
    return Scaffold(
      appBar: AppBar(
        title: Text(league == null ? 'Vert' : '${league.name} ${league.season}'),
        actions: const [LeaguePicker()],
      ),
      body: probs.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('서버에 연결할 수 없습니다', style: AppTextStyle.body),
            TextButton(onPressed: () => ref.invalidate(probabilitiesProvider), child: const Text('다시 시도')),
          ]),
        ),
        data: (teams) {
          final sorted = [...teams]..sort((a, b) => _value(b).compareTo(_value(a)));
          return Column(children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: SegmentedButton<ProbMetric>(
                segments: const [
                  ButtonSegment(value: ProbMetric.title, label: Text('우승')),
                  ButtonSegment(value: ProbMetric.top, label: Text('4강')),
                  ButtonSegment(value: ProbMetric.relegation, label: Text('강등')),
                ],
                selected: {_metric},
                onSelectionChanged: (s) => setState(() => _metric = s.first),
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: sorted.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) => _TeamRow(
                  team: sorted[i],
                  value: _value(sorted[i]),
                  color: _color,
                  onTap: () => _showPath(context, sorted[i]),
                ),
              ),
            ),
          ]);
        },
      ),
    );
  }

  void _showPath(BuildContext context, TeamProb team) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColor.surface,
      builder: (_) => _PathToGlory(team: team),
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
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${team.name} · Path to Glory', style: AppTextStyle.title),
        const SizedBox(height: 4),
        const Text('우승 확률을 가장 크게 흔드는 승부처 3경기', style: AppTextStyle.caption),
        const SizedBox(height: 16),
        matches.when(
          loading: () => const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
          error: (_, _) => const Text('불러오지 못했습니다', style: AppTextStyle.body),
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
      ]),
    );
  }
}
