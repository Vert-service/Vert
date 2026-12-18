import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/color.dart';
import '../../../constants/text_style.dart';
import '../../../core/components/app_modal.dart';
import '../../../core/network/api_client.dart';
import '../../auth/presentation/profile_screen.dart';
import '../../dashboard/data/league_repository.dart';
import '../../predict/data/community_repository.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void open(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    return Scaffold(
      appBar: AppBar(title: const Text('더보기')),
      body: ListView(children: [
        ListTile(leading: const Icon(Icons.person), title: const Text('내 프로필'), onTap: () => open(const ProfileScreen())),
        ListTile(leading: const Icon(Icons.notifications), title: const Text('알림함'), onTap: () => open(const _InboxScreen())),
        ListTile(leading: const Icon(Icons.tune), title: const Text('알림 설정'), onTap: () => open(const _RulesScreen())),
        ListTile(leading: const Icon(Icons.workspace_premium), title: const Text('Pro 멤버십 / API'), onTap: () => open(const _ProScreen())),
      ]),
    );
  }
}

class _InboxScreen extends ConsumerWidget {
  const _InboxScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(notificationsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('알림함'), actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: '새 알림 확인',
          onPressed: () async {
            await ref.read(communityRepositoryProvider).checkAlerts();
            ref.invalidate(notificationsProvider);
          },
        ),
      ]),
      body: items.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(child: Text('불러오지 못했습니다', style: AppTextStyle.body)),
        data: (list) => list.isEmpty
            ? const Center(child: Text('알림이 없습니다', style: AppTextStyle.body))
            : ListView(children: [
                for (final n in list) ListTile(title: Text(n['title'], style: AppTextStyle.body), subtitle: Text(n['body'], style: AppTextStyle.caption)),
              ]),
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
        error: (e, _) => Center(child: Text(apiError(e), style: AppTextStyle.body)),
        data: (p) => ListView(padding: const EdgeInsets.all(16), children: [
          _toggle('내가 예측한 경기 결과', '적중 여부를 알려드려요', p['predicted_results'],
              (v) => save({'predicted_results': v})),
          _toggle('선호 구단 경기 결과', p['favorite_team'] ?? '선호 구단을 설정하면 받을 수 있어요', p['favorite_results'],
              (v) => save({'favorite_results': v})),
          _toggle('선호 구단 우승 확률 돌파', '아래 기준을 넘으면 알려드려요', p['title_enabled'],
              (v) => save({'title_enabled': v})),
          if (p['title_enabled'] == true)
            _ThresholdSlider(value: p['title_threshold'], onSave: (v) => save({'title_threshold': v})),
          const SizedBox(height: 16),
          const Text('추가 알림', style: AppTextStyle.title),
          for (final r in upsets)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('이변 확률 ${r['threshold']}% 이상 경기 킥오프', style: AppTextStyle.body),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  await ref.read(communityRepositoryProvider).deleteRule(r['id']);
                  ref.invalidate(rulesProvider);
                },
              ),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _addUpset(context, ref),
            icon: const Icon(Icons.add),
            label: const Text('이변 경기 알림 추가'),
          ),
        ]),
      ),
    );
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
          child: Column(children: [
            Text('이변 확률 ${th.round()}% 이상', style: AppTextStyle.body),
            Slider(value: th, min: 5, max: 95, divisions: 18, onChanged: (v) => setState(() => th = v)),
          ]),
        ),
      ),
    );
    if (ok == true) {
      await ref.read(communityRepositoryProvider).addRule(league.id, 'upset_kickoff', th.roundToDouble());
      ref.invalidate(rulesProvider);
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
    return Column(children: [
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
    ]);
  }
}

class _ProScreen extends ConsumerWidget {
  const _ProScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(proStatusProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Pro 멤버십')),
      body: st.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(child: Text('불러오지 못했습니다', style: AppTextStyle.body)),
        data: (s) => Padding(
          padding: const EdgeInsets.all(16),
          child: s['plan'] == 'pro'
              ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Pro 이용 중', style: AppTextStyle.title),
                  const SizedBox(height: 12),
                  const Text('API 키', style: AppTextStyle.caption),
                  SelectableText(s['api_key'] ?? '', style: AppTextStyle.body),
                  TextButton(onPressed: () => Clipboard.setData(ClipboardData(text: s['api_key'] ?? '')), child: const Text('복사')),
                  const SizedBox(height: 12),
                  const Text('· 고해상도 시뮬레이션(최대 5만 회)\n· 팀별 공격/수비(xG) 파라미터 커스텀\n· 임베드 위젯 /api/pro/embed/<리그id>/', style: AppTextStyle.caption),
                ])
              : const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Pro 멤버십', style: AppTextStyle.title),
                  SizedBox(height: 12),
                  Text('· 고해상도 시뮬레이션(최대 5만 회)\n· xG/부상 변수 커스텀 API\n· 임베드 위젯 API', style: AppTextStyle.body),
                  SizedBox(height: 16),
                  Text('결제 연동 준비 중입니다. 현재는 운영자 승인으로만 Pro가 활성화됩니다.', style: AppTextStyle.caption),
                ]),
        ),
      ),
    );
  }
}
