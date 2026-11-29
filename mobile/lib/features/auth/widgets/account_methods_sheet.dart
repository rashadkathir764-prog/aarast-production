import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/l10n/aarast_text.dart';
import '../../../core/network/api_client.dart'
    show ApiException, aarastBackendConnectionErrorMessage;
import '../../../core/phone/phone_number_utils.dart';
import '../../../core/widgets/aarast_loading_state.dart';
import '../../../core/widgets/aarast_toast.dart';
import '../data/native_account_provider.dart';
import '../models/account_methods.dart';
import '../providers/auth_controller.dart';
import 'account_code_form.dart';
import 'account_confirm_step.dart';
import 'sign_in_alternatives.dart' show ProviderLogo, providerBrand;

/// «حسابي ← طرق الدخول» (D139 (5)): the ways in tied to the account, each
/// tied or untied here. With a number on the account, every change asks for
/// a WhatsApp code to it first; the last way in is never untied (the server
/// refuses, `ACCOUNT_LAST_METHOD`, and the sheet says why).
Future<void> showAccountMethods(BuildContext context) {
  final auth = context.read<AuthController>()..clearError();
  return showJourneySheet<void>(
    context: context,
    builder: (_) => ChangeNotifierProvider.value(
      value: auth,
      child: const _AccountMethodsSheet(),
    ),
  );
}

/// Ties a first number to an account that has none, by a WhatsApp code to
/// it. [reason] says why it is asked now (an action needs a number:
/// `PHONE_REQUIRED`). True once the number is tied.
Future<bool> showLinkPhoneSheet(BuildContext context, {String? reason}) async {
  final auth = context.read<AuthController>()..clearError();
  final linked = await showJourneySheet<bool>(
    context: context,
    builder: (sheetContext) => ChangeNotifierProvider.value(
      value: auth,
      child: Builder(
        builder: (context) => JourneySheetBody(
          title: context.text.phoneLinkTitle,
          subtitle: reason ?? context.text.phoneLinkHelp,
          children: [
            _LinkPhoneForm(
              onLinked: () {
                AarastToast.showSuccess(
                  sheetContext,
                  context.text.phoneLinkedToast,
                );
                Navigator.of(sheetContext).pop(true);
              },
            ),
          ],
        ),
      ),
    ),
  );
  return linked == true;
}

/// A first number by its WhatsApp code. Asked to confirm the account
/// first (`ACCOUNT_SIGN_IN_AGAIN`), it confirms in place and sends the same
/// number or code again ([AccountConfirmation]).
class _LinkPhoneForm extends StatefulWidget {
  const _LinkPhoneForm({required this.onLinked, this.back});

  final VoidCallback onLinked;

  /// The sheet's way back to its list: out of sight with the form while the
  /// account is confirmed, whose step has its own way back.
  final Widget? back;

  @override
  State<_LinkPhoneForm> createState() => _LinkPhoneFormState();
}

class _LinkPhoneFormState extends State<_LinkPhoneForm>
    with AccountConfirmation<_LinkPhoneForm> {
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    return confirmable(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (auth.errorMessage case final message?) _ErrorNote(message),
          AccountCodeForm(
            busy: auth.isSubmitting,
            phone: true,
            requestCode: (phone) => withConfirmation(
              () => auth.requestFirstPhoneCode(phone),
              failed: (sent) => sent == null,
            ),
            verify: (phone, code) async {
              final linked = await withConfirmation(
                () => auth.linkFirstPhone(phone, code),
                failed: (linked) => !linked,
              );
              if (linked) widget.onLinked();
            },
          ),
          ?widget.back,
        ],
      ),
    );
  }
}

enum _Step { list, confirmUnlink, proof, email, addPhone }

class _AccountMethodsSheet extends StatefulWidget {
  const _AccountMethodsSheet();

  @override
  State<_AccountMethodsSheet> createState() => _AccountMethodsSheetState();
}

/// What the sheet read: the account's ways in and what this phone offers,
/// or why they could not be read.
typedef _Loaded = ({
  LinkedAccountMethods? linked,
  AccountOptions? options,
  String? failure,
  bool offline,
});

