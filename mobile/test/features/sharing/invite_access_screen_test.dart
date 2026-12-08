import 'dart:async';

import 'package:aarast_mobile/app.dart';
import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/push/push_lifecycle_bridge.dart';
import 'package:aarast_mobile/core/push/push_notifications_controller.dart';
import 'package:aarast_mobile/core/session/session_boundary.dart';
import 'package:aarast_mobile/core/storage/auth_storage.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:aarast_mobile/core/utils/app_clock.dart';
import 'package:aarast_mobile/features/account_contexts/data/account_contexts_api.dart';
import 'package:aarast_mobile/features/account_contexts/models/account_context.dart';
import 'package:aarast_mobile/features/account_contexts/providers/account_context_controller.dart';
import 'package:aarast_mobile/features/auth/data/auth_repository.dart';
import 'package:aarast_mobile/features/auth/data/native_account_provider.dart'
    show AccountCredential, AccountOptions;
import 'package:aarast_mobile/features/auth/models/auth_otp.dart';
import 'package:aarast_mobile/features/auth/models/auth_response.dart';
import 'package:aarast_mobile/core/session/safe_user.dart';
import 'package:aarast_mobile/features/auth/providers/auth_controller.dart';
import 'package:aarast_mobile/features/auth/utils/auth_action_guard.dart';
import 'package:aarast_mobile/features/sharing/data/sharing_api.dart';
import 'package:aarast_mobile/features/sharing/models/shared_member.dart';
import 'package:aarast_mobile/features/sharing/providers/sharing_provider.dart';
import 'package:aarast_mobile/features/sharing/screens/invite_decision_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../account_contexts/account_context_test_data.dart';
import '../../support/app_route_table.dart';
import '../../support/app_text_scale.dart';
import '../../support/facts.dart';
import '../../support/plugin_like_push_gateway.dart';

String _testInviteToken() => List.filled(43, 'a').join();

