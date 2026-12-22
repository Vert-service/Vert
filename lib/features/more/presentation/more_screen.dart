import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/color.dart';
import '../../../constants/text_style.dart';
import '../../../core/components/app_modal.dart';
import '../../../core/components/refresh_list.dart';
import '../../../core/theme/theme_mode.dart';
import '../../../core/network/api_client.dart';
import '../../auth/presentation/profile_screen.dart';
import '../../dashboard/data/league_repository.dart';
import '../../predict/data/community_repository.dart';
import 'membership_screen.dart';
import 'points_screen.dart';
import 'prob_alerts.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void open(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    final light = ref.watch(lightModeProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('더보기')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.person),
            title: const Text('내 프로필'),
            onTap: () => open(const ProfileScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.notifications),
            title: const Text('알림함'),
            onTap: () => open(const _InboxScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.tune),
            title: const Text('알림 설정'),
            onTap: () => open(const _RulesScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.workspace_premium),
            title: const Text('멤버쉽'),
            onTap: () => open(const MembershipScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.redeem),
            title: const Text('포인트'),
            onTap: () => open(const PointsScreen()),
          ),
          SwitchListTile(
            secondary: Icon(light ? Icons.light_mode : Icons.dark_mode),
            title: const Text('라이트 모드'),
            value: light,
            onChanged: ref.read(lightModeProvider.notifier).set,
          ),
        ],
      ),
    );
  }
}

class _InboxScreen extends ConsumerWidget {
  const _InboxScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(notificationsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('알림함'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: '새 알림 확인',
            onPressed: () async {
              await ref.read(communityRepositoryProvider).checkAlerts();
              ref.invalidate(notificationsProvider);
            },
          ),
        ],
      ),
      body: items.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text('불러오지 못했습니다', style: AppTextStyle.body)),
        data: (list) => list.isEmpty
            ? RefreshList(
                onRefresh: () => ref.refresh(notificationsProvider.future),
                children: [Center(child: Text('알림이 없습니다', style: AppTextStyle.body))],
              )
            : RefreshList(
                onRefresh: () => ref.refresh(notificationsProvider.future),
                padding: EdgeInsets.zero,
                children: [
                  for (final n in list)
                    ListTile(
                      title: Text(n['title'], style: AppTextStyle.body),
                      subtitle: Text(n['body'], style: AppTextStyle.caption),
                    ),
                ],
              ),
      ),
    );
  }
}

class _RulesScreen extends ConsumerWidget {
  const _RulesScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(alertPreferencesProvider);
    final rules = ref.watch(rulesProvider).value ?? const [];
    final upsets = rules.where((r) => r['kind'] == 'upset_kickoff').toList();
    final probs = rules.where(isProbRule).toList();

    Future<void> save(Json body) async {
      try {
        await ref.read(communityRepositoryProvider).updateAlertPreferences(body);
      } catch (e) {
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiError(e))));
      }
      ref.invalidate(alertPreferencesProvider);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('알림 설정')),
      body: prefs.when(
        skipLoadingOnRefresh: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => RetryView(message: apiError(e), onRetry: () => ref.invalidate(alertPreferencesProvider)),
        data: (p) => RefreshList(
          onRefresh: () {
            ref.invalidate(rulesProvider);
            return ref.refresh(alertPreferencesProvider.future);
          },
          children: [
            _toggle('내가 예측한 경기 결과', '적중 여부를 알려드려요', p['predicted_results'], (v) => save({'predicted_results': v})),
            _toggle(
              '선호 구단 경기 결과',
              p['favorite_team'] ?? '선호 구단을 설정하면 받을 수 있어요',
              p['favorite_results'],
              (v) => save({'favorite_results': v}),
            ),
            _toggle('선호 구단 우승 확률 돌파', '아래 기준을 넘으면 알려드려요', p['title_enabled'], (v) => save({'title_enabled': v})),
            if (p['title_enabled'] == true)
              _ThresholdSlider(value: p['title_threshold'], onSave: (v) => save({'title_threshold': v})),
            const SizedBox(height: 16),
            Text('추가 알림', style: AppTextStyle.title),
            for (final r in upsets)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('이변 확률 ${r['threshold']}% 이상 경기 킥오프', style: AppTextStyle.body),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _deleteRule(context, r['id']),
                ),
              ),
            for (final r in probs)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(probRuleLabel(r), style: AppTextStyle.body),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: '삭제',
                  onPressed: () => _deleteRule(context, r['id']),
                ),
              ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => addProbAlert(context, ref),
              icon: const Icon(Icons.add),
              label: const Text('확률 조건 알림 추가'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _addUpset(context, ref),
              icon: const Icon(Icons.add),
              label: const Text('이변 경기 알림 추가'),
            ),
          ],
        ),
      ),
    );
  }

  /// 삭제에 실패하면 목록은 그대로 두고 이유를 알린다
  Future<void> _deleteRule(BuildContext context, int id) async {
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      await container.read(communityRepositoryProvider).deleteRule(id);
      container.invalidate(rulesProvider);
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiError(e))));
    }
  }

  Widget _toggle(String title, String subtitle, bool value, ValueChanged<bool> onChanged) => SwitchListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(title, style: AppTextStyle.body),
    subtitle: Text(subtitle, style: AppTextStyle.caption),
    value: value,
    onChanged: onChanged,
  );

  Future<void> _addUpset(BuildContext context, WidgetRef ref) async {
    final league = await ref.read(currentLeagueProvider.future);
    if (!context.mounted) return;
    double th = 40;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AppDialog(
          icon: Icons.bolt,
          title: '이변 경기 알림',
          subtitle: '${league.name}의 이변 확률이 높은 경기가 시작하면 알려드려요',
          confirmLabel: '추가',
          onConfirm: () => Navigator.pop(ctx, true),
          child: Column(
            children: [
              Text('이변 확률 ${th.round()}% 이상', style: AppTextStyle.body),
              Slider(value: th, min: 5, max: 95, divisions: 18, onChanged: (v) => setState(() => th = v)),
            ],
          ),
        ),
      ),
    );
    if (ok == true) {
      try {
        await ref.read(communityRepositoryProvider).addRule(league.id, 'upset_kickoff', th.roundToDouble());
        ref.invalidate(rulesProvider);
      } catch (e) {
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(apiError(e))));
      }
    }
  }
}

/// 5% 단위 우승 확률 기준
class _ThresholdSlider extends StatefulWidget {
  final int value;
  final ValueChanged<int> onSave;
  const _ThresholdSlider({required this.value, required this.onSave});

  @override
  State<_ThresholdSlider> createState() => _ThresholdSliderState();
}

class _ThresholdSliderState extends State<_ThresholdSlider> {
  double? _dragging;

  @override
  Widget build(BuildContext context) {
    final value = _dragging ?? widget.value.toDouble();
    return Column(
      children: [
        Text('${value.round()}%', style: AppTextStyle.title.copyWith(color: AppColor.primary)),
        Slider(
          value: value,
          min: 5,
          max: 95,
          divisions: 18,
          label: '${value.round()}%',
          onChanged: (v) => setState(() => _dragging = v),
          onChangeEnd: (v) {
            setState(() => _dragging = null);
            widget.onSave(v.round());
          },
        ),
      ],
    );
  }
}
