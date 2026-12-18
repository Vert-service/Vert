import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/components/bottom_action_view.dart';
import '../../../core/network/api_client.dart';
import '../data/auth_repository.dart';
import 'fields.dart';
import 'widgets.dart';

/// 가입한 이메일을 인증하고 새 비밀번호를 설정한다.
class PasswordResetScreen extends ConsumerStatefulWidget {
  const PasswordResetScreen({super.key});

  @override
  ConsumerState<PasswordResetScreen> createState() => _PasswordResetScreenState();
}

class _PasswordResetScreenState extends ConsumerState<PasswordResetScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _token; // 인증 완료 토큰
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _reset() async {
    if (!_form.currentState!.validate()) return;
    final token = _token;
    if (token == null) return showMessage(context, '이메일 인증을 완료해 주세요');
    setState(() => _busy = true);
    try {
      await ref.read(authRepositoryProvider).resetPassword(_email.text.trim(), token, _password.text);
      // 뒤로 가는 중에도 mounted 라서, 현재 화면일 때만 닫는다 (아니면 로그인 화면이 닫힌다)
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      showMessage(context, '비밀번호를 바꿨습니다. 새 비밀번호로 로그인해 주세요');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) showMessage(context, apiError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.read(authRepositoryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('비밀번호 재설정')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Form(
              key: _form,
              child: BottomActionView(
                actions: [FilledButton(onPressed: _busy ? null : _reset, child: const Text('비밀번호 변경'))],
                children: [
                  VerifiedField(
                    controller: _email,
                    hint: '가입한 이메일',
                    label: '이메일',
                    sentMessage: '인증번호를 보냈습니다. 메일함을 확인해 주세요',
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) => (v ?? '').contains('@') ? null : '이메일을 입력해 주세요',
                    request: repo.requestPasswordCode,
                    verify: repo.verifyCode,
                    onVerified: (t) => _token = t,
                  ),
                  PasswordField(
                    controller: _password,
                    hint: '새 비밀번호',
                    validator: (v) => (v ?? '').length < 8 ? '8자 이상 입력해 주세요' : null,
                  ),
                  const SizedBox(height: 12),
                  PasswordField(
                    hint: '새 비밀번호 확인',
                    validator: (v) => v == _password.text ? null : '비밀번호가 일치하지 않습니다',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