void main() {
  test(
    'private invite resume tokens are validated, memory-only, and one-shot',
    () async {
      final token = _testInviteToken();
      final invalidHarness = await _authHarness();
      invalidHarness.repository.authenticateOnVerify = true;

      expect(
        await invalidHarness.controller.verifyOtp(
          phone: '777123456',
          purpose: 'LOGIN',
          code: '123456',
          resumeInviteToken: 'not-a-private-token',
        ),
        isTrue,
      );
      expect(invalidHarness.controller.hasPendingInviteResume, isFalse);

      final validHarness = await _authHarness();
      validHarness.repository.authenticateOnVerify = true;

      expect(
        await validHarness.controller.verifyOtp(
          phone: '777123456',
          purpose: 'LOGIN',
          code: '123456',
          resumeInviteToken: token,
        ),
        isTrue,
      );
      expect(validHarness.controller.claimPendingInviteResumeRoute(), token);
      expect(validHarness.controller.claimPendingInviteResumeRoute(), isNull);
      expect(
        validHarness.controller.consumePendingInviteResume('${token}x'),
        isFalse,
      );
      expect(validHarness.controller.consumePendingInviteResume(token), isTrue);
      expect(
        validHarness.controller.consumePendingInviteResume(token),
        isFalse,
      );

      final logoutHarness = await _authHarness();
      logoutHarness.repository.authenticateOnVerify = true;

      await logoutHarness.controller.verifyOtp(
        phone: '777123456',
        purpose: 'LOGIN',
        code: '123456',
        resumeInviteToken: token,
      );
      await logoutHarness.controller.logout();
      expect(logoutHarness.controller.claimPendingInviteResumeRoute(), isNull);
    },
  );

  test(
    'completed app registration preserves a valid private invite for the new account boundary',
    () async {
      final token = _testInviteToken();
      final invalidHarness = await _authHarness();
      invalidHarness.repository.authenticateOnRegister = true;

      expect(
        await invalidHarness.controller.register(
          name: 'أحمد',
          phone: '777123456',
          password: 'secret-pass',
          otpCode: '123456',
          resumeInviteToken: 'not-a-private-token',
        ),
        isTrue,
      );
      expect(invalidHarness.controller.hasPendingInviteResume, isFalse);

      final validHarness = await _authHarness();
      validHarness.repository.authenticateOnRegister = true;

      expect(
        await validHarness.controller.register(
          name: 'أحمد',
          phone: '777123456',
          password: 'secret-pass',
          otpCode: '123456',
          resumeInviteToken: token,
        ),
        isTrue,
      );
      expect(validHarness.controller.status, AuthStatus.authenticated);
      expect(validHarness.controller.claimPendingInviteResumeRoute(), token);
      expect(validHarness.controller.claimPendingInviteResumeRoute(), isNull);
      expect(validHarness.controller.consumePendingInviteResume(token), isTrue);
    },
  );

  testWidgets(
    'explicit logout survives the account boundary and opens password login',
    (tester) async {
      final harness = await _authHarness();
      harness.repository.authenticateOnVerify = true;
      expect(
        await harness.controller.verifyOtp(
          phone: '777123456',
          purpose: 'LOGIN',
          code: '123456',
        ),
        isTrue,
      );
      final token = _testInviteToken();
      await _pumpBoundaryLinkedInviteScreen(
        tester,
        harness,
        token: token,
        sharingApi: _FakeSharingApi(),
      );
      expect(
        find.byKey(const Key('new-account-holding-route')),
        findsOneWidget,
      );

      await harness.controller.logout();
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('post-logout-login-route')), findsOneWidget);
      expect(harness.controller.loginRequestedAfterLogout, isFalse);
    },
  );

  testWidgets(
    'q01: an invite link starts with the phone, nothing of the plan',
    (tester) async {
      final harness = await _authHarness();
      await _pumpGuestInvite(tester, harness);

      expect(find.text('دعوة للمشاركة'), findsOneWidget);
      expect(find.text('رقم جوالك'), findsOneWidget);
      expect(find.byKey(const Key('invite-phone-field')), findsOneWidget);
      expect(find.text('الرقم نفسه الذي وصلته الدعوة.'), findsOneWidget);
      // D75: a first visit's name is asked on this page, but only once the
      // server says the number has no account (p02); no password.
      expect(
        find.byKey(const ValueKey('invite-account-name-field')),
        findsNothing,
      );
      expect(find.textContaining('كلمة المرور'), findsNothing);
      expect(find.text('أرسل الرمز'), findsOneWidget);
      // Nothing of the plan or the inviter is read before the code (C35).
      expect(find.byKey(const ValueKey('invite-inviter-card')), findsNothing);
      expect(find.textContaining('يريدك معه'), findsNothing);
      expect(find.text('إنشاء خطة'), findsNothing);
    },
  );

  testWidgets('the code resend waits the full 60 seconds', (tester) async {
    final harness = await _authHarness();
    await _pumpGuestInvite(tester, harness);
    await _openOtpStep(tester);

    expect(find.byKey(const Key('invite-otp-field')), findsOneWidget);
    expect(harness.repository.requestCalls, 1);
    expect(find.text('نرسله مجددًا بعد 1:00'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('otp-resend-button')));
    await tester.pump();
    expect(harness.repository.requestCalls, 1);

    await tester.pump(const Duration(seconds: 59));
    expect(find.text('نرسله مجددًا بعد 0:01'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    expect(find.text('أرسله مجددًا'), findsOneWidget);
    await _tapVisible(tester, find.byKey(const ValueKey('otp-resend-button')));
    await tester.pump();
    expect(harness.repository.requestCalls, 2);
    expect(find.text('نرسله مجددًا بعد 1:00'), findsOneWidget);
  });

  for (final status in ['PENDING', 'UNCERTAIN']) {
    testWidgets('a $status code never claims WhatsApp delivery', (
      tester,
    ) async {
      final harness = await _authHarness();
      harness.repository.otpDeliveryStatus = status;
      await _pumpGuestInvite(tester, harness);
      await _openOtpStep(tester);

      expect(find.text('طلبنا لك رمزًا على واتساب'), findsOneWidget);
      expect(find.text('أرسلنا لك رمزًا على واتساب'), findsNothing);
      // p04: «طلبنا» once, and what to do rather than «ما تأكدنا إنه وصل».
      expect(
        find.text('إن لم يصلك خلال دقيقة، اضغط «أرسله مجددًا».'),
        findsOneWidget,
      );
      expect(find.textContaining('ما تأكدنا إنه وصل'), findsNothing);
      expect(find.textContaining('طلبنا نرسل'), findsNothing);
    });
  }

  testWidgets('a delivered code says so', (tester) async {
    final harness = await _authHarness();
    harness.repository.otpDeliveryStatus = 'DELIVERED';
    await _pumpGuestInvite(tester, harness);
    await _openOtpStep(tester);

    expect(find.text('أرسلنا لك رمزًا على واتساب'), findsOneWidget);
    expect(find.text('طلبنا لك رمزًا على واتساب'), findsNothing);
  });

  testWidgets('a new attempt clears the last code error', (tester) async {
    final harness = await _authHarness();
    harness.repository.failVerify = true;
    await _pumpGuestInvite(tester, harness);
    await _openOtpStep(tester);

    await tester.enterText(find.byKey(const Key('invite-otp-field')), '999999');
    await tester.pumpAndSettle();
    expect(harness.controller.errorMessage, isNotNull);

    await tester.enterText(find.byKey(const Key('invite-otp-field')), '1');
    await tester.pump();
    expect(harness.controller.errorMessage, isNull);
  });

  testWidgets('J1-03: a refused code says it may have expired', (tester) async {
    final harness = await _authHarness();
    harness.repository
      ..failVerify = true
      ..verifyErrorCode = 'OTP_INVALID_OR_EXPIRED';
    await _pumpGuestInvite(tester, harness);
    await _openOtpStep(tester);

    await tester.enterText(find.byKey(const Key('invite-otp-field')), '999999');
    await tester.pumpAndSettle();

    // The server refuses a wrong, an expired and a used-up code with one
    // answer, so the screen never says «غلط» alone.
    expect(find.textContaining('الرمز غير صحيح أو انتهى وقته'), findsOneWidget);
    expect(find.text('الرمز غلط، جرّب مرة ثانية.'), findsNothing);
  });

  testWidgets('the code is sent once while it is being checked', (
    tester,
  ) async {
    final harness = await _authHarness();
    harness.repository
      ..failVerify = true
      ..verifyGate = Completer<void>();
    await _pumpGuestInvite(tester, harness);
    await _openOtpStep(tester);

    // D75: there is no confirm button; six digits send the code, and the
    // boxes lock while it is checked.
    await tester.enterText(find.byKey(const Key('invite-otp-field')), '123456');
    await tester.pump();
    expect(harness.repository.verifyCalls, 1);
    expect(find.byKey(const Key('invite-verify-otp-button')), findsNothing);
    final otpField = tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const Key('invite-otp-field')),
        matching: find.byType(TextField),
        matchRoot: true,
      ),
    );
    expect(otpField.enabled, isFalse);

    harness.repository.verifyGate!.complete();
    await tester.pumpAndSettle();
    expect(harness.repository.verifyCalls, 1);
  });

  testWidgets('the code step fits 320px at 1.3 text', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final harness = await _authHarness();
    await _pumpGuestInvite(tester, harness, textScale: 1.3);
    await _openOtpStep(tester);

    expect(harness.repository.requestCalls, 1);
    await _scrollUntilVisible(
      tester,
      find.byKey(const Key('invite-otp-field')),
    );
    expect(find.byKey(const Key('invite-otp-field')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'q03: after the code the invite shows who asks, the role and each right',
    (tester) async {
      final token = _testInviteToken();
      final harness = await _authHarness();
      harness.repository.authenticateOnVerify = true;
      final sharingApi = _FakeSharingApi(
        invites: [
          _invite(
            token: token,
            canManageTasks: true,
            canManageGuests: true,
            weddingDate: DateTime(2027, 1, 21),
            weddingCity: 'صنعاء',
          ),
        ],
      );

      await _pumpGuestInvite(
        tester,
        harness,
        token: token,
        sharingApi: sharingApi,
      );
      await _openVerifiedInvite(tester);

      expect(find.text('تأكدنا من رقمك.'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('invite-inviter-card')),
          matching: find.text('رشاد يريدك معه في عرسه'),
        ),
        findsOneWidget,
      );
      expect(
        find.text(facts('عرس رشاد وسارة · صنعاء · الخميس 21 يناير')),
        findsOneWidget,
      );
      expect(find.text('دورك: مساعد'), findsOneWidget);
      expect(find.text('موعد العرس'), findsOneWidget);
      // C27: a participant adds tasks and finishes their own.
      expect(find.text('المهام: إضافة مهام وإنجاز ما عليك'), findsOneWidget);
      expect(find.text('الضيوف: إضافة وترتيب'), findsOneWidget);
      // Money stays closed without its right.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('invite-right-المال')),
          matching: find.byIcon(LucideIcons.x),
        ),
        findsOneWidget,
      );
      // D80: every participant reads the bookings; the right adds editing.
      expect(
        find.descendant(
          of: find.byKey(
            const ValueKey('invite-right-المزوّدون: مشاهدة الحجوزات'),
          ),
          matching: find.byIcon(LucideIcons.check),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('الرفد'), findsNothing);
      expect(find.byKey(const Key('invite-accept-button')), findsOneWidget);
      // p05: said as the invitee would say it.
      expect(find.text('أقبل وأدخل'), findsOneWidget);
      expect(find.text('قبول والانضمام'), findsNothing);
      expect(find.byKey(const Key('invite-decline-button')), findsOneWidget);
      expect(sharingApi.acceptCalls, 0);
      expect(find.byKey(const Key('participant-home')), findsNothing);
    },
  );

  for (final (persona, owner, title) in [
    ('BRIDE', true, 'سلمى تريدك معها في عرسها'),
    ('GROOM', true, 'سلمى يريدك معه في عرسه'),
    ('BRIDE', false, 'دعوة من سلمى للمشاركة في عرس سلمى'),
  ]) {
    testWidgets('D75: the invite speaks of the owner in their words ($title)', (
      tester,
    ) async {
      final token = _testInviteToken();
      final harness = await _authHarness();
      harness.repository.authenticateOnVerify = true;
      await _pumpGuestInvite(
        tester,
        harness,
        token: token,
        sharingApi: _FakeSharingApi(
          invites: [
            _invite(
              token: token,
              inviterName: 'سلمى',
              weddingPlanTitle: 'عرس سلمى',
              planPersona: persona,
              inviterIsOwner: owner,
            ),
          ],
        ),
      );
      await _openVerifiedInvite(tester);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('invite-inviter-card')),
          matching: find.text(title),
        ),
        findsOneWidget,
      );
      // p05: «عرس سلمى» under a line that already says whose wedding it is
      // was said twice.
      expect(find.text('عرس سلمى'), findsNothing);
      // The role by its one name, as the owner's list says it (finding 9).
      expect(find.text('دورك: مساعد'), findsOneWidget);
    });
  }

  testWidgets('D80: a viewer\'s invite reads as what it lets them see', (
    tester,
  ) async {
    final token = _testInviteToken();
    final harness = await _authHarness();
    harness.repository.authenticateOnVerify = true;
    await _pumpGuestInvite(
      tester,
      harness,
      token: token,
      sharingApi: _FakeSharingApi(invites: [_invite(token: token)]),
    );
    await _openVerifiedInvite(tester);

    for (final reading in [
      'المهام: مشاهدة فقط',
      'الضيوف: مشاهدة الأسماء',
      'المزوّدون: مشاهدة الحجوزات',
    ]) {
      expect(
        find.descendant(
          of: find.byKey(ValueKey('invite-right-$reading')),
          matching: find.byIcon(LucideIcons.check),
        ),
        findsOneWidget,
        reason: reading,
      );
    }
    // Only money is closed: one ✗ in the whole box.
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('invite-rights')),
        matching: find.byIcon(LucideIcons.x),
      ),
      findsOneWidget,
    );
  });

  testWidgets('q03: money shows its real level, never more', (tester) async {
    final token = _testInviteToken();
    final harness = await _authHarness();
    harness.repository.authenticateOnVerify = true;
    await _pumpGuestInvite(
      tester,
      harness,
      token: token,
      sharingApi: _FakeSharingApi(
        invites: [_invite(token: token, canViewMoney: true)],
      ),
    );
    await _openVerifiedInvite(tester);
    expect(find.text('المال: مشاهدة فقط'), findsOneWidget);
    expect(find.text('المال: مشاهدة وتسجيل'), findsNothing);
  });

  testWidgets('joining selects the participant path and opens the plan home', (
    tester,
  ) async {
    final token = _testInviteToken();
    final harness = await _authHarness();
    harness.repository.authenticateOnVerify = true;
    final sharingApi = _FakeSharingApi(
      invites: [_invite(token: token, canManageTasks: true)],
    );

    await _pumpGuestInvite(
      tester,
      harness,
      token: token,
      sharingApi: sharingApi,
    );
    await _openVerifiedInvite(tester);
    await _tapVisible(tester, find.byKey(const Key('invite-accept-button')));
    await tester.pumpAndSettle();

    expect(sharingApi.acceptCalls, 1);
    expect(find.byKey(const Key('participant-home')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // D112 (Q-9), the owner's word (2026-11-12): the phone never changes its
  // account under the person. This flow used to sign the phone in as the
  // invited number over the account already open («survives an account
  // switch»); it is now refused until that account is signed out.
  testWidgets(
    'a private invite for another number asks the open account to sign out first',
    (tester) async {
      final token = _testInviteToken();
      final harness = await _authHarness();
      harness.repository.authenticateOnVerify = true;
      expect(
        await harness.controller.verifyOtp(
          phone: '777000000',
          purpose: 'LOGIN',
          code: '123456',
        ),
        isTrue,
      );
      expect(harness.controller.user?.id, 'old-account');
      final sharingApi = _FakeSharingApi(
        invites: [_invite(token: token)],
        currentUserId: () => harness.controller.user?.id,
      );

      await _pumpBoundaryLinkedInviteScreen(
        tester,
        harness,
        token: token,
        sharingApi: sharingApi,
      );
      await _openOtpStep(tester);

      // No code is asked for, and the account open on the phone stays.
      expect(harness.repository.inviteRequestCalls, 0);
      expect(harness.controller.errorCode, 'INVITE_NEEDS_SIGN_OUT');
      expect(harness.controller.user?.id, 'old-account');
      expect(sharingApi.acceptCalls, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a private invite opened on a signed-out phone waits for explicit acceptance',
    (tester) async {
      final token = _testInviteToken();
      final harness = await _authHarness();
      harness.repository.authenticateOnVerify = true;
      final sharingApi = _FakeSharingApi(
        invites: [_invite(token: token)],
        currentUserId: () => harness.controller.user?.id,
      );

      await _pumpBoundaryLinkedInviteScreen(
        tester,
        harness,
        token: token,
        sharingApi: sharingApi,
        startGuestAtInvite: true,
      );
      await _openOtpStep(tester);

      expect(harness.repository.inviteRequestCalls, 1);
      expect(harness.repository.lastInviteToken, token);

      await tester.enterText(
        find.byKey(const Key('invite-otp-field')),
        '123456',
      );
      await tester.pump(const Duration(milliseconds: 1100));
      await tester.pumpAndSettle();

      expect(harness.controller.user?.id, 'invitee-1');
      expect(sharingApi.inviteLookupUserIds, isNot(contains('old-account')));
      expect(sharingApi.inviteLookupUserIds, contains('invitee-1'));
      expect(sharingApi.acceptUserIds, isEmpty);
      expect(sharingApi.acceptCalls, 0);
      expect(find.text('رشاد يريدك معه في عرسه'), findsOneWidget);
      expect(find.byKey(const Key('invite-accept-button')), findsOneWidget);
      expect(find.byKey(const Key('invite-decline-button')), findsOneWidget);
      expect(find.byKey(const Key('participant-home')), findsNothing);

      await _tapVisible(tester, find.byKey(const Key('invite-accept-button')));
      await tester.pumpAndSettle();

      expect(sharingApi.acceptUserIds, ['invitee-1']);
      expect(sharingApi.acceptCalls, 1);
      expect(find.byKey(const Key('participant-home')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'D139: PHONE_REQUIRED ties a number by its code, then accepts again',
    (tester) async {
      final token = _testInviteToken();
      final harness = await _authHarness();
      harness.repository.authenticateOnVerify = true;
      final sharingApi = _FakeSharingApi(
        invites: [_invite(token: token)],
        currentUserId: () => harness.controller.user?.id,
      )..phoneRequiredOnce = true;

      await _pumpBoundaryLinkedInviteScreen(
        tester,
        harness,
        token: token,
        sharingApi: sharingApi,
        startGuestAtInvite: true,
      );
      await _openOtpStep(tester);
      await tester.enterText(
        find.byKey(const Key('invite-otp-field')),
        '123456',
      );
      await tester.pump(const Duration(milliseconds: 1100));
      await tester.pumpAndSettle();
      // As the app root does (AarastAuthFlowRedirector).
      harness.controller.phoneLinkPrompt = (reason) =>
          AuthActionGuard.linkPhone(
            tester.element(find.byType(InviteDecisionScreen)),
            reason: reason,
          );

      await _tapVisible(tester, find.byKey(const Key('invite-accept-button')));
      await tester.pumpAndSettle();

      expect(sharingApi.acceptCalls, 1);
      expect(find.text('إضافة رقم الجوال'), findsOneWidget);
      expect(find.textContaining('قبول الدعوة يحتاج رقم جوال'), findsWidgets);
      await tester.enterText(
        find.byKey(const ValueKey('account-code-phone')),
        '777123456',
      );
      await tester.tap(find.byKey(const ValueKey('account-code-submit')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('account-code-field')),
        '246810',
      );
      await tester.tap(find.byKey(const ValueKey('account-code-submit')));
      await tester.pumpAndSettle();

      expect(harness.repository.linkedPhones, [('777 123 456', '246810')]);
      // The same acceptance, sent again by itself.
      expect(sharingApi.acceptCalls, 2);
      expect(find.byKey(const Key('participant-home')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  // NEW-942 (D159): an account made with Google or Apple has no number. Its
  // private link used to ask for the number and its code, then sign the
  // phone in as the number's account (or make one), so the plan joined a
  // second account. The link is read with the open session instead: the
  // server answers PHONE_REQUIRED, the number is linked to this account,
  // and the same account reads and accepts the invite.
  testWidgets(
    'NEW-942: a Google account links the invited number and accepts in itself',
    (tester) async {
      final token = _testInviteToken();
      final harness = await _authHarness();
      harness.repository.phoneLinkUserId = 'google-account';
      expect(
        await harness.controller.signInWithAccountProvider('google'),
        isTrue,
      );
      expect(harness.controller.user?.id, 'google-account');
      expect(harness.controller.user?.phone, isNull);
      final sharingApi = _FakeSharingApi(
        invites: [_invite(token: token)],
        currentUserId: () => harness.controller.user?.id,
        sessionHasNoNumber: () => harness.controller.user?.phone == null,
      );
      // As the app root does (AarastAuthFlowRedirector).
      harness.controller.phoneLinkPrompt = (reason) =>
          AuthActionGuard.linkPhone(
            tester.element(find.byType(InviteDecisionScreen)),
            reason: reason,
          );

      await _pumpBoundaryLinkedInviteScreen(
        tester,
        harness,
        token: token,
        sharingApi: sharingApi,
      );

      // The number is asked for its own account, never as a sign-in.
      expect(find.byKey(const Key('invite-phone-field')), findsNothing);
      expect(find.text('إضافة رقم الجوال'), findsOneWidget);
      expect(find.textContaining('قبول الدعوة يحتاج رقم جوال'), findsWidgets);
      await tester.enterText(
        find.byKey(const ValueKey('account-code-phone')),
        '777123456',
      );
      await tester.tap(find.byKey(const ValueKey('account-code-submit')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('account-code-field')),
        '246810',
      );
      await tester.tap(find.byKey(const ValueKey('account-code-submit')));
      await tester.pumpAndSettle();

      expect(harness.repository.linkedPhones, [('777 123 456', '246810')]);
      expect(find.text('رشاد يريدك معه في عرسه'), findsOneWidget);
      await _tapVisible(tester, find.byKey(const Key('invite-accept-button')));
      await tester.pumpAndSettle();

      expect(harness.repository.inviteRequestCalls, 0);
      expect(harness.repository.verifyCalls, 0);
      expect(harness.controller.user?.id, 'google-account');
      expect(sharingApi.inviteLookupUserIds.toSet(), {'google-account'});
      expect(sharingApi.acceptUserIds, ['google-account']);
      expect(find.byKey(const Key('participant-home')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  // NEW-942: tying a first number needs a recent sign-in on this session
  // (the server's 10 minutes). An older Google session confirms the account
  // in the same sheet, then the number, then the same invite.
  testWidgets(
    'NEW-942: an old Google session confirms in place and comes back to the invite',
    (tester) async {
      final token = _testInviteToken();
      final harness = await _authHarness();
      harness.repository.signInAgainOnFirstPhoneCode = true;
      final sharingApi = await _openAsGoogleAccount(tester, harness, token);

      await _typeNumberToLink(tester);
      // Asked to confirm, in the same sheet; never to sign out.
      expect(
        find.byKey(const ValueKey('account-confirm-step')),
        findsOneWidget,
      );
      expect(find.textContaining('اخرج'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('account-confirm-google')));
      await tester.pumpAndSettle();

      expect(harness.repository.accountConfirmations, ['google']);
      // The same number, asked again by itself.
      expect(harness.repository.firstPhoneCodeRequests, 2);
      await _typeLinkCode(tester);

      expect(find.text('رشاد يريدك معه في عرسه'), findsOneWidget);
      await _tapVisible(tester, find.byKey(const Key('invite-accept-button')));
      await tester.pumpAndSettle();
      expect(harness.controller.user?.id, 'google-account');
      expect(sharingApi.acceptUserIds, ['google-account']);
      expect(harness.repository.verifyCalls, 0);
      expect(find.byKey(const Key('participant-home')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  // NEW-942: the number tied is not the one the invite went to. The server
  // reads it as «not found», like any link the number does not open, and
  // the page says so in its own closed step, with a new invite to ask for.
  testWidgets(
    'NEW-942: a linked number the invite was not sent to reaches «not for this number»',
    (tester) async {
      final token = _testInviteToken();
      final harness = await _authHarness();
      final sharingApi = await _openAsGoogleAccount(
        tester,
        harness,
        token,
        inviteForAnotherNumber: true,
      );

      await _typeNumberToLink(tester);
      await _typeLinkCode(tester);

      expect(find.text('الدعوة لا تُفتح بهذا الرقم'), findsOneWidget);
      expect(find.byKey(const Key('invite-ask-new')), findsOneWidget);
      expect(find.byKey(const ValueKey('invite-load-error')), findsNothing);
      expect(find.byKey(const Key('invite-phone-field')), findsNothing);
      expect(sharingApi.acceptCalls, 0);
      expect(harness.controller.user?.id, 'google-account');
      expect(tester.takeException(), isNull);
    },
  );

  // NEW-942: the number typed belongs to another account (PHONE_IN_USE,
  // said only after its code). The sheet says so; closed, the page reaches
  // «not for this number», and «تغيير الرقم» opens the same sheet again,
  // never the number sign-in that would enter that other account.
  testWidgets(
    'NEW-942: a number of another account reaches «not for this number»',
    (tester) async {
      final token = _testInviteToken();
      final harness = await _authHarness();
      harness.repository.phoneInUseOnLink = true;
      final sharingApi = await _openAsGoogleAccount(tester, harness, token);

      await _typeNumberToLink(tester);
      await _typeLinkCode(tester);
      expect(
        find.byKey(const ValueKey('account-methods-error')),
        findsOneWidget,
      );
      Navigator.of(
        tester.element(find.byKey(const ValueKey('account-code-field'))),
      ).pop();
      await tester.pumpAndSettle();

      expect(find.text('الدعوة لا تُفتح بهذا الرقم'), findsOneWidget);
      expect(find.byKey(const ValueKey('invite-load-error')), findsNothing);
      expect(sharingApi.acceptCalls, 0);

      await _tapVisible(tester, find.text('تغيير الرقم'));
      await tester.pumpAndSettle();
      expect(find.text('إضافة رقم الجوال'), findsOneWidget);
      expect(find.byKey(const Key('invite-phone-field')), findsNothing);
      expect(harness.repository.inviteRequestCalls, 0);
      expect(harness.repository.verifyCalls, 0);
      expect(harness.controller.user?.id, 'google-account');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'an invite accepted on another session opens with «فتح الخطة» and is not accepted twice',
    (tester) async {
      final token = _testInviteToken();
      final harness = await _authHarness();
      harness.repository.authenticateOnVerify = true;
      // D112 (Q-9): from a signed-out phone; an open account for another
      // number is asked to sign out first (the test above).
      final sharingApi = _FakeSharingApi(
        invites: [_invite(token: token, status: 'ACCEPTED')],
        currentUserId: () => harness.controller.user?.id,
      );

      await _pumpBoundaryLinkedInviteScreen(
        tester,
        harness,
        token: token,
        sharingApi: sharingApi,
        startGuestAtInvite: true,
      );
      await _openOtpStep(tester);
      await tester.enterText(
        find.byKey(const Key('invite-otp-field')),
        '123456',
      );
      await tester.pump(const Duration(milliseconds: 1100));
      await tester.pumpAndSettle();

      expect(harness.controller.user?.id, 'invitee-1');
      expect(find.text('فتح الخطة'), findsOneWidget);
      expect(find.text('ادخل الخطة'), findsNothing);
      expect(find.byKey(const Key('invite-accept-button')), findsNothing);
      expect(find.byKey(const Key('participant-home')), findsNothing);
      await _tapVisible(
        tester,
        find.byKey(const Key('invite-open-plan-button')),
      );
      await tester.pumpAndSettle();
      expect(sharingApi.acceptCalls, 0);
      expect(find.byKey(const Key('participant-home')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('an accepted invite without a membership says it ended', (
    tester,
  ) async {
    final token = _testInviteToken();
    final harness = await _authHarness();
    harness.repository.authenticateOnVerify = true;
    final sharingApi = _FakeSharingApi(
      invites: [
        _invite(token: token, status: 'ACCEPTED', withContextKey: false),
      ],
      currentUserId: () => harness.controller.user?.id,
    );

    await _pumpGuestInvite(
      tester,
      harness,
      token: token,
      sharingApi: sharingApi,
    );
    await _openVerifiedInvite(tester);

    expect(find.byKey(const Key('invite-membership-ended')), findsOneWidget);
    expect(find.textContaining('لم يعد هناك وصول إلى الخطة'), findsOneWidget);
    expect(find.byKey(const ValueKey('invite-rights')), findsNothing);
    expect(find.byKey(const Key('invite-open-plan-button')), findsNothing);
    expect(find.byKey(const Key('invite-accept-button')), findsNothing);
    expect(sharingApi.acceptCalls, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a new app account resumes at the explicit invite decision', (
    tester,
  ) async {
    final token = _testInviteToken();
    final harness = await _authHarness();
    harness.repository.authenticateOnRegister = true;
    final sharingApi = _FakeSharingApi(
      invites: [_invite(token: token)],
      currentUserId: () => harness.controller.user?.id,
    );

    await _pumpBoundaryLinkedInviteScreen(
      tester,
      harness,
      token: token,
      sharingApi: sharingApi,
      startGuestAtInvite: true,
    );
    expect(find.byKey(const Key('invite-phone-field')), findsOneWidget);

    expect(
      await harness.controller.register(
        name: 'أحمد',
        phone: '777123456',
        password: 'secret-pass',
        otpCode: '123456',
        resumeInviteToken: token,
      ),
      isTrue,
    );
    await tester.pumpAndSettle();

    expect(harness.controller.user?.id, 'invitee-1');
    expect(sharingApi.inviteLookupUserIds, ['invitee-1']);
    expect(sharingApi.acceptCalls, 0);
    expect(find.byKey(const Key('invite-accept-button')), findsOneWidget);
    expect(find.byKey(const Key('invite-decline-button')), findsOneWidget);
    expect(find.byKey(const Key('participant-home')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a private link proves its phone even when another account is signed in',
    (tester) async {
      final token = _testInviteToken();
      final harness = await _authHarness();
      harness.repository.authenticateOnVerify = true;
      expect(
        await harness.controller.verifyOtp(
          phone: '777000000',
          purpose: 'LOGIN',
          code: '123456',
        ),
        isTrue,
      );
      expect(harness.controller.status, AuthStatus.authenticated);

      await _pumpLinkedInviteScreen(
        tester,
        harness,
        token: token,
        sharingApi: _FakeSharingApi(invites: [_invite(token: token)]),
      );

      expect(find.byKey(const Key('invite-phone-field')), findsOneWidget);
      expect(harness.repository.inviteRequestCalls, 0);
      expect(find.byKey(const ValueKey('invite-inviter-card')), findsNothing);
    },
  );

  testWidgets(
    'J2-01: a link that does not open with the number closes before the code',
    (tester) async {
      final token = _testInviteToken();
      final harness = await _authHarness();
      harness.repository.failInviteRequest = true;
      await _pumpLinkedInviteScreen(
        tester,
        harness,
        token: token,
        sharingApi: _FakeSharingApi(invites: [_invite(token: token)]),
      );

      await tester.enterText(
        find.byKey(const Key('invite-phone-field')),
        '777999999',
      );
      await _tapVisible(
        tester,
        find.byKey(const Key('invite-request-otp-button')),
      );
      await tester.pumpAndSettle();

      expect(harness.repository.inviteRequestCalls, 1);
      expect(harness.repository.verifyCalls, 0);
      // Ended, cancelled, refused, replaced by a newer link or sent to
      // another number: the server tells them apart to no one, so the
      // closed step says all of it once, with the two ways on.
      expect(find.byKey(const Key('invite-phone-field')), findsNothing);
      expect(find.text('الدعوة لا تُفتح بهذا الرقم'), findsOneWidget);
      expect(
        find.text(
          'ربما انتهت، أو وصلت إلى رقم آخر، أو أرسل صاحبها رابطًا جديدًا.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('invite-closed')), findsOneWidget);
      expect(find.byKey(const Key('invite-ask-new')), findsOneWidget);
      expect(find.textContaining('لا دعوة سارية'), findsNothing);

      await _tapVisible(tester, find.text('تغيير الرقم'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('invite-phone-field')), findsOneWidget);
      expect(find.textContaining('لا دعوة سارية'), findsNothing);
    },
  );

  // RA-MO-360 for a participant: no moment ever came to them, so the
  // phone was never asked and the tasks given to them never reached it.
  testWidgets('a plan joined says on its home what the alerts are for, and '
      '«اسمح» asks the phone', (tester) async {
    final harness = await _authHarness();
    harness.repository.authenticateOnVerify = true;
    expect(
      await harness.controller.verifyOtp(
        phone: '777123456',
        purpose: 'LOGIN',
        code: '123456',
      ),
      isTrue,
    );
    final (push, gateway) = (await tester.runAsync(() async {
      final gateway = PluginLikePushGateway();
      final push = PushNotificationsController(
        preferences: await SharedPreferences.getInstance(),
        gateway: gateway,
        registrationApi: RecordingPushRegistry(),
      );
      await push.initialize();
      await push.bindAuthenticatedUser(harness.controller.user?.id);
      return (push, gateway);
    }))!;
    addTearDown(push.dispose);
    final sharingApi = _FakeSharingApi(
      invites: [_invite(id: 'invite-42', token: '')],
      currentUserId: () => harness.controller.user?.id,
    );
    await _pumpLinkedInviteScreen(
      tester,
      harness,
      token: 'invite-42',
      sharingApi: sharingApi,
      push: push,
    );

    await _tapVisible(tester, find.byKey(const Key('invite-accept-button')));
    await tester.pumpAndSettle();
    // The phone's answer about notifications comes off the frame.
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pumpAndSettle();
    }

    expect(find.byKey(const Key('participant-home')), findsOneWidget);
    expect(find.byKey(const ValueKey('push-permission-sheet')), findsOne);
    expect(find.text('نخبرك بما يخصّك'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('push-permission-allow')));
    await tester.pumpAndSettle();
    expect(gateway.permissionRequests, 1);
  });

  testWidgets(
    'J2-02: a signed-in invitee opens an in-app invite notice by its id',
    (tester) async {
      final harness = await _authHarness();
      harness.repository.authenticateOnVerify = true;
      expect(
        await harness.controller.verifyOtp(
          phone: '777123456',
          purpose: 'LOGIN',
          code: '123456',
        ),
        isTrue,
      );
      // The server reads an invite by id for its own invitee and keeps the
      // private token to itself.
      final sharingApi = _FakeSharingApi(
        invites: [_invite(id: 'invite-42', token: '')],
        currentUserId: () => harness.controller.user?.id,
      );
      await _pumpLinkedInviteScreen(
        tester,
        harness,
        token: 'invite-42',
        sharingApi: sharingApi,
      );

      expect(find.byKey(const Key('invite-phone-field')), findsNothing);
      expect(harness.repository.inviteRequestCalls, 0);
      expect(sharingApi.inviteLookups, ['invite-42']);
      expect(find.byKey(const ValueKey('invite-inviter-card')), findsOneWidget);
      expect(find.byKey(const Key('invite-accept-button')), findsOneWidget);
      expect(find.byKey(const Key('invite-decline-button')), findsOneWidget);

      await _tapVisible(tester, find.byKey(const Key('invite-accept-button')));
      await tester.pumpAndSettle();
      expect(sharingApi.acceptKeys, ['invite-42']);
      expect(find.byKey(const Key('participant-home')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'J2-02: an invite notice opened signed out asks to sign in, then returns',
    (tester) async {
      final harness = await _authHarness();
      final sharingApi = _FakeSharingApi(
        invites: [_invite(id: 'invite-42', token: '')],
      );
      await _pumpLinkedInviteScreen(
        tester,
        harness,
        token: 'invite-42',
        sharingApi: sharingApi,
      );

      expect(find.byKey(const Key('invite-phone-field')), findsNothing);
      expect(find.byKey(const Key('invite-closed')), findsOneWidget);
      expect(find.byKey(const Key('invite-ask-new')), findsNothing);
      expect(sharingApi.inviteLookups, isEmpty);
      expect(harness.repository.inviteRequestCalls, 0);

      await _tapVisible(tester, find.byKey(const Key('invite-sign-in-first')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('invite-login-route')), findsOneWidget);
      expect(find.text('/invites/invite-42'), findsOneWidget);
    },
  );

  testWidgets(
    'J2-11: an invite to a plan in the memories hides joining and says why',
    (tester) async {
      final token = _testInviteToken();
      final harness = await _authHarness();
      harness.repository.authenticateOnVerify = true;
      final sharingApi = _FakeSharingApi(invites: [_invite(token: token)])
        ..acceptFailure = const ApiException(
          'الخطة في الذكريات، ولا تُعدَّل',
          statusCode: 409,
          serverCode: 'PLAN_ARCHIVED_READ_ONLY',
        );
      await _pumpGuestInvite(
        tester,
        harness,
        token: token,
        sharingApi: sharingApi,
      );
      await _openVerifiedInvite(tester);
      await _tapVisible(tester, find.byKey(const Key('invite-accept-button')));
      await tester.pumpAndSettle();

      expect(sharingApi.acceptCalls, 1);
      expect(find.byKey(const Key('invite-plan-archived')), findsOneWidget);
      expect(find.text('الخطة في الذكريات، ولا تُعدَّل'), findsOneWidget);
      expect(find.byKey(const Key('invite-accept-button')), findsNothing);
      expect(find.byKey(const Key('participant-home')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('J2-20: the phone step speaks to a man or a woman alike', (
    tester,
  ) async {
    final harness = await _authHarness();
    harness.repository.inviteAccountSetupRequired = true;
    await _pumpGuestInvite(tester, harness);

    // p02: «لو هذا أول دخول» was put to everyone; the name waits for the
    // server's word that this number is new.
    expect(find.text('لو هذا أول دخول في أعرست'), findsNothing);
    expect(
      find.byKey(const ValueKey('invite-account-name-field')),
      findsNothing,
    );
    await _tapVisible(
      tester,
      find.byKey(const Key('invite-request-otp-button')),
    );
    await tester.pumpAndSettle();
    expect(find.text('الرقم الذي وصلت عليه الدعوة مطلوب'), findsOneWidget);

    await _openOtpStep(tester);
    expect(
      find.byKey(const ValueKey('invite-account-name-field')),
      findsOneWidget,
    );
    expect(find.text('الاسم مطلوب لأول دخول في أعرست'), findsOneWidget);
    for (final gendered in ['اكتب', 'تدخل']) {
      expect(find.textContaining(gendered), findsNothing, reason: gendered);
    }
  });

  testWidgets('q02: a first invite makes the account with the same code', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final token = _testInviteToken();
    final harness = await _authHarness();
    harness.repository.inviteAccountSetupRequired = true;
    harness.repository.authenticateOnVerify = true;
    final sharingApi = _FakeSharingApi(invites: [_invite(token: token)]);
    await _pumpGuestInvite(
      tester,
      harness,
      token: token,
      sharingApi: sharingApi,
    );

    await _openOtpStep(tester);
    // D75: the code is on its way; a first visit names the account on the
    // same page as the number, and nothing asks for a password.
    expect(harness.repository.inviteRequestCalls, 1);
    expect(find.byKey(const Key('invite-otp-field')), findsNothing);
    expect(find.text('الاسم مطلوب لأول دخول في أعرست'), findsOneWidget);
    expect(find.text('التالي'), findsOneWidget);
    expect(find.textContaining('كلمة المرور'), findsNothing);

    // Still no name: the step waits and the code is not asked again.
    await _tapVisible(
      tester,
      find.byKey(const Key('invite-request-otp-button')),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('invite-otp-field')), findsNothing);
    expect(harness.repository.inviteRequestCalls, 1);

    await tester.enterText(
      find.byKey(const ValueKey('invite-account-name-field')),
      'أحمد المساهم',
    );
    await _tapVisible(
      tester,
      find.byKey(const Key('invite-request-otp-button')),
    );
    await tester.pumpAndSettle();
    expect(harness.repository.inviteRequestCalls, 1);
    await _scrollUntilVisible(
      tester,
      find.byKey(const Key('invite-otp-field')),
    );
    await tester.enterText(find.byKey(const Key('invite-otp-field')), '123456');
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pumpAndSettle();

    expect(harness.repository.lastVerifiedInviteToken, token);
    expect(harness.repository.lastAccountName, 'أحمد المساهم');
    expect(harness.repository.lastAccountPassword, isNull);
    expect(sharingApi.acceptCalls, 0);
    expect(find.byKey(const Key('invite-accept-button')), findsOneWidget);
    expect(find.byKey(const Key('invite-decline-button')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'a code that proves a number the invite does not open with closes it',
    (tester) async {
      final token = _testInviteToken();
      final harness = await _authHarness();
      harness.repository.verifyErrorCode = 'INVITE_NOT_FOUND_FOR_PHONE';
      final sharingApi = _FakeSharingApi(invites: [_invite(token: token)]);
      await _pumpGuestInvite(
        tester,
        harness,
        token: token,
        sharingApi: sharingApi,
      );

      await _openVerifiedInvite(tester);

      expect(harness.repository.verifyCalls, 1);
      expect(find.text('الدعوة لا تُفتح بهذا الرقم'), findsOneWidget);
      expect(find.byKey(const Key('invite-closed')), findsOneWidget);
      expect(find.byKey(const Key('invite-ask-new')), findsOneWidget);
      expect(find.byKey(const ValueKey('invite-inviter-card')), findsNothing);
      expect(find.byKey(const Key('invite-accept-button')), findsNothing);
      expect(sharingApi.inviteLookupUserIds, isEmpty);

      // «تغيير الرقم» goes back to the number.
      await _tapVisible(tester, find.text('تغيير الرقم'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('invite-phone-field')), findsOneWidget);
    },
  );

  testWidgets('refusing asks first in a journey sheet', (tester) async {
    final token = _testInviteToken();
    final harness = await _authHarness();
    harness.repository.authenticateOnVerify = true;
    final sharingApi = _FakeSharingApi(invites: [_invite(token: token)]);

    await _pumpGuestInvite(
      tester,
      harness,
      token: token,
      sharingApi: sharingApi,
    );
    await _openVerifiedInvite(tester);
    await _tapVisible(tester, find.byKey(const Key('invite-decline-button')));
    await tester.pumpAndSettle();

    expect(find.byType(JourneySheetBody), findsOneWidget);
    expect(find.text('رفض الدعوة؟'), findsOneWidget);
    expect(sharingApi.declineCalls, 0);

    await tester.tap(find.byKey(const Key('invite-confirm-decline-button')));
    await tester.pumpAndSettle();

    expect(sharingApi.declineCalls, 1);
    expect(find.text('هذه الدعوة رُفضت.'), findsOneWidget);
    expect(find.byKey(const Key('invite-accept-button')), findsNothing);
    expect(find.byKey(const Key('participant-home')), findsNothing);
  });

  testWidgets('every right fits 320px at 1.3 text', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final token = _testInviteToken();
    final harness = await _authHarness();
    harness.repository.authenticateOnVerify = true;
    final sharingApi = _FakeSharingApi(
      invites: [
        _invite(
          token: token,
          canViewMoney: true,
          canManageMoney: true,
          canManageTasks: true,
          canManageGuests: true,
          canManageProviders: true,
          canInviteMembers: true,
          canEditPlan: true,
        ),
      ],
    );

    await _pumpGuestInvite(
      tester,
      harness,
      token: token,
      sharingApi: sharingApi,
      textScale: 1.3,
    );
    await _openVerifiedInvite(tester);

    expect(find.text('المال: مشاهدة وتسجيل'), findsOneWidget);
    expect(find.text('المشاركون: إضافة مشاركين إلى الخطة'), findsOneWidget);
    expect(find.byKey(const Key('invite-accept-button')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

/// A guest opens the invite link and proves the phone; the verified account
/// then resumes the same link through the account boundary.
Future<void> _pumpGuestInvite(
  WidgetTester tester,
  _AuthHarness harness, {
  String? token,
  SharingApi? sharingApi,
  double textScale = 1,
}) {
  final link = token ?? _testInviteToken();
  return _pumpBoundaryLinkedInviteScreen(
    tester,
    harness,
    token: link,
    sharingApi: sharingApi ?? _FakeSharingApi(invites: [_invite(token: link)]),
    startGuestAtInvite: true,
    textScale: textScale,
  );
}

Future<_AuthHarness> _authHarness() async {
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  final authStorage = AuthStorage(preferences);
  final repository = _FakeAuthRepository(authStorage);
  final controller = AuthController(repository);
  await controller.restoreSession();
  return _AuthHarness(controller, repository);
}

Future<GoRouter> _pumpLinkedInviteScreen(
  WidgetTester tester,
  _AuthHarness harness, {
  required String token,
  required SharingApi sharingApi,
  PushNotificationsController? push,
}) async {
  final sharing = SharingProvider(sharingApi);
  final accountContexts = await _accountContexts();
  final router = GoRouter(
    initialLocation: '/invites/$token',
    routes: [
      GoRoute(
        path: appRoute('/invites/:token'),
        builder: (context, state) =>
            InviteDecisionScreen(token: state.pathParameters['token'] ?? ''),
      ),
      GoRoute(
        path: appRoute('/home'),
        builder: (context, state) => const Scaffold(
          key: Key('participant-home'),
          body: Text('رئيسية المشارك'),
        ),
      ),
      GoRoute(
        path: appRoute('/register'),
        builder: (context, state) => const Scaffold(
          body: SizedBox(key: Key('invite-registration-route')),
        ),
      ),
      GoRoute(
        path: appRoute('/login'),
        builder: (context, state) => Scaffold(
          key: const Key('invite-login-route'),
          body: Text(state.uri.queryParameters['resume'] ?? ''),
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthController>.value(value: harness.controller),
        ChangeNotifierProvider<SharingProvider>.value(value: sharing),
        ChangeNotifierProvider<AccountContextController>.value(
          value: accountContexts,
        ),
        if (push != null)
          ChangeNotifierProvider<PushNotificationsController>.value(
            value: push,
          ),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        routerConfig: router,
        // As in the app: the bridge stands above every shell.
        builder: push == null
            ? null
            : (context, child) => AarastPushLifecycleBridge(
                router: router,
                authenticatedUserId: harness.controller.user?.id,
                child: child!,
              ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

Future<void> _pumpBoundaryLinkedInviteScreen(
  WidgetTester tester,
  _AuthHarness harness, {
  required String token,
  required SharingApi sharingApi,
  bool startGuestAtInvite = false,
  double textScale = 1,
}) async {
  _harnessTextScale = textScale;
  if (harness.controller.user != null) {
    harness.controller.claimPendingAuthenticatedEntry();
  }
  final accountContexts = await _accountContexts();
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthController>.value(value: harness.controller),
        ChangeNotifierProvider<AccountContextController>.value(
          value: accountContexts,
        ),
      ],
      child: _AccountBoundaryInviteHarness(
        token: token,
        sharingApi: sharingApi,
        startGuestAtInvite: startGuestAtInvite,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _AccountBoundaryInviteHarness extends StatelessWidget {
  const _AccountBoundaryInviteHarness({
    required this.token,
    required this.sharingApi,
    this.startGuestAtInvite = false,
  });

  final String token;
  final SharingApi sharingApi;
  final bool startGuestAtInvite;

  @override
  Widget build(BuildContext context) {
    final userId = context.select<AuthController, String?>(
      (auth) => auth.user?.id,
    );
    return AarastSessionBoundary(
      identity: 'account:${userId ?? 'guest'}',
      builder: (_) => _BoundaryInviteRouterApp(
        token: token,
        sharingApi: sharingApi,
        initialLocation:
            userId == 'old-account' ||
                userId == 'google-account' ||
                (userId == null && startGuestAtInvite)
            ? '/invites/$token'
            : '/holding',
      ),
    );
  }
}

class _BoundaryInviteRouterApp extends StatefulWidget {
  const _BoundaryInviteRouterApp({
    required this.token,
    required this.sharingApi,
    required this.initialLocation,
  });

  final String token;
  final SharingApi sharingApi;
  final String initialLocation;

  @override
  State<_BoundaryInviteRouterApp> createState() =>
      _BoundaryInviteRouterAppState();
}

class _BoundaryInviteRouterAppState extends State<_BoundaryInviteRouterApp> {
  late final GoRouter _router = GoRouter(
    initialLocation: widget.initialLocation,
    routes: [
      GoRoute(
        path: '/holding',
        builder: (context, state) => const Scaffold(
          body: SizedBox(key: Key('new-account-holding-route')),
        ),
      ),
      GoRoute(
        path: appRoute('/login'),
        builder: (context, state) =>
            const Scaffold(body: SizedBox(key: Key('post-logout-login-route'))),
      ),
      GoRoute(
        path: appRoute('/invites/:token'),
        builder: (context, state) =>
            InviteDecisionScreen(token: state.pathParameters['token'] ?? ''),
      ),
      GoRoute(
        path: appRoute('/home'),
        builder: (context, state) => const Scaffold(
          key: Key('participant-home'),
          body: Text('رئيسية المشارك'),
        ),
      ),
    ],
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<SharingProvider>(
      create: (_) => SharingProvider(widget.sharingApi),
      child: MaterialApp.router(
        theme: AppTheme.light(),
        routerConfig: _router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: appTextScaler(_harnessTextScale)),
          child: AarastAuthFlowRedirector(
            router: _router,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}

/// NEW-942: signs in with Google (an account without a number) and opens
/// the private link; the sheet that ties a number is open.
Future<_FakeSharingApi> _openAsGoogleAccount(
  WidgetTester tester,
  _AuthHarness harness,
  String token, {
  bool inviteForAnotherNumber = false,
}) async {
  harness.repository.phoneLinkUserId = 'google-account';
  expect(await harness.controller.signInWithAccountProvider('google'), isTrue);
  final sharingApi = _FakeSharingApi(
    invites: [_invite(token: token)],
    currentUserId: () => harness.controller.user?.id,
    sessionHasNoNumber: () => harness.controller.user?.phone == null,
    inviteNotForSession: () => inviteForAnotherNumber,
  );
  // As the app root does (AarastAuthFlowRedirector).
  harness.controller.phoneLinkPrompt = (reason) => AuthActionGuard.linkPhone(
    tester.element(find.byType(InviteDecisionScreen)),
    reason: reason,
  );
  await _pumpBoundaryLinkedInviteScreen(
    tester,
    harness,
    token: token,
    sharingApi: sharingApi,
  );
  expect(find.text('إضافة رقم الجوال'), findsOneWidget);
  return sharingApi;
}

Future<void> _typeNumberToLink(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const ValueKey('account-code-phone')),
    '777123456',
  );
  await tester.tap(find.byKey(const ValueKey('account-code-submit')));
  await tester.pumpAndSettle();
}

Future<void> _typeLinkCode(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const ValueKey('account-code-field')),
    '246810',
  );
  await tester.tap(find.byKey(const ValueKey('account-code-submit')));
  await tester.pumpAndSettle();
}

Future<void> _openVerifiedInvite(WidgetTester tester) async {
  await _openOtpStep(tester);
  await _scrollUntilVisible(tester, find.byKey(const Key('invite-otp-field')));
  await tester.enterText(find.byKey(const Key('invite-otp-field')), '123456');
  await tester.pump(const Duration(milliseconds: 1100));
  await tester.pumpAndSettle();
}

Future<void> _openOtpStep(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const Key('invite-phone-field')),
    '777123456',
  );
  await _tapVisible(tester, find.byKey(const Key('invite-request-otp-button')));
  await tester.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await _scrollUntilVisible(tester, finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
}

Future<void> _scrollUntilVisible(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      300,
      scrollable: find.byType(Scrollable).last,
    );
  } else {
    await tester.ensureVisible(finder);
  }
}

Future<AccountContextController> _accountContexts({
  List<String> planIds = const ['plan-1'],
}) async {
  final preferences = await SharedPreferences.getInstance();
  return AccountContextController(
    contextsApi: _InviteContextsGateway([
      for (final planId in planIds)
        accountContext(role: AccountContextRole.contributor, planId: planId),
    ]),
    authStorage: AuthStorage(preferences),
    setActiveWeddingPlan: (_) async {},
  );
}

class _InviteContextsGateway implements AccountContextsGateway {
  const _InviteContextsGateway(this.contexts);

  final List<AccountContext> contexts;

  @override
  Future<List<AccountContext>> listContexts() async => contexts;

  @override
  Future<AccountContext> validateContext(String contextKey) async =>
      contexts.firstWhere((context) => context.contextKey == contextKey);
}

class _AuthHarness {
  const _AuthHarness(this.controller, this.repository);

  final AuthController controller;
  final _FakeAuthRepository repository;
}

PlanInvite _invite({
  String id = 'invite-1',
  String weddingPlanId = 'plan-1',
  String weddingPlanTitle = 'عرس رشاد وسارة',
  String token = 'token-1',
  String status = 'PENDING',
  bool withContextKey = true,
  bool canViewMoney = false,
  bool canEditPlan = false,
  bool canManageTasks = false,
  bool canManageGuests = false,
  bool canManageProviders = false,
  bool canInviteMembers = false,
  bool canManageMoney = false,
  DateTime? weddingDate,
  String? weddingCity,
  String inviterName = 'رشاد',
  String? planPersona,
  bool? inviterIsOwner,
}) {
  return PlanInvite(
    id: id,
    weddingPlanId: weddingPlanId,
    token: token,
    contextKey: status == 'ACCEPTED' && withContextKey
        ? 'plan:$weddingPlanId:contributor'
        : null,
    role: 'HELPER',
    status: status,
    expiresAt: DateTime(2026),
    canViewMoney: canViewMoney,
    canEditPlan: canEditPlan,
    canManageTasks: canManageTasks,
    canManageGuests: canManageGuests,
    canManageProviders: canManageProviders,
    canInviteMembers: canInviteMembers,
    canManageMoney: canManageMoney,
    weddingPlanTitle: weddingPlanTitle,
    inviterName: inviterName,
    planPersona: planPersona,
    inviterIsOwner: inviterIsOwner,
    weddingDate: weddingDate,
    weddingCity: weddingCity,
  );
}

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository(AuthStorage storage)
    : super(ApiClient(tokenProvider: () async => null), storage);

  int requestCalls = 0;
  int inviteRequestCalls = 0;
  int verifyCalls = 0;
  String? lastInviteToken;
  String? lastVerifiedInviteToken;
  String? lastAccountName;
  String? lastAccountPassword;
  bool failVerify = false;
  bool failInviteRequest = false;
  String? verifyErrorCode;
  bool authenticateOnVerify = false;
  bool authenticateOnRegister = false;
  bool inviteAccountSetupRequired = false;
  Completer<void>? verifyGate;
  String otpDeliveryStatus = 'PENDING';

  @override
  Future<AuthResponse> register({
    required String name,
    required String phone,
    required String password,
    String? otpCode,
    String? phoneProof,
    SessionAdmission? admit,
  }) async {
    if (!authenticateOnRegister) {
      throw const ApiException('Unexpected registration');
    }
    return AuthResponse(
      accessToken: 'registered-access-token',
      refreshToken: 'registered-refresh-token',
      refreshTokenExpiresAt: appNow().add(const Duration(days: 30)),
      user: const SafeUser(
        id: 'invitee-1',
        name: 'أحمد',
        phone: '+967777123456',
        role: 'USER',
        status: 'ACTIVE',
      ),
    );
  }

  @override
  Future<OtpRequestResult> requestOtp({
    required String phone,
    required String purpose,
  }) async {
    requestCalls += 1;
    return OtpRequestResult(
      phone: phone,
      purpose: purpose,
      expiresAt: appNow().add(const Duration(minutes: 5)),
      delivery: 'WHATSAPP',
      deliveryStatus: otpDeliveryStatus,
    );
  }

  @override
  Future<OtpVerifyResult> verifyInviteOtp({
    required String token,
    required String phone,
    required String code,
    String? name,
    String? password,
    SessionAdmission? admit,
  }) {
    lastVerifiedInviteToken = token;
    lastAccountName = name;
    lastAccountPassword = password;
    return verifyOtp(phone: phone, purpose: 'LOGIN', code: code);
  }

  @override
  Future<OtpRequestResult> requestInviteOtp({
    required String token,
    required String phone,
  }) async {
    requestCalls += 1;
    inviteRequestCalls += 1;
    lastInviteToken = token;
    if (failInviteRequest) {
      throw const ApiException(
        'No active invitation matches this phone',
        statusCode: 404,
        serverCode: 'INVITE_NOT_FOUND_FOR_PHONE',
      );
    }
    return OtpRequestResult(
      phone: phone,
      purpose: 'LOGIN',
      expiresAt: appNow().add(const Duration(minutes: 5)),
      delivery: 'WHATSAPP',
      deliveryStatus: otpDeliveryStatus,
      accountSetupRequired: inviteAccountSetupRequired,
    );
  }

  @override
  Future<OtpVerifyResult> verifyOtp({
    required String phone,
    required String purpose,
    required String code,
    SessionAdmission? admit,
  }) async {
    verifyCalls += 1;
    await verifyGate?.future;
    if (verifyErrorCode != null) {
      throw ApiException(
        'Account not found after phone proof',
        statusCode: 404,
        serverCode: verifyErrorCode,
      );
    }
    if (failVerify) {
      throw const ApiException('OTP code is invalid or expired');
    }
    return OtpVerifyResult(
      verified: true,
      phone: phone,
      purpose: purpose,
      user: authenticateOnVerify
          ? phone.replaceAll(RegExp(r'\D'), '').endsWith('000000')
                ? const SafeUser(
                    id: 'old-account',
                    name: 'الحساب السابق',
                    phone: '+967777000000',
                    role: 'USER',
                    status: 'ACTIVE',
                  )
                : const SafeUser(
                    id: 'invitee-1',
                    name: 'أحمد',
                    phone: '+967777123456',
                    role: 'USER',
                    status: 'ACTIVE',
                  )
          : null,
      accessToken: authenticateOnVerify ? 'verified-access-token' : null,
    );
  }

  @override
  Future<void> logout() async {}

  /// D139 (4): the first number of an account without one.
  final List<(String, String)> linkedPhones = [];

  /// The account a number is linked to: linking keeps the account.
  String phoneLinkUserId = 'invitee-1';

  /// Google's sign-in, for an account made with it: no number.
  @override
  Future<AuthResponse?> signInWithAccountProvider(
    String provider, {
    SessionAdmission? admit,
    void Function(AccountCredential proof)? chosen,
  }) async => AuthResponse(
    accessToken: 'google-access-token',
    refreshToken: 'google-refresh-token',
    refreshTokenExpiresAt: appNow().add(const Duration(days: 30)),
    user: const SafeUser(
      id: 'google-account',
      name: 'سارة',
      role: 'USER',
      status: 'ACTIVE',
    ),
  );

  /// The server's 10 minutes have passed: the first code asks to confirm
  /// the account first (`ACCOUNT_SIGN_IN_AGAIN`).
  bool signInAgainOnFirstPhoneCode = false;
  int firstPhoneCodeRequests = 0;

  /// The number belongs to another account, said after its code.
  bool phoneInUseOnLink = false;
  final List<String> accountConfirmations = [];

  @override
  Future<OtpRequestResult> requestFirstPhoneCode(String phone) async {
    firstPhoneCodeRequests += 1;
    if (signInAgainOnFirstPhoneCode && accountConfirmations.isEmpty) {
      throw const ApiException(
        'confirm',
        statusCode: 403,
        serverCode: 'ACCOUNT_SIGN_IN_AGAIN',
      );
    }
    return OtpRequestResult(
      phone: phone,
      purpose: 'VERIFY_PHONE',
      expiresAt: appNow().add(const Duration(minutes: 5)),
      delivery: 'WHATSAPP',
      deliveryStatus: 'DELIVERED',
    );
  }

  @override
  Future<LinkedAccountMethods> linkedAccountMethods() async =>
      const LinkedAccountMethods(google: true);

  @override
  Future<AccountOptions> accountSignInOptions() async =>
      (google: true, apple: false, email: false);

  @override
  Future<bool> confirmAccountWithProvider(String provider) async {
    accountConfirmations.add(provider);
    return true;
  }

  @override
  Future<SafeUser> linkFirstPhone(String phone, String code) async {
    if (phoneInUseOnLink) {
      throw const ApiException(
        'هذا الرقم مستخدم في حساب آخر.',
        statusCode: 409,
        serverCode: 'PHONE_IN_USE',
      );
    }
    linkedPhones.add((phone, code));
    return SafeUser(
      id: phoneLinkUserId,
      name: 'أحمد',
      phone: '+967777123456',
      role: 'USER',
      status: 'ACTIVE',
    );
  }
}

class _FakeSharingApi extends SharingApi {
  _FakeSharingApi({
    this.invites = const [],
    this.currentUserId,
    this.sessionHasNoNumber,
    this.inviteNotForSession,
  }) : super(ApiClient(tokenProvider: () async => null));

  /// The invite went to another number than the session's: «not found».
  final bool Function()? inviteNotForSession;

  final List<PlanInvite> invites;
  final String? Function()? currentUserId;

  /// NEW-942: the server reads, accepts and refuses an invite only for a
  /// session with a verified number, and answers PHONE_REQUIRED otherwise.
  final bool Function()? sessionHasNoNumber;

  static const _phoneRequired = ApiException(
    'قبول الدعوة يحتاج رقم جوال موثّقًا في حسابك.',
    statusCode: 409,
    serverCode: 'PHONE_REQUIRED',
  );
  int acceptCalls = 0;
  int declineCalls = 0;
  ApiException? acceptFailure;

  /// The server refuses the first acceptance for an account without a
  /// number (D139 (4)), then takes it.
  bool phoneRequiredOnce = false;
  final List<String?> inviteLookupUserIds = [];
  final List<String> inviteLookups = [];
  final List<String?> acceptUserIds = [];
  final List<String> acceptKeys = [];

  /// The private token of a link, or the invite's id for its own invitee
  /// (the in-app notice).
  PlanInvite _find(String key) => invites.singleWhere(
    (invite) =>
        (invite.token.isNotEmpty && invite.token == key) || invite.id == key,
  );

  @override
  Future<List<PlanInvite>> getMyInvites() async => invites;

  @override
  Future<PlanInvite> getInvite(String token) async {
    if (sessionHasNoNumber?.call() ?? false) throw _phoneRequired;
    if (inviteNotForSession?.call() ?? false) {
      throw const ApiException('Invite not found', statusCode: 404);
    }
    inviteLookupUserIds.add(currentUserId?.call());
    inviteLookups.add(token);
    return _find(token);
  }

  @override
  Future<AcceptedPlanInvite> acceptInvite(String token) async {
    acceptCalls += 1;
    if (sessionHasNoNumber?.call() ?? false) throw _phoneRequired;
    acceptUserIds.add(currentUserId?.call());
    acceptKeys.add(token);
    if (phoneRequiredOnce) {
      phoneRequiredOnce = false;
      throw const ApiException(
        'قبول الدعوة يحتاج رقم جوال مؤكدًا في حسابك.',
        statusCode: 409,
        serverCode: 'PHONE_REQUIRED',
      );
    }
    if (acceptFailure case final failure?) throw failure;
    final invite = _withStatus(_find(token), 'ACCEPTED');
    final now = DateTime(2026);
    return AcceptedPlanInvite(
      invite: invite,
      member: SharedMember(
        id: 'member-1',
        weddingPlanId: invite.weddingPlanId,
        userId: 'invitee-1',
        role: invite.role,
        canViewMoney: invite.canViewMoney,
        canManageTasks: invite.canManageTasks,
        canManageMoney: invite.canManageMoney,
        createdAt: now,
        updatedAt: now,
      ),
      contextKey: 'plan:${invite.weddingPlanId}:contributor',
    );
  }

  @override
  Future<PlanInvite> declineInvite(String token) async {
    declineCalls += 1;
    return _withStatus(_find(token), 'DECLINED');
  }
}

PlanInvite _withStatus(PlanInvite invite, String status) {
  return PlanInvite(
    id: invite.id,
    weddingPlanId: invite.weddingPlanId,
    token: invite.token,
    role: invite.role,
    status: status,
    expiresAt: invite.expiresAt,
    canViewMoney: invite.canViewMoney,
    canEditPlan: invite.canEditPlan,
    canManageTasks: invite.canManageTasks,
    canManageGuests: invite.canManageGuests,
    canManageProviders: invite.canManageProviders,
    canInviteMembers: invite.canInviteMembers,
    canManageMoney: invite.canManageMoney,
    name: invite.name,
    phone: invite.phone,
    email: invite.email,
    weddingPlanTitle: invite.weddingPlanTitle,
    inviterName: invite.inviterName,
    planPersona: invite.planPersona,
    inviterIsOwner: invite.inviterIsOwner,
    weddingDate: invite.weddingDate,
    weddingCity: invite.weddingCity,
  );
}

/// The text size the boundary app shows, set by each pump.
double _harnessTextScale = 1;
