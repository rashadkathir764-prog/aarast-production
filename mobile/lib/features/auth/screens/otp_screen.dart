import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/l10n/aarast_text.dart';
import '../../../core/widgets/aarast_ui.dart' show AarastScreenFrame;
import '../../../core/phone/phone_number_utils.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/widgets/aarast_otp_field.dart';
import '../../../core/widgets/aarast_toast.dart';
import '../../onboarding/onboarding_api.dart'
    show GuestOnboardingDraft, GuestOnboardingStorage;
import '../../provider_portal/provider_portal_api.dart'
    show providerJoiningStepsCount;
import '../models/pending_registration.dart';
import '../providers/auth_controller.dart';

class OtpScreenArgs {
  const OtpScreenArgs({
    required this.phone,
    this.purpose = 'VERIFY_PHONE',
    this.otpNoticeMessage,
    this.registration,
    this.successLocation,
  });

  final String phone;
  final String purpose;
  final String? otpNoticeMessage;
  final PendingRegistration? registration;
  final String? successLocation;
}

class OtpScreen extends StatefulWidget {
  const OtpScreen({
    this.phone,
    this.purpose,
    this.otpNoticeMessage,
    this.registration,
    this.successLocation,
    super.key,
  });

  final String? phone;
  final String? purpose;
  final String? otpNoticeMessage;
  final PendingRegistration? registration;
  final String? successLocation;

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  static const _codeLength = 6;
  static const _resendCooldown = 60;

  final TextEditingController _codeController = TextEditingController();

  bool _isVerifying = false;

  /// The account could not be made because the connection dropped (J1-17).
  bool _signUpFailedOffline = false;

  /// RA-MO-119: the last check never reached the server; the code is kept.
  bool _verifyFailedOffline = false;
  AarastOtpFieldState _fieldState = AarastOtpFieldState.idle;
  String? _otpNoticeMessage;
  Timer? _resendTimer;
  int _resendSeconds = _resendCooldown;

  /// The plan kept on this phone, if any: its colour and words, and the
  /// way to look at it first when the code does not come.
  GuestOnboardingDraft? _keptPlan;

  @override
  void initState() {
    super.initState();
    _otpNoticeMessage = widget.otpNoticeMessage;
    _startResendCooldown();
    WidgetsBinding.instance.addPostFrameCallback((_) => _readKeptPlan());
  }

  Future<void> _readKeptPlan() async {
    final GuestOnboardingStorage storage;
    try {
      storage = context.read<GuestOnboardingStorage>();
    } on ProviderNotFoundException {
      return;
    }
    final draft = await storage.loadDraft();
    if (!mounted || draft == null || !draft.isCompleteGuestPlan) return;
    setState(() => _keptPlan = draft);
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _codeController.dispose();
    super.dispose();
  }

