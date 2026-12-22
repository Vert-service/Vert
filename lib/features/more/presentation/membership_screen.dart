import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/color.dart';
import '../../../constants/text_style.dart';
import '../../../core/components/refresh_list.dart';
import '../../../core/config/app_config.dart';
import '../../auth/presentation/widgets.dart';
import '../../dashboard/data/league_repository.dart';
import '../../predict/data/community_repository.dart';
import 'points_screen.dart';

class MembershipScreen extends ConsumerWidget {
  const MembershipScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = ref.watch(membershipProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('멤버쉽')),
      body: info.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(membershipProvider),
            child: const Text('불러오지 못했습니다 · 다시 시도'),
          ),
        ),
        data: (m) => RefreshList(
          onRefresh: () => ref.refresh(membershipProvider.future),
          children: [
            for (final t in (m['tiers'] as List).cast<Json>()) _TierCard(tier: t, info: m),
            // 아직 크리에이터를 모르는 서버에서는 카드를 숨긴다
            if (m['creator'] != null) _CreatorCard(creator: Map<String, dynamic>.from(m['creator'])),
            const SizedBox(height: 4),
            OutlinedButton.icon(
              onPressed: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => const PointsScreen()));
                ref.invalidate(membershipProvider);
              },
              icon: const Icon(Icons.redeem),
              label: const Text('포인트로 이용권 받기'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TierCard extends StatelessWidget {
  final Json tier, info;
  const _TierCard({required this.tier, required this.info});

  @override
  Widget build(BuildContext context) {
    final current = info['plan'] == tier['key'];
    final expires = DateTime.tryParse(info['expires'] ?? '')?.toLocal();
    final apiKey = info['api_key'] as String?;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColor.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: current ? AppColor.primary : AppColor.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(tier['name'], style: AppTextStyle.title)),
              if (current) Text('이용 중', style: AppTextStyle.number.copyWith(color: AppColor.primary)),
            ],
          ),
          if (current && expires != null)
            Text(
              '${expires.month}월 ${expires.day}일 ${expires.hour}시 ${expires.minute}분까지',
              style: AppTextStyle.caption,
            ),
          const SizedBox(height: 10),
          for (final f in (tier['features'] as List).cast<String>())
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Icon(Icons.check, size: 16, color: AppColor.primary),
                  const SizedBox(width: 8),
                  Expanded(child: Text(f, style: AppTextStyle.body)),
                ],
              ),
            ),
          if (current && tier['key'] == 'pro' && apiKey != null) ...[
            Text('API 키', style: AppTextStyle.caption),
            SelectableText(apiKey, style: AppTextStyle.body),
            TextButton(
              onPressed: () => Clipboard.setData(ClipboardData(text: apiKey)),
              child: const Text('복사'),
            ),
          ],
          if (!current && tier['key'] != 'free') const FilledButton(onPressed: null, child: Text('결제 출시 예정')),
        ],
      ),
    );
  }
}

/// 크리에이터 위젯을 사이트에 붙일 때 쓰는 HTML
String widgetSnippet(int leagueId, String widgetKey) =>
    '<iframe src="${AppConfig.baseUrl}/widget/$leagueId/?key=$widgetKey" width="360" height="380" style="border:0"></iframe>';

/// 멤버쉽 단계와 별개인 크리에이터 애드온
class _CreatorCard extends ConsumerWidget {
  final Json creator;
  const _CreatorCard({required this.creator});

  Future<void> _copy(BuildContext context, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) showMessage(context, '복사했어요');
  }

  Future<void> _editName(BuildContext context, WidgetRef ref) async {
    var input = creator['channel_name'] as String? ?? '';
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('내 채널명'),
        content: TextFormField(
          initialValue: input,
          maxLength: 20,
          autofocus: true,
          decoration: const InputDecoration(helperText: '공유 카드와 위젯에 표시돼요'),
          onChanged: (v) => input = v,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('취소')),
          FilledButton(onPressed: () => Navigator.pop(ctx, input), child: const Text('저장')),
        ],
      ),
    );
    if (name == null) return;
    try {
      await ref.read(communityRepositoryProvider).updateChannelName(name);
      ref.invalidate(membershipProvider);
    } catch (_) {
      if (context.mounted) showMessage(context, '저장하지 못했어요');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = creator['active'] == true;
    final expires = DateTime.tryParse(creator['expires'] ?? '')?.toLocal();
    final name = creator['channel_name'] as String? ?? '';
    final widgetKey = creator['widget_key'] as String?;
    final apiKey = creator['api_key'] as String?;
    final league = ref.watch(currentLeagueProvider).asData?.value;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColor.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: active ? AppColor.primary : AppColor.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('크리에이터', style: AppTextStyle.title)),
              if (active) Text('이용 중', style: AppTextStyle.number.copyWith(color: AppColor.primary)),
            ],
          ),
          if (expires != null)
            Text('${expires.month}월 ${expires.day}일 ${expires.hour}시 ${expires.minute}분까지', style: AppTextStyle.caption),
          Text('멤버쉽과 따로 이용하는 애드온이에요', style: AppTextStyle.caption),
          const SizedBox(height: 10),
          for (final f in (creator['features'] as List).cast<String>())
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Icon(Icons.check, size: 16, color: AppColor.primary),
                  const SizedBox(width: 8),
                  Expanded(child: Text(f, style: AppTextStyle.body)),
                ],
              ),
            ),
          if (!active) const FilledButton(onPressed: null, child: Text('결제 출시 예정')),
          if (active) ...[
            const SizedBox(height: 4),
            OutlinedButton.icon(
              onPressed: () => _editName(context, ref),
              icon: const Icon(Icons.edit),
              label: Text(name.isEmpty ? '채널명 설정' : '채널명 · $name'),
            ),
            if (widgetKey != null && league != null)
              OutlinedButton.icon(
                onPressed: () => _copy(context, widgetSnippet(league.id, widgetKey)),
                icon: const Icon(Icons.code),
                label: Text('${league.name} 위젯 코드 복사'),
              ),
            if (apiKey != null)
              OutlinedButton.icon(
                onPressed: () => _copy(context, apiKey),
                icon: const Icon(Icons.key),
                label: const Text('API 키 복사'),
              ),
          ],
        ],
      ),
    );
  }
}
