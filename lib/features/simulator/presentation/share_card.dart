import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../../../constants/color.dart';
import '../../../constants/text_style.dart';
import '../../../core/services/instagram_share.dart';
import '../../auth/presentation/widgets.dart';
import '../../dashboard/data/league_models.dart';

enum _Target { story, post, other }

const _accent = Color(0xFF2EE6A6);
const _muted = Color(0xFFAEB6C6);

/// 시뮬레이션 결과를 이미지 카드로 만들어 공유
void showShareCard(BuildContext context, String leagueName, List<TeamProb> teams, List<TeamProb>? base, int picks,
    int scenarios) {
  final key = GlobalKey();
  showDialog(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          RepaintBoundary(
            key: key,
            child: _Card(leagueName: leagueName, teams: teams, base: base, picks: picks, scenarios: scenarios),
          ),
          const SizedBox(height: 14),
          Container(
            width: 320,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColor.surface, borderRadius: BorderRadius.circular(24)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (InstagramShare.isSupported) ...[
                FilledButton.icon(
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text('인스타 스토리에 공유'),
                  onPressed: () => _share(ctx, key, _Target.story),
                ),
                const SizedBox(height: 8),
                FilledButton.tonalIcon(
                  icon: const Icon(Icons.grid_on),
                  label: const Text('인스타 게시글로 공유'),
                  onPressed: () => _share(ctx, key, _Target.post),
                ),
                const SizedBox(height: 8),
              ],
              OutlinedButton.icon(
                icon: const Icon(Icons.ios_share),
                label: const Text('이미지로 내보내기'),
                onPressed: () => _share(ctx, key, _Target.other),
              ),
            ]),
          ),
        ]),
      ),
    ),
  );
}

Future<void> _share(BuildContext context, GlobalKey key, _Target target) async {
  final boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: 3);
  final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
  image.dispose();

  if (target == _Target.story) {
    if (InstagramShare.appId.isEmpty) {
      if (context.mounted) showMessage(context, '스토리 바로 공유는 앱 ID 설정 후 사용할 수 있어요. 공유 창을 엽니다');
    } else if (await InstagramShare.story(bytes)) {
      return;
    } else if (context.mounted) {
      showMessage(context, '인스타그램을 열 수 없어 공유 창을 엽니다');
    }
  } else if (target == _Target.post) {
    if (await InstagramShare.post(bytes)) return;
    if (context.mounted) showMessage(context, '인스타그램을 열 수 없어 공유 창을 엽니다');
  }

  if (!context.mounted) return;
  final box = context.findRenderObject() as RenderBox?; // iPad 공유 창 기준 위치
  await SharePlus.instance.share(ShareParams(
    files: [XFile.fromData(bytes, mimeType: 'image/png')],
    fileNameOverrides: ['vert_simulation.png'],
    text: 'Vert 시즌 시뮬레이션',
    sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
  ));
}

class _Card extends StatelessWidget {
  final String leagueName;
  final List<TeamProb> teams;
  final List<TeamProb>? base;
  final int picks, scenarios;
  const _Card({required this.leagueName, required this.teams, required this.base, required this.picks, required this.scenarios});

  @override
  Widget build(BuildContext context) {
    final baseMap = {for (final t in base ?? <TeamProb>[]) t.id: t.title};
    final top = ([...teams]..sort((a, b) => b.title.compareTo(a.title))).take(3).toList();
    return Container(
      width: 320,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(colors: [Color(0xFF0E1116), Color(0xFF123A30)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('VERT · $leagueName',
            style: TextStyle(fontFamily: AppFont.title, fontSize: 18, color: _accent)),
        const SizedBox(height: 4),
        Text('경기 $picks개 · 시나리오 $scenarios개를 바꿨더니', style: AppTextStyle.caption.copyWith(color: _muted)),
        const SizedBox(height: 20),
        for (final t in top) ...[
          Row(children: [
            Expanded(child: Text(t.name, style: AppTextStyle.title.copyWith(color: Colors.white))),
            Text('${t.title.toStringAsFixed(1)}%',
                style: TextStyle(fontFamily: AppFont.body, fontSize: 22, fontWeight: FontWeight.w700, color: _accent)),
          ]),
          if (baseMap[t.id] != null)
            Text('기존 ${baseMap[t.id]!.toStringAsFixed(1)}% → ${(t.title - baseMap[t.id]!) >= 0 ? '+' : ''}${(t.title - baseMap[t.id]!).toStringAsFixed(1)}%p',
                style: AppTextStyle.caption.copyWith(color: _muted)),
          const SizedBox(height: 12),
        ],
        Text('우승 확률 · 몬테카를로 10,000회', style: AppTextStyle.caption.copyWith(color: _muted)),
      ]),
    );
  }
}
