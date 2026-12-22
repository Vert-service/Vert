import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vert/features/predict/data/community_repository.dart';
import 'package:vert/features/simulator/presentation/share_card.dart';

class _FakeRepo extends CommunityRepository {
  final Json? creator;
  _FakeRepo(this.creator) : super(Dio());

  @override
  Future<Json> membership() async => {'creator': creator};
}

Future<void> _open(WidgetTester tester, Map<String, dynamic> p, {Json? creator}) async {
  await tester.pumpWidget(ProviderScope(
    overrides: [communityRepositoryProvider.overrideWithValue(_FakeRepo(creator))],
    child: MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => showProofCard(context, 'EPL', '지윤', p),
          child: const Text('열기'),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('열기'));
  await tester.pumpAndSettle();
}

void main() {
  final base = {
    'team': 'Arsenal',
    'team_ko': '아스널',
    'kind': 'champion',
    'confidence': 40,
    'ai_prob': 12.34,
    'settled': false,
    'correct': null,
    'created': '2026-12-01T05:30:00+00:00',
    'updated': '2026-12-01T05:30:00+00:00',
    'edited': false,
  };

  testWidgets('진행 중인 우승 예측은 내 확률·그때 AI 확률·기록 시각을 보여 준다', (tester) async {
    await _open(tester, base);
    expect(find.text('지윤의 예측'), findsOneWidget);
    expect(find.text('아스널 우승'), findsOneWidget);
    expect(find.text('40%'), findsOneWidget);
    expect(find.text('12.3%'), findsOneWidget);
    expect(find.text('진행 중'), findsOneWidget);
    expect(find.textContaining('예측 기록 20'), findsOneWidget);
    expect(find.textContaining('수정됨'), findsNothing);
  });

  testWidgets('수정한 4강 예측은 마지막 수정 시각과 결과를 보여 준다', (tester) async {
    await _open(tester, {...base, 'kind': 'darkhorse', 'edited': true, 'settled': true, 'correct': true});
    expect(find.text('아스널 4강 진입'), findsOneWidget);
    expect(find.text('적중'), findsOneWidget);
    expect(find.textContaining('마지막 수정 20'), findsOneWidget);
    expect(find.textContaining('(수정됨)'), findsOneWidget);
  });

  testWidgets('일반 이용자 카드에는 Vert 문구가 붙는다', (tester) async {
    await _open(tester, base);
    expect(find.text('Vert 앱에서 만들었어요'), findsOneWidget);
  });

  testWidgets('크리에이터 카드는 Vert 문구 대신 채널명을 쓴다', (tester) async {
    await _open(tester, base, creator: {'active': true, 'channel_name': '지윤TV'});
    expect(find.text('지윤TV'), findsOneWidget);
    expect(find.text('Vert 앱에서 만들었어요'), findsNothing);
  });

  test('채널명이 없는 크리에이터는 하단 문구가 없다', () {
    expect(shareFooter({'creator': {'active': true, 'channel_name': ''}}), isNull);
  });
}
