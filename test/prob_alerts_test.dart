import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vert/features/dashboard/data/league_models.dart';
import 'package:vert/features/dashboard/data/league_repository.dart';
import 'package:vert/features/more/presentation/prob_alerts.dart';
import 'package:vert/features/predict/data/community_repository.dart';

class _FakeRepo extends CommunityRepository {
  _FakeRepo() : super(Dio());
  final added = <List<Object?>>[];
  bool failMe = false;

  @override
  Future<Json> me() async {
    if (failMe) throw Exception('offline');
    return {'favorite_team_id': 2};
  }

  @override
  Future<void> addRule(int leagueId, String kind, double threshold, {int? team}) async =>
      added.add([leagueId, kind, threshold, team]);
}

TeamProb _team(int id, String name) => TeamProb.fromJson({
      'id': id, 'name': name, 'name_ko': name, 'short_name': 'T$id',
      'title': 10.0, 'top': 50.0, 'relegation': 5.0, 'avg_points': 60.0, 'avg_rank': 5.0,
    });

void main() {
  test('규칙을 읽기 쉬운 문장으로 보여 준다', () {
    expect(probRuleLabel({'kind': 'prob_title_under', 'team_ko': '아스널', 'threshold': 10.0}), '아스널 우승 확률 10% 이하');
    expect(probRuleLabel({'kind': 'prob_rel_over', 'team': 'Leeds', 'threshold': 30}), 'Leeds 강등 확률 30% 이상');
    expect(isProbRule({'kind': 'prob_top_over'}), isTrue);
    expect(isProbRule({'kind': 'upset_kickoff'}), isFalse);
  });

  testWidgets('응원팀이 기본으로 골라지고 선택한 조건으로 알림을 추가한다', (tester) async {
    final repo = _FakeRepo();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        communityRepositoryProvider.overrideWithValue(repo),
        probabilitiesProvider.overrideWith((ref) async => [_team(1, '첼시'), _team(2, '아스널')]),
        currentLeagueProvider.overrideWith((ref) async => League(id: 9, name: 'EPL', season: '26/27')),
      ],
      child: MaterialApp(
        home: Consumer(
          builder: (context, ref, _) => TextButton(onPressed: () => addProbAlert(context, ref), child: const Text('열기')),
        ),
      ),
    ));
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
    expect(find.text('아스널 우승 확률 10% 이하'), findsOneWidget); // 응원팀 + 기본값

    await tester.tap(find.text('강등'));
    await tester.tap(find.text('이상'));
    await tester.pumpAndSettle();
    expect(find.text('아스널 강등 확률 10% 이상'), findsOneWidget);

    await tester.tap(find.text('추가'));
    await tester.pumpAndSettle();
    expect(repo.added, [
      [9, 'prob_rel_over', 10.0, 2],
    ]);
  });

  for (final failTeams in [false, true]) {
    testWidgets(failTeams ? '팀을 못 불러오면 안내하고 창을 열지 않는다' : '응원팀 조회에 실패하면 첫 팀을 고른다', (tester) async {
      final repo = _FakeRepo()..failMe = true;
      await tester.pumpWidget(ProviderScope(
        retry: (_, _) => null,
        overrides: [
          communityRepositoryProvider.overrideWithValue(repo),
          probabilitiesProvider.overrideWith(
              (ref) async => failTeams ? throw Exception('offline') : [_team(1, '첼시'), _team(2, '아스널')]),
          currentLeagueProvider.overrideWith((ref) async => League(id: 9, name: 'EPL', season: '26/27')),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(onPressed: () => addProbAlert(context, ref), child: const Text('열기')),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('열기'));
      await tester.pumpAndSettle();
      if (failTeams) {
        expect(find.text('알 수 없는 오류가 발생했습니다'), findsOneWidget);
        expect(find.text('확률 조건 알림'), findsNothing);
      } else {
        expect(find.text('첼시 우승 확률 10% 이하'), findsOneWidget);
      }
    });
  }
}
