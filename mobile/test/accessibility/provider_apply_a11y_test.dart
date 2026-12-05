import 'dart:typed_data';

import 'package:aarast_mobile/core/media/media_upload_api.dart';
import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/session/safe_user.dart';
import 'package:aarast_mobile/core/storage/auth_storage.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/features/account_contexts/data/account_contexts_api.dart';
import 'package:aarast_mobile/features/account_contexts/models/account_context.dart';
import 'package:aarast_mobile/features/account_contexts/providers/account_context_controller.dart';
import 'package:aarast_mobile/features/auth/data/auth_repository.dart';
import 'package:aarast_mobile/features/auth/providers/auth_controller.dart';
import 'package:aarast_mobile/features/marketplace/data/marketplace_api.dart';
import 'package:aarast_mobile/features/marketplace/models/marketplace_models.dart';
import 'package:aarast_mobile/features/marketplace/providers/marketplace_provider.dart';
import 'package:aarast_mobile/features/provider_portal/providers/provider_dashboard_provider.dart';
import 'package:aarast_mobile/features/provider_portal/screens/provider_apply_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/account_contexts/account_context_test_data.dart';
import '../support/app_route_table.dart';
import '../support/app_text_scale.dart';
import 'a11y_support.dart';

// The provider joining wizard (provider_apply_screen.dart and its new
// .steps.dart): five steps, each checked against the four guidelines at
// 360x800 and at text scale 1.3, then the step indicator's spoken label and
// the right-to-left order of the five steps. The harness is the one of
// test/features/provider_portal/provider_join_test.dart, trimmed.

const _sanaa = MarketplaceCity(id: 'city-sanaa', nameAr: 'صنعاء');
const _photo = ProviderCategory(
  id: 'cat-photo',
  nameAr: 'التصوير',
  slug: 'photography',
);
const _hall = ProviderCategory(
  id: 'cat-hall',
  nameAr: 'صالة',
  slug: 'wedding-halls',
);

void main() {
  for (final scale in a11yScales) {
    testWidgets('joining wizard, every step, scale $scale', (tester) async {
      final semantics = tester.ensureSemantics();
      final failures = <String>[];
      try {
        phoneSize(tester);
        final harness = await _Harness.pump(tester, scale: scale);

        // Step 1 «نشاطك».
        expect(find.bySemanticsLabel(RegExp('الخطوة 1 من 5')), findsOneWidget);
        failures.addAll(await runGuidelines(tester, 'apply-1-business', scale));
        await _business(tester, categoryId: _hall.id);

        // Step 2 «أين».
        expect(find.bySemanticsLabel(RegExp('الخطوة 2 من 5')), findsOneWidget);
        failures.addAll(await runGuidelines(tester, 'apply-2-where', scale));
        await _where(tester);

        // Step 3 «صورك», empty and with three photos.
        expect(find.bySemanticsLabel(RegExp('الخطوة 3 من 5')), findsOneWidget);
        failures.addAll(
          await runGuidelines(tester, 'apply-3-photos-empty', scale),
        );
        harness.picks.add(3);
        await tester.tap(find.byKey(const Key('provider-apply-photos-add')));
        await tester.pumpAndSettle();
        failures.addAll(
          await runGuidelines(tester, 'apply-3-photos-three', scale),
        );
        await tester.tap(find.byKey(const ValueKey('provider-apply-next')));
        await tester.pumpAndSettle();

        // Step 4 «خدمتك».
        expect(find.bySemanticsLabel(RegExp('الخطوة 4 من 5')), findsOneWidget);
        failures.addAll(await runGuidelines(tester, 'apply-4-service', scale));
        await tester.enterText(
          find.byKey(const Key('provider-apply-service')).first,
          'حجز قاعة',
        );
        await tester.enterText(
          find.byKey(const Key('provider-apply-price')).first,
          '250000',
        );
        await tester.tap(find.byKey(const ValueKey('provider-apply-next')));
        await tester.pumpAndSettle();

        // Step 5 «أرسل».
        expect(find.bySemanticsLabel(RegExp('الخطوة 5 من 5')), findsOneWidget);
        failures.addAll(await runGuidelines(tester, 'apply-5-send', scale));
      } finally {
        semantics.dispose();
      }
      expect(failures, isEmpty, reason: failures.join('\n'));
    });
  }

  testWidgets('the five steps run right to left and are announced', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      phoneSize(tester);
      await _Harness.pump(tester, scale: 1.3);
      var previous = double.infinity;
      for (var index = 0; index < 5; index++) {
        final x = tester
            .getCenter(find.byKey(ValueKey('provider-apply-step-$index')))
            .dx;
        expect(
          x,
          lessThan(previous),
          reason: 'step $index must sit to the left of step ${index - 1} (RTL)',
        );
        previous = x;
      }
      final node = tester.getSemantics(
        find.bySemanticsLabel(RegExp('الخطوة 1 من 5')),
      );
      // ignore: avoid_print
      print('A11Y step indicator label: «${node.label}»');
      expect(node.label, startsWith('الخطوة 1 من 5'));
      // The indicator is one node: its five captions are not read again.
      expect(node.hasChildren, isFalse);
    } finally {
      semantics.dispose();
    }
  });
}

