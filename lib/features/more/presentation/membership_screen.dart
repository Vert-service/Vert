import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../constants/color.dart';
import '../../../constants/text_style.dart';
import '../../../core/components/refresh_list.dart';
import '../../../core/config/app_config.dart';
import '../../auth/presentation/widgets.dart';
import '../../dashboard/data/league_repository.dart';
import '../../predict/data/community_repository.dart';
import '../data/purchase_service.dart';
import 'points_screen.dart';

const _ranks = {'free': 0, 'plus': 1, 'pro': 2};

class MembershipScreen extends ConsumerStatefulWidget {
  const MembershipScreen({super.key});

  @override
  ConsumerState<MembershipScreen> createState() => _MembershipScreenState();
}

class _MembershipScreenState extends ConsumerState<MembershipScreen> {
  bool _busy = false;

  /// 구독 상태를 서버에 반영한다. 실패해도 웹훅이 곧 반영하므로 결과만 알려 준다.
  Future<bool> _sync(CommunityRepository repository) async {
    try {
      await repository.syncMembership();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _run(Future<bool> Function() action, {required String done, required String failed}) async {
    if (_busy) return;
    setState(() => _busy = true);
    // 결제 중에 화면이 닫히면 ref 를 쓸 수 없으므로 미리 잡아 둔다
    final repository = ref.read(communityRepositoryProvider);
    try {
      if (!await action()) return; // 취소
      final synced = await _sync(repository);
      if (!mounted) return;
      ref.invalidate(membershipProvider);
      showMessage(context, synced ? done : '스토어에서는 처리됐어요. 반영이 늦으면 아래로 당겨 새로고침해 주세요');
    } catch (_) {
      if (mounted) showMessage(context, failed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// 구독 버튼. 결제를 열 수 없으면 '결제 출시 예정'.
  Widget _subscribeButton(Json info, String id) {
    const soon = FilledButton(onPressed: null, child: Text('결제 출시 예정'));
    final service = ref.watch(purchaseServiceProvider);
    final userId = info['store_user_id'] as String?;
    if (!service.available || userId == null) return soon;
    return ref.watch(storePricesProvider(userId)).when(
          loading: () => const FilledButton(onPressed: null, child: Text('가격 확인 중')),
          error: (_, _) => OutlinedButton(
            onPressed: () => ref.invalidate(storePricesProvider(userId)),
            child: const Text('가격을 불러오지 못했어요 · 다시 시도'),
          ),
          data: (prices) {
            final price = prices[id];
            if (price == null) return soon;
            final current = info['store_plan'] as String? ?? 'free';
            return FilledButton(
              onPressed: _busy
                  ? null
                  : () => _run(
                        () => service.buy(userId, id, replacing: id != 'creator' && current != 'free' ? current : null),
                        done: '구독을 시작했어요',
                        failed: '결제하지 못했어요',
                      ),
              child: Text('월 $price 구독'),
            );
          },
        );
  }

  @override
  Widget build(BuildContext context) {
    final info = ref.watch(membershipProvider);
    final service = ref.watch(purchaseServiceProvider);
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
        data: (m) {
          final userId = m['store_user_id'] as String?;
          final store = service.available && userId != null;
          final storeRank = _ranks[m['store_plan']] ?? 0;
          final creator = m['creator'] == null ? null : Map<String, dynamic>.from(m['creator']);
          // 기간 제한 없이 지급받은 크리에이터는 다시 팔지 않는다
          final sellCreator = creator != null &&
              creator['subscribed'] != true &&
              !(creator['active'] == true && creator['expires'] == null);
          return RefreshList(
            onRefresh: () async {
              if (store) await _sync(ref.read(communityRepositoryProvider));
              return ref.refresh(membershipProvider.future);
            },
            children: [
              for (final t in (m['tiers'] as List).cast<Json>())
                _TierCard(
                  tier: t,
                  info: m,
                  // 이미 구독했거나 지금 단계보다 낮은 상품은 팔지 않는다
                  action: (_ranks[t['key']] ?? 0) > storeRank && (_ranks[t['key']] ?? 0) >= (_ranks[m['plan']] ?? 0)
                      ? _subscribeButton(m, t['key'])
                      : null,
                ),
              // 아직 크리에이터를 모르는 서버에서는 카드를 숨긴다
              if (creator != null)
                _CreatorCard(creator: creator, action: sellCreator ? _subscribeButton(m, 'creator') : null),
              const SizedBox(height: 4),
              OutlinedButton.icon(
                onPressed: () async {
                  await Navigator.push(context, MaterialPageRoute(builder: (_) => const PointsScreen()));
                  ref.invalidate(membershipProvider);
                },
                icon: const Icon(Icons.redeem),
                label: const Text('포인트로 이용권 받기'),
              ),
              if (store)
                _StoreFooter(
                  onRestore: _busy
                      ? null
                      : () => _run(
                            () async {
                              await service.restore(userId);
                              return true;
                            },
                            done: '구매 내역을 확인했어요',
                            failed: '복원하지 못했어요',
                          ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// 구독 안내: 복원·해지·약관 (스토어 심사 필수 항목)
class _StoreFooter extends StatelessWidget {
  final VoidCallback? onRestore;
  const _StoreFooter({required this.onRestore});

  Future<void> _open(BuildContext context, String url) async {
    var opened = false;
    try {
      opened = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!opened && context.mounted) showMessage(context, '링크를 열지 못했어요');
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        children: [
          Text(
            '구독은 매월 자동으로 갱신되며, 갱신일 24시간 전까지 스토어에서 해지할 수 있어요.',
            textAlign: TextAlign.center,
            style: AppTextStyle.caption,
          ),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              TextButton(onPressed: onRestore, child: const Text('구매 복원')),
              TextButton(onPressed: () => _open(context, AppConfig.manageSubscriptionUrl), child: const Text('구독 관리')),
              TextButton(onPressed: () => _open(context, AppConfig.termsUrl), child: const Text('이용약관')),
              if (AppConfig.privacyUrl.isNotEmpty)
                TextButton(onPressed: () => _open(context, AppConfig.privacyUrl), child: const Text('개인정보처리방침')),
            ],
          ),
        ],
      ),
    );
  }
}

class _TierCard extends StatelessWidget {
  final Json tier, info;
  final Widget? action; // 구독 버튼
  const _TierCard({required this.tier, required this.info, this.action});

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
          ?action,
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
  final Widget? action; // 구독 버튼
  const _CreatorCard({required this.creator, this.action});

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
          ?action,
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
