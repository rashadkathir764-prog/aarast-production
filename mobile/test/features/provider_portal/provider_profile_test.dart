import 'dart:typed_data';

import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:aarast_mobile/core/media/media_upload_api.dart';
import 'package:aarast_mobile/core/utils/app_clock.dart';
import 'package:aarast_mobile/features/marketplace/models/provider_portfolio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/session/safe_user.dart';
import 'package:aarast_mobile/core/storage/auth_storage.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/features/auth/data/auth_repository.dart';
import 'package:aarast_mobile/features/auth/providers/auth_controller.dart';
import 'package:aarast_mobile/features/marketplace/models/marketplace_models.dart';
import 'package:aarast_mobile/features/provider_portal/providers/provider_dashboard_provider.dart';
import 'package:aarast_mobile/features/provider_portal/screens/provider_gallery_screen.dart';
import 'package:aarast_mobile/features/provider_portal/screens/provider_portal_tabs.dart';
import 'package:aarast_mobile/features/provider_portal/screens/provider_services_screen.dart';
import 'package:aarast_mobile/features/provider_portal/screens/provider_settings_screen.dart';
import 'package:aarast_mobile/features/provider_portal/screens/provider_share_screen.dart';
import 'package:aarast_mobile/features/provider_portal/widgets/provider_first_steps.dart'
    show providerPhotosStepLine;
import 'package:aarast_mobile/features/provider_portal/widgets/provider_profile_parts.dart';
import 'package:aarast_mobile/features/settings/data/settings_api.dart';
import 'package:aarast_mobile/features/settings/models/user_settings.dart';
import 'package:aarast_mobile/features/settings/providers/settings_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/facts.dart';
import '../../support/screen_reader.dart';

import 'provider_requests_test.dart' show RequestsApi, bookingJson, quoteJson;

// Provider slice 4 (D40): p35 «ملفي», p36 his services, p37 his gallery,
// p40 his settings, p48 the share card and p14 the home before his first
// request. Nothing shows a figure or a promise the server does not keep:
// no teams, no season price, no review tag, no visibility claim, no QR.

final _now = appNow();

const _service = MarketplaceService(
  id: 'service-1',
  providerId: 'provider-1',
  title: 'صور وفيديو',
  isActive: true,
  basePrice: '550000',
  currency: 'YER',
  description: 'مصوّرين، 300 صورة، فيلم 10 دقايق',
  images: [
    ProviderServiceImage(id: 'image-1', imageUrl: 'https://x.test/1.jpg'),
    ProviderServiceImage(id: 'image-2', imageUrl: 'https://x.test/2.jpg'),
  ],
);

const _package = ProviderPackage(
  id: 'pkg-1',
  providerId: 'provider-1',
  title: 'صور فقط',
  isActive: false,
  price: '350000',
  currency: 'YER',
  description: '300 صورة معدّلة',
);

class ProfileApi extends RequestsApi {
  ProfileApi({
    super.quotes,
    super.bookings,
    this.status = 'ACTIVE',
    this.verifiedAt,
    this.ratingCount = 0,
    this.services = const [_service],
    this.packageList = const [_package],
    this.reviews = const [],
    this.hours,
    this.description = 'تصوير أعراس من 2015',
    this.logoUrl,
    this.views = 14,
    this.featuredStartsAt,
    this.featuredEndsAt,
    this.socialNetworks = const [],
    this.pendingChange,
  });

  final List<String> socialNetworks;

  /// RA-BE-152: his name, logo, cover, city or category waiting for the team.
  ProviderPendingProfileChange? pendingChange;
  int withdrawals = 0;

  @override
  Future<ProviderDashboardProfile> withdrawProfileChange() async {
    withdrawals += 1;
    pendingChange = null;
    return getProfile();
  }

  bool failsServices = false;

  final DateTime? featuredStartsAt;
  final DateTime? featuredEndsAt;

  final String status;
  final DateTime? verifiedAt;
  final int ratingCount;
  final List<MarketplaceService> services;
  final List<ProviderPackage> packageList;
  final List<ProviderReview> reviews;
  final int? hours;
  final String? description;
  final String? logoUrl;
  final int views;
  final updated = <String>[];
  final activations = <String>[];

  @override
  Future<ProviderDashboardProfile> getProfile() async =>
      ProviderDashboardProfile(
        id: 'provider-1',
        businessName: 'استوديو ضوء صنعاء',
        status: status,
        ratingAverage: 4.7,
        ratingCount: ratingCount,
        city: const MarketplaceCity(id: 'city-1', nameAr: 'صنعاء'),
        primaryCategory: const ProviderCategory(id: 'cat-1', nameAr: 'تصوير'),
        verifiedAt: verifiedAt,
        description: description,
        logoUrl: logoUrl,
        address: 'شارع حدة',
        featuredStartsAt: featuredStartsAt,
        featuredEndsAt: featuredEndsAt,
        // B-16: two photos kept (one waiting), one refused aside.
        portfolioPhotos: 2,
        portfolioPending: 1,
        socialNetworks: socialNetworks,
        pendingChange: pendingChange,
      );

