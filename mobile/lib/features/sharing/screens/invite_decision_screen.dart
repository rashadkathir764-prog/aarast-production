import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/l10n/aarast_text.dart';
import '../../../core/network/api_client.dart'
    show adminAppPasswordRequiredMessage;
import '../../../core/phone/phone_number_utils.dart';
import '../../../core/push/push_notifications_controller.dart'
    show PushPermissionReason;
import '../../../core/push/push_permission_moment.dart';
import '../../../core/phone/yemeni_phone_normalizer.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/routing/pop_or_go.dart';
import '../../../core/utils/arabic_date_formatter.dart';
import '../../../core/utils/facts_line.dart';
import '../../../core/widgets/aarast_otp_field.dart';
import '../../../core/widgets/aarast_toast.dart';
import '../../../core/widgets/aarast_ui.dart';
import '../../account_contexts/account_contexts_api.dart'
    show AccountContextController;
import '../../auth/auth_api.dart' show AuthController, AuthStatus;
import '../models/participant_access.dart';
import '../models/shared_member.dart';
import '../providers/sharing_provider.dart';
import '../utils/ask_on_whatsapp.dart';

part 'invite_decision_screen.cards.dart';

enum _InviteStep { phone, code, closed, invite }

/// Why the closed step shows: the number does not open the link, or an
/// in-app notice was opened with no one signed in.
enum _ClosedReason { notForThisNumber, signInFirst }

/// The message that asks the plan's owner for a new invite, when this one
/// does not open with the proven number.
const _askNewInviteMessage =
    'مرحبًا، دعوة اعّرست لم تُفتح معي. هل ترسلون لي دعوة جديدة على رقمي؟';

/// The private token a WhatsApp link carries; anything else in the route is
/// an invite's id, from the in-app notice (`/invites/<inviteId>`).
final _privateInviteToken = RegExp(r'^[A-Za-z0-9_-]{43}$');

/// An invite link opens on the phone it was sent to (D75). The number (and,
/// for a first visit, a name; no password) is proven with a WhatsApp code,
/// and only then the invite shows who asks, the role and what each section
/// allows. Joining or refusing is always an explicit press; nothing about
/// the plan shows before the code. A link that does not open with that
/// number (ended, cancelled, refused, replaced by a newer link, or sent to
/// another number; the server keeps them apart from no one) says so before
/// any code is sent, and offers to ask for a new one.
///
/// The in-app notice carries the invite's id instead of the private token
/// (J2-02): the signed-in invitee sees the invite straight away, read with
/// the session; with no one signed in it asks to sign in and comes back.
///
/// An account without a number (Google, Apple) reads a private link with
/// its own session too (NEW-942): the number is linked to it, never signed
/// in as a second account.
class InviteDecisionScreen extends StatefulWidget {
  const InviteDecisionScreen({required this.token, super.key});

  /// The private token of a link, or an invite's id from a notice.
  final String token;

  @override
  State<InviteDecisionScreen> createState() => _InviteDecisionScreenState();
}

class _InviteDecisionScreenState extends State<InviteDecisionScreen> {
  static const _otpLength = 6;
  static const _otpPurpose = 'LOGIN';
  static const _resendCooldown = 60;

  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _nameController = TextEditingController();

  _InviteStep _step = _InviteStep.phone;
  _ClosedReason _closedReason = _ClosedReason.notForThisNumber;
  AarastOtpFieldState _otpFieldState = AarastOtpFieldState.idle;
  bool _isVerifying = false;
  bool _accountSetupRequired = false;
  bool _openingPlan = false;
  String? _otpNoticeMessage;
  bool _otpDeliveryConfirmed = false;

  /// A local test code, shown in its own note.
  bool _otpLocalDev = false;
  String? _nameError;
  String? _phoneError;

  /// The number the last code went to: a code is only for that number, so
  /// a corrected number asks for a new one.
  String? _codePhone;
  Timer? _resendTimer;
  int _resendSeconds = 0;

  String get _token => widget.token.trim();

  /// A WhatsApp link (proven by its number) rather than a notice's id.
  bool get _isPrivateLink => _privateInviteToken.hasMatch(_token);

