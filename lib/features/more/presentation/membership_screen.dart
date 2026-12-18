import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/color.dart';
import '../../../constants/text_style.dart';
import '../../../core/components/refresh_list.dart';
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