  void _startResendCooldown({bool notify = false}) {
    _resendTimer?.cancel();
    if (notify && mounted) {
      setState(() => _resendSeconds = _resendCooldown);
    } else {
      _resendSeconds = _resendCooldown;
    }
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

  Future<void> _resendOtp() async {
    if (_resendSeconds > 0) return;
    final authController = context.read<AuthController>();
    if (authController.isSubmitting) return;
    _signUpFailedOffline = false;
    final phone = widget.phone ?? authController.otpRequest?.phone;
    final purpose =
        widget.purpose ?? authController.otpRequest?.purpose ?? 'VERIFY_PHONE';
    if (phone == null || phone.isEmpty) return;
    final result = await authController.requestOtp(
      phone: phone,
      purpose: purpose,
    );
    if (!mounted || result == null) return;
    _codeController.clear();
    setState(() {
      _fieldState = AarastOtpFieldState.idle;
      _otpNoticeMessage = result.noticeMessage;
    });
    _startResendCooldown(notify: true);
    // Critique بد16: the app's own words, not the formal register, and
    // nothing said to a man or a woman (the reader is not known yet).
    if (result.isDeliveryConfirmed) {
      AarastToast.showSuccess(context, 'وصل الرمز على واتساب');
    } else {
      AarastToast.showInfo(
        context,
        'طلبنا رمزًا جديدًا، ولم نتأكد بعد من وصوله.',
      );
    }
  }

  void _onCodeChanged(String value) {
    if (_verifyFailedOffline) setState(() => _verifyFailedOffline = false);
    if (value.isEmpty) return;
    if (_fieldState == AarastOtpFieldState.error) {
      setState(() => _fieldState = AarastOtpFieldState.idle);
    }
    final auth = context.read<AuthController>();
    if (auth.errorMessage != null) auth.clearError();
  }

  Future<void> _verifyOtp() async {
    final code = _codeController.text;
    if (code.length < _codeLength || _isVerifying) return;
    final auth = context.read<AuthController>();
    final phone = widget.phone ?? auth.otpRequest?.phone;
    final purpose =
        widget.purpose ?? auth.otpRequest?.purpose ?? 'VERIFY_PHONE';
    if (phone == null || phone.isEmpty) {
      AarastToast.showInfo(context, 'نحتاج رمزًا جديدًا لنكمل.');
      return;
    }

    setState(() => _isVerifying = true);
    final registration = widget.registration;
    final success = registration == null
        ? await auth.verifyOtp(
            phone: phone,
            purpose: purpose,
            code: code,
            successLocation: widget.successLocation,
          )
        : await auth.register(
            name: registration.name,
            phone: registration.phone,
            otpCode: code,
            resumeInviteToken: _privateInviteTokenFromLocation(
              widget.successLocation,
            ),
            successLocation: widget.successLocation,
            savesKeptPlan: _keptPlan != null && !_forProvider,
          );

    if (!mounted) return;
    if (!success) {
      // RA-MO-119: a check that never reached the server says nothing of
      // the code; the error state would wipe a right one. It stays.
      final offline = auth.failedOffline;
      setState(() {
        _isVerifying = false;
        _fieldState = offline
            ? AarastOtpFieldState.idle
            : AarastOtpFieldState.error;
        _verifyFailedOffline = offline;
        _signUpFailedOffline = registration != null && offline;
      });
      return;
    }

    // The boxes turn to success; the router then opens what comes next
    // (saving the plan, the invitation, the joining).
    setState(() => _fieldState = AarastOtpFieldState.success);
  }

  void _goBack() {
    // RA-MO-118: while the code is checked the number cannot change; the
    // check went on behind and signed in with the number left.
    if (_isVerifying) return;
    final auth = context.read<AuthController>();
    final phone = widget.phone ?? auth.otpRequest?.phone ?? '';
    final purpose =
        widget.purpose ?? auth.otpRequest?.purpose ?? 'VERIFY_PHONE';
    auth.clearError();
    if (context.canPop()) {
      context.pop();
      return;
    }
    final destination = widget.registration != null || purpose == 'REGISTER'
        ? AppRouter.register
        : AppRouter.login;
    context.go(
      _authLocation(
        destination,
        phone: phone,
        resumeLocation: widget.successLocation,
      ),
    );
  }

  void _goToLogin(String phone) {
    context.read<AuthController>().clearError();
    context.go(
      _authLocation(
        AppRouter.login,
        phone: phone,
        resumeLocation: widget.successLocation,
      ),
    );
  }

  void _goToPasswordReset(String phone) {
    context.read<AuthController>().clearError();
    context.go(
      _authLocation(
        AppRouter.resetPassword,
        phone: phone,
        resumeLocation: widget.successLocation,
      ),
    );
  }

  String _authLocation(
    String location, {
    required String phone,
    String? resumeLocation,
  }) {
    return Uri.parse(location)
        .replace(
          queryParameters: {
            if (phone.isNotEmpty) 'phone': phone,
            if (_isSafeInternalLocation(resumeLocation))
              'resume': resumeLocation,
          },
        )
        .toString();
  }

  bool _isSafeInternalLocation(String? location) {
    return location != null &&
        location.startsWith('/') &&
        !location.startsWith('//');
  }

  String? _privateInviteTokenFromLocation(String? location) {
    if (!_isSafeInternalLocation(location)) return null;
    final uri = Uri.tryParse(location!);
    if (uri == null ||
        uri.hasAuthority ||
        uri.pathSegments.length != 2 ||
        uri.pathSegments.first != 'invites') {
      return null;
    }
    final token = uri.pathSegments.last.trim();
    return token.isEmpty ? null : token;
  }

  /// «الرمز ما وصل؟»: what to check, then send it again, fix the number,
  /// or (with a plan on the phone) look at it first, or sign in with a
  /// password.
  Future<void> _showCodeHelp(
    String phone, {
    required bool registration,
    required bool signingIn,
  }) {
    final kept = _keptPlan != null && registration;
    return showJourneySheet<void>(
      context: context,
      builder: (sheetContext) => JourneyCodeHelpSheet(
        resendSeconds: () => _resendSeconds,
        changeLabel: _changeLabel,
        onResend: () {
          Navigator.of(sheetContext).pop();
          _resendOtp();
        },
        onChangeNumber: () {
          Navigator.of(sheetContext).pop();
          _goBack();
        },
        onLater: kept
            ? () {
                Navigator.of(sheetContext).pop();
                context.read<AuthController>().clearError();
                context.go(AppRouter.home);
              }
            : null,
        // A password is a way in only for signing in; a new account has none.
        onPassword: !signingIn
            ? null
            : () {
                Navigator.of(sheetContext).pop();
                _goToLogin(phone);
              },
      ),
    );
  }

  /// «تغيير الرقم», one name for the one action (critique بد17: «غيّر
  /// الرقم» and «تغيير الرقم» stood on the same screen while saving a plan).
  static const _changeLabel = 'تغيير الرقم';

  /// The kept plan's owner: the colour and voice of every line here.
  /// «عرس سلمى» → «سلمى»: the owner's name the kept plan carries.
  String? get _keptPlanOwnerName {
    final title = _keptPlan?.planName?.trim() ?? '';
    final name = title.startsWith('عرس ') ? title.substring(4).trim() : '';
    return name.isEmpty ? null : name;
  }

  bool get _forProvider =>
      widget.successLocation?.startsWith('/provider/') == true;

  @override
  Widget build(BuildContext context) {
    // The colour and voice come from above: the kept plan's owner (the
    // app root), or the app's own on a provider's route (D75).
    //
    // RA-MO-112: this screen's error is this screen's. Left by the phone's
    // back button, «الرمز غلط…» stayed and showed over «أرسل الرمز» on the
    // number screen; only the arrow on screen cleared it.
    final auth = context.read<AuthController>();
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && auth.errorMessage != null) auth.clearError();
      },
      child: _page(context),
    );
  }

  Widget _page(BuildContext context) {
    final auth = context.watch<AuthController>();
    final otpNoticeMessage =
        _otpNoticeMessage ?? auth.otpRequest?.noticeMessage;
    final phone = widget.phone ?? auth.otpRequest?.phone ?? '';
    final purpose =
        widget.purpose ?? auth.otpRequest?.purpose ?? 'VERIFY_PHONE';
    final isRegistration = widget.registration != null || purpose == 'REGISTER';
    // The copy never claims a delivery the server did not confirm.
    final delivered = auth.otpRequest?.isDeliveryConfirmed == true;
    final heading = auth.otpRequest?.isLocalDev == true
        ? 'أدخل رمز التجربة'
        : delivered
        ? 'أرسلنا لك رمزًا على واتساب'
        : 'طلبنا لك رمزًا على واتساب';
    // An admin's number without an app password has no way in here: only
    // another number helps, so it is not offered a sign-in.
    final adminOnly = auth.errorCode == 'ADMIN_APP_PASSWORD_REQUIRED';
    final existingAccount =
        auth.errorCode == 'ACCOUNT_ALREADY_EXISTS' ||
        auth.errorCode == 'ADMIN_APP_PASSWORD_ALREADY_SET' ||
        adminOnly;
    final missingAccountAfterProof =
        auth.errorCode == 'ACCOUNT_NOT_FOUND_AFTER_PHONE_PROOF';
    final disabledAccountAfterProof =
        auth.errorCode == 'ACCOUNT_DISABLED_AFTER_PHONE_PROOF';
    // The server says the same for a wrong code, an expired one (five
    // minutes) and one used up (five tries): the words say all three, and
    // a new code becomes the next move as soon as one can be sent (J1-03).
    final wrongCode = auth.errorCode == 'OTP_INVALID_OR_EXPIRED';
    final newCodeReady = wrongCode && _resendSeconds == 0;
    final stopped =
        existingAccount ||
        missingAccountAfterProof ||
        disabledAccountAfterProof;
    final dark = context.accent.primaryDark;
    final after = isRegistration
        ? _forProvider
              ? context.text.providerJoiningAfterCode(
                  providerJoiningStepsCount(context),
                )
              : _keptPlan != null
              ? context.say(
                  'حين تكمل الأرقام الستة ندخل ونحفظ خطتك.',
                  'حين تكملين الأرقام الستة ندخل ونحفظ خطتك.',
                )
              : 'حين تكتمل الأرقام الستة يُحفظ حسابك.'
        : purpose == 'LOGIN'
        ? _keptPlan != null
              ? 'بعد الرمز ندخلك حسابك. وإن كان على هذا الجوال خطة وفي حسابك خطة، نسألك أين تكون.'
              : 'بعد الرمز ندخلك حسابك.'
        : null;

    return AarastScreenFrame(
      backgroundColor: AarastV3Color.canvas,
      resizeToAvoidBottomInset: true,
      child: JourneyPage(
        bottom: !stopped
            ? newCodeReady
                  ? JourneyEntryActions(
                      primary: JourneyButton(
                        key: const ValueKey('otp-request-new-code'),
                        label: context.say(
                          'اطلب رمزًا جديدًا',
                          'اطلبي رمزًا جديدًا',
                        ),
                        expand: true,
                        large: true,
                        loading: auth.isSubmitting,
                        onPressed: _resendOtp,
                      ),
                    )
                  : null
            : JourneyEntryActions(
                primary: missingAccountAfterProof
                    ? JourneyButton(
                        key: const ValueKey('otp-go-to-register'),
                        label: _keptPlan != null && !_forProvider
                            ? context.say(
                                'احفظ خطتك بهذا الرقم',
                                'احفظي خطتك بهذا الرقم',
                              )
                            : context.say('ابدأ من هنا', 'ابدئي من هنا'),
                        expand: true,
                        large: true,
                        // RA-MO-111: the save waits on the server; it says so
                        // and takes no second tap.
                        loading: auth.isSubmitting,
                        onPressed: auth.isSubmitting
                            ? null
                            : () async {
                                // A plan on this phone is saved with this number
                                // at once: the code just proved it (D75).
                                final name = _keptPlanOwnerName;
                                final proof = auth.phoneProofFor(phone);
                                if (!_forProvider &&
                                    name != null &&
                                    proof != null) {
                                  await auth.register(
                                    name: name,
                                    phone: phone,
                                    phoneProof: proof,
                                    successLocation: widget.successLocation,
                                    savesKeptPlan: true,
                                  );
                                  return;
                                }
                                auth.clearError();
                                // A plan on this phone is saved with the number,
                                // never replaced by a new one.
                                context.go(
                                  _forProvider
                                      ? Uri(
                                          path: AppRouter.register,
                                          queryParameters: {
                                            'type': 'provider',
                                            'phone': phone,
                                            'resume': widget.successLocation!,
                                          },
                                        ).toString()
                                      : _keptPlan != null
                                      ? Uri(
                                          path: AppRouter.register,
                                          queryParameters: {'phone': phone},
                                        ).toString()
                                      : AppRouter.welcome,
                                );
                              },
                      )
                    : adminOnly
                    ? JourneyButton(
                        key: const ValueKey('otp-admin-change-number'),
                        label: 'تغيير الرقم',
                        expand: true,
                        large: true,
                        onPressed: _goBack,
                      )
                    : JourneyButton(
                        key: const ValueKey('otp-go-to-login'),
                        label: 'تسجيل الدخول',
                        expand: true,
                        large: true,
                        onPressed: phone.isEmpty
                            ? null
                            : () => _goToLogin(phone),
                      ),
                secondary: existingAccount && !adminOnly
                    ? JourneyTextAction(
                        key: const ValueKey('otp-go-to-password-reset'),
                        label: context.say(
                          'نسيت كلمة المرور؟',
                          'نسيتِ كلمة المرور؟',
                        ),
                        onPressed: phone.isEmpty
                            ? null
                            : () => _goToPasswordReset(phone),
                      )
                    : null,
              ),
        children: [
          JourneyStepBar(onBack: _goBack),
          JourneyEntryQuestion(
            question: heading,
            help: phone.isEmpty
                ? null
                : PhoneNumberUtils.directionalDisplay(phone) ?? phone,
          ),
          if (phone.isNotEmpty)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: JourneyTextAction(
                label: _changeLabel,
                color: dark,
                onPressed: _goBack,
              ),
            ),
          if (otpNoticeMessage != null) ...[
            const SizedBox(height: AarastV3Space.x2),
            JourneyNote(
              key: const ValueKey('otp-notice'),
              text: otpNoticeMessage,
              icon: LucideIcons.messageCircle,
              tone: JourneyNoteTone.paper,
            ),
          ],
          const SizedBox(height: AarastV3Space.x3),
          AarastOtpField(
            controller: _codeController,
            length: _codeLength,
            state: _fieldState,
            enabled: !_isVerifying && !stopped,
            fieldKey: const Key('otp-code-field'),
            onChanged: _onCodeChanged,
            onCompleted: (_) => _verifyOtp(),
          ),
          if (wrongCode) ...[
            const SizedBox(height: AarastV3Space.x3),
            Text(
              context.say(
                'الرمز غير صحيح أو انتهى وقته. اكتبه مجددًا أو اطلب رمزًا جديدًا.',
                'الرمز غير صحيح أو انتهى وقته. اكتبيه مجددًا أو اطلبي رمزًا جديدًا.',
              ),
              key: const ValueKey('otp-wrong'),
              textAlign: TextAlign.center,
              style: JourneyType.of(
                JourneyType.body,
                weight: JourneyType.bold,
                color: AarastV3Color.danger,
              ),
            ),
          ] else if (stopped) ...[
            const SizedBox(height: AarastV3Space.x4),
            JourneyNote(
              text: existingAccount
                  ? auth.errorMessage ??
                        context.say(
                          'لهذا الرقم حساب من قبل. ادخل إليه برمز واتساب من «تسجيل الدخول».',
                          'لهذا الرقم حساب من قبل. ادخلي إليه برمز واتساب من «تسجيل الدخول».',
                        )
                  : missingAccountAfterProof
                  ? _keptPlan != null
                        ? context.say(
                            'ليس لهذا الرقم حساب في اعّرست. احفظ خطتك التي على الجوال بهذا الرقم.',
                            'ليس لهذا الرقم حساب في اعّرست. احفظي خطتك التي على الجوال بهذا الرقم.',
                          )
                        : context.say(
                            'ليس لهذا الرقم حساب في اعّرست. ابدأ من البداية: أنشئ خطتك أو قدّم خدمتك.',
                            'ليس لهذا الرقم حساب في اعّرست. ابدئي من البداية: أنشئي خطتك أو قدّمي خدمتك.',
                          )
                  : auth.errorMessage ?? 'هذا الحساب موقوف.',
              icon: LucideIcons.info,
              tone: JourneyNoteTone.paper,
            ),
          ] else if (auth.errorMessage != null) ...[
            const SizedBox(height: AarastV3Space.x3),
            JourneyNote(
              text: _signUpFailedOffline && auth.failedOffline
                  ? context.say(
                      'لم نتمكن من إنشاء حسابك الآن. تحقّق من الاتصال ثم أعد المحاولة.',
                      'لم نتمكن من إنشاء حسابك الآن. تحقّقي من الاتصال ثم أعيدي المحاولة.',
                    )
                  : auth.errorMessage!,
              icon: LucideIcons.alertCircle,
              color: AarastV3Color.danger,
              soft: AarastV3Color.dangerSoft,
            ),
            // RA-MO-119: the code is kept; checking it again is one tap.
            if (_verifyFailedOffline && auth.failedOffline)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: JourneyTextAction(
                  key: const ValueKey('otp-retry-verify'),
                  label: context.say('أعد المحاولة', 'أعيدي المحاولة'),
                  icon: LucideIcons.refreshCw,
                  onPressed: _isVerifying ? null : _verifyOtp,
                ),
              ),
          ],
          if (!stopped) ...[
            const SizedBox(height: AarastV3Space.x4),
            JourneyCodeResendRow(
              seconds: _resendSeconds,
              onResend: auth.isSubmitting ? null : _resendOtp,
              onHelp: phone.isEmpty
                  ? null
                  : () => _showCodeHelp(
                      phone,
                      registration: isRegistration,
                      signingIn: purpose == 'LOGIN',
                    ),
            ),
            if (after != null) ...[
              const SizedBox(height: AarastV3Space.x1),
              JourneyNote(
                text: after,
                icon: LucideIcons.info,
                tone: JourneyNoteTone.bare,
              ),
            ],
          ],
        ],
      ),
    );
  }
}
