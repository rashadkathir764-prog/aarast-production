import 'package:flutter/material.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/l10n/aarast_text.dart';
import 'auth_wedding_widgets.dart' show AuthObscureToggle;

/// D194: the password an account is made with, on every sign-up screen
/// (a groom or bride, a provider). The account is signed in to with the
/// number and this password; the WhatsApp code proves the number once.
/// Hidden until the eye shows it, so it is checked without a second field.
class SignUpPasswordField extends StatefulWidget {
  const SignUpPasswordField({
    required this.controller,
    required this.errorText,
    required this.onChanged,
    required this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final String? errorText;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;

  @override
  State<SignUpPasswordField> createState() => _SignUpPasswordFieldState();
}

class _SignUpPasswordFieldState extends State<SignUpPasswordField> {
  bool _obscured = true;

  @override
  Widget build(BuildContext context) {
    return JourneyTextField(
      label: aarastText.signUpPasswordLabel,
      controller: widget.controller,
      obscureText: _obscured,
      textInputAction: TextInputAction.done,
      autofillHints: const [AutofillHints.newPassword],
      helper: widget.errorText == null
          ? aarastText.signUpPasswordHelp(context.gender)
          : null,
      helperColor: AarastV3Color.textMuted,
      errorText: widget.errorText,
      trailing: AuthObscureToggle(
        obscured: _obscured,
        onPressed: () => setState(() => _obscured = !_obscured),
      ),
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
    );
  }
}