Future<void> _business(
  WidgetTester tester, {
  String categoryId = 'cat-photo',
}) async {
  await tester.enterText(
    find.byKey(const Key('provider-apply-name')).first,
    'استوديو ضوء صنعاء',
  );
  await tester.tap(find.byKey(const Key('provider-apply-category')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(ValueKey('provider-apply-option-$categoryId')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('provider-apply-next')));
  await tester.pumpAndSettle();
}

Future<void> _where(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('provider-apply-city')));
  await tester.pumpAndSettle();
  await tester.tap(
    find.byKey(const ValueKey('provider-apply-option-city-sanaa')),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('provider-apply-next')));
  await tester.pumpAndSettle();
}

class _Harness {
  _Harness(this.picks);

  /// How many photos each next pick chooses, in order.
  final List<int> picks;

  static Future<_Harness> pump(
    WidgetTester tester, {
    required double scale,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final storage = AuthStorage(await SharedPreferences.getInstance());
    await storage.saveSession(accessToken: 'token', user: _user);
    final api = _JoinApi();
    final repository = AuthRepository(
      ApiClient(tokenProvider: storage.readAccessToken),
      storage,
    );
    final auth = _SignedIn(repository);
    final contexts = AccountContextController(
      contextsApi: _Contexts(api),
      authStorage: storage,
      setActiveWeddingPlan: (_) async {},
    );
    final market = _Market();
    final dashboard = ProviderDashboardProvider(api);
    final harness = _Harness([]);
    var uploaded = 0;
    final router = GoRouter(
      initialLocation: '/provider/apply',
      routes: [
        GoRoute(
          path: appRoute('/provider/apply'),
          builder: (_, _) => ProviderApplyScreen(
            pickImages: () async {
              final count = harness.picks.isEmpty
                  ? 0
                  : harness.picks.removeAt(0);
              return [
                for (var index = 0; index < count; index += 1)
                  XFile.fromData(Uint8List(3), name: 'photo-$index.jpg'),
              ];
            },
            uploadImage: (file) async {
              uploaded += 1;
              return MediaUploadTicket(
                key: 'provider-portfolio/user-1/$uploaded.jpg',
                attachmentRef: '',
                uploadUrl: '',
                publicUrl: '',
                contentType: 'image/jpeg',
                byteSize: 3,
              );
            },
          ),
        ),
        GoRoute(
          path: appRoute('/provider/dashboard'),
          builder: (_, _) => const Scaffold(body: Text('بوابة المزود')),
        ),
        GoRoute(
          path: appRoute('/support'),
          builder: (_, _) => const Scaffold(body: Text('صفحة الدعم')),
        ),
        GoRoute(
          path: appRoute('/home'),
          builder: (_, _) => const Scaffold(body: Text('الرئيسية')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AuthStorage>.value(value: storage),
          ChangeNotifierProvider<AuthController>.value(value: auth),
          ChangeNotifierProvider<AccountContextController>.value(
            value: contexts,
          ),
          ChangeNotifierProvider<ProviderMarketplaceProvider>.value(
            value: market,
          ),
          ChangeNotifierProvider<ProviderDashboardProvider>.value(
            value: dashboard,
          ),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light(),
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: appTextScaler(scale)),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return harness;
  }
}

const _user = SafeUser(
  id: 'user-1',
  name: 'علي الشامي',
  role: 'USER',
  status: 'ACTIVE',
  phone: '+967773210455',
);

class _SignedIn extends AuthController {
  _SignedIn(super.authRepository);

  @override
  AuthStatus get status => AuthStatus.authenticated;

  @override
  SafeUser? get user => _user;

  @override
  Future<void> refreshCurrentUser() async {}
}

class _Contexts implements AccountContextsGateway {
  _Contexts(this.api);

  final _JoinApi api;

  AccountContext get _provider => accountContext(
    role: AccountContextRole.provider,
    providerId: 'provider-1',
    lifecycle: api.status,
    accessMode: AccountContextAccessMode.limited,
  );

  @override
  Future<List<AccountContext>> listContexts() async =>
      api.status == null ? const [] : [_provider];

  @override
  Future<AccountContext> validateContext(String contextKey) async => _provider;
}

class _Market extends ProviderMarketplaceProvider {
  _Market() : super(MarketplaceApi(ApiClient(tokenProvider: () async => null)));

  @override
  List<MarketplaceCity> get cities => const [_sanaa];

  @override
  List<ProviderCategory> get categories => const [_photo, _hall];

  @override
  bool get isReferenceDataLoading => false;

  @override
  String? get referenceDataErrorMessage => null;

  @override
  Future<void> loadReferenceData() async => notifyListeners();
}

class _JoinApi extends ProviderDashboardApi {
  _JoinApi() : super(ApiClient(tokenProvider: () async => null));

  String? status;

  @override
  Future<ProviderDashboardProfile> getProfile() async {
    throw const ApiException('Provider profile not found', statusCode: 404);
  }

  @override
  Future<ProviderClaimableListing?> getClaimableListing() async => null;

  @override
  Future<ProviderClaim?> getClaim() async => null;
}
