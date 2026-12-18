import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/color.dart';
import '../../../constants/text_style.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/auth_token.dart';
import '../data/auth_repository.dart';
import 'widgets.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _name = TextEditingController();
  final _nickname = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();

  String? _verification; // 인증 완료 토큰
  String _sentEmail = ''; // 인증번호를 보낸 주소
  bool _codeSent = false, _busy = false;
  int _step = 0;
  Preferences _preferences = const Preferences();
  PickedPhoto? _photo;

  @override
  void dispose() {
    for (final c in [_email, _code, _name, _nickname, _phone, _password]) {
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

  Future<void> _requestCode() => _run(() async {
        final email = _email.text.trim();
        await ref.read(authRepositoryProvider).requestCode(email);
        if (!mounted) return;
        setState(() {
          _sentEmail = email;
          _email.text = email;
          _codeSent = true;
        });
        showMessage(context, '인증번호를 보냈습니다. 메일함을 확인해 주세요');
      });

  Future<void> _verify() => _run(() async {
        final token = await ref.read(authRepositoryProvider).verifyCode(_sentEmail, _code.text.trim());
        if (mounted) setState(() => _verification = token);
      });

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
          'email': _sentEmail,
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
      {TextInputType? type, bool obscure = false, String? Function(String)? check}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        keyboardType: type,
        obscureText: obscure,
        decoration: InputDecoration(hintText: hint),
        validator: (v) => (v == null || v.trim().isEmpty) ? '$hint을(를) 입력해 주세요' : check?.call(v),
      ),
    );
  }

  Widget _accountStep() {
    final verified = _verification != null;
    return Form(
      key: _form,
      child: ListView(padding: const EdgeInsets.all(20), children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: TextFormField(
              controller: _email,
              enabled: !verified,
              autocorrect: false,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(hintText: '이메일'),
              validator: (v) => (v ?? '').contains('@') ? null : '이메일을 입력해 주세요',
              onChanged: (_) {
                if (_codeSent) setState(() => _codeSent = false);
              },
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: verified || _busy ? null : _requestCode,
            child: Text(_codeSent ? '다시 요청' : '인증 요청'),
          ),
        ]),
        const SizedBox(height: 12),
        if (verified)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Row(children: [
              Icon(Icons.verified, color: AppColor.primary, size: 18),
              SizedBox(width: 6),
              Text('이메일 인증 완료', style: AppTextStyle.body),
            ]),
          )
        else if (_codeSent)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _code,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: const InputDecoration(hintText: '인증번호 6자리', counterText: ''),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(onPressed: _busy ? null : _verify, child: const Text('확인')),
            ]),
          ),
        _input(_name, '이름'),
        _input(_nickname, '닉네임'),
        _input(_phone, '전화번호', type: TextInputType.phone),
        _input(_password, '비밀번호',
            obscure: true, check: (v) => v.length < 8 ? '8자 이상 입력해 주세요' : null),
        TextFormField(
          obscureText: true,
          decoration: const InputDecoration(hintText: '비밀번호 확인'),
          validator: (v) => v == _password.text ? null : '비밀번호가 일치하지 않습니다',
        ),
        const SizedBox(height: 24),
        FilledButton(onPressed: _busy ? null : _next, child: const Text('다음')),
      ]),
    );
  }

  Widget _preferenceStep() => ListView(padding: const EdgeInsets.all(20), children: [
        ProfilePhoto(bytes: _photo?.bytes, onPicked: (p) => setState(() => _photo = p)),
        const SizedBox(height: 8),
        const Text('사진을 고르지 않으면 Vert 로고가 사용돼요', textAlign: TextAlign.center, style: AppTextStyle.caption),
        const SizedBox(height: 24),
        const Text('좋아하는 리그·구단·선수 (선택)', style: AppTextStyle.title),
        const SizedBox(height: 12),
        PreferenceFields(value: _preferences, onChanged: (v) => setState(() => _preferences = v)),
        const SizedBox(height: 16),
        FilledButton(onPressed: _busy ? null : () => _signup(skip: false), child: const Text('가입 완료')),
        TextButton(onPressed: _busy ? null : () => _signup(skip: true), child: const Text('선호 선택 건너뛰기')),
      ]);
}
