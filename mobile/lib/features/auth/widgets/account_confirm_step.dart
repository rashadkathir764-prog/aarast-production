import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/l10n/aarast_text.dart';
import '../../../core/widgets/aarast_loading_state.dart';
import '../data/native_account_provider.dart';
import '../models/account_methods.dart';
import '../providers/auth_controller.dart';
import 'account_code_form.dart';
import 'provider_continue_button.dart' show ProviderContinueButton;

/// D139 (5): a change to the ways in that the server refused because it
/// wants to know the account is its holder's (`ACCOUNT_SIGN_IN_AGAIN`, an
/// account without a number whose session is not recent). The person
/// confirms it in place, with one of the account's own ways in that this
/// phone runs (`POST /api/v1/auth/methods/confirm`), and the change is sent
/// again by itself with what was typed. No sign-out, no new session, nothing
/// on the phone wiped.
mixin AccountConfirmation<T extends StatefulWidget> on State<T> {
  Completer<bool>? _confirming;

  /// The confirmation step stands in for the sheet's content.
  bool get confirming => _confirming != null;

  /// Runs [action]; when the server asks for the confirmation, shows it and,
  /// once confirmed, runs [action] again. [failed] reads a result as a
  /// refusal. Going back from the step returns the refused result.
  Future<R> withConfirmation<R>(
    Future<R> Function() action, {
    required bool Function(R result) failed,
  }) async {
    var result = await action();
    while (failed(result) &&
        mounted &&
        context.read<AuthController>().needsAccountConfirmation) {
      final waiting = Completer<bool>();
      setState(() => _confirming = waiting);
      final confirmed = await waiting.future;
      if (mounted) setState(() => _confirming = null);
      if (!confirmed || !mounted) return result;
      result = await action();
    }
    return result;
  }

  /// [child] (kept as typed, out of sight) or, while confirming, the step.
  Widget confirmable(Widget child) {
    final waiting = _confirming;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Offstage(
          offstage: waiting != null,
          child: TickerMode(enabled: waiting == null, child: child),
        ),
        if (waiting != null)
          AccountConfirmStep(
            onDone: (confirmed) {
              if (!waiting.isCompleted) waiting.complete(confirmed);
            },
          ),
      ],
    );
  }
}

/// «تأكيد الحساب»: the account's own ways in that this phone runs (the
/// sign-in's rule, [NativeAccountProvider.visible]): Google's and Apple's
/// round marks, and «رمز إلى بريدك», a code to the account's email.
class AccountConfirmStep extends StatefulWidget {
  const AccountConfirmStep({required this.onDone, super.key});

  /// True once confirmed; false when the person went back.
  final ValueChanged<bool> onDone;

  @override
  State<AccountConfirmStep> createState() => _AccountConfirmStepState();
}

typedef _Ways = ({LinkedAccountMethods? linked, AccountOptions? options});

class _AccountConfirmStepState extends State<AccountConfirmStep> {
  late final Future<_Ways> _ways = _read();
  bool _byEmail = false;
  String? _pending;

  Future<_Ways> _read() async {
    final auth = context.read<AuthController>();
    try {
      final linked = await auth.loadLinkedMethods();
      final options = await auth.accountSignInOptions();
      return (linked: linked, options: options);
    } on Object {
      return (linked: null, options: null);
    }
  }

  Future<void> _withProvider(String provider) async {
    final auth = context.read<AuthController>();
    if (auth.isSubmitting) return;
    setState(() => _pending = provider);
    final confirmed = await auth.confirmAccountWithProvider(provider);
    if (!mounted) return;
    setState(() => _pending = null);
    if (confirmed) widget.onDone(true);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final text = context.text;
    return FutureBuilder<_Ways>(
      future: _ways,
      builder: (context, snapshot) {
        final ways = snapshot.data;
        final linked = ways?.linked;
        final options = ways?.options;
        final marks = [
          if (linked?.google == true && options?.google == true) 'google',
          if (linked?.apple == true && options?.apple == true) 'apple',
        ];
        final email = options?.email == true ? linked?.email : null;
        final error = auth.needsAccountConfirmation ? null : auth.errorMessage;
        return Column(
          key: const ValueKey('account-confirm-step'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text.accountConfirmTitle,
              style: JourneyType.of(JourneyType.lead, weight: JourneyType.bold),
            ),
            const SizedBox(height: AarastV3Space.x1),
            Text(
              text.accountConfirmHelp(context.gender),
              style: JourneyType.of(
                JourneyType.body,
                color: AarastV3Color.textMuted,
              ),
            ),
            const SizedBox(height: AarastV3Space.x4),
            if (error != null) ...[
              JourneyNote(
                key: const ValueKey('account-confirm-error'),
                text: error,
                icon: LucideIcons.alertCircle,
                color: AarastV3Color.danger,
                soft: AarastV3Color.dangerSoft,
              ),
              const SizedBox(height: AarastV3Space.x3),
            ],
            if (ways == null)
              const Center(child: AarastInlineSpinner())
            else if (marks.isEmpty && email == null)
              JourneyNote(
                key: const ValueKey('account-confirm-none'),
                text: text.accountConfirmNoWay(context.gender),
                icon: LucideIcons.info,
                tone: JourneyNoteTone.paper,
              )
            else if (_byEmail && email != null)
              AccountCodeForm(
                key: const ValueKey('account-confirm-email'),
                busy: auth.isSubmitting,
                fixedDestination: email,
                requestCode: (address) => auth.requestAccountEmailCode(address),
                verify: (address, code) async {
                  final confirmed = await auth.confirmAccountByEmail(
                    address,
                    code,
                  );
                  if (mounted && confirmed) widget.onDone(true);
                },
              )
            else ...[
              for (final (index, provider) in marks.indexed) ...[
                if (index > 0) const SizedBox(height: AarastV3Space.x3),
                ProviderContinueButton(
                  provider: provider,
                  markKey: ValueKey('account-confirm-$provider'),
                  busy: auth.isSubmitting && _pending == provider,
                  onTap: auth.isSubmitting
                      ? null
                      : () => _withProvider(provider),
                ),
              ],
              if (email != null) ...[
                const SizedBox(height: AarastV3Space.x2),
                Center(
                  child: JourneyTextAction(
                    key: const ValueKey('account-confirm-by-email'),
                    label: text.accountConfirmByEmail,
                    icon: LucideIcons.mail,
                    color: context.accent.primaryDark,
                    onPressed: auth.isSubmitting
                        ? null
                        : () {
                            auth.clearError();
                            setState(() => _byEmail = true);
                          },
                  ),
                ),
              ],
            ],
            Center(
              child: JourneyTextAction(
                key: const ValueKey('account-confirm-back'),
                label: text.signInBack,
                onPressed: auth.isSubmitting
                    ? null
                    : () {
                        auth.clearError();
                        widget.onDone(false);
                      },
              ),
            ),
          ],
        );
      },
    );
  }
}
