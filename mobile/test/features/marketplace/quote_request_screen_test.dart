import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:aarast_mobile/core/session/safe_user.dart';
import 'package:aarast_mobile/core/storage/auth_storage.dart';
import 'package:aarast_mobile/features/account_contexts/data/account_contexts_api.dart';
import 'package:aarast_mobile/features/account_contexts/models/account_context.dart';
import 'package:aarast_mobile/features/account_contexts/providers/account_context_controller.dart';
import 'package:aarast_mobile/features/auth/data/auth_repository.dart';
import 'package:aarast_mobile/features/auth/providers/auth_controller.dart';
import 'package:aarast_mobile/features/auth/utils/auth_action_guard.dart';
import 'package:aarast_mobile/features/finance/data/finance_api.dart';
import 'package:aarast_mobile/features/finance/models/budget_category.dart';
import 'package:aarast_mobile/features/finance/providers/finance_provider.dart';
import 'package:aarast_mobile/features/marketplace/data/marketplace_api.dart';
import 'package:aarast_mobile/features/marketplace/models/marketplace_models.dart';
import 'package:aarast_mobile/features/marketplace/providers/marketplace_provider.dart';
import 'package:aarast_mobile/features/marketplace/screens/quote_request_screen.dart';
import 'package:aarast_mobile/features/wedding_plans/data/wedding_plans_api.dart';
import 'package:aarast_mobile/features/wedding_plans/models/wedding_plan.dart';
import 'package:aarast_mobile/features/wedding_plans/providers/wedding_plans_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../account_contexts/account_context_test_data.dart';
import '../../support/app_route_table.dart';
import '../../support/app_text_scale.dart';
import '../../support/sign_in_harness.dart'
    show FakeNativeAccounts, ScriptedServer, accountJson, methodsOn;

// f07 «اطلب عرض سعر» on the prototype's own request: فرقة الأفراح, the
// wedding of 21 January in صنعاء.