  @override
  Future<ProviderDashboardSummary> getSummary() async =>
      ProviderDashboardSummary.fromJson({
        'stats': {
          'windowDays': 30,
          'profileViews': views,
          'quoteRequests': 27,
          'offersAccepted': 9,
          'offersDecided': 27,
          'acceptanceRate': 33,
          'upcomingBookings': 5,
          'completedBookings': 2,
        },
      });

  @override
  Future<List<MarketplaceService>> getServices() async {
    if (failsServices) throw const ApiException('تعذر التحميل');
    return services;
  }

  @override
  Future<List<ProviderPackage>> getPackages() async => packageList;

  @override
  Future<List<ProviderReview>> getReviews() async => reviews;

  @override
  Future<ProviderResponsiveness?> getResponsiveness(String providerId) async =>
      hours == null
      ? null
      : ProviderResponsiveness(
          sampleSize: 6,
          answeredPercent: 90,
          typicalResponseHours: hours,
        );

  @override
  Future<ProviderPackage> updatePackage({
    required String packageId,
    String? title,
    String? serviceId,
    String? description,
    String? price,
    String? currency,
    List<String>? items,
    bool? isActive,
  }) async {
    if (isActive != null) {
      activations.add('$packageId:$isActive');
    } else {
      updated.add('$packageId:$title:$price');
    }
    return ProviderPackage(
      id: packageId,
      providerId: 'provider-1',
      title: title ?? _package.title,
      isActive: isActive ?? _package.isActive,
      price: price ?? _package.price,
      currency: currency ?? 'YER',
      description: description ?? _package.description,
    );
  }

  /// B-16: his portfolio as the server keeps it; a save replaces it.
  ProviderPortfolio portfolio = ProviderPortfolio.fromJson({
    'items': [
      {
        'id': 'photo-1',
        'key': 'provider-portfolio/u/1.jpg',
        'imageUrl': 'https://x.test/1.jpg',
        'album': 'الزفة',
        'status': 'APPROVED',
      },
      {
        'id': 'photo-2',
        'key': 'provider-portfolio/u/2.jpg',
        'imageUrl': 'https://x.test/2.jpg',
        'album': 'الزفة',
        'status': 'PENDING',
      },
      {
        'id': 'photo-3',
        'key': 'provider-portfolio/u/3.jpg',
        'imageUrl': null,
        'album': 'الدرون',
        'status': 'REJECTED',
        'rejectionReason': 'الصورة مأخوذة من حساب ثاني',
      },
    ],
    'socialLinks': {'tiktok': 'https://www.tiktok.com/@daw'},
    'servesWomen': true,
    'womenAlbum': 'حفلات النساء',
    'maxItems': 60,
  });
  final savedPortfolios = <List<Map<String, Object?>>>[];
  final savedLinks = <Map<String, String>?>[];

  @override
  Future<ProviderPortfolio> getPortfolio() async => portfolio;

  @override
  Future<ProviderPortfolio> savePortfolio({
    required List<Map<String, Object?>> items,
    required List<String> knownKeys,
    Map<String, String>? socialLinks,
  }) async {
    savedPortfolios.add(items);
    savedLinks.add(socialLinks);
    final keys = [for (final item in items) item['key']];
    portfolio = ProviderPortfolio(
      items: [
        for (final item in portfolio.items)
          if (keys.contains(item.key)) item,
      ],
      socialLinks: socialLinks ?? portfolio.socialLinks,
      servesWomen: portfolio.servesWomen,
      womenAlbum: portfolio.womenAlbum,
      maxItems: portfolio.maxItems,
    );
    return portfolio;
  }
}

class _SettingsApi extends SettingsApi {
  _SettingsApi() : super(ApiClient(tokenProvider: () async => null));

  bool messages = true;

  UserSettings _settings() => UserSettings.fromJson({
    'id': 'settings-1',
    'userId': 'user-1',
    'providerMessagesEnabled': messages,
    'taskRemindersEnabled': true,
    'paymentRemindersEnabled': true,
  });

  @override
  Future<UserSettings> getSettings() async => _settings();

  @override
  Future<UserSettings> updateSettings(UserSettings settings) async {
    messages = settings.providerMessagesEnabled;
    return _settings();
  }
}

class _AuthController extends AuthController {
  _AuthController(AuthStorage storage)
    : super(
        AuthRepository(ApiClient(tokenProvider: () async => null), storage),
      );