class _AccountMethodsSheetState extends State<_AccountMethodsSheet>
    with AccountConfirmation<_AccountMethodsSheet> {
  late Future<_Loaded> _load = _read();
  _Step _step = _Step.list;

  /// The change being made: (`link` or `unlink`, the method).
  (String, String)? _pending;

  /// The code to the account's number, once typed.
  String? _phoneCode;

  Future<_Loaded> _read() async {
    final auth = context.read<AuthController>();
    final LinkedAccountMethods linked;
    try {
      linked = await auth.loadLinkedMethods();
    } on ApiException catch (error) {
      return (
        linked: null,
        options: null,
        failure: error.message,
        offline: error.isNetworkFailure,
      );
    } on Object {
      return (
        linked: null,
        options: null,
        failure: aarastBackendConnectionErrorMessage,
        offline: false,
      );
    }
    AccountOptions? options;
    try {
      options = await auth.accountSignInOptions();
    } on Object {
      // Without the list only what is tied shows; tying waits for it.
      options = null;
    }
    return (linked: linked, options: options, failure: null, offline: false);
  }

  void _go(_Step step) {
    context.read<AuthController>().clearError();
    setState(() {
      _step = step;
    });
  }

  void _reload() {
    setState(() {
      _step = _Step.list;
      _pending = null;
      _phoneCode = null;
      _load = _read();
    });
  }

  /// A change chosen on a row: untying asks first; then, with a number on
  /// the account, the code to it; then the change itself.
  void _start(LinkedAccountMethods linked, String action, String method) {
    _pending = (action, method);
    _phoneCode = null;
    if (action == 'unlink') {
      _go(_Step.confirmUnlink);
    } else if (linked.phone != null) {
      _go(_Step.proof);
    } else {
      _carryOut(linked);
    }
  }

  void _afterConfirm(LinkedAccountMethods linked) {
    if (linked.phone != null) {
      _go(_Step.proof);
    } else {
      _carryOut(linked);
    }
  }

  Future<void> _carryOut(LinkedAccountMethods linked) async {
    final pending = _pending;
    if (pending == null) return;
    final auth = context.read<AuthController>();
    final (action, method) = pending;
    if (action == 'link' && method == 'email') {
      _go(_Step.email);
      return;
    }
    final phoneCode = _phoneCode;
    final done = await withConfirmation(
      () => action == 'unlink'
          ? auth.removeAccountMethod(method, phoneCode: phoneCode)
          : auth.linkAccountProvider(method, phoneCode: phoneCode),
      failed: (done) => !done,
    );
    if (!mounted) return;
    if (done) {
      _finished(action);
    } else if (auth.errorMessage != null) {
      // The code or the change was refused: said on the list, where the
      // person chooses again.
      setState(() => _step = _Step.list);
    }
  }

  void _finished(String action) {
    AarastToast.showSuccess(
      context,
      action == 'unlink'
          ? context.text.methodUnlinkedToast
          : context.text.methodLinkedToast,
    );
    _reload();
  }

  String _methodName(String method) => switch (method) {
    'email' => context.text.methodEmail,
    'phone' => context.text.methodPhone,
    _ => providerBrand(method),
  };

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final text = context.text;
    return FutureBuilder<_Loaded>(
      future: _load,
      builder: (context, snapshot) {
        final loaded = snapshot.data;
        final linked = loaded?.linked;
        final options = loaded?.options;
        final loading = snapshot.connectionState != ConnectionState.done;
        return JourneySheetBody(
          title: switch (_step) {
            _Step.proof => text.proofTitle,
            _Step.email => text.emailLinkTitle,
            _Step.addPhone => text.phoneLinkTitle,
            _Step.confirmUnlink => text.unlinkTitle(
              _methodName(_pending?.$2 ?? ''),
            ),
            _Step.list => text.methodsTitle,
          },
          subtitle: switch (_step) {
            _Step.list when linked != null => text.methodsHelp(context.gender),
            _Step.proof => text.proofHelp(
              PhoneNumberUtils.directionalDisplay(linked?.phone ?? '') ??
                  linked?.phone ??
                  '',
            ),
            _Step.confirmUnlink => text.unlinkBody(context.gender),
            _Step.addPhone => text.phoneLinkHelp,
            _ => null,
          },
          children: [
            if (loading)
              const Padding(
                padding: EdgeInsets.all(AarastV3Space.x6),
                child: Center(child: AarastInlineSpinner()),
              )
            else if (linked == null)
              ..._failed(loaded)
            else
              confirmable(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: _body(auth, linked, options),
                ),
              ),
          ],
        );
      },
    );
  }

  List<Widget> _failed(_Loaded? loaded) => [
    JourneyNote(
      key: const ValueKey('account-methods-failed'),
      text: context.text.methodsLoadFailed(
        loaded?.failure ?? aarastBackendConnectionErrorMessage,
      ),
      icon: loaded?.offline == true
          ? LucideIcons.wifiOff
          : LucideIcons.alertCircle,
      tone: JourneyNoteTone.paper,
    ),
    Center(
      child: JourneyTextAction(
        label: context.text.signInRetry(context.gender),
        color: context.accent.primaryDark,
        onPressed: _reload,
      ),
    ),
  ];

  List<Widget> _body(
    AuthController auth,
    LinkedAccountMethods linked,
    AccountOptions? options,
  ) {
    final error = auth.errorMessage;
    final back = Center(
      child: JourneyTextAction(
        label: context.text.signInBack,
        onPressed: auth.isSubmitting ? null : () => _go(_Step.list),
      ),
    );
    switch (_step) {
      case _Step.confirmUnlink:
        return [
          JourneyButton(
            key: const ValueKey('account-method-unlink-confirm'),
            label: context.text.unlinkConfirm,
            background: AarastV3Color.danger,
            expand: true,
            loading: auth.isSubmitting,
            onPressed: auth.isSubmitting ? null : () => _afterConfirm(linked),
          ),
          back,
        ];
      case _Step.proof:
        return [
          if (error != null) _ErrorNote(error),
          AccountCodeForm(
            key: const ValueKey('account-method-proof'),
            busy: auth.isSubmitting,
            phone: true,
            fixedDestination: linked.phone,
            requestCode: (_) async {
              final sent = await withConfirmation(
                auth.requestAccountMethodProof,
                failed: (sent) => sent == null,
              );
              return sent == null
                  ? null
                  : sent.isDeliveryConfirmed || sent.isLocalDev;
            },
            verify: (_, code) async {
              _phoneCode = code;
              await _carryOut(linked);
            },
          ),
          back,
        ];
      case _Step.email:
        return [
          if (error != null) _ErrorNote(error),
          AccountCodeForm(
            key: const ValueKey('account-method-email'),
            busy: auth.isSubmitting,
            requestCode: (email) => withConfirmation(
              () => auth.requestAccountEmailCode(email, link: true),
              failed: (sent) => sent == null,
            ),
            verify: (email, code) async {
              final phoneCode = _phoneCode;
              final done = await withConfirmation(
                () => auth.linkAccountEmail(email, code, phoneCode: phoneCode),
                failed: (done) => !done,
              );
              if (mounted && done) _finished('link');
            },
          ),
          back,
        ];
      case _Step.addPhone:
        return [
          _LinkPhoneForm(
            onLinked: () {
              AarastToast.showSuccess(context, context.text.phoneLinkedToast);
              _reload();
            },
            back: back,
          ),
        ];
      case _Step.list:
        return [
          if (error != null) _ErrorNote(error),
          _MethodRow(
            key: const ValueKey('account-method-phone'),
            mark: const _IconMark(LucideIcons.smartphone),
            title: context.text.methodPhone,
            state: linked.phone == null
                ? context.text.methodNotLinked
                : PhoneNumberUtils.directionalDisplay(linked.phone!) ??
                      linked.phone!,
            action: linked.phone == null ? context.text.methodAddPhone : null,
            onAction: auth.isSubmitting ? null : () => _go(_Step.addPhone),
          ),
          for (final method in const ['google', 'apple', 'email'])
            if (linked.has(method) || _canTie(options, method))
              _MethodRow(
                key: ValueKey('account-method-$method'),
                mark: method == 'email'
                    ? const _IconMark(LucideIcons.mail)
                    : SizedBox(
                        width: AarastV3Size.mark,
                        child: Center(child: ProviderLogo(provider: method)),
                      ),
                title: _methodName(method),
                state: !linked.has(method)
                    ? context.text.methodNotLinked
                    : method == 'email'
                    ? linked.email!
                    : context.text.methodLinked,
                action: linked.has(method)
                    ? context.text.methodUnlink
                    : context.text.methodLink,
                onAction: auth.isSubmitting
                    ? null
                    : () => _start(
                        linked,
                        linked.has(method) ? 'unlink' : 'link',
                        method,
                      ),
              ),
        ];
    }
  }

  /// A way not tied yet shows only where it can be tied: the server has it
  /// on and this phone can run it (D139: never shown greyed out).
  static bool _canTie(AccountOptions? options, String method) =>
      switch (method) {
        'google' => options?.google == true,
        'apple' => options?.apple == true,
        'email' => options?.email == true,
        _ => false,
      };
}

