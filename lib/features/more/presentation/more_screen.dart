import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/text_style.dart';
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
        ListTile(leading: const Icon(Icons.notifications), title: const Text('알림함'), onTap: () => open(const _InboxScreen())),
        ListTile(leading: const Icon(Icons.tune), title: const Text('알림 설정'), onTap: () => open(const _RulesScreen())),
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
        builder: (ctx, setState) => AlertDialog(
          title: const Text('알림 추가'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            SegmentedButton<String>(
              segments: const [ButtonSegment(value: 'title_over', label: Text('우승 돌파')), ButtonSegment(value: 'upset_kickoff', label: Text('이변 킥오프'))],
              selected: {kind},
              onSelectionChanged: (s) => setState(() => kind = s.first),
            ),
            if (kind == 'title_over')
              DropdownButton<int>(
                value: team,
                isExpanded: true,
                items: [for (final t in teams) DropdownMenuItem(value: t.id, child: Text(t.name))],
                onChanged: (v) => setState(() => team = v!),
              ),
            Text('기준 ${th.round()}%'),
            Slider(value: th, min: 5, max: 95, onChanged: (v) => setState(() => th = v)),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('취소')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('추가')),
          ],
        ),
      ),
    );
    if (ok == true) {
      await ref.read(communityRepositoryProvider).addRule(league.id, kind, th.roundToDouble(), team: kind == 'title_over' ? team : null);
      ref.invalidate(rulesProvider);
    }
  }
}
