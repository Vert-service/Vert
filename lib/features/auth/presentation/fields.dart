import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../constants/color.dart';
import '../../../constants/text_style.dart';
import '../../../core/network/api_client.dart';
import 'widgets.dart';

/// 숫자만 받아 010-0000-0000 형태로 만든다.
String formatPhone(String value) {
  var d = value.replaceAll(RegExp(r'\D'), '');
  if (d.length > 11) d = d.substring(0, 11);
  if (d.length <= 3) return d;
  if (d.length <= 7) return '${d.substring(0, 3)}-${d.substring(3)}';
  return '${d.substring(0, 3)}-${d.substring(3, 7)}-${d.substring(7)}';
}

bool isPhone(String value) => RegExp(r'^\d{3}-\d{4}-\d{4}$').hasMatch(value);

class PhoneInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var text = newValue.text;
    var cursor = newValue.selection.end < 0 ? text.length : newValue.selection.end;
    // 하이픈만 지운 경우에는 앞의 숫자를 지운다
    if (oldValue.text.length == text.length + 1 &&
        cursor > 0 &&
        oldValue.text.replaceAll('-', '') == text.replaceAll('-', '')) {
      text = text.substring(0, cursor - 1) + text.substring(cursor);
      cursor--;
    }
    final formatted = formatPhone(text);
    // 커서 앞의 숫자 개수를 유지한다
    final digits = text.substring(0, cursor).replaceAll(RegExp(r'\D'), '').length;
    var offset = 0;
    for (var seen = 0; offset < formatted.length && seen < digits; offset++) {
      if (formatted[offset] != '-') seen++;
    }
    return TextEditingValue(text: formatted, selection: TextSelection.collapsed(offset: offset));
  }
}

/// 눈 아이콘으로 입력한 비밀번호를 확인할 수 있는 입력칸.
class PasswordField extends StatefulWidget {
  final TextEditingController? controller;
  final String hint;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String>? autofillHints;
  const PasswordField(
      {super.key, this.controller, required this.hint, this.validator, this.onSubmitted, this.autofillHints});

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: widget.controller,
        obscureText: _hidden,
        autofillHints: widget.autofillHints,
        validator: widget.validator,
        onFieldSubmitted: widget.onSubmitted,
        decoration: InputDecoration(
          hintText: widget.hint,
          suffixIcon: IconButton(
            tooltip: _hidden ? '비밀번호 보기' : '비밀번호 숨기기',
            icon: Icon(_hidden ? Icons.visibility_off : Icons.visibility, color: AppColor.textSecondary),
            onPressed: () => setState(() => _hidden = !_hidden),
          ),
        ),
      );
}

/// 인증번호로 확인하는 입력칸 (이메일·전화번호). 확인되면 [onVerified] 로 토큰을 넘긴다.
class VerifiedField extends StatefulWidget {
  final TextEditingController controller;
  final String hint, label, sentMessage;
  final TextInputType keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final FormFieldValidator<String> validator;
  final Future<void> Function(String value) request;
  final Future<String> Function(String value, String code) verify;
  final void Function(String? token) onVerified;

  /// 이미 저장된 값. 같으면 인증할 필요가 없다.
  final String? original;

  const VerifiedField({
    super.key,
    required this.controller,
    required this.hint,
    required this.label,
    required this.sentMessage,
    required this.keyboardType,
    required this.validator,
    required this.request,
    required this.verify,
    required this.onVerified,
    this.inputFormatters,
    this.original,
  });

  @override
  State<VerifiedField> createState() => _VerifiedFieldState();
}

class _VerifiedFieldState extends State<VerifiedField> {
  final _code = TextEditingController();
  String _sent = ''; // 인증번호를 보낸 값
  bool _codeSent = false, _verified = false, _busy = false;

  @override
  void dispose() {
    _code.dispose();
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

  void _request() {
    final value = widget.controller.text.trim();
    final error = widget.validator(value);
    if (error != null) {
      showMessage(context, error);
      return;
    }
    _run(() async {
      await widget.request(value);
      if (!mounted) return;
      setState(() {
        _sent = value;
        _codeSent = true;
        _code.clear();
      });
      showMessage(context, widget.sentMessage);
    });
  }

  void _verify() => _run(() async {
        final token = await widget.verify(_sent, _code.text.trim());
        if (!mounted) return;
        setState(() => _verified = true);
        widget.controller.text = _sent;
        widget.onVerified(token);
      });

  @override
  Widget build(BuildContext context) {
    final unchanged = widget.original != null && widget.controller.text.trim() == widget.original;
    return Column(children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: TextFormField(
            controller: widget.controller,
            enabled: !_verified,
            readOnly: _busy, // 요청·확인 중에 값이 바뀌면 결과와 어긋난다
            autocorrect: false,
            keyboardType: widget.keyboardType,
            inputFormatters: widget.inputFormatters,
            decoration: InputDecoration(hintText: widget.hint),
            validator: (v) => widget.validator(v?.trim()),
            onChanged: (_) => setState(() => _codeSent = false),
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton(
          onPressed: _verified || _busy || unchanged ? null : _request,
          child: Text(_codeSent ? '다시 요청' : '인증 요청'),
        ),
      ]),
      const SizedBox(height: 12),
      if (_verified)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(children: [
            const Icon(Icons.verified, color: AppColor.primary, size: 18),
            const SizedBox(width: 6),
            Text('${widget.label} 인증 완료', style: AppTextStyle.body),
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
    ]);
  }
}
