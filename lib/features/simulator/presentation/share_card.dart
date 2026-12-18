import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../../../constants/color.dart';
import '../../../constants/text_style.dart';
import '../../dashboard/data/league_models.dart';

/// 시뮬레이션 결과를 이미지 카드로 만들어 공유 (인스타 스토리/X 등)
void showShareCard(BuildContext context, List<TeamProb> teams, List<TeamProb>? base, int picks, int scenarios) {
  final key = GlobalKey();
  showDialog(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        RepaintBoundary(key: key, child: _Card(teams: teams, base: base, picks: picks, scenarios: scenarios)),
        const SizedBox(height: 12),
        FilledButton.icon(
          icon: const Icon(Icons.ios_share),
          label: const Text('이미지로 내보내기'),
          onPressed: () => _export(ctx, key),
        ),
      ]),
    ),
  );
}

Future<void> _export(BuildContext context, GlobalKey key) async {
  final boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: 3);
  final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
  await SharePlus.instance.share(ShareParams(
    files: [XFile.fromData(bytes, mimeType: 'image/png', name: 'vert_whatif.png')],
    text: 'Vert What-If 시뮬레이션',
  ));
}

class _Card extends StatelessWidget {
  final List<TeamProb> teams;
  final List<TeamProb>? base;
  final int picks, scenarios;
  const _Card({required this.teams, required this.base, required this.picks, required this.scenarios});

  @override
  Widget build(BuildContext context) {
    final baseMap = {for (final t in base ?? <TeamProb>[]) t.id: t.title};
    final top = ([...teams]..sort((a, b) => b.title.compareTo(a.title))).take(3).toList();
    return Container(
      width: 320,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(colors: [Color(0xFF0E1116), Color(0xFF123A30)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('VERT · What-If', style: TextStyle(color: AppColor.primary, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
        const SizedBox(height: 4),
        Text('경기 $picks개 · 시나리오 $scenarios개를 바꿨더니', style: AppTextStyle.caption),
        const SizedBox(height: 20),
        for (final t in top) ...[
          Row(children: [
            Expanded(child: Text(t.name, style: AppTextStyle.title)),
            Text('${t.title.toStringAsFixed(1)}%', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColor.primary)),
          ]),
          if (baseMap[t.id] != null)
            Text('기존 ${baseMap[t.id]!.toStringAsFixed(1)}% → ${(t.title - baseMap[t.id]!) >= 0 ? '+' : ''}${(t.title - baseMap[t.id]!).toStringAsFixed(1)}%p',
                style: AppTextStyle.caption),
          const SizedBox(height: 12),
        ],
        const Text('우승 확률 · 몬테카를로 10,000회', style: AppTextStyle.caption),
      ]),
    );
  }
}
