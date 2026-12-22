import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../constants/color.dart';
import '../../../constants/text_style.dart';
import '../../../core/services/instagram_share.dart';
import '../../auth/presentation/widgets.dart';
import '../../dashboard/data/league_models.dart';
import '../../predict/data/community_repository.dart';

enum _Target { story, post, other }

const _accent = Color(0xFF2EE6A6);
const _muted = Color(0xFFAEB6C6);
const _appLine = 'Vert 앱에서 만들었어요';

/// 카드 하단 문구. 크리에이터는 Vert 문구 대신 자기 채널명을 쓴다 (비워 두면 문구 없음).
String? shareFooter(Map<String, dynamic>? membership) {
  final creator = membership?['creator'];
  if (creator == null || creator['active'] != true) return _appLine;
  final name = creator['channel_name'] as String? ?? '';
  return name.isEmpty ? null : name;
}

/// 시뮬레이션 결과를 이미지 카드로 만들어 공유
void showShareCard(BuildContext context, String leagueName, List<TeamProb> teams, List<TeamProb>? base, int picks,
    int scenarios) {
  _showCardDialog(
    context,
    (footer) => _Card(
        leagueName: leagueName, teams: teams, base: base, picks: picks, scenarios: scenarios, footer: footer),
    fileName: 'vert_simulation.png',
    text: 'Vert 시즌 시뮬레이션',
  );
}

/// 우승·4강 예측을 시각이 찍힌 인증 카드로 만들어 공유
void showProofCard(BuildContext context, String leagueName, String nickname, Map<String, dynamic> prediction) {
  _showCardDialog(
    context,
    (footer) => _ProofCard(leagueName: leagueName, nickname: nickname, p: prediction, footer: footer),
    fileName: 'vert_prediction.png',
    text: 'Vert 예측 인증',
  );
}

void _showCardDialog(BuildContext context, Widget Function(String? footer) card,
    {required String fileName, required String text}) {
  final key = GlobalKey();
  showDialog(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      child: SingleChildScrollView(
        child: Consumer(builder: (ctx, ref, _) {
          final membership = ref.watch(membershipProvider);
          // 이용권 확인 전에 내보내면 크리에이터 카드에 Vert 문구가 남을 수 있어 잠시 막는다 (실패하면 기본 문구)
          final ready = !membership.isLoading;
          VoidCallback? share(_Target target) => ready ? () => _share(ctx, key, target, fileName, text) : null;
          return Column(mainAxisSize: MainAxisSize.min, children: [
            RepaintBoundary(key: key, child: card(shareFooter(membership.asData?.value))),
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
                    onPressed: share(_Target.story),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.tonalIcon(
                    icon: const Icon(Icons.grid_on),
                    label: const Text('인스타 게시글로 공유'),
                    onPressed: share(_Target.post),
                  ),
                  const SizedBox(height: 8),
                ],
                OutlinedButton.icon(
                  icon: const Icon(Icons.ios_share),
                  label: const Text('이미지로 내보내기'),
                  onPressed: share(_Target.other),
                ),
              ]),
            ),
          ]);
        }),
      ),
    ),
  );
}

Future<void> _share(BuildContext context, GlobalKey key, _Target target, String fileName, String text) async {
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
    fileNameOverrides: [fileName],
    text: text,
    sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
  ));
}

class _Card extends StatelessWidget {
  final String leagueName;
  final List<TeamProb> teams;
  final List<TeamProb>? base;
  final int picks, scenarios;
  final String? footer;
  const _Card(
      {required this.leagueName,
      required this.teams,
      required this.base,
      required this.picks,
      required this.scenarios,
      required this.footer});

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
        if (footer != null) _Footer(footer!),
      ]),
    );
  }
}

String _stamp(String iso) {
  final t = DateTime.parse(iso).toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${t.year}.${two(t.month)}.${two(t.day)} ${two(t.hour)}:${two(t.minute)}';
}

/// 예측 인증 카드: "그때 이미 말했다"를 시각과 함께 남긴다
class _ProofCard extends StatelessWidget {
  final String leagueName, nickname;
  final Map<String, dynamic> p;
  final String? footer;
  const _ProofCard({required this.leagueName, required this.nickname, required this.p, required this.footer});

  @override
  Widget build(BuildContext context) {
    final champion = p['kind'] == 'champion';
    final settled = p['settled'] == true;
    final hit = p['correct'] == true;
    final status = !settled ? '진행 중' : hit ? '적중' : '빗나감';
    final statusColor = !settled ? _muted : hit ? _accent : AppColor.danger;
    final edited = p['edited'] == true;
    return Container(
      width: 320,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(colors: [Color(0xFF0E1116), Color(0xFF123A30)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('VERT · $leagueName', style: TextStyle(fontFamily: AppFont.title, fontSize: 18, color: _accent))),
          Text(status, style: TextStyle(fontFamily: AppFont.body, fontSize: 14, fontWeight: FontWeight.w700, color: statusColor)),
        ]),
        const SizedBox(height: 4),
        Text('$nickname의 예측', style: AppTextStyle.caption.copyWith(color: _muted)),
        const SizedBox(height: 20),
        Text('${p['team_ko'] ?? p['team']} ${champion ? '우승' : '4강 진입'}',
            style: AppTextStyle.title.copyWith(color: Colors.white, fontSize: 26)),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: _Figure('내 예측', '${p['confidence']}%', _accent)),
          Expanded(child: _Figure('그때 AI', '${(p['ai_prob'] as num).toStringAsFixed(1)}%', Colors.white)),
        ]),
        const SizedBox(height: 20),
        Text('${edited ? '마지막 수정' : '예측 기록'} ${_stamp(p['updated'])}${edited ? ' (수정됨)' : ''}',
            style: AppTextStyle.caption.copyWith(color: _muted)),
        if (footer != null) _Footer(footer!),
      ]),
    );
  }
}

class _Footer extends StatelessWidget {
  final String text;
  const _Footer(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Align(
          alignment: Alignment.centerRight,
          child: Text(text, style: AppTextStyle.caption.copyWith(color: _accent)),
        ),
      );
}

class _Figure extends StatelessWidget {
  final String label, value;
  final Color color;
  const _Figure(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: AppTextStyle.caption.copyWith(color: _muted)),
        Text(value, style: TextStyle(fontFamily: AppFont.body, fontSize: 28, fontWeight: FontWeight.w700, color: color)),
      ]);
}
