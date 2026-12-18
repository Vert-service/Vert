import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/text_style.dart';
import '../../../core/components/bottom_action_view.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/auth_token.dart';
import '../data/auth_repository.dart';
import 'fields.dart';
import 'widgets.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _name = TextEditingController();
  final _nickname = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();

  String? _verification; // 인증 완료 토큰
  bool _busy = false;
  int _step = 0;
  Preferences _preferences = const Preferences();
  PickedPhoto? _photo;

  @override
  void dispose() {
    for (final c in [_email, _name, _nickname, _phone, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) showMessage(context, apiError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _next() {
    if (!_form.currentState!.validate()) return;
    if (_verification == null) {
      showMessage(context, '이메일 인증을 완료해 주세요');
      return;
    }
    setState(() => _step = 1);
  }

  Future<void> _signup({required bool skip}) => _run(() async {
        final repo = ref.read(authRepositoryProvider);
        final session = ref.read(authTokenProvider.notifier);
        final token = await repo.signup({
          'email': _email.text.trim(),
          'verification_token': _verification,
          'name': _name.text.trim(),
          'nickname': _nickname.text.trim(),
          'phone': _phone.text.trim(),
          'password': _password.text,
          if (!skip) ..._preferences.toJson(),
        });
        final photo = _photo;
        var photoFailed = false;
        if (photo != null) {
          try {
            await repo.uploadPhoto(photo.bytes, photo.name, token: token);
          } catch (_) {
            photoFailed = true; // 가입은 완료됨. 사진은 프로필에서 다시 올릴 수 있다.
          }
        }
        if (!mounted) return;
        if (photoFailed) showMessage(context, '가입은 완료됐지만 사진 업로드에 실패했습니다');
        Navigator.of(context).popUntil((r) => r.isFirst);
        await session.set(token);
      });

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _step = 0);
      },
      child: Scaffold(
        appBar: AppBar(title: Text(_step == 0 ? '회원가입' : '프로필 꾸미기')),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: IndexedStack(index: _step, children: [_accountStep(), _preferenceStep()]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _input(TextEditingController c, String hint,
      {TextInputType? type, List<TextInputFormatter>? formatters, String? Function(String)? check}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        keyboardType: type,
        inputFormatters: formatters,
        decoration: InputDecoration(hintText: hint),
        validator: (v) => (v == null || v.trim().isEmpty) ? '$hint을(를) 입력해 주세요' : check?.call(v),
      ),
    );
  }

  Widget _accountStep() {
    final repo = ref.read(authRepositoryProvider);
    return Form(
      key: _form,
      child: BottomActionView(
        actions: [FilledButton(onPressed: _busy ? null : _next, child: const Text('다음'))],
        children: [
          VerifiedField(
            controller: _email,
            hint: '이메일',
            label: '이메일',
            sentMessage: '인증번호를 보냈습니다. 메일함을 확인해 주세요',
            keyboardType: TextInputType.emailAddress,
            validator: (v) => (v ?? '').contains('@') ? null : '이메일을 입력해 주세요',
            request: repo.requestCode,
            verify: repo.verifyCode,
            onVerified: (t) => _verification = t,
          ),
          _input(_name, '이름'),
          _input(_nickname, '닉네임'),
          _input(_phone, '전화번호',
              type: TextInputType.phone,
              formatters: [PhoneInputFormatter()],
              check: (v) => isPhone(v) ? null : '010-0000-0000 형식으로 입력해 주세요'),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: PasswordField(
              controller: _password,
              hint: '비밀번호',
              validator: (v) => (v ?? '').length < 8 ? '8자 이상 입력해 주세요' : null,
            ),
          ),
          PasswordField(
            hint: '비밀번호 확인',
            validator: (v) => v == _password.text ? null : '비밀번호가 일치하지 않습니다',
          ),
        ],
      ),
    );
  }

  Widget _preferenceStep() => BottomActionView(
        actions: [
          FilledButton(onPressed: _busy ? null : () => _signup(skip: false), child: const Text('가입 완료')),
          TextButton(onPressed: _busy ? null : () => _signup(skip: true), child: const Text('선호 선택 건너뛰기')),
        ],
        children: [
          ProfilePhoto(bytes: _photo?.bytes, onPicked: (p) => setState(() => _photo = p)),
          const SizedBox(height: 8),
          const Text('사진을 고르지 않으면 Vert 로고가 사용돼요', textAlign: TextAlign.center, style: AppTextStyle.caption),
          const SizedBox(height: 24),
          const Text('좋아하는 리그·구단·선수 (선택)', style: AppTextStyle.title),
          const SizedBox(height: 12),
          PreferenceFields(value: _preferences, onChanged: (v) => setState(() => _preferences = v)),
        ],
      );
}
