import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vert/features/dashboard/data/league_repository.dart';
import 'package:vert/features/dashboard/presentation/rooting_section.dart';

Map<String, dynamic> _match(String home, String away, String cheer, double delta) => {
      'home_ko': home,
      'away_ko': away,
      'cheer': cheer,
      'cheer_ko': cheer == 'H' ? home : cheer == 'A' ? away : '무승부',
      'kickoff': null,
      'value': 40.0,
      'delta': delta,
    };

Future<void> _pump(WidgetTester tester, List<Map<String, dynamic>> matches) async {
  await tester.pumpWidget(ProviderScope(
    overrides: [
      rootingProvider.overrideWith((ref, id) async => {'label': '우승', 'base': 35.0, 'matches': matches}),
    ],
    child: const MaterialApp(home: Scaffold(body: RootingSection(teamId: 1))),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('가장 중요한 경기를 보여 주고 누르면 전체가 열린다', (tester) async {
    await _pump(tester, [_match('첼시', '토트넘', 'A', 5), _match('리즈', '번리', 'D', 0.4)]);
    expect(find.text('토트넘을(를) 응원하세요'), findsOneWidget);
    expect(find.text('그렇게 되면 우승 확률 40.0% (+5.0%p)'), findsOneWidget);

    await tester.tap(find.text('전체 2경기'));
    await tester.pumpAndSettle();
    expect(find.text('리즈 vs 번리 무승부를 바라세요'), findsOneWidget);
  });

  testWidgets('걸린 경기가 없으면 아무것도 보여 주지 않는다', (tester) async {
    await _pump(tester, []);
    expect(find.textContaining('응원'), findsNothing);
  });
}
