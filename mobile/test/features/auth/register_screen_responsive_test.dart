import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/storage/auth_storage.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/features/auth/data/auth_repository.dart';
import 'package:aarast_mobile/features/auth/models/auth_otp.dart';
import 'package:aarast_mobile/features/auth/providers/auth_controller.dart';
import 'package:aarast_mobile/features/auth/screens/register_screen.dart';
import 'package:aarast_mobile/features/onboarding/data/guest_onboarding_storage.dart';
import 'package:aarast_mobile/features/onboarding/models/guest_onboarding_draft.dart';
import 'package:aarast_mobile/features/onboarding/models/wedding_location_draft.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../support/app_text_scale.dart';
import '../../support/facts.dart';

void main() {
  // The provider's account is its own screen now (p01,
  // provider_register_screen_test.dart); its city and category moved to the
  // joining steps (provider_apply_screen_test.dart).
  testWidgets('RegisterScreen is RTL and overflow-free at 320px', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 800);
    addTearDown(tester.view.reset);

    final auth = await _authController();
    await _pumpRegister(tester, auth: auth, textScale: 1.3);
    await tester.pump();

    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(find.text('حساب جديد'), findsOneWidget);
    // D194: a name, the number and the password the account is entered with.
    expect(find.byType(TextField), findsNWidgets(3));
    expect(find.byKey(const ValueKey('journey-phone-input')), findsOneWidget);
    expect(find.byKey(const ValueKey('register-password')), findsOneWidget);
    expect(find.text('البريد الإلكتروني اختياري'), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('register-submit')),
        matching: find.text('أرسل الرمز'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('register-login')), findsOneWidget);
    // D139: the other ways in are read from the server under the form;
    // that read ends before the test does.
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  // D194: sign-up asks a password of 8 or more; a shorter one sends
  // nothing. The code request still carries only the name and the number
  // (the password goes with the code, verified_registration_repository_test).
  testWidgets('customer registration needs a password of 8 or more at 320px', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 800);
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final storage = AuthStorage(preferences);
    final repository = _RecordingRegistrationRepository(
      ApiClient(tokenProvider: storage.readAccessToken),
      storage,
    );
    final auth = AuthController(repository);
    await _pumpRegister(tester, auth: auth, textScale: 1.3);
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'مستخدم جديد');
    await tester.enterText(
      find.byKey(const ValueKey('journey-phone-input')),
      '777123456',
    );
    // The keyboard's «done» on the last field sends, as the button does.
    final password = find.descendant(
      of: find.byKey(const ValueKey('register-password')),
      matching: find.byType(TextField),
    );
    await tester.enterText(password, '');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('اختر كلمة مرور'), findsOneWidget);
    expect(repository.startCalls, 0);

    await tester.enterText(password, 'short');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('قصيرة. اجعلها 8 أحرف أو أكثر'), findsOneWidget);
    expect(repository.startCalls, 0);

    await tester.enterText(password, 'long-enough');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(repository.startCalls, 1);
    expect(repository.lastName, 'مستخدم جديد');
    expect(repository.lastPhone, '+967777123456');
    expect(find.text('تعذر إرسال رمز إنشاء الحساب للاختبار.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a lost connection says so and keeps the kept plan safe', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final storage = AuthStorage(preferences);
    final repository = _RecordingRegistrationRepository(
      ApiClient(tokenProvider: storage.readAccessToken),
      storage,
      failure: const ApiException('offline', isNetworkFailure: true),
    );
    final auth = AuthController(repository);
    final guest = await _keptPlan(preferences);
    await _pumpRegister(tester, auth: auth, guest: guest);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('journey-phone-input')),
      '777123456',
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('register-password')),
        matching: find.byType(TextField),
      ),
      'long-enough',
    );
    final submit = find.byKey(const ValueKey('register-submit'));
    await tester.scrollUntilVisible(
      submit,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(auth.failedOffline, isTrue);
    expect(
      find.text(
        // Changed on purpose (Q-32): without «الخادم».
        'لم نتمكن من إرسال الرمز، فلا اتصال الآن. خطتك محفوظة على هذا الجوال.',
      ),
      findsOneWidget,
    );
    expect(find.text('أرسل الرمز مجددًا'), findsOneWidget);
    // The server's own words are not repeated over the warning.
    expect(find.text('offline'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  // Field test Q09: "required" stayed under a field after it was filled.
  testWidgets('a required error clears as soon as the field is filled', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);

    final auth = await _authController();
    await _pumpRegister(tester, auth: auth);
    await tester.pumpAndSettle();

    final submit = find.byKey(const ValueKey('register-submit'));
    await tester.scrollUntilVisible(
      submit,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(submit);
    await tester.pumpAndSettle();
    // Changed on purpose (UX critique): the field says what to do.
    expect(find.text('اكتب رقم جوالك'), findsOneWidget);
    expect(find.text('اكتب اسمك'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('journey-phone-input')),
      '777123456',
    );
    await tester.pumpAndSettle();

    expect(find.text('اكتب رقم جوالك'), findsNothing);
    expect(find.text('اكتب اسمك'), findsOneWidget);
  });

  // a08b: the plan kept on the phone is named, and its name is not asked
  // again; only the number and the password are (D194).
  for (final textScale in [1.0, 2.0]) {
    testWidgets('saving a kept plan asks only the phone and password at 320px '
        'and ${textScale}x text', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 760);
      addTearDown(tester.view.reset);

      final auth = await _authController();
      final preferences = await SharedPreferences.getInstance();
      final guest = await _keptPlan(preferences);
      await _pumpRegister(
        tester,
        auth: auth,
        guest: guest,
        textScale: textScale,
      );
      await tester.pumpAndSettle();

      expect(find.text('احفظ خطتك'), findsOneWidget);
      final strip = find.text(
        facts('عرس محمد · صنعاء · 3 بنود'),
        skipOffstage: false,
      );
      await tester.ensureVisible(strip);
      await tester.pumpAndSettle();
      expect(find.text(facts('عرس محمد · صنعاء · 3 بنود')), findsOneWidget);
      expect(find.byType(TextField, skipOffstage: false), findsNWidgets(2));
      expect(
        find.byKey(const ValueKey('journey-phone-input'), skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('register-password'), skipOffstage: false),
        findsOneWidget,
      );
      expect(find.text('اسمك', skipOffstage: false), findsNothing);
      // D139 (layout C): the main button is under the field, in the page's
      // scroll.
      final submit = find.byKey(const ValueKey('register-submit'));
      await tester.scrollUntilVisible(
        submit,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.descendant(of: submit, matching: find.text('أرسل الرمز')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}

Future<GuestOnboardingStorage> _keptPlan(SharedPreferences preferences) async {
  final guest = GuestOnboardingStorage(preferences);
  await guest.saveDraft(
    GuestOnboardingDraft.quickLocalPlanSetup(
      planName: 'عرس محمد',
      persona: GuestPersona.groom,
      location: WeddingLocationDraft.fromLegacyFields(
        governorate: 'صنعاء',
        city: 'صنعاء',
      ),
      weddingDate: null,
      currency: 'YER',
      startingItemNames: const ['القاعة', 'الذهب', 'الكسوة'],
    ).copyWith(
      guestPlanId: 'local-guest-1',
      createdAt: DateTime(2026, 10, 23),
      isGuestPlan: true,
      needsSync: true,
    ),
  );
  return guest;
}

Future<void> _pumpRegister(
  WidgetTester tester, {
  required AuthController auth,
  GuestOnboardingStorage? guest,
  double textScale = 1,
}) {
  return tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthController>.value(value: auth),
        if (guest != null) Provider<GuestOnboardingStorage>.value(value: guest),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('ar'),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: appTextScaler(textScale)),
          child: child!,
        ),
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: RegisterScreen(),
        ),
      ),
    ),
  );
}

Future<AuthController> _authController() async {
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  final storage = AuthStorage(preferences);
  final client = ApiClient(tokenProvider: storage.readAccessToken);
  return AuthController(AuthRepository(client, storage));
}

class _RecordingRegistrationRepository extends AuthRepository {
  _RecordingRegistrationRepository(
    super.apiClient,
    super.authStorage, {
    this.failure = const ApiException('تعذر إرسال رمز إنشاء الحساب للاختبار.'),
  });

  final ApiException failure;
  int startCalls = 0;
  String? lastName;
  String? lastPhone;

  @override
  Future<OtpRequestResult> startRegistration({
    required String name,
    required String phone,
  }) async {
    startCalls += 1;
    lastName = name;
    lastPhone = phone;
    throw failure;
  }
}
