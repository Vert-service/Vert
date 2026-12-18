import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/text_style.dart';
import '../../../core/components/app_modal.dart';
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
    final rules = ref.watch(rulesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('알림 설정')),
      floatingActionButton: FloatingActionButton(onPressed: () => _add(context, ref), child: const Icon(Icons.add)),
      body: rules.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(child: Text('불러오지 못했습니다', style: AppTextStyle.body)),
        data: (list) => list.isEmpty
            ? const Center(child: Text('+ 버튼으로 알림을 추가하세요', style: AppTextStyle.body))
            : ListView(children: [
                for (final r in list)
                  ListTile(
                    title: Text(r['kind'] == 'title_over' ? '${r['team']} 우승 확률 ${r['threshold']}% 돌파' : '이변 확률 ${r['threshold']}% 이상 경기 킥오프', style: AppTextStyle.body),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        await ref.read(communityRepositoryProvider).deleteRule(r['id']);
                        ref.invalidate(rulesProvider);
                      },
                    ),
                  ),
              ]),
      ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final teams = await ref.read(probabilitiesProvider.future);
    final league = await ref.read(currentLeagueProvider.future);
    if (!context.mounted) return;
    String kind = 'title_over';
    int team = teams.first.id;
    double th = 50;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AppDialog(
          icon: Icons.notifications_active,
          title: '알림 추가',
          confirmLabel: '추가',
          onConfirm: () => Navigator.pop(ctx, true),
          child: Column(children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'title_over', label: Text('우승 돌파')),
                ButtonSegment(value: 'upset_kickoff', label: Text('이변 킥오프')),
              ],
              selected: {kind},
              onSelectionChanged: (s) => setState(() => kind = s.first),
            ),
            const SizedBox(height: 14),
            if (kind == 'title_over')
              DropdownButtonFormField<int>(
                initialValue: team,
                isExpanded: true,
                borderRadius: BorderRadius.circular(18),
                menuMaxHeight: 320,
                items: [for (final t in teams) DropdownMenuItem(value: t.id, child: Text(t.name))],
                onChanged: (v) => setState(() => team = v!),
              ),
            const SizedBox(height: 14),
            Text('기준 ${th.round()}%', style: AppTextStyle.body),
            Slider(value: th, min: 5, max: 95, divisions: 18, onChanged: (v) => setState(() => th = v)),
          ]),
        ),
      ),
    );
    if (ok == true) {
      await ref.read(communityRepositoryProvider).addRule(league.id, kind, th.roundToDouble(), team: kind == 'title_over' ? team : null);
      ref.invalidate(rulesProvider);
    }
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