void main() {
  testWidgets('f07 shows what the prototype shows, and nothing it drops', (
    tester,
  ) async {
    await _pump(tester, _Marketplace(kind: 'فنانين وفرق'));

    expect(find.text('اطلب عرض سعر'), findsOneWidget);
    expect(find.text('إلى فرقة الأفراح'), findsOneWidget);
    expect(find.text('ماذا تحتاج؟'), findsOneWidget);
    expect(find.text('فرقة كاملة'), findsOneWidget);
    expect(find.text('فنان بس'), findsOneWidget);
    expect(find.text('من خطتك'), findsOneWidget);
    expect(find.text('الخميس 21 يناير'), findsOneWidget);
    expect(find.text('صنعاء'), findsOneWidget);
    expect(find.text('كلمة لهم (اختياري)'), findsOneWidget);
    expect(find.text('شاركهم بندك: 500,000 ر.ي'), findsOneWidget);
    // B-08 (D50, replacing C46): the phone has its own switch, and B-04
    // ends an unanswered request after seven days, as f07 draws them.
    expect(find.text('شاركهم رقمك'), findsOneWidget);
    expect(find.text('وإلا يكلمونك في المحادثات فقط'), findsOneWidget);
    expect(
      find.text(
        'بندك ورقمك يصلانهم، ويمكنك إيقاف أيٍّ منهما قبل أن ترسل. والطلب ينتهي إن لم يردّوا خلال 7 أيام.',
      ),
      findsOneWidget,
    );
    expect(find.text('أرسل الطلب'), findsOneWidget);
    // C45: a band is not told how many guests come.
    expect(find.text('الضيوف'), findsNothing);
    // No wedding events exist in this build.
    expect(find.text('المناسبة'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a band request sends no guests, and the amount and phone '
      'unless the person switches them off (RA-BE-155)', (tester) async {
    final marketplace = _Marketplace(kind: 'فنانين وفرق');
    await _pump(tester, marketplace);

    // f07 (D15): the send button is pinned under the plan's facts, not in
    // the older action bar.
    expect(find.byKey(const ValueKey('quote-send')), findsOneWidget);
    expect(find.byType(AarastV3FormActionBar), findsNothing);

    // The request arrived without the budget and the phone, which every
    // provider then asked for in the chat: both are on until switched off.
    for (final key in const ['quote-share-budget', 'quote-share-contact']) {
      expect(tester.widget<JourneyToggle>(find.byKey(Key(key))).value, isTrue);
    }
    await tester.tap(find.text('فرقة كاملة'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('quote-share-budget')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('quote-share-contact')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('quote-send')));
    await tester.pumpAndSettle();

    final sent = marketplace.sent.single;
    expect(sent['serviceId'], 'service-full');
    expect(sent['guestCount'], isNull);
    expect(sent['budgetMin'], '');
    expect(sent['budgetMax'], '');
    expect(sent['eventDate'], DateTime(2027, 1, 21));
    // B-08: switched off, nothing of them reaches the provider.
    expect(sent['shareBudget'], false);
    expect(sent['shareContact'], false);
  });

  testWidgets('the amount, the phone and a chosen time reach the provider '
      'with no switch touched (RA-BE-155)', (tester) async {
    final marketplace = _Marketplace(kind: 'فنانين وفرق');
    await _pump(tester, marketplace);

    await tester.tap(find.byKey(const Key('quote-period')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الليل · بعد المغرب'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('quote-message')).last,
      'نشتي زفة من باب القاعة لين المنصة',
    );
    await tester.tap(find.byKey(const ValueKey('quote-send')));
    await tester.pumpAndSettle();

    final sent = marketplace.sent.single;
    expect(sent['budgetMin'], '400000');
    expect(sent['budgetMax'], '500000');
    expect(sent['shareBudget'], true);
    expect(sent['shareContact'], true);
    expect(
      sent['message'],
      'الفترة: الليل · بعد المغرب\nنشتي زفة من باب القاعة لين المنصة',
    );
  });

  // Q-57 (أ), D127: in a bride's plan her phone reaches the provider only if
  // she switches it on; the amount keeps its default, and the groom's plan
  // keeps both on (the two tests above).
  testWidgets('Q-57: a bride\'s phone stays with her unless she switches it on', (
    tester,
  ) async {
    final marketplace = _Marketplace(kind: 'فنانين وفرق');
    await _pump(tester, marketplace, profile: JourneyProfile.bride);

    expect(find.text('شاركيهم رقمك'), findsOneWidget);
    expect(
      tester
          .widget<JourneyToggle>(find.byKey(const Key('quote-share-contact')))
          .value,
      isFalse,
    );
    expect(
      tester
          .widget<JourneyToggle>(find.byKey(const Key('quote-share-budget')))
          .value,
      isTrue,
    );
    expect(
      find.text(
        'بندك يصلهم ويمكنكِ إيقافه، ورقمك لا يصلهم إلا إن فعّلتِه. والطلب ينتهي إن لم يردّوا خلال 7 أيام.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('quote-send')));
    await tester.pumpAndSettle();
    expect(marketplace.sent.single['shareContact'], false);
    expect(marketplace.sent.single['shareBudget'], true);
  });

  testWidgets('Q-57: the bride switches her phone on and it goes', (
    tester,
  ) async {
    final marketplace = _Marketplace(kind: 'فنانين وفرق');
    await _pump(tester, marketplace, profile: JourneyProfile.bride);

    await tester.tap(find.byKey(const Key('quote-share-contact')));
    await tester.pump();
    expect(
      tester
          .widget<JourneyToggle>(find.byKey(const Key('quote-share-contact')))
          .value,
      isTrue,
    );
    await tester.tap(find.byKey(const ValueKey('quote-send')));
    await tester.pumpAndSettle();
    expect(marketplace.sent.single['shareContact'], true);
  });

  testWidgets('a hall request asks how many guests and sends them (C45)', (
    tester,
  ) async {
    final marketplace = _Marketplace(
      kind: 'الصالات والقاعات',
      slug: 'wedding-halls',
    );
    await _pump(tester, marketplace, item: 'قاعة أو مخدرة الرجال');

    expect(find.text('الضيوف'), findsOneWidget);
    await tester.tap(find.byKey(const Key('quote-guests')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '124');
    await tester.tap(find.text('حسنًا'));
    await tester.pumpAndSettle();

    expect(find.text('124 تقريبًا'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('quote-send')));
    await tester.pumpAndSettle();
    expect(marketplace.sent.single['guestCount'], 124);
  });

  testWidgets('«أخفِ المبالغ» hides the item\'s amount it offers to share', (
    tester,
  ) async {
    await _pump(tester, _Marketplace(kind: 'فنانين وفرق'), hideAmounts: true);

    // Changed on purpose (EXPERIENCE §4, B12): the one mark «•••••••».
    expect(find.text('شاركهم بندك: •••••••'), findsOneWidget);
    expect(find.textContaining('500,000'), findsNothing);
  });

  testWidgets('back leaves a request opened with nothing behind it', (
    tester,
  ) async {
    // After signing in the request is resumed with go(), as the only page.
    await _pump(tester, _Marketplace(kind: 'فنانين وفرق'));
    await tester.tap(find.byTooltip('رجوع').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('opened /providers/p-afrah'), findsOneWidget);
  });

  // RA-TS-24: this was a grep of quote_request_screen.dart (no «_sent» flag,
  // the route names it calls). It now sends the request and reads where the
  // person lands.
  testWidgets('a sent request says it arrived and opens the plan\'s providers '
      'with that request', (tester) async {
    final marketplace = _Marketplace(
      kind: 'فنانين وفرق',
      created: const QuoteRequest(
        id: 'quote-9',
        providerId: 'p-afrah',
        status: 'PENDING',
        lifecycleStatus: 'PENDING',
        weddingPlanId: 'plan-1',
      ),
    );
    await _pump(tester, marketplace);

    await tester.tap(find.byKey(const ValueKey('quote-send')));
    await tester.pumpAndSettle();

    expect(marketplace.sent, hasLength(1));
    expect(find.text('وصل طلبك إلى المزوّد.'), findsOneWidget);
    expect(
      find.text('sent /wedding-plans/plan-1/providers?quoteId=quote-9'),
      findsOneWidget,
    );
    expect(find.text('اطلب عرض سعر'), findsNothing);
  });

  testWidgets('a request the server filed under another plan is not opened '
      'as this plan\'s', (tester) async {
    final marketplace = _Marketplace(
      kind: 'فنانين وفرق',
      created: const QuoteRequest(
        id: 'quote-9',
        providerId: 'p-afrah',
        status: 'PENDING',
        lifecycleStatus: 'PENDING',
        weddingPlanId: 'plan-other',
      ),
    );
    await _pump(tester, marketplace);

    await tester.tap(find.byKey(const ValueKey('quote-send')));
    await tester.pumpAndSettle();

    expect(
      find.text('لم نتمكن من التأكد أن الطلب في خطتك المفتوحة.'),
      findsOneWidget,
    );
    expect(find.textContaining('sent /wedding-plans'), findsNothing);
    expect(find.text('اطلب عرض سعر'), findsOneWidget);
  });

  testWidgets('D139: PHONE_REQUIRED ties a number by its code, then sends '
      'the same request with it', (tester) async {
    final server = ScriptedServer({
      'POST /api/v1/auth/methods/phone/code': (_) => (
        200,
        {
          'phone': '+967777394068',
          'purpose': 'VERIFY_PHONE',
          'deliveryStatus': 'DELIVERED',
          'expiresAt': '2027-01-01T00:00:00.000Z',
        },
      ),
      'POST /api/v1/auth/methods/phone/verify': (_) => (200, {'linked': true}),
      'GET /api/v1/auth/me': (_) =>
          (200, accountJson('user-1', name: 'محمد', phone: '+967777394068')),
    });
    final marketplace = _Marketplace(
      kind: 'فنانين وفرق',
      phoneRequiredOnce: true,
      created: const QuoteRequest(
        id: 'quote-9',
        providerId: 'p-afrah',
        status: 'PENDING',
        lifecycleStatus: 'PENDING',
        weddingPlanId: 'plan-1',
      ),
    );
    await _pump(
      tester,
      marketplace,
      server: server,
      width: 320,
      textScale: 1.3,
    );

    await tester.ensureVisible(find.byKey(const ValueKey('quote-send')));
    await tester.tap(find.byKey(const ValueKey('quote-send')));
    await tester.pumpAndSettle();

    expect(marketplace.sent, isEmpty);
    expect(find.text('إضافة رقم الجوال'), findsOneWidget);
    expect(find.textContaining('طلب العرض يحتاج رقم جوال'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('account-code-phone')),
      '777394068',
    );
    await tester.tap(find.byKey(const ValueKey('account-code-submit')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('account-code-field')),
      '135790',
    );
    await tester.tap(find.byKey(const ValueKey('account-code-submit')));
    await tester.pumpAndSettle();

    expect(server.last('/api/v1/auth/methods/phone/verify')!.body, {
      'phone': '+967777394068',
      'code': '135790',
    });
    expect(marketplace.sent, hasLength(1));
    expect(marketplace.sent.single['contactPhone'], '+967777394068');
    expect(
      find.text('sent /wedding-plans/plan-1/providers?quoteId=quote-9'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('D139: an old session without a number confirms the account '
      'with Google in place, ties the number, and the request goes', (
    tester,
  ) async {
    var codeRequests = 0;
    final server = ScriptedServer({
      'GET /api/v1/auth/methods': (_) => methodsOn(apple: false),
      'GET /api/v1/auth/methods/linked': (_) =>
          (200, {'phone': null, 'google': true, 'apple': false, 'email': null}),
      'POST /api/v1/auth/methods/phone/code': (_) {
        codeRequests += 1;
        return codeRequests == 1
            ? (403, {'code': 'ACCOUNT_SIGN_IN_AGAIN', 'message': 'confirm'})
            : (
                200,
                {
                  'phone': '+967777394068',
                  'purpose': 'VERIFY_PHONE',
                  'deliveryStatus': 'DELIVERED',
                  'expiresAt': '2027-01-01T00:00:00.000Z',
                },
              );
      },
      'POST /api/v1/auth/methods/confirm': (_) => (200, {'confirmed': true}),
      'POST /api/v1/auth/methods/phone/verify': (_) => (200, {'linked': true}),
      'GET /api/v1/auth/me': (_) =>
          (200, accountJson('user-1', name: 'محمد', phone: '+967777394068')),
    });
    final native = FakeNativeAccounts();
    final marketplace = _Marketplace(
      kind: 'فنانين وفرق',
      phoneRequiredOnce: true,
      created: const QuoteRequest(
        id: 'quote-9',
        providerId: 'p-afrah',
        status: 'PENDING',
        lifecycleStatus: 'PENDING',
        weddingPlanId: 'plan-1',
      ),
    );
    await _pump(
      tester,
      marketplace,
      server: server,
      native: native,
      width: 320,
      textScale: 1.3,
    );

    await tester.ensureVisible(find.byKey(const ValueKey('quote-send')));
    await tester.tap(find.byKey(const ValueKey('quote-send')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('account-code-phone')),
      '777394068',
    );
    await tester.tap(find.byKey(const ValueKey('account-code-submit')));
    await tester.pumpAndSettle();

    // Asked to confirm, in the same sheet; never to sign out.
    expect(find.byKey(const ValueKey('account-confirm-step')), findsOneWidget);
    expect(find.textContaining('اخرج'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('account-confirm-google')));
    await tester.pumpAndSettle();

    expect(native.opened, ['google']);
    expect(
      server.last('/api/v1/auth/methods/confirm')!.body['credential'],
      'google-credential-0123456789',
    );
    // The same number, asked again by itself.
    expect(codeRequests, 2);
    await tester.enterText(
      find.byKey(const ValueKey('account-code-field')),
      '135790',
    );
    await tester.tap(find.byKey(const ValueKey('account-code-submit')));
    await tester.pumpAndSettle();

    expect(server.paths, isNot(contains('/api/v1/auth/logout')));
    expect(marketplace.sent, hasLength(1));
    expect(marketplace.sent.single['contactPhone'], '+967777394068');
    expect(
      find.text('sent /wedding-plans/plan-1/providers?quoteId=quote-9'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('f07 stays readable at 320px and 1.3 text', (tester) async {
    await _pump(
      tester,
      _Marketplace(kind: 'الصالات والقاعات', slug: 'wedding-halls'),
      item: 'قاعة أو مخدرة الرجال',
      width: 320,
      textScale: 1.3,
    );

    expect(tester.takeException(), isNull);
    expect(find.text('أرسل الطلب'), findsOneWidget);
  });
}

Future<void> _pump(
  WidgetTester tester,
  _Marketplace marketplace, {
  String item = 'الفنان والفرقة',
  bool hideAmounts = false,
  double width = 384,
  double textScale = 1,
  JourneyProfile? profile,
  ScriptedServer? server,
  FakeNativeAccounts? native,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 1200);
  tester.platformDispatcher.textScaleFactorTestValue = appTextScaler(
    textScale,
  ).scale(1);
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  final authStorage = AuthStorage(preferences);
  await authStorage.saveSession(
    accessToken: 'token',
    user: const SafeUser(
      id: 'user-1',
      name: 'محمد',
      role: 'CUSTOMER',
      status: 'ACTIVE',
    ),
  );
  final apiClient = ApiClient(tokenProvider: authStorage.readAccessToken);
  if (server != null) apiClient.dio.httpClientAdapter = server;
  final authRepository = native == null
      ? AuthRepository(apiClient, authStorage)
      : AuthRepository(apiClient, authStorage, native);
  final auth = _SignedIn(authRepository);
  final selected = accountContext(
    role: AccountContextRole.owner,
    planId: 'plan-1',
  );
  final contexts = AccountContextController(
    contextsApi: _Contexts(selected),
    authStorage: authStorage,
    setActiveWeddingPlan: (_) async {},
  );
  await contexts.refresh(allowInitialSingleContext: true);
  addTearDown(contexts.dispose);
  final router = GoRouter(
    initialLocation: '/quote',
    routes: [
      GoRoute(
        path: '/quote',
        builder: (_, _) => const QuoteRequestScreen(providerId: 'p-afrah'),
      ),
      GoRoute(
        path: appRoute('/wedding-plans/:id/providers'),
        builder: (_, state) => Text('sent ${state.uri}'),
      ),
      GoRoute(
        path: appRoute('/providers/:id'),
        builder: (_, state) => Text('opened ${state.uri}'),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<AuthStorage>.value(value: authStorage),
        Provider<AuthRepository>.value(value: authRepository),
        ChangeNotifierProvider<AuthController>.value(value: auth),
        ChangeNotifierProvider<AccountContextController>.value(value: contexts),
        ChangeNotifierProvider<WeddingPlansProvider>.value(
          value: _Plans(apiClient),
        ),
        ChangeNotifierProvider<ProviderMarketplaceProvider>.value(
          value: marketplace,
        ),
        ChangeNotifierProvider<FinanceProvider>.value(
          value: _Money(apiClient, item, hidden: hideAmounts),
        ),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        builder: profile == null
            ? null
            : (context, child) =>
                  JourneyProfileScope(profile: profile, child: child!),
      ),
    ),
  );
  // As the app root does (AarastAuthFlowRedirector, D139 (4)).
  auth.phoneLinkPrompt = (reason) => AuthActionGuard.linkPhone(
    router.routerDelegate.navigatorKey.currentContext!,
    reason: reason,
  );
  await tester.pumpAndSettle();
}

class _SignedIn extends AuthController {
  _SignedIn(super.authRepository);

  @override
  AuthStatus get status => AuthStatus.authenticated;
}

class _Contexts implements AccountContextsGateway {
  const _Contexts(this.context);

  final AccountContext context;

  @override
  Future<List<AccountContext>> listContexts() async => [context];

  @override
  Future<AccountContext> validateContext(String contextKey) async => context;
}

class _Plans extends WeddingPlansProvider {
  _Plans(ApiClient client) : super(WeddingPlansApi(client));

  @override
  WeddingPlan? get selectedPlan => WeddingPlan(
    id: 'plan-1',
    ownerUserId: 'user-1',
    title: 'عرس محمد',
    city: 'صنعاء',
    currency: 'YER',
    status: 'PLANNING',
    weddingDate: DateTime(2027, 1, 21),
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );

  @override
  Future<void> loadWeddingPlan(String id) async {}
}

class _Money extends FinanceProvider {
  _Money(ApiClient client, this.itemName, {this.hidden = false})
    : super(FinanceApi(client));

  final String itemName;
  final bool hidden;

  @override
  bool get amountsHidden => hidden;

  @override
  String? get loadedPlanId => 'plan-1';

  @override
  List<BudgetCategory> get categories => [
    BudgetCategory(
      id: 'item-1',
      weddingPlanId: 'plan-1',
      name: itemName,
      allocatedAmount: '500000',
    ),
  ];

  // G40: the money summary lists the provider's kind under this item.
  @override
  List<String> providerCategoryIdsFor(String itemId) =>
      itemId == 'item-1' ? const ['cat-1'] : const [];
}

class _Marketplace extends ProviderMarketplaceProvider {
  _Marketplace({
    required this.kind,
    this.slug,
    this.created,
    this.phoneRequiredOnce = false,
  }) : super(MarketplaceApi(ApiClient(tokenProvider: () async => null)));

  /// The server refuses the first request of an account without a number
  /// (D139 (4): 409 PHONE_REQUIRED), then takes it.
  bool phoneRequiredOnce;
  String? _code;

  @override
  String? get quoteSubmitErrorCode => _code;

  /// What the server answers a sent request with.
  final QuoteRequest? created;

  @override
  QuoteRequest? get lastCreatedQuote => created;

  final String kind;

  /// The catalog's slug: C45 asks the guests of `wedding-halls` only.
  final String? slug;
  final sent = <Map<String, Object?>>[];

  ProviderCategory get _category =>
      ProviderCategory(id: 'cat-1', nameAr: kind, slug: slug);

  @override
  MarketplaceProvider? providerDetails(String id) => MarketplaceProvider(
    id: 'p-afrah',
    businessName: 'فرقة الأفراح',
    ownerName: 'مالك',
    ratingAverage: 4.9,
    ratingCount: 88,
    primaryCategory: _category,
  );

  @override
  List<MarketplaceService> servicesFor(String id) => [
    MarketplaceService(
      id: 'service-full',
      providerId: 'p-afrah',
      title: 'فرقة كاملة',
      isActive: true,
      category: _category,
    ),
    MarketplaceService(
      id: 'service-solo',
      providerId: 'p-afrah',
      title: 'فنان بس',
      isActive: true,
      category: _category,
    ),
  ];

  @override
  List<MarketplaceCity> get cities => const [
    MarketplaceCity(id: 'city-sanaa', nameAr: 'صنعاء'),
  ];

  @override
  bool get isSubmitting => false;

  @override
  Future<void> loadProviderDetails(
    String providerId, {
    String? weddingPlanId,
  }) async {}

  @override
  Future<void> loadReferenceData() async {}

  @override
  Future<bool> createQuoteRequest({
    required String providerId,
    String? weddingPlanId,
    String? serviceId,
    DateTime? eventDate,
    Map<String, dynamic>? location,
    String? cityId,
    int? guestCount,
    String? contactName,
    String? contactPhone,
    String? message,
    String? budgetMin,
    String? budgetMax,
    bool shareBudget = false,
    bool shareContact = false,
  }) async {
    _code = null;
    if (phoneRequiredOnce) {
      phoneRequiredOnce = false;
      _code = 'PHONE_REQUIRED';
      return false;
    }
    sent.add({
      'contactPhone': contactPhone,
      'serviceId': serviceId,
      'eventDate': eventDate,
      'guestCount': guestCount,
      'budgetMin': budgetMin,
      'budgetMax': budgetMax,
      'message': message,
      'shareBudget': shareBudget,
      'shareContact': shareContact,
    });
    return true;
  }
}
