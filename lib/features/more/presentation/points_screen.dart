import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/color.dart';
import '../../../constants/text_style.dart';
import '../../../core/components/app_modal.dart';
import '../../../core/components/refresh_list.dart';
import '../../../core/network/api_client.dart';
import '../../predict/data/community_repository.dart';

class PointsScreen extends ConsumerWidget {
  const PointsScreen({super.key});

  Future<void> _run(BuildContext context, WidgetRef ref, Future<String> Function() action) async {
    final container = ProviderScope.containerOf(context, listen: false);
    String message;
    try {
      message = await action();
    } catch (e) {
      message = apiError(e);
    }
    container
      ..invalidate(pointsProvider)
      ..invalidate(meProvider)
      ..invalidate(membershipProvider);
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _redeem(BuildContext context, WidgetRef ref, Json item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AppDialog(
        icon: Icons.redeem,
        title: item['name'],
        confirmLabel: '교환',
        onConfirm: () => Navigator.pop(ctx, true),
        child: Text(item['owned'] == true ? '이 칭호를 착용할까요?' : '${item['cost']}P를 사용해요', style: AppTextStyle.body),
      ),
    );
    if (ok != true || !context.mounted) return;
    await _run(context, ref, () async {
      await ref.read(communityRepositoryProvider).redeem(item['key']);
      return '${item['name']} 적용했어요';
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(pointsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('포인트')),
      body: status.when(
        skipLoadingOnRefresh: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: TextButton(onPressed: () => ref.invalidate(pointsProvider), child: const Text('불러오지 못했습니다 · 다시 시도')),
        ),
        data: (p) => RefreshList(
          onRefresh: () => ref.refresh(pointsProvider.future),
          children: [
            Text(
              '${p['points']}P',
              textAlign: TextAlign.center,
              style: AppTextStyle.title.copyWith(fontSize: 34, color: AppColor.primary),
            ),
            Text(
              '사용 가능 ${p['available']}P · 연속 출석 ${p['streak']}일${p['badge'] == '' ? '' : ' · 칭호 ${p['badge']}'}',
              textAlign: TextAlign.center,
              style: AppTextStyle.caption,
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: p['checked_in'] == true
                  ? null
                  : () => _run(
                      context,
                      ref,
                      () async => '+${(await ref.read(communityRepositoryProvider).checkIn())['earned']}P 적립!',
                    ),
              child: Text(p['checked_in'] == true ? '오늘 출석 완료' : '출석하고 포인트 받기'),
            ),
            const SizedBox(height: 24),
            Text('모으는 방법', style: AppTextStyle.title),
            const SizedBox(height: 8),
            for (final r in (p['rules'] as List).cast<String>()) Text('· $r', style: AppTextStyle.body),
            const SizedBox(height: 24),
            Text('교환하기', style: AppTextStyle.title),
            for (final item in (p['shop'] as List).cast<Json>())
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(item['name'], style: AppTextStyle.body),
                subtitle: Text('${item['cost']}P', style: AppTextStyle.caption),
                trailing: TextButton(
                  onPressed: () => _redeem(context, ref, item),
                  child: Text(item['owned'] == true ? '착용' : '교환'),
                ),
              ),
            const SizedBox(height: 16),
            Text('최근 내역', style: AppTextStyle.title),
            for (final h in (p['history'] as List).cast<Json>())
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(h['reason'], style: AppTextStyle.body),
                trailing: Text('${(h['amount'] as int) > 0 ? '+' : ''}${h['amount']}P', style: AppTextStyle.number),
              ),
            const SizedBox(height: 8),
            Text('포인트는 현금 가치가 없고 앱 안에서만 사용할 수 있어요', style: AppTextStyle.caption),
          ],
        ),
      ),
    );
  }
}
