import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/components/bottom_action_view.dart';
import '../../../core/network/api_client.dart';
import '../data/account.dart';
import '../data/auth_repository.dart';
import 'fields.dart';
import 'widgets.dart';

/// 닉네임·이메일·전화번호 수정. 이메일과 전화번호는 새 값을 인증해야 저장된다.
class ProfileEditScreen extends ConsumerStatefulWidget {
  final Account account;
  const ProfileEditScreen({super.key, required this.account});

  @override
  ConsumerState<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends ConsumerState<ProfileEditScreen> {
  final _form = GlobalKey<FormState>();
  late final _originalPhone = formatPhone(widget.account.phone);
  late final _nickname = TextEditingController(text: widget.account.nickname);
  late final _email = TextEditingController(text: widget.account.email);
  late final _phone = TextEditingController(text: _originalPhone);
  String? _emailToken, _phoneToken;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_nickname, _email, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final email = _email.text.trim().toLowerCase();
    final emailChanged = email != widget.account.email;
    final phoneChanged = _phone.text != _originalPhone;
    if (emailChanged && _emailToken == null) return showMessage(context, '새 이메일 인증을 완료해 주세요');
    if (phoneChanged && _phoneToken == null) return showMessage(context, '새 전화번호 인증을 완료해 주세요');

    // 저장 중에 화면을 나가도 계정 정보는 새로 읽어야 한다
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() => _busy = true);
    try {
      await ref.read(authRepositoryProvider).update({
        'nickname': _nickname.text.trim(),
        if (emailChanged) ...{'email': email, 'email_verification_token': _emailToken},
        if (phoneChanged) ...{'phone': _phone.text, 'phone_verification_token': _phoneToken},
      });
      container.invalidate(accountProvider);
      if (!mounted) return;
      showMessage(context, '저장했습니다');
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
      appBar: AppBar(title: const Text('계정 정보 수정')),
      body: SafeArea(
        child: Form(
          key: _form,
          child: BottomActionView(
            actions: [FilledButton(onPressed: _busy ? null : _save, child: const Text('저장'))],
            children: [
              TextFormField(
                controller: _nickname,
                decoration: const InputDecoration(hintText: '닉네임'),
                validator: (v) => (v ?? '').trim().isEmpty ? '닉네임을 입력해 주세요' : null,
              ),
              const SizedBox(height: 12),
              VerifiedField(
                controller: _email,
                original: widget.account.email,
                hint: '이메일',
                label: '이메일',
                sentMessage: '인증번호를 보냈습니다. 메일함을 확인해 주세요',
                keyboardType: TextInputType.emailAddress,
                validator: (v) => (v ?? '').contains('@') ? null : '이메일을 입력해 주세요',
                request: repo.requestCode,
                verify: repo.verifyCode,
                onVerified: (t) => _emailToken = t,
              ),
              VerifiedField(
                controller: _phone,
                original: _originalPhone,
                hint: '전화번호',
                label: '전화번호',
                sentMessage: '인증번호를 문자로 보냈습니다',
                keyboardType: TextInputType.phone,
                inputFormatters: [PhoneInputFormatter()],
                // 바꾸지 않은 기존 번호는 형식이 달라도 그대로 둔다
                validator: (v) => v == _originalPhone || isPhone(v ?? '') ? null : '010-0000-0000 형식으로 입력해 주세요',
                request: repo.requestPhoneCode,
                verify: repo.verifyPhoneCode,
                onVerified: (t) => _phoneToken = t,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
