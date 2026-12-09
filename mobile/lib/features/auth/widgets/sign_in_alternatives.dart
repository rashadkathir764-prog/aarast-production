import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/l10n/aarast_text.dart';
import '../../../core/diagnostics/app_logger.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/server_reachability.dart';
import '../../../core/utils/app_clock.dart';
import '../data/native_account_provider.dart';
import '../providers/auth_controller.dart';
import '../screens/email_sign_in_screen.dart';
import 'provider_continue_button.dart';

export 'provider_continue_button.dart'
    show
        LastUsedChip,
        LastUsedFrame,
        ProviderContinueButton,
        ProviderLogo,
        providerBrand;

/// D139: the other ways in, under the phone sign-in and its main button:
/// «أو», then «المتابعة باستخدام Google» and, under it on iOS, Apple, as
/// wide buttons in their owners' own terms ([ProviderContinueButton]), then
/// the email as a text link. Only what the server has on and this phone can
/// run is shown ([NativeAccountProvider.visible]); nothing is shown greyed
/// out. One tap on Google or Apple signs in or makes the account.
///
/// Used under the phone form of «تسجيل الدخول», «احفظ خطتك» and a
/// provider's sign-up, so the three say the same thing the same way.
class SignInAlternatives extends StatefulWidget {
  const SignInAlternatives({
    this.options,
    this.lastUsed,
    this.lastUsedFirst = false,
    this.successLocation,
    this.savesKeptPlan = false,
    super.key,
  });

  /// The methods to show; read from the server when null.
  final Future<AccountOptions>? options;

  /// The way this phone last signed in with (`google`, `apple` or `email`):
  /// it carries «آخر دخول».
  final String? lastUsed;

  /// x18 (an expired session): the last-used Google or Apple goes first.
  final bool lastUsedFirst;

  /// Where the person goes once signed in.
  final String? successLocation;

  /// The sign-in saves the plan kept on this phone (D75).
  final bool savesKeptPlan;

  @override
  State<SignInAlternatives> createState() => _SignInAlternativesState();
}

class _SignInAlternativesState extends State<SignInAlternatives> {
  /// The ways the server and this phone allow; null while unknown, and
  /// after a failed read, which shows nothing (the number's way above works
  /// without them).
  AccountOptions? _options;
  bool _reading = false;
  bool _failed = false;
  DateTime? _lastRead;
  ServerReachability? _reachability;
  String? _pending;

  /// The least time between two reads started by the screen being built
  /// again, so typing never turns into a request per key.
  static const _rereadAfter = Duration(seconds: 15);

  @override
  void initState() {
    super.initState();
    // The server's last answer shows at once; its fresh answer replaces it
    // (Rashad, 2026-12-09: Google and the mail came a moment after the
    // page). A failed read still hides them, as before.
    _options = context.read<AuthController>().knownAccountSignInOptions;
    _read(widget.options);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    ServerReachability? reachability;
    try {
      reachability = context.read<ServerReachability>();
    } on ProviderNotFoundException {
      reachability = null;
    }
    if (identical(reachability, _reachability)) return;
    _reachability?.removeListener(_onReachability);
    _reachability = reachability?..addListener(_onReachability);
  }

  @override
  void didUpdateWidget(SignInAlternatives oldWidget) {
    super.didUpdateWidget(oldWidget);
    final last = _lastRead;
    if (_failed &&
        !_reading &&
        (last == null || appNow().difference(last) >= _rereadAfter)) {
      _read(null);
    }
  }

  @override
  void dispose() {
    _reachability?.removeListener(_onReachability);
    super.dispose();
  }

  /// The connection came back: a list that could not be read is read again.
  void _onReachability() {
    if (_failed && !_reading && _reachability?.reachable == true) _read(null);
  }

