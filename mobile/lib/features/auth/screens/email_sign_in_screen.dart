import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/l10n/aarast_text.dart';
import '../../../core/widgets/aarast_ui.dart' show AarastScreenFrame;
import '../providers/auth_controller.dart';
import '../widgets/account_code_form.dart';

/// D139 «الدخول بالبريد الإلكتروني»: an address, then a six-digit code to it,
/// which signs in to its account or makes one. Opened from the link under
/// the phone sign-in, or with Google's address filled in when that address
/// already has an account made with email (`AUTH_LINK_FROM_EMAIL`). Once in,
/// the app takes the person where the sign-in was heading, as after any
/// sign-in.
class EmailSignInScreen extends StatelessWidget {
  const EmailSignInScreen({
    this.initialEmail,
    this.successLocation,
    this.savesKeptPlan = false,
    super.key,
  });

  final String? initialEmail;
  final String? successLocation;
  final bool savesKeptPlan;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final error = auth.errorMessage;
    void back() {
      auth.clearError();
      Navigator.of(context).maybePop();
    }

    return AarastScreenFrame(
      backgroundColor: AarastV3Color.canvas,
      resizeToAvoidBottomInset: true,
      child: JourneyPage(
        children: [
          JourneyStepBar(onBack: back),
          JourneyEntryQuestion(
            question: context.text.signInWithEmail,
            help: context.text.emailSignInHelp(context.gender),
          ),
          const SizedBox(height: AarastV3Space.x5),
          if (error != null) ...[
            JourneyNote(
              key: const ValueKey('email-sign-in-error'),
              text: error,
              icon: auth.failedOffline
                  ? LucideIcons.wifiOff
                  : LucideIcons.alertCircle,
              color: AarastV3Color.danger,
              soft: AarastV3Color.dangerSoft,
            ),
            const SizedBox(height: AarastV3Space.x3),
          ],
          AccountCodeForm(
            busy: auth.isSubmitting,
            initialValue: initialEmail,
            requestCode: (email) => auth.requestAccountEmailCode(email),
            verify: (email, code) async {
              await auth.signInWithAccountEmail(
                email,
                code,
                successLocation: successLocation,
                savesKeptPlan: savesKeptPlan,
              );
            },
          ),
        ],
      ),
    );
  }
}
