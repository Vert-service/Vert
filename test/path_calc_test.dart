import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vert/features/dashboard/data/league_models.dart';
import 'package:vert/features/dashboard/data/league_repository.dart';
import 'package:vert/features/dashboard/presentation/path_calc_screen.dart';
import 'package:vert/features/predict/data/community_repository.dart';

class _FakeRepo extends CommunityRepository {
  _FakeRepo() : super(Dio());
  int? savedLeague;
  bool failSaved = false;

  @override
  Future<Json> pathCalc(int leagueId, {required int team, required String goal, required int target, required int games}) async => {
        'team': team,
        'goal': goal,
        'target': target,
        'games': 3,
        'base': 40.0,
        'min_wins': 2,
        'rows': [
          {'wins': 0, 'prob': 5.0},
          {'wins': 1, 'prob': 30.0},
          {'wins': 2, 'prob': 82.5},
          {'wins': 3, 'prob': 97.0},
        ],
      };

  @override
  Future<Json> savedPaths() async {
    if (failSaved) throw Exception('offline');
    return {'runs_remaining': 2, 'saved_limit': 1, 'saved': []};
  }

  @override
  Future<void> savePath(int leagueId, Json calc) async => savedLeague = leagueId;
}

void main() {
  testWidgets('경로 계산 결과에 필요한 승수와 승수별 확률이 보인다', (tester) async {
    final repo = _FakeRepo();
    final team = TeamProb.fromJson({
      'id': 7, 'name': 'Arsenal', 'name_ko': '아스널', 'short_name': 'ARS',
      'title': 20.0, 'top': 60.0, 'relegation': 0.0, 'avg_points': 70.0, 'avg_rank': 3.0,
    });
    await tester.pumpWidget(ProviderScope(
      overrides: [
        communityRepositoryProvider.overrideWithValue(repo),
        currentLeagueProvider.overrideWith((ref) async => League(id: 1, name: 'EPL', season: '26/27')),
      ],
      child: MaterialApp(home: PathCalcScreen(team: team)),
    ));
    await tester.pumpAndSettle();
    expect(find.text('오늘 2회 남음 · 플러스부터 무제한'), findsOneWidget);

    await tester.tap(find.text('계산하기'));
    await tester.pumpAndSettle();
    expect(find.text('다음 3경기에서 최소 2승이면 우승 80% 도달'), findsOneWidget);
    expect(find.text('82.5%'), findsOneWidget);

    await tester.ensureVisible(find.text('저장'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(repo.savedLeague, 1);
  });

  testWidgets('저장한 경로를 못 불러오면 안내하고 다시 시도할 수 있다', (tester) async {
    final repo = _FakeRepo()..failSaved = true;
    final team = TeamProb.fromJson({
      'id': 7, 'name': 'Arsenal', 'name_ko': '아스널', 'short_name': 'ARS',
      'title': 20.0, 'top': 60.0, 'relegation': 0.0, 'avg_points': 70.0, 'avg_rank': 3.0,
    });
    await tester.pumpWidget(ProviderScope(
      overrides: [
        communityRepositoryProvider.overrideWithValue(repo),
        currentLeagueProvider.overrideWith((ref) async => League(id: 1, name: 'EPL', season: '26/27')),
      ],
      child: MaterialApp(home: PathCalcScreen(team: team)),
    ));
    await tester.pumpAndSettle();
    expect(find.text('계산하기'), findsOneWidget); // 계산기는 그대로 쓸 수 있다
    expect(find.textContaining('다시 시도'), findsOneWidget);

    repo.failSaved = false;
    await tester.tap(find.textContaining('다시 시도'));
    await tester.pumpAndSettle();
    expect(find.textContaining('다시 시도'), findsNothing);
    expect(find.text('오늘 2회 남음 · 플러스부터 무제한'), findsOneWidget);
  });
}
