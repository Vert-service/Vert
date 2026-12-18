import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vert/core/network/device_id.dart';
import 'package:vert/features/auth/data/auth_repository.dart';
import 'package:vert/features/auth/presentation/fields.dart';
import 'package:vert/features/auth/presentation/login_screen.dart';

void main() {
  test('전화번호를 010-0000-0000 으로 만든다', () {
    TextEditingValue type(String old, String text) => PhoneInputFormatter().formatEditUpdate(
        TextEditingValue(text: old), TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length)));
    expect(type('', '01012345678').text, '010-1234-5678');
    expect(type('010-1234-5678', '010-1234-56789').text, '010-1234-5678');
    expect(type('010-1', '010-').text, '010');
    expect(formatPhone('01012345678'), '010-1234-5678');
  });

  testWidgets('로그인 버튼은 화면 아래에 있고 비밀번호를 보고 숨길 수 있다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ProviderScope(child: MaterialApp(home: LoginScreen())));
    expect(tester.getBottomLeft(find.widgetWithText(FilledButton, '로그인')).dy, 820);
    expect(find.text('계정이 없다면?'), findsOneWidget);
    bool hidden() => tester.widget<EditableText>(find.byType(EditableText).last).obscureText;
    expect(hidden(), isTrue);
    await tester.tap(find.byTooltip('비밀번호 보기'));
    await tester.pump();
    expect(hidden(), isFalse);
  });

  testWidgets('인증번호를 요청하는 동안에는 값을 바꿀 수 없다', (tester) async {
    final sending = Completer<void>();
    final controller = TextEditingController(text: 'a@example.com');
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: VerifiedField(
                controller: controller,
                hint: '이메일',
                label: '이메일',
                sentMessage: '보냈습니다',
                keyboardType: TextInputType.emailAddress,
                validator: (_) => null,
                request: (_) => sending.future,
                verify: (_, _) async => 'token',
                onVerified: (_) {}))));
    bool readOnly() => tester.widget<EditableText>(find.byType(EditableText).first).readOnly;
    await tester.tap(find.text('인증 요청'));
    await tester.pump();
    expect(readOnly(), isTrue);
    sending.complete();
    await tester.pump();
    expect(readOnly(), isFalse);
  });

  testWidgets('좁은 화면에서 글씨를 키워도 회원가입 버튼이 넘치지 않는다', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(2)), child: child!),
            home: const LoginScreen())));
    expect(tester.takeException(), isNull);
    expect(find.text('회원가입'), findsOneWidget);
  });

  testWidgets('로그인 화면에서 비밀번호 재설정으로 이동하고, 인증 전에는 바꿀 수 없다', (tester) async {
    await tester.pumpWidget(ProviderScope(
        overrides: [deviceIdProvider.overrideWithValue('test-device')], child: const MaterialApp(home: LoginScreen())));
    await tester.tap(find.text('비밀번호를 잊으셨나요?'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, '가입한 이메일'), 'a@example.com');
    await tester.enterText(find.widgetWithText(TextFormField, '새 비밀번호'), 'New-pass-2026!');
    await tester.enterText(find.widgetWithText(TextFormField, '새 비밀번호 확인'), 'New-pass-2026!');
    await tester.tap(find.widgetWithText(FilledButton, '비밀번호 변경'));
    await tester.pump();
    expect(find.text('이메일 인증을 완료해 주세요'), findsOneWidget);
  });

  testWidgets('저장 중에 뒤로 가면 로그인 화면은 닫지 않는다', (tester) async {
    final repo = _SlowResetRepository();
    await tester.pumpWidget(ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(repo)], child: const MaterialApp(home: LoginScreen())));
    await tester.tap(find.text('비밀번호를 잊으셨나요?'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, '가입한 이메일'), 'a@example.com');
    await tester.tap(find.text('인증 요청'));
    await tester.pump();
    await tester.enterText(find.widgetWithText(TextField, '인증번호 6자리'), '123456');
    await tester.tap(find.text('확인'));
    await tester.pump();
    await tester.enterText(find.widgetWithText(TextFormField, '새 비밀번호'), 'New-pass-2026!');
    await tester.enterText(find.widgetWithText(TextFormField, '새 비밀번호 확인'), 'New-pass-2026!');
    await tester.tap(find.widgetWithText(FilledButton, '비밀번호 변경'));
    await tester.pump();
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50)); // 닫히는 전환 중
    repo.done.complete();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('로그인'), findsOneWidget);
  });
}

class _SlowResetRepository extends AuthRepository {
  _SlowResetRepository() : super(Dio());
  final done = Completer<void>();

  @override
  Future<void> requestPasswordCode(String email) async {}

  @override
  Future<String> verifyCode(String email, String code) async => 'token';

  @override
  Future<void> resetPassword(String email, String token, String password) => done.future;
}
