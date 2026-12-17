import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vert/features/dashboard/data/league_models.dart';
import 'package:vert/features/dashboard/data/league_repository.dart';
import 'package:vert/features/dashboard/presentation/dashboard_screen.dart';

void main() {
  testWidgets('대시보드가 팀 확률을 표시한다', (tester) async {
    final teams = [
      TeamProb.fromJson({'id': 1, 'name': 'Arsenal', 'short_name': 'ARS', 'title': 42.5, 'top': 90.0, 'relegation': 0.0, 'avg_points': 80.0, 'avg_rank': 1.5}),
    ];
    await tester.pumpWidget(ProviderScope(
      overrides: [
        probabilitiesProvider.overrideWith((ref) async => teams),
        leaguesProvider.overrideWith((ref) async => [League(id: 1, name: '프리미어리그', season: '2026/27')]),
        currentLeagueProvider.overrideWith((ref) async => League(id: 1, name: '프리미어리그', season: '2026/27')),
      ],
      child: const MaterialApp(home: DashboardScreen()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Arsenal'), findsOneWidget);
    expect(find.text('42.5%'), findsOneWidget);
  });
}