  int logouts = 0;

  @override
  Future<void> logout() async => logouts++;
}

Future<
  ({
    ProviderDashboardProvider dashboard,
    List<String> opened,
    _SettingsApi settings,
    _AuthController auth,
  })
>
_pump(
  WidgetTester tester,
  ProfileApi api,
  Widget Function() home, {
  Size size = const Size(420, 1200),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final storage = AuthStorage(await SharedPreferences.getInstance());
  await storage.saveSession(
    accessToken: 'token',
    user: const SafeUser(
      id: 'user-1',
      name: 'صاحب الاستوديو',
      role: 'USER',
      status: 'ACTIVE',
    ),
  );
  final dashboard = ProviderDashboardProvider(api);
  await dashboard.loadDashboard();
  final settingsApi = _SettingsApi();
  final settings = SettingsProvider(settingsApi);
  final auth = _AuthController(storage);
  final opened = <String>[];
  Widget page(String label) => Builder(
    builder: (context) {
      opened.add(GoRouterState.of(context).uri.toString());
      return Scaffold(body: Text(label));
    },
  );
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: home()),
        ),
      ),
      for (final path in [
        '/provider/services',
        '/provider/services/new',
        '/provider/packages/new',
        '/provider/gallery',
        '/provider/performance',
        '/provider/settings',
        '/provider/share',
        '/provider/profile/edit',
        '/providers/:id',
        '/support',
      ])
        GoRoute(path: path, builder: (_, state) => page(path)),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ProviderDashboardProvider>.value(
          value: dashboard,
        ),
        ChangeNotifierProvider<SettingsProvider>.value(value: settings),
        ChangeNotifierProvider<AuthController>.value(value: auth),
      ],
      child: MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return (
    dashboard: dashboard,
    opened: opened,
    settings: settingsApi,
    auth: auth,
  );
}

