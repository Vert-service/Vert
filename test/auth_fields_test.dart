import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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
}
