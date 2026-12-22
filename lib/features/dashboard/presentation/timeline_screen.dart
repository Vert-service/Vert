import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/color.dart';
import '../../../constants/text_style.dart';
import '../../../core/components/refresh_list.dart';
import '../../../core/network/api_client.dart';
import '../data/league_models.dart';
import '../data/league_repository.dart';

typedef _Json = Map<String, dynamic>;

const _metricLabel = {'title': '우승', 'top': '4강', 'relegation': '강등'};

/// 팀의 라운드별 확률 흐름과 해설. 무료는 최근 라운드만 열린다.
class TimelineScreen extends ConsumerStatefulWidget {
  final TeamProb team;
  const TimelineScreen({super.key, required this.team});

  @override
  ConsumerState<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends ConsumerState<TimelineScreen> {
  String _metric = 'title';

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(timelineProvider(widget.team.id));
    return Scaffold(
      appBar: AppBar(title: const Text('확률 타임라인')),
      body: data.when(
        skipLoadingOnRefresh: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => RetryView(message: apiError(e), onRetry: () => ref.invalidate(timelineProvider(widget.team.id))),
        data: (d) {
          final points = (d['points'] as List).cast<_Json>();
          final locked = d['locked'] as int;
          return RefreshList(
            onRefresh: () => ref.refresh(timelineProvider(widget.team.id).future),
            children: [
              Text(widget.team.name, style: AppTextStyle.title),
              const SizedBox(height: 12),
              SegmentedButton<String>(
                showSelectedIcon: false,
                segments: [for (final e in _metricLabel.entries) ButtonSegment(value: e.key, label: Text(e.value))],
                selected: {_metric},
                onSelectionChanged: (s) => setState(() => _metric = s.first),
              ),
              const SizedBox(height: 16),
              if (points.isEmpty)
                Text('아직 쌓인 기록이 없어요. 라운드가 끝나면 여기에 남아요', style: AppTextStyle.body)
              else ...[
                SizedBox(
                  height: 180,
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: _LinePainter([for (final p in points) (p[_metric] as num).toDouble()], AppColor.primary),
                  ),
                ),
                const SizedBox(height: 4),
                Row(children: [
                  Text('R${points.first['round']}', style: AppTextStyle.caption),
                  const Spacer(),
                  Text('R${points.last['round']}', style: AppTextStyle.caption),
                ]),
                if (points.any((p) => p['estimated'] == true))
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('일부 라운드는 지금 팀 전력으로 다시 계산한 추정치예요 (당시 예측과 다를 수 있어요)', style: AppTextStyle.caption),
                  ),
                const SizedBox(height: 16),
                for (final p in points.reversed)
                  _RoundCard(key: ValueKey(p['round']), teamId: widget.team.id, point: p, metric: _metric),
              ],
              if (locked > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('이전 $locked개 라운드는 플러스부터 볼 수 있어요', textAlign: TextAlign.center, style: AppTextStyle.caption),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _RoundCard extends ConsumerStatefulWidget {
  final int teamId;
  final _Json point;
  final String metric;
  const _RoundCard({super.key, required this.teamId, required this.point, required this.metric});

  @override
  ConsumerState<_RoundCard> createState() => _RoundCardState();
}

class _RoundCardState extends ConsumerState<_RoundCard> {
  String? _ai;
  bool _busy = false;

  Future<void> _polish() async {
    setState(() => _busy = true);
    try {
      final league = await ref.read(currentLeagueProvider.future);
      final r = await ref.read(leagueRepositoryProvider).timelineCommentary(league.id, widget.teamId, widget.point['round']);
      if (!mounted) return;
      if (r['ai'] == true) {
        setState(() => _ai = r['commentary']);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('지금은 AI 해설을 만들 수 없어요')));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiError(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.point;
    final ai = _ai ?? p['ai_commentary'] as String?;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColor.surface, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('R${p['round']}${p['estimated'] == true ? ' · 추정' : ''}', style: AppTextStyle.caption),
          const Spacer(),
          Text('${(p[widget.metric] as num).toStringAsFixed(1)}%', style: AppTextStyle.number),
        ]),
        const SizedBox(height: 6),
        Text(ai ?? p['commentary'], style: AppTextStyle.body),
        if (ai == null)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(onPressed: _busy ? null : _polish, child: const Text('AI 해설')),
          ),
      ]),
    );
  }
}

/// 0~최댓값 범위의 꺾은선. 점이 하나면 점만 찍는다.
class _LinePainter extends CustomPainter {
  final List<double> values;
  final Color color;
  _LinePainter(this.values, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final max = values.fold<double>(1, (a, b) => b > a ? b : a);
    Offset at(int i) => Offset(
          values.length == 1 ? size.width / 2 : size.width * i / (values.length - 1),
          size.height - 4 - (size.height - 8) * values[i] / max,
        );
    final line = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < values.length; i++) {
      path.lineTo(at(i).dx, at(i).dy);
    }
    canvas.drawPath(path, line);
    for (var i = 0; i < values.length; i++) {
      canvas.drawCircle(at(i), 3, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.color != color || old.values.toString() != values.toString();
}
