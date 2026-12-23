import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vert/features/more/data/purchase_service.dart';
import 'package:vert/features/more/presentation/membership_screen.dart';
import 'package:vert/features/predict/data/community_repository.dart';

class _Repository extends CommunityRepository {
  _Repository() : super(Dio());
  int synced = 0;

  @override
  Future<void> syncMembership() async => synced++;
}

class _Store extends PurchaseService {
  final bought = <String>[];
  final Future<bool>? result;
  _Store([this.result]);

  @override
  bool get available => true;

  @override
  Future<Map<String, String>> prices(String userId) async => {'plus': '₩3,900', 'pro': '₩9,900'};

  @override
  Future<bool> buy(String userId, String id, {String? replacing}) async {
    bought.add('$id/$replacing');
    return result ?? Future.value(false); // 기본은 취소: 서버 반영을 부르지 않는다
  }
}

Map<String, dynamic> _info({String plan = 'free', String storePlan = 'free'}) => {
      'plan': plan,
      'store_plan': storePlan,
      'store_user_id': 'vert-test',
      'tiers': [
        for (final k in ['free', 'plus', 'pro'])
          {'key': k, 'name': k, 'features': <String>[]},
      ],
    };

Future<void> _pump(WidgetTester tester, Map<String, dynamic> info, PurchaseService store,
    [CommunityRepository? repository]) async {
  await tester.pumpWidget(ProviderScope(
    overrides: [
      membershipProvider.overrideWith((ref) async => info),
      purchaseServiceProvider.overrideWithValue(store),
      communityRepositoryProvider.overrideWithValue(repository ?? _Repository()),
    ],
    child: const MaterialApp(home: MembershipScreen()),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('스토어 가격으로 구독 버튼을 보여주고 상위 단계로 바꿀 때 기존 단계를 넘긴다', (tester) async {
    final store = _Store();
    await _pump(tester, _info(plan: 'plus', storePlan: 'plus'), store);
    expect(find.text('월 ₩3,900 구독'), findsNothing);
    await tester.tap(find.text('월 ₩9,900 구독'));
    await tester.pumpAndSettle();
    expect(store.bought, ['pro/plus']);
    expect(find.text('구매 복원'), findsOneWidget);
  });

  testWidgets('결제 중에 화면이 닫혀도 구독 상태를 서버에 반영한다', (tester) async {
    final payment = Completer<bool>();
    final repository = _Repository();
    await _pump(tester, _info(), _Store(payment.future), repository);
    await tester.tap(find.text('월 ₩3,900 구독'));
    await tester.pump();
    await tester.pumpWidget(const SizedBox()); // 화면 닫기
    payment.complete(true);
    await tester.pumpAndSettle();
    expect(repository.synced, 1);
  });

  testWidgets('지급받은 이용권만 있으면 같은 단계도 구독할 수 있다', (tester) async {
    await _pump(tester, _info(plan: 'plus'), _Store());
    expect(find.text('월 ₩3,900 구독'), findsOneWidget);
    expect(find.text('월 ₩9,900 구독'), findsOneWidget);
  });

  testWidgets('결제 키가 없으면 출시 예정으로 둔다', (tester) async {
    await _pump(tester, _info(), const PurchaseService());
    expect(find.text('결제 출시 예정'), findsNWidgets(2));
    expect(find.text('구매 복원'), findsNothing);
  });
}