void main() {
  group('p35 me', () {
    testWidgets('tags only from what the server holds, and a row per piece', (
      tester,
    ) async {
      final pumped = await _pump(
        tester,
        ProfileApi(
          verifiedAt: _now.subtract(const Duration(days: 15)),
          ratingCount: 38,
          hours: 3,
          reviews: const [ProviderReview(id: 'review-1', rating: 5)],
        ),
        () => ProviderProfileTab(now: _now),
      );

      expect(find.text('استوديو ضوء صنعاء'), findsOneWidget);
      expect(find.text(facts('تصوير · صنعاء')), findsOneWidget);
      expect(find.byKey(const Key('provider-me-verified')), findsOneWidget);
      // RA-MO-331: a drawn star and the words; a ★ typed into the text is a
      // glyph the font lacks and drew an empty box.
      expect(find.textContaining('★'), findsNothing);
      // The rating is said once, on the row that opens the reviews (it was
      // a tag over the same words, v15).
      expect(find.byKey(const Key('provider-me-rating')), findsNothing);
      final reviews = find.byKey(const Key('provider-me-reviews'));
      expect(find.text('4.7 · 38 تقييمًا'), findsOneWidget);
      expect(
        find.descendant(of: reviews, matching: find.text('4.7 · 38 تقييمًا')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: reviews, matching: find.byIcon(LucideIcons.star)),
        findsOneWidget,
      );
      // D129: the response line is MSA now, with its shadda (providers.arb).
      expect(find.text('يردّ عادة خلال 3 ساعات'), findsOneWidget);
      expect(find.text('كيف يراك العرسان'), findsOneWidget);
      expect(find.text('خدماتك وباقاتك'), findsOneWidget);
      expect(
        find.text(facts('خدمة واحدة · باقة واحدة · من 550,000')),
        findsOneWidget,
      );
      expect(find.text('صورتان'), findsOneWidget);
      expect(find.text('التغطية'), findsOneWidget);
      expect(find.text('موثّق منذ أسبوعين'), findsOneWidget);
      expect(find.text('آخر 30 يومًا'), findsOneWidget);
      expect(find.textContaining('تيك توك'), findsNothing);
      expect(find.textContaining('فرق'), findsNothing);
      expect(find.textContaining('ينتظر ردك'), findsNothing);

      for (final (key, path) in [
        ('provider-profile-services', '/provider/services'),
        ('provider-me-gallery', '/provider/gallery'),
        ('provider-me-performance', '/provider/performance'),
        ('provider-me-share', '/provider/share'),
        ('provider-me-settings', '/provider/settings'),
        ('provider-me-preview', '/providers/provider-1'),
      ]) {
        await tester.tap(find.byKey(Key(key)));
        await tester.pumpAndSettle();
        expect(pumped.opened.last, path);
        GoRouter.of(tester.element(find.byType(Scaffold).last)).pop();
        await tester.pumpAndSettle();
      }
    });

    // RA-BE-152 (Q-39 (أ)): once approved, his new name, logo, cover, city
    // or category wait for the team; the profile says what waits, keeps the
    // live listing, and lets him withdraw it.
    testWidgets('what waits for the team is said, the listing stays, and he '
        'can withdraw it', (tester) async {
      final api = ProfileApi(
        pendingChange: const ProviderPendingProfileChange(
          businessName: 'استوديو ضوء الجديد',
          logoUrl: 'https://x.test/new-logo.png',
        ),
      );
      await _pump(tester, api, () => ProviderProfileTab(now: _now));

      final pending = find.byKey(const Key('provider-me-pending-change'));
      expect(pending, findsOneWidget);
      expect(
        find.descendant(of: pending, matching: find.text('قيد المراجعة')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: pending,
          matching: find.text(facts('الاسم: استوديو ضوء الجديد · شعار جديد')),
        ),
        findsOneWidget,
      );
      // Customers still read the live name.
      expect(find.text('استوديو ضوء صنعاء'), findsOneWidget);

      await tester.tap(find.byKey(const Key('provider-me-withdraw-change')));
      await tester.pumpAndSettle();
      expect(api.withdrawals, 1);
      expect(pending, findsNothing);
    });

    test('RA-BE-152: a new logo or cover says it waits for the team once '
        'approved', () {
      expect(providerImageSavedLine(logo: true, waits: false), 'تغيّر شعارك.');
      expect(
        providerImageSavedLine(logo: true, waits: true),
        'وصل شعارك الجديد، ويظهر للعرسان بعد مراجعتنا.',
      );
      expect(
        providerImageSavedLine(logo: false, waits: true),
        'وصل غلافك الجديد، ويظهر للعرسان بعد مراجعتنا.',
      );
    });

    testWidgets('without verification, ratings or a reply speed, nothing '
        'stands in for them', (tester) async {
      await _pump(tester, ProfileApi(), () => ProviderProfileTab(now: _now));
      expect(find.byKey(const Key('provider-me-verified')), findsNothing);
      expect(find.byKey(const Key('provider-me-verification')), findsNothing);
      expect(find.byKey(const Key('provider-me-responds')), findsNothing);
      expect(find.textContaining('★'), findsNothing);
      expect(find.text('لا تقييمات بعد'), findsOneWidget);
    });

    testWidgets('a rejected profile keeps only what still applies', (
      tester,
    ) async {
      await _pump(
        tester,
        ProfileApi(status: 'REJECTED'),
        () => ProviderProfileTab(now: _now),
      );
      expect(find.byKey(const Key('provider-me-preview')), findsNothing);
      expect(find.byKey(const Key('provider-profile-services')), findsNothing);
      expect(find.byKey(const Key('provider-me-edit')), findsNothing);
      expect(find.byKey(const Key('provider-me-featured')), findsNothing);
      expect(find.byKey(const Key('provider-me-settings')), findsOneWidget);
    });

    // B-43: the placement the team records, and until when. D96: it leads
    // nowhere; the app never invites paying for it outside the store.
    testWidgets('his recorded placement and until when, with no way to pay '
        'from the app', (tester) async {
      final pumped = await _pump(
        tester,
        ProfileApi(
          // Through 31 December in Sana'a: the next day starts at 21:00 UTC.
          featuredStartsAt: DateTime.utc(2026, 9, 30, 21),
          featuredEndsAt: DateTime.utc(2026, 12, 31, 21),
        ),
        () => ProviderProfileTab(now: DateTime.utc(2026, 10, 25, 9)),
      );
      expect(find.text('الظهور المميز'), findsOneWidget);
      expect(find.text('مميز حتى 31 ديسمبر'), findsOneWidget);
      final opened = pumped.opened.length;
      await tester.tap(find.byKey(const Key('provider-me-featured')));
      await tester.pumpAndSettle();
      expect(pumped.opened.length, opened);
    });

    testWidgets('D96: without a placement there is no row and no invitation '
        'to pay', (tester) async {
      await _pump(
        tester,
        ProfileApi(),
        () => ProviderProfileTab(now: DateTime.utc(2026, 10, 25, 9)),
      );
      expect(find.byKey(const Key('provider-me-featured')), findsNothing);
      expect(find.textContaining('تطلع أول'), findsNothing);
      expect(find.textContaining('كلّم فريق'), findsNothing);
    });

    test('the featured line reads the days in Sana\'a', () {
      final now = DateTime.utc(2026, 10, 25, 9);
      expect(providerFeaturedLine(now: now), isNull);
      expect(
        providerFeaturedLine(
          startsAt: DateTime.utc(2026, 12, 31, 21),
          endsAt: DateTime.utc(2027, 3, 31, 21),
          now: now,
        ),
        'يبدأ 1 يناير · حتى 31 مارس',
      );
      expect(
        providerFeaturedLine(
          startsAt: DateTime.utc(2026, 10, 20, 9),
          endsAt: DateTime.utc(2026, 10, 31, 21),
          now: now,
        ),
        'مميز حتى 31 أكتوبر',
      );
      // Read against the clock when shown: a profile loaded before the end
      // does not keep saying «مميز» after it.
      expect(
        providerFeaturedLine(
          startsAt: DateTime.utc(2026, 10, 20, 9),
          endsAt: DateTime.utc(2026, 10, 31, 21),
          now: DateTime.utc(2026, 10, 31, 21),
        ),
        isNull,
      );
    });
  });

  group('p27 review card', () {
    testWidgets('the name, the stars, when it was written and the words; '
        'no tags, reply or report', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 900);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: ProviderReviewCard(
              now: _now,
              review: ProviderReview(
                id: 'review-1',
                rating: 4,
                userName: 'محمد',
                comment: 'الصور رهيبة، بس الفيلم تأخر أسبوعين عن الموعد.',
                createdAt: _now.subtract(const Duration(days: 15)),
              ),
            ),
          ),
        ),
      );

      expect(find.text('محمد'), findsOneWidget);
      expect(find.bySemanticsLabel('4 من 5'), findsOneWidget);
      final stars = tester
          .widgetList<Icon>(find.byIcon(LucideIcons.star))
          .map((icon) => icon.color)
          .toList();
      expect(stars, [
        for (var i = 0; i < 4; i++) AarastV3Color.saffron,
        AarastV3Color.line,
      ]);
      expect(find.text('قبل أسبوعين'), findsOneWidget);
      expect(
        find.text('«الصور رهيبة، بس الفيلم تأخر أسبوعين عن الموعد.»'),
        findsOneWidget,
      );
      // No occasion, tags, reply or report on the server (B-09, B-28).
      expect(find.text('انشر الرد'), findsNothing);
      expect(find.textContaining('بلّغ'), findsNothing);
    });

    testWidgets('a review without a name or words keeps the stars only', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: ProviderReviewCard(
              review: ProviderReview(id: 'review-2', rating: 5),
            ),
          ),
        ),
      );
      // RA-MO-303 (2026-11-13): the reviewer may be a bride.
      expect(find.text('من عملاء أعرست'), findsOneWidget);
      expect(find.bySemanticsLabel('5 من 5'), findsOneWidget);
      expect(find.textContaining('«'), findsNothing);
    });
  });

  group('p36 services', () {
    testWidgets('each service and package with its price and what it '
        'includes; no season price and no teams', (tester) async {
      await _pump(
        tester,
        ProfileApi(),
        () => ProviderServicesScreen(now: _now),
      );

      expect(find.text('خدماتك'), findsOneWidget);
      expect(
        find.text(facts('تصوير · خدمة واحدة · باقة واحدة')),
        findsOneWidget,
      );
      expect(find.text('صور وفيديو'), findsOneWidget);
      expect(find.text('550,000'), findsOneWidget);
      expect(find.text('يشمل: مصوّرين، 300 صورة، فيلم 10 دقايق'), findsOne);
      expect(find.text('صور فقط'), findsOneWidget);
      expect(find.text('موقوفة، لا يراها العرسان'), findsOneWidget);
      expect(find.byKey(const Key('provider-services-footer')), findsOneWidget);
      expect(find.text(facts('الأسعار بريال يمني')), findsOneWidget);
      expect(find.textContaining('الموسم'), findsNothing);
      expect(find.text('الفرق'), findsNothing);
    });

    // R9: a failed read must not read as «ما عندك خدمة».
    testWidgets('a failed load offers a retry, not an empty list', (
      tester,
    ) async {
      final api = ProfileApi(services: const [])..failsServices = true;
      await _pump(tester, api, () => ProviderServicesScreen(now: _now));

      expect(find.byKey(const Key('provider-services-empty')), findsNothing);
      expect(find.text('أعد المحاولة'), findsOneWidget);
    });

    testWidgets('a package opens its edit; showing it applies at once and '
        'the rest is saved', (tester) async {
      final api = ProfileApi();
      await _pump(tester, api, () => ProviderServicesScreen(now: _now));

      await tester.tap(find.byKey(const Key('provider-package-pkg-1')));
      await tester.pumpAndSettle();
      expect(find.text('عدّل الباقة'), findsOneWidget);

      await tester.tap(find.byKey(const Key('provider-listing-active')));
      await tester.pumpAndSettle();
      expect(api.activations, ['pkg-1:true']);

      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('provider-listing-price')),
          matching: find.byType(TextField),
        ),
        '12,5x',
      );
      await tester.pump();
      // A letter never enters an amount: the field keeps the digits,
      // grouped as the couple's amount fields are (D112, RA-MO-301).
      expect(
        tester
            .widget<TextField>(
              find.descendant(
                of: find.byKey(const Key('provider-listing-price')),
                matching: find.byType(TextField),
              ),
            )
            .controller!
            .text,
        '125',
      );
      expect(api.updated, isEmpty);

      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('provider-listing-price')),
          matching: find.byType(TextField),
        ),
        '400,000',
      );
      await tester.tap(find.byKey(const Key('provider-listing-save')));
      await tester.pumpAndSettle();
      // RA-MO-288: only the price was edited, so only the price goes; the
      // name was sent with it as the phone had read it, which let a save
      // from an old copy undo a rename made elsewhere.
      expect(api.updated, ['pkg-1:null:400000']);
      expect(find.text('عدّل الباقة'), findsNothing);
    });
  });

  group('p37 gallery', () {
    testWidgets('albums as drawn, «نراجعها», the refusal\'s reason, the '
        'women\'s album and where he works (B-16)', (tester) async {
      final api = ProfileApi();
      await _pump(tester, api, ProviderGalleryScreen.new);

      expect(find.text('معرض الأعمال'), findsOneWidget);
      expect(find.text('صورتان'), findsOneWidget);
      for (final album in ['الزفة', 'الدرون', 'حفلات النساء']) {
        expect(find.byKey(Key('provider-gallery-album-$album')), findsOne);
      }
      expect(find.byKey(const Key('provider-gallery-photo-photo-1')), findsOne);
      expect(find.text('نراجعها'), findsOneWidget);
      expect(
        find.text(
          'ألبوم «حفلات النساء» يظهر للعرائس فقط، وبلا وجوه. '
          'كل صورة جديدة نراجعها قبل أن تظهر.',
        ),
        findsOneWidget,
      );
      expect(find.text('مربوط: تيك توك'), findsOneWidget);
      expect(find.text('المدينة'), findsOneWidget);
      expect(find.text('شارع حدة'), findsOneWidget);

      await tester.tap(find.byKey(const Key('provider-gallery-album-الدرون')));
      await tester.pumpAndSettle();
      expect(find.text('لم تُقبل'), findsOneWidget);
      await tester.tap(find.byKey(const Key('provider-gallery-photo-photo-3')));
      await tester.pumpAndSettle();
      expect(find.text('لم تُقبل: الصورة مأخوذة من حساب ثاني'), findsOneWidget);
      await tester.tap(find.byKey(const Key('provider-gallery-photo-delete')));
      await tester.pumpAndSettle();
      expect(api.savedPortfolios.single.map((item) => item['key']), [
        'provider-portfolio/u/1.jpg',
        'provider-portfolio/u/2.jpg',
      ]);
      expect(api.savedLinks.single, isNull);
    });

    testWidgets('new photos go to the album he picks; the women\'s album '
        'needs «بدون وجوه»', (tester) async {
      final api = ProfileApi();
      final uploads = <String>[];
      await _pump(
        tester,
        api,
        () => ProviderGalleryScreen(
          pickImages: () async => [XFile.fromData(Uint8List(3), name: 'a.jpg')],
          uploadImage: (file) async {
            uploads.add('a.jpg');
            return const MediaUploadTicket(
              key: 'provider-portfolio/u/new.jpg',
              attachmentRef: '',
              uploadUrl: '',
              publicUrl: '',
              contentType: 'image/jpeg',
              byteSize: 3,
            );
          },
        ),
      );

      await tester.tap(find.byKey(const Key('provider-gallery-add')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('provider-gallery-pick-حفلات النساء')),
      );
      await tester.pumpAndSettle();
      final choose = find.byKey(const Key('provider-gallery-choose'));
      await tester.tap(choose);
      await tester.pumpAndSettle();
      expect(uploads, isEmpty);
      await tester.tap(find.byKey(const Key('provider-gallery-no-faces')));
      await tester.pumpAndSettle();
      await tester.tap(choose);
      await tester.pumpAndSettle();

      expect(uploads, ['a.jpg']);
      expect(api.savedPortfolios.single.last, {
        'key': 'provider-portfolio/u/new.jpg',
        'album': 'حفلات النساء',
        'noFaces': true,
      });
    });

    testWidgets('his links are saved with the portfolio', (tester) async {
      final api = ProfileApi();
      await _pump(tester, api, ProviderGalleryScreen.new);
      await tester.tap(find.byKey(const Key('provider-gallery-links-edit')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('provider-gallery-link-instagram')),
          matching: find.byType(EditableText),
        ),
        'https://www.instagram.com/daw',
      );
      await tester.tap(find.byKey(const Key('provider-gallery-links-save')));
      await tester.pumpAndSettle();
      expect(api.savedLinks.single, {
        'tiktok': 'https://www.tiktok.com/@daw',
        'instagram': 'https://www.instagram.com/daw',
        'facebook': '',
      });
    });
  });

  group('p40 settings', () {
    testWidgets('one switch for requests and messages, the account, and the '
        'bookings ahead before deleting', (tester) async {
      final pumped = await _pump(
        tester,
        ProfileApi(
          bookings: [
            bookingJson(status: 'CONFIRMED', day: '2027-01-21'),
            bookingJson(
              id: 'booking-2',
              quoteId: 'quote-2',
              status: 'CONFIRMED',
              day: '2027-02-04',
            ),
          ],
        ),
        () => const ProviderSettingsScreen(),
      );

      // Changed on purpose (REFINEMENT_SPEC 2.5, 2.8): the page's words are
      // MSA from provider_settings.arb, its switch is the shared row, and
      // the team's decisions are said by the shared «تصلك دائمًا» line from
      // the server's coverage (tested in notification_settings_test.dart).
      expect(find.text('الإعدادات'), findsOneWidget);
      expect(find.text('طلبات العملاء ورسائلهم'), findsOneWidget);
      expect(find.text('هذا الجوال'), findsOneWidget);
      expect(find.text('خطة عرسي'), findsOneWidget);
      expect(
        find.text('لديك حجزان مؤكَّدان قادمان، ألغِهما قبل حذف الحساب'),
        findsOneWidget,
      );
      for (final dropped in [
        'رقمك يظهر للعرسان',
        'ملخص يومي',
        'مين يدير الحساب',
      ]) {
        expect(find.text(dropped), findsNothing);
      }
      expect(find.textContaining('تعهّد'), findsNothing);

      await tester.tap(find.byKey(const Key('provider-settings-messages')));
      await tester.pumpAndSettle();
      expect(pumped.settings.messages, isFalse);

      await tester.tap(find.byKey(const Key('provider-logout-action')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('provider-logout-confirm')));
      await tester.pumpAndSettle();
      expect(pumped.auth.logouts, 1);
    });

    testWidgets('with no booking ahead, deleting says it waits 30 days (D63)', (
      tester,
    ) async {
      await _pump(tester, ProfileApi(), () => const ProviderSettingsScreen());
      // MSA (REFINEMENT_SPEC 2.8); with no push on the phone, the shared
      // «هذا الجوال» row says so.
      expect(
        find.text('يُحذف بعد 30 يومًا، ويمكنك التراجع قبلها'),
        findsOneWidget,
      );
      expect(
        find.text('هذا الجوال لا يستقبل إشعارات خارج التطبيق'),
        findsOneWidget,
      );
    });
  });

  group('p48 share card', () {
    testWidgets('name, kind, rating and «موثّق» only when held; no QR, link '
        'or free nights; WhatsApp gets the words', (tester) async {
      final sent = <String>[];
      await _pump(
        tester,
        ProfileApi(verifiedAt: _now, ratingCount: 38),
        () => ProviderShareScreen(
          share: (text) async {
            sent.add(text);
            return true;
          },
        ),
      );

      expect(find.byKey(const Key('provider-share-card')), findsOneWidget);
      expect(find.text(facts('تصوير · صنعاء')), findsOneWidget);
      expect(find.textContaining('★'), findsNothing);
      final rating = find.byKey(const Key('provider-share-rating'));
      expect(
        find.descendant(of: rating, matching: find.text('4.7 · 38 تقييمًا')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: rating, matching: find.byIcon(LucideIcons.star)),
        findsOneWidget,
      );
      expect(find.byKey(const Key('provider-share-verified')), findsOneWidget);
      expect(find.textContaining('ليالي'), findsNothing);
      expect(find.text('تيك توك'), findsNothing);

      await tester.tap(find.byKey(const Key('provider-share-whatsapp')));
      await tester.pumpAndSettle();
      expect(sent.single, contains('استوديو ضوء صنعاء · تصوير · صنعاء'));
      expect(sent.single, contains('موثّق في أعرست'));
      expect(sent.single, contains('ابحث باسم «استوديو ضوء صنعاء»'));
    });

    testWidgets('without ratings or verification the card claims neither', (
      tester,
    ) async {
      await _pump(tester, ProfileApi(), () => const ProviderShareScreen());
      expect(find.textContaining('★'), findsNothing);
      expect(find.byKey(const Key('provider-share-verified')), findsNothing);
    });
  });

  group('p14 first home', () {
    testWidgets('before his first request: what completes his profile and '
        'his page\'s views, with no visibility promise', (tester) async {
      final opened = <int>[];
      await _pump(
        tester,
        ProfileApi(description: null, services: const []),
        () => ProviderHomeTab(onOpenTab: opened.add),
      );

      expect(find.text('لم يصلك طلب بعد'), findsOneWidget);
      expect(find.text('هذا ما يكمّل ملفك أمام العرسان:'), findsOneWidget);
      // The photos show before any service exists, and first: a profile
      // went live with none.
      expect(find.text('صور من أعمالك'), findsOneWidget);
      expect(
        tester.getTopLeft(find.byKey(const Key('provider-first-photos'))).dy,
        lessThan(
          tester.getTopLeft(find.byKey(const Key('provider-first-service'))).dy,
        ),
      );
      expect(find.text('خدمة بسعرها'), findsOneWidget);
      expect(find.text('شعارك'), findsOneWidget);
      // Changed on purpose (critique ب3): the steps named, said for any
      // provider.
      expect(find.text('نبذة عن عملك'), findsOneWidget);
      expect(find.text('فُتح ملفك 14 مرة في آخر 30 يومًا'), findsOneWidget);
      expect(find.textContaining('وثّق'), findsNothing);
      expect(find.textContaining('شارك'), findsNothing);
      expect(find.textContaining('تجيها طلبات'), findsNothing);
      expect(find.textContaining('تنشاف'), findsNothing);

      await tester.tap(find.byKey(const Key('provider-first-logo')));
      expect(opened, [4]);
    });

    test('the photos step says why and how many until he has them', () {
      expect(
        providerPhotosStepLine(0),
        'العرسان يختارون من صورك. أضف 6 صور على الأقل.',
      );
      expect(
        providerPhotosStepLine(2),
        'عندك صورتان. العرسان يختارون من صورك، فأضف 6 على الأقل.',
      );
      expect(providerPhotosStepLine(8), 'عندك 8 صور في ملفك.');
    });

    testWidgets('the first request turns it back into p13', (tester) async {
      await _pump(
        tester,
        ProfileApi(quotes: [quoteJson()]),
        () => ProviderHomeTab(onOpenTab: (_) {}),
      );
      expect(find.byKey(const Key('provider-home-first')), findsNothing);
      expect(find.byKey(const Key('provider-home-waiting')), findsOneWidget);
    });
  });

  // RA-MO-361: a control at a row's end was hidden in the row's one label.
  // The switches were heard as plain buttons without their state, and the
  // first steps' «إضافة» was never heard.
  group('a screen reader reaches what is at a row\'s end', () {
    testWidgets('a first step\'s button', (tester) async {
      final semantics = tester.ensureSemantics();
      final opened = <int>[];
      await _pump(
        tester,
        ProfileApi(description: null, services: const []),
        () => ProviderHomeTab(onOpenTab: opened.add),
      );
      expectEveryButtonActs();

      await pressSpoken(
        tester,
        find.descendant(
          of: find.byKey(const Key('provider-first-logo')),
          matching: find.byType(JourneyButton),
        ),
        label: 'إضافة',
      );
      expect(opened, [4]);
      semantics.dispose();
    });

    testWidgets('a package\'s «تظهر للعرسان» switch', (tester) async {
      final semantics = tester.ensureSemantics();
      final api = ProfileApi();
      await _pump(tester, api, () => ProviderServicesScreen(now: _now));
      await tester.tap(find.byKey(const Key('provider-package-pkg-1')));
      await tester.pumpAndSettle();
      expectEveryButtonActs();

      await pressSpoken(
        tester,
        find.descendant(
          of: find.byKey(const Key('provider-listing-active')),
          matching: find.byType(JourneyToggle),
        ),
        label: 'تظهر للعرسان',
      );
      expect(api.activations, ['pkg-1:true']);
      semantics.dispose();
    });

    testWidgets('the women\'s album «بدون وجوه» switch', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pump(
        tester,
        ProfileApi(),
        () => ProviderGalleryScreen(pickImages: () async => const []),
      );
      await tester.tap(find.byKey(const Key('provider-gallery-add')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('provider-gallery-pick-حفلات النساء')),
      );
      await tester.pumpAndSettle();
      expectEveryButtonActs();

      final toggle = find.descendant(
        of: find.byKey(const Key('provider-gallery-no-faces')),
        matching: find.byType(JourneyToggle),
      );
      expect(tester.widget<JourneyToggle>(toggle).value, isFalse);
      await pressSpoken(tester, toggle, label: 'الصور بلا وجوه');
      expect(tester.widget<JourneyToggle>(toggle).value, isTrue);
      semantics.dispose();
    });
  });
}
