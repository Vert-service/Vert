import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/color.dart';
import '../../../constants/text_style.dart';
import '../data/league_repository.dart';

String _when(String? iso) {
  final t = DateTime.tryParse(iso ?? '')?.toLocal();
  if (t == null) return '다음 라운드';
  final now = DateTime.now();
  return DateUtils.isSameDay(t, now) ? '오늘' : '${t.month}월 ${t.day}일';
}

String _cheer(Map<String, dynamic> m) =>
    m['cheer'] == 'D' ? '${m['home_ko']} vs ${m['away_ko']} 무승부를 바라세요' : '${m['cheer_ko']}을(를) 응원하세요';

String _delta(num value) => '${value >= 0 ? '+' : ''}${value.toStringAsFixed(1)}%p';

/// 내 팀 카드 안의 "응원 가이드": 다른 팀 경기 중 내 팀에 가장 크게 걸린 결과.
class RootingSection extends ConsumerWidget {
  final int teamId;
  const RootingSection({super.key, required this.teamId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 부가 정보라 불러오는 중이거나 실패하면 카드의 나머지만 보여 준다
    final guide = ref.watch(rootingProvider(teamId)).asData?.value;
    final matches = (guide?['matches'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
    if (matches.isEmpty) return const SizedBox.shrink();
    final top = matches.first;
    return InkWell(
      onTap: () => _showAll(context, guide!, matches),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 12),
        Divider(height: 1, color: AppColor.border),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: Text('응원 가이드 · ${_when(top['kickoff'])}', style: AppTextStyle.caption)),
          Text('전체 ${matches.length}경기', style: AppTextStyle.caption),
          Icon(Icons.chevron_right, size: 16, color: AppColor.textSecondary),
        ]),
        const SizedBox(height: 6),
        Text(_cheer(top), style: AppTextStyle.number),
        Text('그렇게 되면 ${guide!['label']} 확률 ${top['value']}% (${_delta(top['delta'])})', style: AppTextStyle.caption),
      ]),
    );
  }

  void _showAll(BuildContext context, Map<String, dynamic> guide, List<Map<String, dynamic>> matches) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.7),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            children: [
              Text('응원 가이드', style: AppTextStyle.title),
              Text('지금 ${guide['label']} 확률 ${guide['base']}% · 내 팀 경기는 뺐어요', style: AppTextStyle.caption),
              for (final m in matches)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(_cheer(m), style: AppTextStyle.body),
                  subtitle: Text('${_when(m['kickoff'])} · ${m['home_ko']} vs ${m['away_ko']}', style: AppTextStyle.caption),
                  trailing: Text(_delta(m['delta']),
                      style: AppTextStyle.number.copyWith(color: AppColor.primary)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
