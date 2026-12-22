import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vert/features/dashboard/data/league_models.dart';
import 'package:vert/features/dashboard/data/league_repository.dart';
import 'package:vert/features/dashboard/presentation/dashboard_screen.dart';
import 'package:vert/features/predict/data/community_repository.dart';

void main() {
  testWidgets('화면이 낮아도 승부처 시트의 두 버튼까지 스크롤할 수 있다', (tester) async {
    tester.view.physicalSize = const Size(360, 560);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final team = TeamProb.fromJson({
      'id': 1, 'name': 'Arsenal', 'name_ko': '아스널', 'short_name': 'ARS',
      'title': 22.5, 'top': 60.0, 'relegation': 0.0, 'avg_points': 70.0, 'avg_rank': 3.0,
    });
    final match = KeyMatch.fromJson(
        {'round': 6, 'home': 'A', 'away': 'B', 'swing': 3.0, 'title_if_win': 30.0, 'title_if_lose': 27.0});
    final league = League(id: 1, name: 'EPL', season: '26/27');
    await tester.pumpWidget(ProviderScope(
      overrides: [
        leaguesProvider.overrideWith((ref) async => [league]),
        currentLeagueProvider.overrideWith((ref) async => league),
        probabilitiesProvider.overrideWith((ref) async => [team]),
        keyMatchesProvider.overrideWith((ref, id) async => [match, match, match]),
        meProvider.overrideWith((ref) async => <String, dynamic>{'favorite_team_id': 99}),
      ],
      child: const MaterialApp(home: DashboardScreen()),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('아스널'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull); // 넘침 없음

    for (final label in ['몇 승이 필요할까? 경로 계산기', '확률 타임라인']) {
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      expect(find.text(label).hitTestable(), findsOneWidget);
    }
  });
}
