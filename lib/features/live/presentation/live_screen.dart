import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/color.dart';
import '../../../constants/text_style.dart';
import '../../../core/components/league_picker.dart';
import '../../../core/components/refresh_list.dart';
import '../data/live_repository.dart';

List<Color> get _lineColors => [AppColor.primary, AppColor.warning, AppColor.danger, const Color(0xFF6CA8FF), const Color(0xFFC792EA)];

class LiveScreen extends ConsumerWidget {
  const LiveScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final live = ref.watch(liveProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Matchday Live'), actions: const [LeaguePicker()]),
      body: live.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => RetryView(message: '라이브 정보를 불러오지 못했습니다', onRetry: () => ref.invalidate(liveProvider)),
        data: (d) {
          final matches = (d['matches'] as List).cast<Json>();
          final events = (d['events'] as List).cast<Json>();
          final timeline = (d['timeline'] as List).cast<Json>();
          return RefreshList(onRefresh: () => ref.refresh(liveProvider.future), children: [
            if (matches.isEmpty)
              _Box(child: Text('지금 진행 중인 경기가 없습니다', style: AppTextStyle.body))
            else
              for (final m in matches)
                _Box(
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Expanded(child: Text(m['home_ko'] ?? m['home'], style: AppTextStyle.body)),
                    Text("${m['home_goals']} - ${m['away_goals']}  (${m['minute']}')", style: AppTextStyle.title),
                    Expanded(child: Text(m['away_ko'] ?? m['away'], textAlign: TextAlign.right, style: AppTextStyle.body)),
                  ]),
                ),
            if ((d['briefing'] as String).isNotEmpty) ...[
              const SizedBox(height: 24),
              Text('AI 브리핑 · 오늘 밤의 나비효과', style: AppTextStyle.title),
              const SizedBox(height: 12),
              _Box(child: Text(d['briefing'], style: AppTextStyle.body)),
            ],
            if (timeline.length >= 2) ...[
              const SizedBox(height: 24),
              Text('우승 확률 추이', style: AppTextStyle.title),
              const SizedBox(height: 12),
              _Box(child: SizedBox(height: 180, child: CustomPaint(painter: _ChartPainter(timeline), size: Size.infinite))),
              _Legend(names: [
                for (final n in (timeline.last['title'] as Map).keys) (d['names_ko']?[n] ?? n) as String,
              ]),
            ],
            const SizedBox(height: 24),
            Text('이벤트', style: AppTextStyle.title),
            const SizedBox(height: 4),
            for (final e in events)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(_icon(e['kind']), color: AppColor.textSecondary),
                title: Text(e['text'], style: AppTextStyle.body),
              ),
          ]);
        },
      ),
    );
  }

  IconData _icon(String kind) => switch (kind) {
        'goal' => Icons.sports_soccer,
        'red' => Icons.style,
        'injury' => Icons.healing,
        'fulltime' => Icons.flag,
        _ => Icons.play_arrow,
      };
}

class _Box extends StatelessWidget {
  final Widget child;
  const _Box({required this.child});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColor.surface, borderRadius: BorderRadius.circular(12)),
        child: child,
      );
}

class _Legend extends StatelessWidget {
  final List<String> names;
  const _Legend({required this.names});

  @override
  Widget build(BuildContext context) => Wrap(spacing: 12, children: [
        for (var i = 0; i < names.length; i++)
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 10, height: 10, color: _lineColors[i % _lineColors.length]),
            const SizedBox(width: 4),
            Text(names[i], style: AppTextStyle.caption),
          ]),
      ]);
}

class _ChartPainter extends CustomPainter {
  final List<Json> timeline;
  _ChartPainter(this.timeline);

  @override
  void paint(Canvas canvas, Size size) {
    final names = (timeline.last['title'] as Map).keys.cast<String>().toList();
    final all = [for (final s in timeline) ...(s['title'] as Map).values.map((v) => (v as num).toDouble())];
    final maxV = (all.reduce((a, b) => a > b ? a : b) * 1.1).clamp(1.0, 100.0);
    for (var i = 0; i < names.length; i++) {
      final path = Path();
      for (var j = 0; j < timeline.length; j++) {
        final v = ((timeline[j]['title'] as Map)[names[i]] as num?)?.toDouble() ?? 0;
        final x = size.width * j / (timeline.length - 1);
        final y = size.height * (1 - v / maxV);
        j == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = _lineColors[i % _lineColors.length]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) => old.timeline != timeline;
}