class _ErrorNote extends StatelessWidget {
  const _ErrorNote(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AarastV3Space.x3),
      child: JourneyNote(
        key: const ValueKey('account-methods-error'),
        text: message,
        icon: LucideIcons.alertCircle,
        color: AarastV3Color.danger,
        soft: AarastV3Color.dangerSoft,
      ),
    );
  }
}

class _IconMark extends StatelessWidget {
  const _IconMark(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return JourneyIconTile(
      icon: icon,
      color: context.accent.primary,
      soft: context.accent.primarySoft,
      radius: AarastV3Radius.control,
    );
  }
}

/// One way in: its mark, its name, what is tied (the number, the address,
/// «مربوط») or «غير مربوط», and the one thing to do with it.
class _MethodRow extends StatelessWidget {
  const _MethodRow({
    required this.mark,
    required this.title,
    required this.state,
    required this.action,
    required this.onAction,
    super.key,
  });

  final Widget mark;
  final String title;
  final String state;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final action = this.action;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AarastV3Size.row),
      child: Row(
        children: [
          mark,
          const SizedBox(width: AarastV3Space.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: JourneyType.of(
                    JourneyType.lead,
                    weight: JourneyType.bold,
                  ),
                ),
                Text(
                  state,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: JourneyType.of(
                    JourneyType.small,
                    color: AarastV3Color.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (action != null)
            JourneyTextAction(
              label: action,
              color: context.accent.primaryDark,
              onPressed: onAction,
            ),
        ],
      ),
    );
  }
}