  Future<void> _read(Future<AccountOptions>? given) async {
    _reading = true;
    _lastRead = appNow();
    try {
      final options =
          await (given ??
              context.read<AuthController>().accountSignInOptions());
      if (!mounted) return;
      setState(() {
        _options = options;
        _failed = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      // A secondary way in: its failure is logged, not shown (the number's
      // way works without it), and it is read again later.
      appLogEvent(
        'SIGN_IN_METHODS_LOAD_FAILED',
        category: AppLogCategory.auth,
        level: AppLogLevel.warning,
        reason: error is ApiException
            ? (error.transportCause?.name ??
                  error.serverCode ??
                  'http_${error.statusCode}')
            : error.runtimeType.toString(),
        source: 'SignInAlternatives.read',
      );
      setState(() {
        _options = null;
        _failed = true;
      });
    } finally {
      _reading = false;
    }
  }

  Future<void> _signIn(String provider) async {
    final auth = context.read<AuthController>();
    if (auth.isSubmitting) return;
    // The keyboard goes before Google's or Apple's window covers the page:
    // closed under it, Android never told the page it had gone.
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _pending = provider);
    await auth.signInWithAccountProvider(
      provider,
      successLocation: widget.successLocation,
      savesKeptPlan: widget.savesKeptPlan,
    );
    if (mounted) setState(() => _pending = null);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    // Loading, or a list that could not be read, shows nothing: the phone
    // sign-in above works meanwhile.
    final options = _options;
    if (options == null) return const SizedBox.shrink();
    // Google, then Apple (iOS); after an expired session the way it signed
    // in with goes first.
    final lastUsed = widget.lastUsed;
    final first = widget.lastUsedFirst ? lastUsed : null;
    final allowed = [if (options.google) 'google', if (options.apple) 'apple'];
    final ways = [
      ...allowed.where((way) => way == first),
      ...allowed.where((way) => way != first),
    ];
    final emailLink = options.email;
    if (ways.isEmpty && !emailLink) return const SizedBox.shrink();
    return Column(
      key: const ValueKey('sign-in-alternatives'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AarastV3Space.x5),
        const _OrDivider(),
        for (final way in ways) ...[
          const SizedBox(height: AarastV3Space.x3),
          ProviderContinueButton(
            provider: way,
            lastUsed: way == lastUsed,
            busy: auth.isSubmitting && _pending == way,
            onTap: auth.isSubmitting ? null : () => _signIn(way),
          ),
        ],
        if (emailLink) ...[
          const SizedBox(height: AarastV3Space.x2),
          Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: JourneyTextAction(
                    key: const ValueKey('sign-in-email'),
                    label: context.text.signInWithEmail,
                    color: context.accent.primaryDark,
                    onPressed: auth.isSubmitting
                        ? null
                        : () => openEmailSignIn(
                            context,
                            successLocation: widget.successLocation,
                            savesKeptPlan: widget.savesKeptPlan,
                          ),
                  ),
                ),
                if (lastUsed == 'email') const LastUsedChip(),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// The sign-in screens' error note. For a Google address that already has
/// an account made with email (`AUTH_LINK_FROM_EMAIL`) it carries the way
/// out under the words: «الدخول بالبريد», with that address filled in.
class SignInErrorNote extends StatelessWidget {
  const SignInErrorNote({
    required this.message,
    this.icon = LucideIcons.alertCircle,
    this.successLocation,
    this.savesKeptPlan = false,
    super.key,
  });

  final String message;
  final IconData icon;
  final String? successLocation;
  final bool savesKeptPlan;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final note = JourneyNote(
      key: const ValueKey('sign-in-error'),
      text: message,
      icon: icon,
      color: AarastV3Color.danger,
      soft: AarastV3Color.dangerSoft,
    );
    if (!auth.mustSignInByEmail) return note;
    final email = auth.linkFromEmail;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        note,
        const SizedBox(height: AarastV3Space.x2),
        JourneyButton.outline(
          key: const ValueKey('sign-in-by-email-instead'),
          label: context.text.authLinkFromEmailAction,
          icon: LucideIcons.mail,
          expand: true,
          onPressed: () {
            auth.clearError();
            openEmailSignIn(
              context,
              email: email,
              successLocation: successLocation,
              savesKeptPlan: savesKeptPlan,
            );
          },
        ),
      ],
    );
  }
}

/// Opens the email code screen over the current one, in its colour.
Future<void> openEmailSignIn(
  BuildContext context, {
  String? email,
  String? successLocation,
  bool savesKeptPlan = false,
}) {
  final profile = context.journeyProfile;
  context.read<AuthController>().clearError();
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => JourneyProfileScope(
        profile: profile,
        child: EmailSignInScreen(
          initialEmail: email,
          successLocation: successLocation,
          savesKeptPlan: savesKeptPlan,
        ),
      ),
    ),
  );
}

/// «أو» between the phone sign-in and the other ways in.
class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    const rule = Expanded(
      child: Divider(height: AarastV3Size.line, color: AarastV3Color.line),
    );
    return Row(
      children: [
        rule,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AarastV3Space.x3),
          child: Text(
            context.text.signInOr,
            style: JourneyType.of(
              JourneyType.small,
              color: AarastV3Color.textMuted,
            ),
          ),
        ),
        rule,
      ],
    );
  }
}
