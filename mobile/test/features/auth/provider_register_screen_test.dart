import 'package:aarast_mobile/core/experience_v3/aarast_journey.dart';
import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/phone/yemeni_phone_normalizer.dart';
import 'package:aarast_mobile/core/routing/app_router.dart';
import 'package:aarast_mobile/core/storage/auth_storage.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/features/auth/data/auth_repository.dart';
import 'package:aarast_mobile/features/auth/models/auth_otp.dart';
import 'package:aarast_mobile/features/auth/providers/auth_controller.dart';
import 'package:aarast_mobile/features/auth/screens/otp_screen.dart';
import 'package:aarast_mobile/features/auth/screens/provider_register_screen.dart';
import 'package:aarast_mobile/features/auth/screens/register_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../support/app_route_table.dart';
import '../../support/app_text_scale.dart';

// p01 «حساب مزود»: the provider's own account. The business is asked after
// the WhatsApp code, in the joining steps.

void main() {
  testWidgets('p01 draws the account fields and the code note', (tester) async {
    final repository = await _repository();
    await _pump(tester, repository);

    expect(find.text('استقبال طلبات العرسان'), findsOneWidget);
    expect(
      find.text('مكان لنشاطك في أعرست، تصلك منه طلبات عروض الأسعار.'),
      findsOneWidget,
    );
    expect(find.text('الاسم'), findsOneWidget);
    expect(find.text('رقم جوالك'), findsOneWidget);
    // D194: the account is the number, proven once by a WhatsApp code, and
    // the password it is entered with.
    expect(find.byType(TextField), findsNWidgets(3));
    expect(find.byKey(const Key('provider-register-password')), findsOneWidget);
    // NEW-965: the joining steps that follow the code are the application's
    // own five (its «الخطوة 1 من 5»), the photos among them.
    expect(find.text('بعد رمز واتساب، 5 خطوات'), findsOneWidget);
    for (final step in [
      'النشاط ونوعه',
      'مكان العمل',
      'صور من شغلك',
      'الخدمة وسعرها',
      'معاينة الإعلان وإرساله، ثم المراجعة',
    ]) {
      expect(find.text(step), findsOneWidget);
    }
    await tester.scrollUntilVisible(
      find.byKey(const Key('provider-register-submit')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.widgetWithText(JourneyButton, 'أرسل الرمز'), findsOneWidget);
    // Nothing about the business is asked here any more.
    expect(find.text('المدينة'), findsNothing);
    expect(find.text('اسم النشاط'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an empty press names each missing field and sends nothing', (
    tester,
  ) async {
    final repository = await _repository();
    await _pump(tester, repository);

    await _submit(tester);
    await tester.pumpAndSettle();

    // Changed on purpose (UX critique): «مطلوب» was a form's word; the
    // field says what to do.
    expect(find.text('اكتب اسمك'), findsOneWidget);
    expect(find.text('اكتب رقم جوالك'), findsOneWidget);
    expect(find.text('اختر كلمة مرور'), findsOneWidget);
    expect(repository.starts, isEmpty);

    await tester.enterText(
      find.byKey(const Key('provider-register-name')).first,
      'علي الشامي',
    );
    await tester.pumpAndSettle();
    expect(find.text('اكتب اسمك'), findsNothing);
    expect(find.text('اكتب رقم جوالك'), findsOneWidget);
  });

  testWidgets('the account is started and the code screen leads to joining', (
    tester,
  ) async {
    final repository = await _repository();
    final router = await _pump(tester, repository);

    await _fill(tester);
    await _submit(tester);
    await tester.pumpAndSettle();

    expect(repository.starts, [
      ('علي الشامي', normalizeYemeniPhone('773210455')),
    ]);
    expect(router.state.uri.path, AppRouter.otp);
    final args = router.state.extra! as OtpScreenArgs;
    expect(args.purpose, 'REGISTER');
    expect(args.successLocation, AppRouter.providerApply);
    expect(args.registration?.name, 'علي الشامي');
    // D194: the password goes with the code, never with the code request.
    expect(args.registration?.password, 'long-enough');
  });

  testWidgets('a provider page that sent the person here is kept', (
    tester,
  ) async {
    final repository = await _repository();
    final router = await _pump(
      tester,
      repository,
      resume: AppRouter.providerDashboard,
    );

    await _fill(tester);
    await _submit(tester);
    await tester.pumpAndSettle();

    final args = router.state.extra! as OtpScreenArgs;
    expect(args.successLocation, AppRouter.providerDashboard);
  });

  // D75 replaced the password length guards: a wrong number is refused on
  // the phone, and nothing is sent.
  testWidgets('a number that is not Yemeni is refused on the phone', (
    tester,
  ) async {
    final repository = await _repository();
    await _pump(tester, repository);

    await _fill(tester, phone: '12345');
    await _submit(tester);
    await tester.pumpAndSettle();
    expect(find.text('رقم الجوال غير صحيح'), findsOneWidget);
    expect(repository.starts, isEmpty);
  });

  testWidgets('the server refusal is shown above the link', (tester) async {
    final repository = await _repository(failStart: true);
    await _pump(tester, repository);

    await _fill(tester);
    await _submit(tester);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('provider-register-error')), findsOneWidget);
    expect(find.text('الرقم مسجّل من قبل.'), findsOneWidget);
  });

  testWidgets('«عندي حساب؟» signs in and comes back to joining', (
    tester,
  ) async {
    final repository = await _repository();
    final router = await _pump(tester, repository);

    await tester.tap(find.byKey(const Key('provider-register-login')));
    await tester.pumpAndSettle();

    expect(router.state.uri.path, AppRouter.login);
    expect(router.state.uri.queryParameters['resume'], AppRouter.providerApply);
  });

  testWidgets('p01 fits 320 points with the largest text', (tester) async {
    final repository = await _repository();
    await _pump(tester, repository, width: 320, textScale: 1.3);

    // D139 (layout C): the main button is under the fields, in the page's
    // scroll.
    await tester.scrollUntilVisible(
      find.byKey(const Key('provider-register-submit')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await _submit(tester);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('the register route opens p01 for a provider only', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final storage = AuthStorage(preferences);
    final auth = AuthController(
      AuthRepository(
        ApiClient(tokenProvider: storage.readAccessToken),
        storage,
      ),
    );
    final router = AppRouter.create();
    addTearDown(auth.dispose);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthController>.value(
        value: auth,
        child: MaterialApp.router(routerConfig: router),
      ),
    );

    router.go('${AppRouter.register}?type=provider');
    await tester.pump();
    await tester.pump();
    expect(find.byType(ProviderRegisterScreen), findsOneWidget);

    // Back from the code screen keeps only the resume.
    router.go(
      Uri(
        path: AppRouter.register,
        queryParameters: {'resume': AppRouter.providerApply},
      ).toString(),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byType(ProviderRegisterScreen), findsOneWidget);

    router.go(AppRouter.register);
    await tester.pump();
    await tester.pump();
    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(find.byType(ProviderRegisterScreen), findsNothing);
    // D139: the other ways in are read from the server under the form;
    // that read ends before the test does.
    await tester.pumpAndSettle();
  });
}

/// The main button sits under the fields, in the page's scroll (D139).
Future<void> _submit(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.byKey(const Key('provider-register-submit')),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(find.byKey(const Key('provider-register-submit')));
}

Future<void> _fill(WidgetTester tester, {String phone = '773210455'}) async {
  await tester.enterText(
    find.byKey(const Key('provider-register-name')).first,
    'علي الشامي',
  );
  await tester.enterText(
    find.byKey(const Key('provider-register-phone')).first,
    phone,
  );
  await tester.enterText(
    find.descendant(
      of: find.byKey(const Key('provider-register-password')),
      matching: find.byType(TextField),
    ),
    'long-enough',
  );
  await tester.pumpAndSettle();
}

Future<_RecordingRepository> _repository({bool failStart = false}) async {
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  final storage = AuthStorage(preferences);
  return _RecordingRepository(
    ApiClient(tokenProvider: storage.readAccessToken),
    storage,
    failStart: failStart,
  );
}

Future<GoRouter> _pump(
  WidgetTester tester,
  _RecordingRepository repository, {
  String? resume,
  double width = 390,
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 844);
  addTearDown(tester.view.reset);
  final auth = AuthController(repository);
  addTearDown(auth.dispose);
  final router = GoRouter(
    initialLocation: '/register',
    routes: [
      GoRoute(
        path: appRoute('/register'),
        builder: (_, _) => ProviderRegisterScreen(resumeLocation: resume),
      ),
      GoRoute(
        path: AppRouter.otp,
        builder: (_, _) => const Scaffold(body: Text('الرمز')),
      ),
      GoRoute(
        path: AppRouter.login,
        builder: (_, _) => const Scaffold(body: Text('الدخول')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ChangeNotifierProvider<AuthController>.value(
      value: auth,
      child: MaterialApp.router(
        theme: AppTheme.light(),
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: appTextScaler(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

class _RecordingRepository extends AuthRepository {
  _RecordingRepository(
    super.apiClient,
    super.authStorage, {
    this.failStart = false,
  });

  final bool failStart;
  final starts = <(String, String)>[];

  @override
  Future<OtpRequestResult> startRegistration({
    required String name,
    required String phone,
  }) async {
    if (failStart) throw const ApiException('الرقم مسجّل من قبل.');
    starts.add((name, phone));
    return OtpRequestResult(
      phone: phone,
      purpose: 'REGISTER',
      expiresAt: DateTime(2030),
      delivery: 'WHATSAPP',
      deliveryStatus: 'DELIVERED',
    );
  }
}
