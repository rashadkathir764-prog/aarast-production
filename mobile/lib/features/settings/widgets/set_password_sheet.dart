import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/forms/latin_digits_formatter.dart';
import '../../auth/auth_api.dart' show isApplicationPasswordWithinByteLimit;

/// D75 «كلمة المرور», a journey sheet from «حسابي»: an account made by
/// number and WhatsApp code adds a password here, a second way in when a
/// code does not arrive, with a code sent to its number (RA-BE-141); one
/// that has a password changes it with the current one (the account's
/// other devices are signed out).
Future<void> showSetPasswordSheet(
  BuildContext context, {
  required bool hasPassword,
  required Future<({String? error, String? notice})> Function() requestCode,
  required Future<String?> Function(
    String newPassword,
    String? currentPassword,
    String? currentCode,
  )
  save,
}) {
  return showJourneySheet<void>(
    context: context,
    builder: (_) => _SetPasswordSheet(
      hasPassword: hasPassword,
      requestCode: requestCode,
      save: save,
    ),
  );
}

class _SetPasswordSheet extends StatefulWidget {
  const _SetPasswordSheet({
    required this.hasPassword,
    required this.requestCode,
    required this.save,
  });

  final bool hasPassword;

  /// RA-BE-141: the code to the account's number the first password needs.
  final Future<({String? error, String? notice})> Function() requestCode;
  final Future<String?> Function(
    String newPassword,
    String? currentPassword,
    String? currentCode,
  )
  save;

  @override
  State<_SetPasswordSheet> createState() => _SetPasswordSheetState();
}

class _SetPasswordSheetState extends State<_SetPasswordSheet> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _code = TextEditingController();

  /// The first password's code was sent; [_codeNotice] says it when it is
  /// not known to have arrived.
  bool _codeSent = false;
  String? _codeNotice;
  bool _busy = false;
  bool _attempted = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _code.dispose();
    super.dispose();
  }

  String? get _currentError {
    if (!_attempted || !widget.hasPassword) return null;
    return _current.text.isEmpty
        ? context.say('اكتب كلمة المرور الحالية', 'اكتبي كلمة المرور الحالية')
        : null;
  }

  String? get _nextError {
    if (!_attempted) return null;
    final value = _next.text;
    // RA-BE-149: the server takes 8 or more.
    if (value.length < 8) return '8 أحرف أو أكثر';
    if (!isApplicationPasswordWithinByteLimit(value)) {
      return context.say('طويلة، اجعلها أقصر', 'طويلة، اجعليها أقصر');
    }
    return null;
  }

  String? get _codeError {
    if (!_attempted || !_codeSent) return null;
    return RegExp(r'^[0-9]{4,8}$').hasMatch(_code.text.trim())
        ? null
        : context.say(
            'اكتب الرمز الذي وصلك على واتساب',
            'اكتبي الرمز الذي وصلك على واتساب',
          );
  }

  Future<void> _submit() async {
    setState(() {
      _attempted = true;
      _error = null;
    });
    if (_currentError != null || _nextError != null || _codeError != null) {
      return;
    }
    setState(() => _busy = true);
    if (!widget.hasPassword && !_codeSent) {
      final asked = await widget.requestCode();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = asked.error;
        if (asked.error == null) {
          _codeSent = true;
          _codeNotice = asked.notice;
          _attempted = false;
        }
      });
      return;
    }
    final error = await widget.save(
      _next.text,
      widget.hasPassword ? _current.text : null,
      widget.hasPassword ? null : _code.text.trim(),
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return JourneySheetBody(
      title: widget.hasPassword ? 'تغيير كلمة المرور' : 'إضافة كلمة مرور',
      subtitle: widget.hasPassword
          ? 'أجهزتك الأخرى تخرج من الحساب بعد التغيير.'
          : _codeSent
          ? _codeNotice ?? 'أرسلنا لك رمزًا على واتساب إلى رقمك.'
          : 'طريق آخر للدخول، إن لم يصل الرمز على واتساب.',
      children: [
        if (widget.hasPassword) ...[
          JourneyTextField(
            key: const ValueKey('set-password-current'),
            label: 'كلمة المرور الحالية',
            controller: _current,
            obscureText: true,
            autofillHints: const [AutofillHints.password],
            errorText: _currentError,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AarastV3Field.gap),
        ],
        JourneyTextField(
          key: const ValueKey('set-password-new'),
          label: 'كلمة المرور الجديدة',
          controller: _next,
          obscureText: true,
          autofillHints: const [AutofillHints.newPassword],
          helper: '8 أحرف أو أكثر',
          helperColor: AarastV3Color.textMuted,
          errorText: _nextError,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _submit(),
        ),
        // RA-BE-141: the first password comes with a code to this number.
        if (_codeSent) ...[
          const SizedBox(height: AarastV3Field.gap),
          JourneyTextField(
            key: const ValueKey('set-password-code'),
            label: 'الرمز',
            controller: _code,
            autofocus: true,
            keyboardType: TextInputType.number,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.right,
            inputFormatters: [LatinDigitsFormatter()],
            errorText: _codeError,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _submit(),
          ),
        ],
        if (error != null) ...[
          const SizedBox(height: AarastV3Space.x3),
          JourneyNote(
            text: error,
            icon: LucideIcons.alertCircle,
            color: AarastV3Color.danger,
            soft: AarastV3Color.dangerSoft,
          ),
        ],
        const SizedBox(height: AarastV3Space.x4),
        JourneyButton(
          key: const ValueKey('set-password-save'),
          label: widget.hasPassword || _codeSent
              ? 'حفظ كلمة المرور'
              : context.say('أرسل رمزًا إلى رقمك', 'أرسلي رمزًا إلى رقمك'),
          expand: true,
          large: true,
          loading: _busy,
          onPressed: _submit,
        ),
      ],
    );
  }
}
