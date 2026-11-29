import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/l10n/aarast_text.dart';
import '../../../core/phone/phone_number_utils.dart';
import '../../../core/phone/yemeni_phone_normalizer.dart';

/// A six-digit code to an email address or a WhatsApp number, then the code:
/// the email sign-in (D139), tying an email or a first number to an account,
/// and the proof to the account's own number in «طرق الدخول».
///
/// [requestCode] answers true when the code was taken for delivery, false
/// when that is not known (it may still arrive), and null when it was not
/// sent (the screen says why).
class AccountCodeForm extends StatefulWidget {
  const AccountCodeForm({
    required this.busy,
    required this.requestCode,
    required this.verify,
    this.phone = false,
    this.initialValue,
    this.fixedDestination,
    super.key,
  });

  final bool busy;

  /// A WhatsApp number (the phone field) rather than an email address.
  final bool phone;

  /// What the field starts with (Google's address after
  /// `AUTH_LINK_FROM_EMAIL`).
  final String? initialValue;

  /// The code goes to this, which is not typed nor changed (the account's own
  /// number in «طرق الدخول»).
  final String? fixedDestination;

  final Future<bool?> Function(String destination) requestCode;
  final Future<void> Function(String destination, String code) verify;

  @override
  State<AccountCodeForm> createState() => _AccountCodeFormState();
}

class _AccountCodeFormState extends State<AccountCodeForm> {
  late final _identifier = TextEditingController(
    text: widget.initialValue?.trim() ?? '',
  );
  final _code = TextEditingController();
  String? _destination;
  String? _inputError;
  bool _uncertain = false;

  static final _emailShape = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final _sixDigits = RegExp(r'^\d{6}$');

  @override
  void dispose() {
    _identifier.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _request() async {
    if (widget.busy) return;
    final value = widget.fixedDestination ?? _identifier.text.trim();
    final error = widget.fixedDestination != null
        ? null
        : widget.phone
        ? yemeniPhoneInputError(value)
        : _emailShape.hasMatch(value)
        ? null
        : context.text.emailInvalid(context.gender);
    setState(() => _inputError = error);
    if (error != null) return;
    final accepted = await widget.requestCode(value);
    if (!mounted || accepted == null) return;
    setState(() {
      _destination = value;
      _uncertain = !accepted;
      _code.clear();
    });
  }

  Future<void> _verify() async {
    final destination = _destination;
    if (widget.busy || destination == null) return;
    final digits = PhoneNumberUtils.toAsciiDigits(_code.text).trim();
    if (!_sixDigits.hasMatch(digits)) {
      setState(() => _inputError = context.text.codeLength);
      return;
    }
    setState(() => _inputError = null);
    await widget.verify(destination, digits);
  }

  void _change() {
    setState(() {
      _destination = null;
      _inputError = null;
      _code.clear();
    });
  }

  String _shown(String destination) => widget.phone
      ? PhoneNumberUtils.directionalDisplay(destination) ?? destination
      : destination;

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final gender = context.gender;
    final destination = _destination;
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (destination == null && widget.fixedDestination == null)
            if (widget.phone)
              JourneyPhoneField(
                key: const ValueKey('account-code-phone'),
                controller: _identifier,
                errorText: _inputError,
                enabled: !widget.busy,
                onSubmitted: (_) => _request(),
              )
            else
              JourneyTextField(
                key: const ValueKey('account-code-email'),
                label: text.emailFieldLabel,
                controller: _identifier,
                keyboardType: TextInputType.emailAddress,
                textDirection: TextDirection.ltr,
                autofillHints: const [AutofillHints.email],
                maxLength: 254,
                enabled: !widget.busy,
                errorText: _inputError,
                onSubmitted: (_) => _request(),
              ),
          if (destination != null) ...[
            JourneyNote(
              key: const ValueKey('account-code-sent'),
              text: _uncertain
                  ? widget.phone
                        ? text.phoneCodeUncertain(gender)
                        : text.emailCodeUncertain(gender)
                  : widget.phone
                  ? text.phoneCodeSent(_shown(destination))
                  : text.emailCodeSent(destination),
              icon: widget.phone ? LucideIcons.messageCircle : LucideIcons.mail,
              tone: JourneyNoteTone.paper,
            ),
            const SizedBox(height: AarastV3Space.x3),
            JourneyTextField(
              key: const ValueKey('account-code-field'),
              label: text.codeFieldLabel,
              controller: _code,
              keyboardType: TextInputType.number,
              textDirection: TextDirection.ltr,
              autofillHints: const [AutofillHints.oneTimeCode],
              maxLength: 6,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩۰-۹]')),
              ],
              enabled: !widget.busy,
              errorText: _inputError,
              onSubmitted: (_) => _verify(),
            ),
          ],
          const SizedBox(height: AarastV3Space.x3),
          JourneyButton(
            key: const ValueKey('account-code-submit'),
            label: destination == null
                ? text.codeSend(gender)
                : text.codeConfirm,
            expand: true,
            loading: widget.busy,
            onPressed: widget.busy
                ? null
                : destination == null
                ? _request
                : _verify,
          ),
          if (destination != null)
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AarastV3Space.x2,
              children: [
                JourneyTextAction(
                  key: const ValueKey('account-code-resend'),
                  label: text.codeResend(gender),
                  color: context.accent.primaryDark,
                  onPressed: widget.busy ? null : _request,
                ),
                if (widget.fixedDestination == null)
                  JourneyTextAction(
                    label: widget.phone ? text.phoneChange : text.emailChange,
                    onPressed: widget.busy ? null : _change,
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
