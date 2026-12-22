import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vert/features/dashboard/data/league_models.dart';
import 'package:vert/features/dashboard/data/league_repository.dart';
import 'package:vert/features/dashboard/presentation/timeline_screen.dart';

class _FakeRepo extends LeagueRepository {
  final int? rounds;
  _FakeRepo({this.rounds}) : super(Dio());

  Map<String, dynamic> _point(int round, double title, bool estimated) => {
        'round': round, 'title': title, 'top': 50.0, 'relegation': 1.0,
        'estimated': estimated, 'commentary': 'R$round 해설', 'ai_commentary': null,
      };

  @override
  Future<Map<String, dynamic>> timeline(int leagueId, int teamId) async =>
      {
        'team': teamId,
        'locked': 3,
        'points': rounds == null
            ? [_point(4, 10.0, true), _point(5, 22.5, false)]
            : [for (var i = 1; i <= rounds!; i++) _point(i, 10.0, false)],
      };

  @override
  Future<Map<String, dynamic>> timelineCommentary(int leagueId, int teamId, int round) async =>
      {'round': round, 'commentary': 'AI가 다듬은 해설', 'ai': true};
}

void main() {
  testWidgets('라운드별 확률·추정 표시·잠긴 라운드를 보여 주고 AI 해설을 불러온다', (tester) async {
    final team = TeamProb.fromJson({
      'id': 7, 'name': 'Arsenal', 'name_ko': '아스널', 'short_name': 'ARS',
      'title': 22.5, 'top': 60.0, 'relegation': 0.0, 'avg_points': 70.0, 'avg_rank': 3.0,
    });
    await tester.pumpWidget(ProviderScope(
      overrides: [
        leagueRepositoryProvider.overrideWithValue(_FakeRepo()),
        currentLeagueProvider.overrideWith((ref) async => League(id: 1, name: 'EPL', season: '26/27')),
      ],
      child: MaterialApp(home: TimelineScreen(team: team)),
    ));
    await tester.pumpAndSettle();
    expect(find.text('22.5%'), findsOneWidget);
    expect(find.text('R4 · 추정'), findsOneWidget);
    expect(find.textContaining('추정치'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('이전 3개 라운드는 플러스부터 볼 수 있어요'), 200, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('AI 해설').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('AI 해설').first);
    await tester.pumpAndSettle();
    expect(find.text('AI가 다듬은 해설'), findsOneWidget);
  });

  testWidgets('불러온 AI 해설은 화면 밖으로 스크롤했다 돌아와도 남는다', (tester) async {
    final team = TeamProb.fromJson({
      'id': 7, 'name': 'Arsenal', 'name_ko': '아스널', 'short_name': 'ARS',
      'title': 22.5, 'top': 60.0, 'relegation': 0.0, 'avg_points': 70.0, 'avg_rank': 3.0,
    });
    await tester.pumpWidget(ProviderScope(
      overrides: [
        leagueRepositoryProvider.overrideWithValue(_FakeRepo(rounds: 20)),
        currentLeagueProvider.overrideWith((ref) async => League(id: 1, name: 'EPL', season: '26/27')),
      ],
      child: MaterialApp(home: TimelineScreen(team: team)),
    ));
    await tester.pumpAndSettle();
    final list = find.byType(Scrollable).first;
    await tester.ensureVisible(find.text('AI 해설').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('AI 해설').first);
    await tester.pumpAndSettle();

    await tester.drag(list, const Offset(0, -5000));
    await tester.pumpAndSettle();
    expect(find.text('AI가 다듬은 해설'), findsNothing); // 카드가 버려졌다
    await tester.drag(list, const Offset(0, 5000));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('AI가 다듬은 해설'), 100, scrollable: list);
    expect(find.text('AI가 다듬은 해설'), findsOneWidget);
  });
}

