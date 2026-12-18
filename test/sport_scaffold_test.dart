import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vert/core/components/sport_scaffold.dart';
import 'package:vert/features/dashboard/data/league_repository.dart';

void main() {
  testWidgets('준비 중 종목을 다녀와도 탭 화면의 상태가 남는다', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [sportsProvider.overrideWithValue(const ['football', 'baseball'])],
      child: const MaterialApp(home: Scaffold(body: SportScaffold(enabled: true, child: Material(child: TextField())))),
    ));
    await tester.enterText(find.byType(TextField), '유지');
    await tester.tap(find.text('야구'));
    await tester.pumpAndSettle();
    expect(find.text('야구 데이터는 준비 중이에요'), findsOneWidget);
    await tester.tap(find.text('축구'));
    await tester.pumpAndSettle();
    expect(find.text('유지'), findsOneWidget);
  });
}