  @override
  void initState() {
    super.initState();
    if (!_isPrivateLink) {
      // J2-02: a notice's id is read only with the invitee's own session;
      // no number or code is asked for it.
      final signedIn =
          context.read<AuthController>().status == AuthStatus.authenticated;
      if (signedIn) {
        _step = _InviteStep.invite;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _loadInvite();
        });
      } else {
        _step = _InviteStep.closed;
        _closedReason = _ClosedReason.signInFirst;
      }
      return;
    }
    // NEW-942 (D159): an account made with Google or Apple has no number.
    // Proving the invited number here would sign the phone in as that
    // number's account, or make one: a second account for the same person.
    // Its own session reads the link instead; the server asks for the
    // number (PHONE_REQUIRED), and it is linked to this account.
    if (_sessionWithoutNumber) {
      _readsWithSession = true;
      _step = _InviteStep.invite;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadInvite();
      });
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final auth = context.read<AuthController>();
      // A private link may be opened on a phone that is still signed in as
      // the inviter or someone else. The invite is never read with that
      // session: the phone it was sent to is proven first, and the verified
      // account then resumes here through the account boundary.
      if (auth.status == AuthStatus.authenticated &&
          auth.consumePendingInviteResume(_token)) {
        _loadInvite();
      }
    });
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _phoneController.dispose();
    _otpController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _requestOtp() async {
    final auth = context.read<AuthController>();
    if (auth.isSubmitting) return;
    final phone = _phoneController.text.trim();
    final phoneError = yemeniPhoneInputError(
      phone,
      empty: 'الرقم الذي وصلت عليه الدعوة مطلوب',
    );
    if (phoneError != null) {
      setState(() => _phoneError = phoneError);
      return;
    }
    final result = await auth.requestInviteOtp(token: _token, phone: phone);
    if (!mounted) return;
    if (result == null) {
      _closeIfNotForThisNumber(auth);
      return;
    }
    _codePhone = normalizeOptionalYemeniPhone(phone);
    _otpController.clear();
    final needsName =
        result.accountSetupRequired && _nameController.text.trim().isEmpty;
    setState(() {
      _accountSetupRequired = result.accountSetupRequired;
      // A first visit needs a name for the account: asked here, before
      // the code is typed, so the same code makes the account.
      _nameError = needsName ? _nameRequired : null;
      _step = needsName ? _InviteStep.phone : _InviteStep.code;
      _otpFieldState = AarastOtpFieldState.idle;
      _otpNoticeMessage = result.noticeMessage;
      _otpDeliveryConfirmed = result.isDeliveryConfirmed;
      _otpLocalDev = result.isLocalDev;
    });
    _startResendCooldown();
  }

  /// J2-01: the server answers one way for a link that ended, was
  /// cancelled, refused, replaced by a newer one or sent to another number,
  /// so that answer goes straight to the closed step, before any code.
  void _closeIfNotForThisNumber(AuthController auth) {
    if (auth.errorCode != 'INVITE_NOT_FOUND_FOR_PHONE') return;
    _showNotForThisNumber();
  }

  /// The closed step: the link does not open with this number.
  void _showNotForThisNumber() {
    _resendTimer?.cancel();
    setState(() {
      _closedReason = _ClosedReason.notForThisNumber;
      _step = _InviteStep.closed;
    });
  }

  /// Said to whoever was invited, a man or a woman alike.
  static const _nameRequired = 'الاسم مطلوب لأول دخول في اعّرست';

  /// The same number however it is typed (spaces, +967).
  static bool _sameNumber(String typed, String? sent) {
    if (sent == null) return false;
    try {
      return normalizeOptionalYemeniPhone(typed) == sent;
    } on FormatException {
      return false;
    }
  }

  /// The name was missing on a first visit; the code is already on its way.
  void _continueWithName() {
    if (_nameController.text.trim().isEmpty) {
      setState(() => _nameError = _nameRequired);
      return;
    }
    setState(() {
      _nameError = null;
      _step = _InviteStep.code;
    });
  }

  Future<void> _resendOtp() async {
    if (_resendSeconds > 0) return;
    final auth = context.read<AuthController>();
    final result = await auth.requestInviteOtp(
      token: _token,
      phone: _phoneController.text.trim(),
    );
    if (!mounted) return;
    if (result == null) {
      _closeIfNotForThisNumber(auth);
      return;
    }
    setState(() {
      _otpNoticeMessage = result.noticeMessage;
      _otpDeliveryConfirmed = result.isDeliveryConfirmed;
      _otpLocalDev = result.isLocalDev;
    });
    _startResendCooldown();
  }

  Future<void> _verifyOtp() async {
    final code = _otpController.text.trim();
    if (code.length != _otpLength) {
      setState(() => _otpFieldState = AarastOtpFieldState.error);
      return;
    }
    if (_isVerifying) return;

    final auth = context.read<AuthController>();
    final previousUserId = auth.user?.id;
    setState(() => _isVerifying = true);
    final success = await auth.verifyOtp(
      phone: _phoneController.text.trim(),
      purpose: _otpPurpose,
      code: code,
      resumeInviteToken: _token,
      accountName: _accountSetupRequired ? _nameController.text.trim() : null,
    );
    if (!mounted) return;
    if (!success) {
      setState(() {
        _isVerifying = false;
        _otpFieldState = AarastOtpFieldState.error;
        if (auth.errorCode == 'INVITE_ACCOUNT_SETUP_REQUIRED') {
          _accountSetupRequired = true;
          // With a name already given, only an admin's number still needs
          // more (a password), which this screen does not take.
          _nameError = _nameController.text.trim().isEmpty
              ? _nameRequired
              : adminAppPasswordRequiredMessage;
          _step = _InviteStep.phone;
        } else if (auth.errorCode == 'INVITE_NOT_FOUND_FOR_PHONE') {
          _resendTimer?.cancel();
          _closedReason = _ClosedReason.notForThisNumber;
          _step = _InviteStep.closed;
        }
      });
      return;
    }
    _resendTimer?.cancel();
    if (previousUserId != auth.user?.id) {
      // The account boundary is about to replace this page. The verified
      // account's router resumes this link and shows the invite there.
      return;
    }
    auth.consumePendingInviteResume(_token);
    setState(() => _otpFieldState = AarastOtpFieldState.success);
    await _loadInvite();
  }

  Future<void> _loadInvite() async {
    final provider = context.read<SharingProvider>();
    setState(() {
      _isVerifying = false;
      _step = _InviteStep.invite;
    });
    await provider.loadMyInvites(token: _token);
    if (!mounted) return;
    // A private link the account's number does not open says so in its
    // closed step (J2-01), as before any code.
    if (_isPrivateLink && provider.inviteNotFound) {
      _showNotForThisNumber();
      return;
    }
    if (provider.errorCode != 'PHONE_REQUIRED') return;
    // D139 (4), NEW-942: a session without a number ties one by a WhatsApp
    // code, then reads the same invite again with the same account.
    final auth = context.read<AuthController>();
    final linked = await auth.askToLinkPhone(
      context.text.phoneRequiredInvite(context.gender),
    );
    if (!mounted) return;
    if (linked) {
      await _loadInvite();
    } else if (_isPrivateLink && auth.errorCode == 'PHONE_IN_USE') {
      // The number is another account's: this account cannot open the
      // invite with it.
      _showNotForThisNumber();
    }
  }

  /// An account without a number: its own session reads a private link,
  /// and the number is linked to it (NEW-942).
  bool get _sessionWithoutNumber {
    final auth = context.read<AuthController>();
    return auth.status == AuthStatus.authenticated &&
        (auth.user?.phone ?? '').trim().isEmpty;
  }

  /// The link was opened with a session without a number and is read with
  /// it, never by proving a number on this page.
  bool _readsWithSession = false;

  /// «تغيير الرقم»: the sheet that ties a number again while the account
  /// has none; otherwise the number step, as for any private link.
  void _changeNumber() {
    if (_readsWithSession && _sessionWithoutNumber) {
      _loadInvite();
      return;
    }
    _returnToPhone();
  }

  void _onOtpChanged(String value) {
    if (value.isEmpty) return;
    if (_otpFieldState == AarastOtpFieldState.error) {
      setState(() => _otpFieldState = AarastOtpFieldState.idle);
    }
    final auth = context.read<AuthController>();
    if (auth.errorMessage != null) auth.clearError();
  }

  void _returnToPhone() {
    _resendTimer?.cancel();
    final auth = context.read<AuthController>();
    if (auth.errorMessage != null) auth.clearError();
    _otpController.clear();
    setState(() {
      _otpFieldState = AarastOtpFieldState.idle;
      _isVerifying = false;
      _resendSeconds = 0;
      _otpNoticeMessage = null;
      _otpDeliveryConfirmed = false;
      _otpLocalDev = false;
      _accountSetupRequired = false;
      _nameError = null;
      _phoneError = null;
      _codePhone = null;
      _step = _InviteStep.phone;
    });
  }

  void _startResendCooldown() {
    _resendTimer?.cancel();
    if (!mounted) return;
    setState(() => _resendSeconds = _resendCooldown);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        timer.cancel();
        setState(() => _resendSeconds = 0);
        return;
      }
      setState(() => _resendSeconds -= 1);
    });
  }

  /// What the server answers this invite to: its token when it sent one,
  /// else the route's own value (a notice's id for its invitee).
  String _actionKey(PlanInvite invite) =>
      invite.token.isNotEmpty ? invite.token : _token;

  Future<void> _accept(PlanInvite invite) async {
    final provider = context.read<SharingProvider>();
    final ok = await provider.respondToInvite(_actionKey(invite), accept: true);
    if (!mounted) return;
    if (!ok && provider.errorCode == 'PHONE_REQUIRED') {
      // D139 (4): an account without a number (Google, Apple, email) ties
      // one by a WhatsApp code, then the same acceptance is sent again.
      final linked = await context.read<AuthController>().askToLinkPhone(
        context.text.phoneRequiredInvite(context.gender),
      );
      if (mounted && linked) await _accept(invite);
      return;
    }
    if (!ok) return;
    await _openPlan(provider.selectedInvite ?? invite);
  }

  Future<void> _confirmDecline(PlanInvite invite) async {
    final owner = _ownerOf(invite);
    final confirmed = await showJourneySheet<bool>(
      context: context,
      profile: owner,
      builder: (sheetContext) => JourneySheetBody(
        title: 'رفض الدعوة؟',
        subtitle: owner.say(
          'لا انضمام إلى الخطة، وصاحبها يستطيع إرسال دعوة جديدة لاحقًا.',
          'لا انضمام إلى الخطة، وصاحبتها تستطيع إرسال دعوة جديدة لاحقًا.',
        ),
        children: [
          JourneyButton(
            key: const Key('invite-confirm-decline-button'),
            label: 'رفض الدعوة',
            background: AarastV3Color.danger,
            expand: true,
            large: true,
            onPressed: () => Navigator.of(sheetContext).pop(true),
          ),
          const SizedBox(height: AarastV3Space.x1),
          Center(
            child: JourneyTextAction(
              label: 'رجوع',
              onPressed: () => Navigator.of(sheetContext).pop(false),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await context.read<SharingProvider>().respondToInvite(
      _actionKey(invite),
      accept: false,
    );
  }

  /// After joining, the plan opens straight on its home (x06); the
  /// participant's path is selected, never guessed.
  Future<void> _openPlan(PlanInvite invite) async {
    if (_openingPlan) return;
    final provider = context.read<SharingProvider>();
    final accountContexts = context.read<AccountContextController>();
    final expected = 'plan:${invite.weddingPlanId}:contributor';
    final contextKey =
        invite.contextKey == expected ||
            provider.acceptedInviteContextKey == expected
        ? expected
        : null;
    if (contextKey == null) {
      AarastToast.showError(context, 'لم نجد مكانك في هذه الخطة.');
      return;
    }
    setState(() => _openingPlan = true);
    final router = GoRouter.of(context);
    final selected = await accountContexts.select(contextKey);
    if (!mounted) return;
    // RA-MO-360: a plan joined is the participant's reason to say what the
    // alerts are for (the tasks given to them). It is reached with the
    // move to the plan's home (or on this page when the plan did not
    // open), so the sheet opens on the page the reader stays on, never on
    // one the move takes away.
    if (!selected ||
        accountContexts.selectedContext?.contextKey != contextKey) {
      setState(() => _openingPlan = false);
      AarastToast.showError(
        context,
        accountContexts.errorMessage ??
            'لم نتمكن من فتح الخطة. المحاولة من جديد من «فتح الخطة».',
      );
      context.reachPushPermissionMoment(
        reason: PushPermissionReason.participant,
      );
      return;
    }
    context.reachPushPermissionMoment(reason: PushPermissionReason.participant);
    router.go(AppRouter.home);
  }

  void _handleBack() {
    switch (_step) {
      case _InviteStep.code:
      // A link read with the session has no number step to go back to.
      case _InviteStep.closed when _isPrivateLink && !_readsWithSession:
        _returnToPhone();
      case _InviteStep.closed:
      case _InviteStep.phone:
      case _InviteStep.invite:
        context.popOrGo(
          context.read<AuthController>().status == AuthStatus.authenticated
              ? AppRouter.home
              : AppRouter.welcome,
        );
    }
  }

  Future<void> _askNewInvite() => askOnWhatsApp(context, _askNewInviteMessage);

  /// J2-02: sign in, then the app comes back to this notice.
  void _signInFirst() {
    context.go(
      Uri(
        path: AppRouter.login,
        queryParameters: {'resume': AppRouter.inviteDecision(_token)},
      ).toString(),
    );
  }

  void _showCodeHelp() {
    showJourneySheet<void>(
      context: context,
      builder: (sheetContext) => JourneyCodeHelpSheet(
        resendSeconds: () => _resendSeconds,
        changeLabel: 'تغيير الرقم',
        onResend: () {
          Navigator.of(sheetContext).pop();
          _resendOtp();
        },
        onChangeNumber: () {
          Navigator.of(sheetContext).pop();
          _returnToPhone();
        },
        onLater: null,
        onPassword: null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    // The invite is read only once the phone is proven.
    final sharing = _step == _InviteStep.invite
        ? context.watch<SharingProvider>()
        : null;
    final invite = sharing?.selectedInvite;
    final children = switch (_step) {
      _InviteStep.phone => _phoneStep(auth),
      _InviteStep.code => _codeStep(auth),
      _InviteStep.closed => _closedStep(),
      _InviteStep.invite => _inviteStep(sharing!, invite),
    };

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: AarastScreenFrame(
        backgroundColor: AarastV3Color.canvas,
        resizeToAvoidBottomInset: true,
        // A bride's plan speaks in her colour, and to the women she invites
        // in their words (as participantRoleTag does, q17).
        child: JourneyProfileScope(
          profile: invite == null ? JourneyProfile.groom : _ownerOf(invite),
          child: JourneyPage(
            bottom: _bottom(auth, sharing, invite),
            children: [
              JourneyStepBar(onBack: _handleBack),
              ...children,
            ],
          ),
        ),
      ),
    );
  }

  /// The number the invite was sent to, and a name for a first visit.
  /// Nothing about the plan is read before the code (C35).
  List<Widget> _phoneStep(AuthController auth) {
    final error = auth.errorMessage;
    return [
      const JourneyEntryQuestion(
        question: 'دعوة للمشاركة',
        help: 'الرقم نفسه الذي وصلته الدعوة.',
      ),
      const SizedBox(height: AarastV3Space.x5),
      JourneyPhoneField(
        key: const Key('invite-phone-field'),
        controller: _phoneController,
        autofocus: true,
        errorText: _phoneError,
        onChanged: (_) {
          if (auth.errorMessage != null) auth.clearError();
          // A changed number shows «أرسل الرمز» again (see _bottom).
          setState(() => _phoneError = null);
        },
        onSubmitted: (_) => _requestOtp(),
      ),
      // p02: the name is asked only once the server says this number has
      // no account; «لو هذا أول دخول» was put to everyone, old users too.
      if (_accountSetupRequired) ...[
        const SizedBox(height: AarastV3Field.gap),
        JourneyTextField(
          key: const ValueKey('invite-account-name-field'),
          label: 'الاسم',
          hint: 'اسمك',
          controller: _nameController,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.name],
          helper: 'أول دخول لرقمك في اعّرست',
          helperColor: AarastV3Color.textMuted,
          errorText: _nameError,
          onChanged: (_) {
            if (_nameError != null) setState(() => _nameError = null);
          },
        ),
      ],
      if (error != null) ...[
        const SizedBox(height: AarastV3Space.x3),
        JourneyNote(
          text: auth.failedOffline
              ? 'لم نتمكن من إرسال الرمز، فلا اتصال الآن.'
              : error,
          icon: LucideIcons.alertCircle,
          color: AarastV3Color.danger,
          soft: AarastV3Color.dangerSoft,
        ),
      ],
    ];
  }

  /// The code, as on every code screen; the copy never claims a delivery
  /// the server did not confirm.
  List<Widget> _codeStep(AuthController auth) {
    final phone = _phoneController.text.trim();
    final wrongCode = auth.errorCode == 'OTP_INVALID_OR_EXPIRED';
    return [
      JourneyEntryQuestion(
        question: _otpDeliveryConfirmed
            ? 'أرسلنا لك رمزًا على واتساب'
            : 'طلبنا لك رمزًا على واتساب',
        help: PhoneNumberUtils.directionalDisplay(phone) ?? phone,
      ),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: JourneyTextAction(
          label: 'تغيير الرقم',
          color: context.accent.primaryDark,
          onPressed: auth.isSubmitting ? null : _returnToPhone,
        ),
      ),
      // p04: the title already says «طلبنا»; the note under it said it
      // again with «ما تأكدنا إنه وصل», which worried older readers. It says
      // what to do instead. A confirmed or a test code keeps its own note.
      if (!_otpDeliveryConfirmed && !_otpLocalDev)
        Padding(
          padding: const EdgeInsets.only(top: AarastV3Space.x2),
          child: JourneyNote(
            key: const ValueKey('invite-otp-wait-note'),
            text: context.say(
              'إن لم يصلك خلال دقيقة، اضغط «أرسله مجددًا».',
              'إن لم يصلك خلال دقيقة، اضغطي «أرسليه مجددًا».',
            ),
            icon: LucideIcons.messageCircle,
            tone: JourneyNoteTone.paper,
          ),
        )
      else if (_otpNoticeMessage case final notice?) ...[
        const SizedBox(height: AarastV3Space.x2),
        JourneyNote(
          text: notice,
          icon: LucideIcons.messageCircle,
          tone: JourneyNoteTone.paper,
        ),
      ],
      const SizedBox(height: AarastV3Space.x3),
      AarastOtpField(
        controller: _otpController,
        length: _otpLength,
        state: _otpFieldState,
        enabled: !_isVerifying,
        fieldKey: const Key('invite-otp-field'),
        onChanged: _onOtpChanged,
        onCompleted: (_) => _verifyOtp(),
      ),
      if (wrongCode) ...[
        const SizedBox(height: AarastV3Space.x3),
        // One server answer covers a wrong, an expired and a used-up code,
        // so the line names both and points at «أرسله مرة ثانية» below.
        // The invite speaks to whoever was invited, so no gendered verb.
        Text(
          context.say(
            'الرمز غير صحيح أو انتهى وقته. الرمز الجديد من «أرسله مجددًا».',
            'الرمز غير صحيح أو انتهى وقته. الرمز الجديد من «أرسليه مجددًا».',
          ),
          textAlign: TextAlign.center,
          style: JourneyType.of(
            JourneyType.body,
            weight: JourneyType.bold,
            color: AarastV3Color.danger,
          ),
        ),
      ] else if (auth.errorMessage case final error?) ...[
        const SizedBox(height: AarastV3Space.x3),
        JourneyNote(
          text: error,
          icon: LucideIcons.alertCircle,
          color: AarastV3Color.danger,
          soft: AarastV3Color.dangerSoft,
        ),
      ],
      const SizedBox(height: AarastV3Space.x4),
      JourneyCodeResendRow(
        seconds: _resendSeconds,
        onResend: auth.isSubmitting ? null : _resendOtp,
        onHelp: _showCodeHelp,
      ),
    ];
  }

  /// The number does not open this link: it ended, was cancelled or
  /// refused, a newer link replaced it, or it went to another number. All
  /// of it is said once, since the server tells them apart to no one. A
  /// notice opened with no one signed in asks to sign in first.
  List<Widget> _closedStep() {
    if (_closedReason == _ClosedReason.signInFirst) {
      return [
        JourneyEntryQuestion(
          question: 'هذه الدعوة لحسابك',
          help: 'تُفتح بعد الدخول بالحساب الذي أُرسلت إليه الدعوة.',
        ),
        SizedBox(height: AarastV3Space.x5),
        JourneyNote(
          key: Key('invite-closed'),
          text: context.say(
            'بعد الدخول تعود هنا إلى الدعوة نفسها.',
            'بعد الدخول تعودين هنا إلى الدعوة نفسها.',
          ),
          icon: LucideIcons.logIn,
          tone: JourneyNoteTone.paper,
        ),
      ];
    }
    return const [
      JourneyEntryQuestion(
        question: 'الدعوة لا تُفتح بهذا الرقم',
        help: 'ربما انتهت، أو وصلت إلى رقم آخر، أو أرسل صاحبها رابطًا جديدًا.',
      ),
      SizedBox(height: AarastV3Space.x5),
      JourneyNote(
        key: Key('invite-closed'),
        text: 'رسالة واتساب جاهزة تطلب فيها دعوة جديدة لرقمك.',
        icon: LucideIcons.messageCircle,
        tone: JourneyNoteTone.paper,
      ),
    ];
  }

  /// Who asks, the role, and what each section allows, from the invite's
  /// own flags.
  List<Widget> _inviteStep(SharingProvider sharing, PlanInvite? invite) {
    if (sharing.isLoading) {
      return const [
        JourneyListState(
          phase: JourneyListPhase.loading,
          section: JourneySection.home,
        ),
      ];
    }
    if (invite == null) {
      return [
        if (sharing.errorMessage case final error?) ...[
          JourneyNote(
            text: error,
            icon: LucideIcons.alertCircle,
            color: AarastV3Color.danger,
            soft: AarastV3Color.dangerSoft,
          ),
          const SizedBox(height: AarastV3Space.x3),
        ],
        JourneyListState(
          key: const ValueKey('invite-load-error'),
          phase: JourneyListPhase.error,
          section: JourneySection.home,
          onRetry: _loadInvite,
        ),
      ];
    }
    final inviter = invite.inviterName?.trim() ?? '';
    final planTitle = invite.weddingPlanTitle?.trim() ?? '';
    final date = invite.weddingDate;
    final city = invite.weddingCity?.trim() ?? '';
    final ended = invite.hasEndedMembership;
    final question = _inviteTitle(invite, inviter, planTitle);
    // p05: «محمد يشتيك معه في عرسه» over «عرس محمد» said it twice; the
    // plan's name stays where it adds something («عرس رشاد وسارة»).
    final inviterFirst = inviter.split(RegExp(r'\s+')).first;
    final titleSaid =
        planTitle.isEmpty ||
        question.contains(planTitle) ||
        (inviterFirst.isNotEmpty && planTitle == 'عرس $inviterFirst');
    return [
      const SizedBox(height: AarastV3Space.x2),
      // A notice's invite is read with the session; no number was proven
      // on this page.
      if (_isPrivateLink)
        const JourneyNote(
          text: 'تأكدنا من رقمك.',
          icon: LucideIcons.check,
          tone: JourneyNoteTone.bare,
        ),
      JourneyEntryQuestion(
        key: const ValueKey('invite-inviter-card'),
        question: question,
        help: factsLine([
          if (!titleSaid) planTitle,
          if (city.isNotEmpty) city,
          if (date != null) formatArabicWeekdayDayMonth(date),
        ]),
      ),
      const SizedBox(height: AarastV3Space.x5),
      if (ended)
        JourneyNote(
          key: const Key('invite-membership-ended'),
          text: _ownerOf(invite).say(
            'هذه الدعوة قُبلت من قبل، لكن لم يعد هناك وصول إلى الخطة. الحل دعوة جديدة من صاحب الخطة.',
            'هذه الدعوة قُبلت من قبل، لكن لم يعد هناك وصول إلى الخطة. الحل دعوة جديدة من صاحبة الخطة.',
          ),
          icon: LucideIcons.userX,
          color: AarastV3Color.textMuted,
          tone: JourneyNoteTone.paper,
        )
      else ...[
        JourneyBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                participantRoleDuty(invite.role),
                style: JourneyType.of(
                  JourneyType.lead,
                  weight: JourneyType.bold,
                ),
              ),
              const SizedBox(height: AarastV3Space.x1),
              _InviteRights(invite: invite),
            ],
          ),
        ),
        if (!invite.isPending && !invite.hasActiveMembership) ...[
          const SizedBox(height: AarastV3Space.x3),
          JourneyNote(
            key: ValueKey('invite-status-${invite.status}'),
            text: _closedInviteMessage(invite.status, _ownerOf(invite)),
            icon: LucideIcons.info,
            color: AarastV3Color.textMuted,
            tone: JourneyNoteTone.paper,
          ),
        ],
      ],
      if (_planArchived(sharing)) ...[
        const SizedBox(height: AarastV3Space.x3),
        JourneyNote(
          key: const Key('invite-plan-archived'),
          text: sharing.errorMessage ?? 'الخطة في الذكريات، ولا تُعدَّل',
          icon: LucideIcons.archive,
          color: AarastV3Color.textMuted,
          tone: JourneyNoteTone.paper,
        ),
      ] else if (sharing.errorMessage case final error?) ...[
        const SizedBox(height: AarastV3Space.x3),
        JourneyNote(
          text: error,
          icon: LucideIcons.alertCircle,
          color: AarastV3Color.danger,
          soft: AarastV3Color.dangerSoft,
        ),
      ],
    ];
  }

  /// J2-11: the owner put the plan in the memories; it takes no one new.
  static bool _planArchived(SharingProvider sharing) =>
      sharing.errorCode == 'PLAN_ARCHIVED_READ_ONLY';

  Widget? _bottom(
    AuthController auth,
    SharingProvider? sharing,
    PlanInvite? invite,
  ) {
    switch (_step) {
      case _InviteStep.phone:
        final codeSent =
            _accountSetupRequired &&
            _resendSeconds > 0 &&
            _sameNumber(_phoneController.text, _codePhone);
        return JourneyEntryActions(
          primary: JourneyButton(
            key: const Key('invite-request-otp-button'),
            label: codeSent
                ? 'التالي'
                : context.say('أرسل الرمز', 'أرسلي الرمز'),
            expand: true,
            large: true,
            loading: auth.isSubmitting,
            onPressed: codeSent ? _continueWithName : _requestOtp,
          ),
        );
      case _InviteStep.code:
        return null;
      case _InviteStep.closed when _closedReason == _ClosedReason.signInFirst:
        return JourneyEntryActions(
          primary: JourneyButton(
            key: const Key('invite-sign-in-first'),
            label: 'الدخول بحسابك أولًا',
            icon: LucideIcons.logIn,
            expand: true,
            large: true,
            onPressed: _signInFirst,
          ),
        );
      case _InviteStep.closed:
        return JourneyEntryActions(
          primary: JourneyButton(
            key: const Key('invite-ask-new'),
            label: 'طلب دعوة جديدة على واتساب',
            icon: LucideIcons.messageCircle,
            expand: true,
            large: true,
            onPressed: _askNewInvite,
          ),
          secondary: JourneyTextAction(
            label: 'تغيير الرقم',
            onPressed: _changeNumber,
            color: context.accent.primaryDark,
          ),
        );
      case _InviteStep.invite:
        if (sharing == null ||
            invite == null ||
            sharing.isLoading ||
            _planArchived(sharing)) {
          return null;
        }
        if (invite.isPending) {
          return JourneyEntryActions(
            primary: JourneyButton(
              key: const Key('invite-accept-button'),
              label: 'أقبل وأدخل',
              expand: true,
              large: true,
              loading: sharing.isSubmitting || _openingPlan,
              onPressed: () => _accept(invite),
            ),
            secondary: JourneyTextAction(
              key: const Key('invite-decline-button'),
              label: 'رفض الدعوة',
              onPressed: sharing.isSubmitting || _openingPlan
                  ? null
                  : () => _confirmDecline(invite),
            ),
          );
        }
        if (invite.hasActiveMembership) {
          return JourneyEntryActions(
            primary: JourneyButton(
              key: const Key('invite-open-plan-button'),
              label: 'فتح الخطة',
              expand: true,
              large: true,
              loading: _openingPlan,
              onPressed: () => _openPlan(invite),
            ),
          );
        }
        return null;
    }
  }
}
