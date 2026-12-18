import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/color.dart';
import '../../../constants/text_style.dart';
import '../../../core/components/bottom_action_view.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/auth_token.dart';
import '../data/auth_repository.dart';
import 'fields.dart';
import 'password_reset_screen.dart';
import 'signup_screen.dart';
import 'widgets.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() => _busy = true);
    try {
      final token = await ref.read(authRepositoryProvider).login(_email.text.trim(), _password.text);
      await ref.read(authTokenProvider.notifier).set(token);
    } catch (e) {
      if (mounted) showMessage(context, apiError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: BottomActionView(
              padding: 24,
              center: true,
              actions: [
                // 좁은 화면이나 큰 글씨에서는 줄을 바꾼다
                Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Text('계정이 없다면?', style: AppTextStyle.body.copyWith(color: AppColor.textSecondary)),
                  TextButton(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SignupScreen())),
                    child: const Text('회원가입', style: TextStyle(color: AppColor.primary)),
                  ),
                ]),
                const SizedBox(height: 8),
                FilledButton(onPressed: _busy ? null : _login, child: const Text('로그인')),
              ],
              children: [
                Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: Image.asset(logoAsset, width: 112, height: 112, fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Vert', textAlign: TextAlign.center, style: AppTextStyle.title.copyWith(fontSize: 32)),
                const SizedBox(height: 4),
                const Text('살아있는 확률을 만나보세요', textAlign: TextAlign.center, style: AppTextStyle.caption),
                const SizedBox(height: 32),
                TextField(
                  controller: _email,
                  autocorrect: false,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(hintText: '이메일'),
                ),
                const SizedBox(height: 12),
                PasswordField(
                  controller: _password,
                  hint: '비밀번호',
                  autofillHints: const [AutofillHints.password],
                  onSubmitted: (_) => _login(),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () =>
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const PasswordResetScreen())),
                    child: Text('비밀번호를 잊으셨나요?', style: AppTextStyle.caption),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
