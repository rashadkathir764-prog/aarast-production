import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/storage/auth_storage.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/core/utils/app_clock.dart';
import 'package:aarast_mobile/features/auth/data/auth_repository.dart';
import 'package:aarast_mobile/features/auth/providers/auth_controller.dart';
import 'package:aarast_mobile/features/marketplace/data/marketplace_api.dart';
import 'package:aarast_mobile/features/marketplace/models/marketplace_models.dart';
import 'package:aarast_mobile/features/marketplace/models/provider_shelves.dart';
import 'package:aarast_mobile/features/marketplace/providers/marketplace_provider.dart';
import 'package:aarast_mobile/features/marketplace/screens/provider_marketplace_screen.dart';
import 'package:aarast_mobile/features/marketplace/widgets/provider_result_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/app_text_scale.dart';
import '../../support/preview_fonts.dart';

// D179 (2026-12-05, approved picture): «الدليل» with picture cards. While
// browsing «الكل» a shelf card is about three quarters of the screen wide
// with the next card peeking; its photo is 3:2. Once a category is chosen
// its chips stay and each provider is one full-width card with the same 3:2
// photo. A search and a money item's list stay rows (requirements map P5).
// Everything the directory said stays said (P6), the price whole (D173).

const _halls = ProviderCategory(
  id: 'cat-hall',
  nameAr: 'قاعات',
  slug: 'wedding-halls',
);
const _photo = ProviderCategory(id: 'cat-photo', nameAr: 'تصوير');

MarketplaceProvider _p(
  String id,
  String name,
  ProviderCategory category, {
  String? price,
  double rating = 0,
  int count = 0,
  bool verified = true,
  bool featured = false,
  String? photoUrl,
  ProviderDayStatus? day,
}) => MarketplaceProvider(
  id: id,
  businessName: name,
  ownerName: 'owner',
  ratingAverage: rating,
  ratingCount: count,
  primaryCategory: category,
  primaryCategoryId: category.id,
  isClaimed: true,
  verifiedAt: verified ? DateTime(2026) : null,
  featuredUntil: featured ? DateTime(2030) : null,
  createdAt: DateTime(2025),
  dayStatus: day,
  cardPhotoUrl: photoUrl,
  serviceSummary: price == null
      ? null
      : MarketplaceProviderServiceSummary(
          activeCount: 1,
          minPrice: price,
          maxPrice: price,
          currency: 'YER',
        ),
);

final _providers = [
  _p(
    'saba',
    'قاعة قصر سبأ',
    _halls,
    price: '1800000',
    rating: 4.8,
    count: 63,
    featured: true,
  ),
  // Second, so a shelf builds it on a narrow phone.
  _p(
    'rayyan',
    'قاعة الريان للمناسبات والحفلات والأعراس الكبرى في أمانة العاصمة صنعاء',
    _halls,
    price: '12500000',
    rating: 4.5,
    count: 28,
    day: ProviderDayStatus.full,
  ),
  _p(
    'malika',
    'قاعة الملكة',
    _halls,
    price: '1500000',
    rating: 4.6,
    count: 40,
    day: ProviderDayStatus.closed,
  ),
  _p('lens', 'استوديو عدسة', _photo, price: '350000', rating: 4.9, count: 88),
  _p('daw', 'استوديو ضوء', _photo, price: '420000'),
];

class _Market extends ProviderMarketplaceProvider {
  _Market() : super(MarketplaceApi(ApiClient(tokenProvider: () async => null)));

  String? _category;
  String _search = '';

  @override
  bool get isLoading => false;
  @override
  String? get errorMessage => null;
  @override
  String? get favoriteProvidersErrorMessage => null;
  @override
  String get search => _search;
  @override
  String? get cityId => null;
  @override
  String? get categoryId => _category;
  @override
  DateTime? get eventDate => DateTime(2027, 1, 21);
  @override
  List<MarketplaceCity> get cities => const [];
  @override
  List<ProviderCategory> get categories => const [_halls, _photo];
  @override
  List<MarketplaceProvider> get providers => [
    for (final p in _providers)
      if (_category == null || p.primaryCategoryId == _category) p,
  ];
  @override
  int get totalProviders => providers.length;
  @override
  List<ProviderShelf> get shelves => [
    for (final c in categories)
      (
        categoryId: c.id,
        providers: [
          for (final p in _providers)
            if (p.primaryCategoryId == c.id) p,
        ],
      ),
  ];
  @override
  bool get hasMoreProviders => false;
  @override
  Set<String> get favoriteProviderIds => const {'saba'};
  @override
  List<QuoteRequest> get quoteRequests => const [];
  @override
  bool get includesAccountData => true;
  @override
  Future<void> loadMarketplace({
    bool? includeAccountData,
    String? weddingPlanId,
    bool updateQuoteScope = false,
  }) async {}
  @override
  Future<void> setCategory(String? id) async {
    _category = id;
    notifyListeners();
  }

  @override
  Future<void> setCity(String? id) async {}
  @override
  Future<void> setSearch(String value) async {
    _search = value;
    notifyListeners();
  }

  @override
  Future<String?> toggleFavorite(String providerId) async => null;
}

/// NEW-968: the groom's brother helping with the groom's plan.
final _participant = JourneyProfile.of(
  planPersona: 'GROOM',
  readerFeminine: false,
  readerIsOwner: false,
);

Future<_Market> _pump(
  WidgetTester tester, {
  double width = 360,
  double scale = 1.3,
  JourneyProfile profile = JourneyProfile.groom,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 2400);
  tester.platformDispatcher.textScaleFactorTestValue = appTextScaler(
    scale,
  ).scale(1);
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
  SharedPreferences.setMockInitialValues({});
  final storage = AuthStorage(await SharedPreferences.getInstance());
  final repository = AuthRepository(
    ApiClient(tokenProvider: storage.readAccessToken),
    storage,
  );
  final market = _Market();
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<AuthStorage>.value(value: storage),
        Provider<AuthRepository>.value(value: repository),
        ChangeNotifierProvider<AuthController>.value(
          value: AuthController(repository)..restoreSession(),
        ),
        ChangeNotifierProvider<ProviderMarketplaceProvider>.value(
          value: market,
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        // As the app root does: the open plan's reader, above the routes.
        builder: (context, child) =>
            JourneyProfileScope(profile: profile, child: child!),
        home: const ProviderMarketplaceScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return market;
}

Size _sizeOf(WidgetTester tester, Finder finder) => tester.getSize(finder);

/// The picture of the card [cardKey]: its photo, or what stands in for it.
Finder _pictureOf(Key cardKey) => find.descendant(
  of: find.byKey(cardKey),
  matching: find.byType(ProviderCardPicture),
);

void main() {
  setUpAll(loadPreviewAppFonts);
  setUpAll(() => pinAppClock(DateTime(2026, 12, 5, 9)));
  tearDownAll(resetAppClock);

  for (final width in const [320.0, 360.0, 400.0]) {
    testWidgets('P1 a shelf card is about three quarters of $width, and the '
        'next card peeks', (tester) async {
      await _pump(tester, width: width);
      final first = find.byKey(const ValueKey('provider-shelf-saba'));
      final second = find.byKey(const ValueKey('provider-shelf-rayyan'));
      expect(first, findsOneWidget);
      final card = _sizeOf(tester, first);
      expect(card.width, closeTo(width * 0.75, 1));
      // RTL: the first card starts at the right; the next shows at the left
      // edge, part of it on the screen.
      final next = tester.getRect(second);
      expect(next.right, greaterThan(AarastV3Space.x8));
      expect(next.left, lessThan(0));
      expect(tester.takeException(), isNull);
    });
  }

  for (final width in const [320.0, 360.0, 400.0]) {
    testWidgets('P1 a shelf card ends at its own content at $width: no blank '
        'paper under a shorter card', (tester) async {
      await _pump(tester, width: width);
      final short = find.byKey(const ValueKey('provider-shelf-saba'));
      final tall = find.byKey(const ValueKey('provider-shelf-rayyan'));
      // Saba has no status row; Rayyan has a long name and «محجوز يوم عرسك».
      expect(
        tester.getSize(short).height,
        lessThan(tester.getSize(tall).height),
      );
      final price = find.descendant(
        of: short,
        matching: find.byKey(const Key('provider-card-price')),
      );
      // The card's body ends under its price, within the box's inset.
      expect(
        tester.getRect(short).bottom - tester.getRect(price).bottom,
        lessThanOrEqualTo(AarastV3Space.x3 + 1),
      );
      // Both cards start at the shelf's top.
      expect(tester.getRect(short).top, tester.getRect(tall).top);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('P2 a shelf card\'s picture is 3:2, a photo missing or not', (
    tester,
  ) async {
    await _pump(tester);
    final picture = _pictureOf(const ValueKey('provider-shelf-saba'));
    final size = _sizeOf(tester, picture);
    expect(size.width / size.height, closeTo(3 / 2, 0.01));
    // No photo: the quiet stand-in fills the same 3:2, never a broken image.
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('provider-shelf-saba')),
        matching: find.byKey(const Key('provider-card-standin')),
      ),
      findsOneWidget,
    );
    expect(AarastV3Media.feature, 4 / 3, reason: 'the shared ratio stays');
  });

  for (final width in const [320.0, 360.0, 400.0]) {
    testWidgets('P5 a chosen category keeps its chips and shows each provider '
        'as a full-width card at $width', (tester) async {
      await _pump(tester, width: width);
      await tester.tap(find.byKey(const ValueKey('category-chip-cat-hall')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('providers-category-chips')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('providers-cards')), findsOneWidget);
      expect(find.byType(ProviderRow), findsNothing);
      for (final id in const ['saba', 'malika', 'rayyan']) {
        final card = find.byKey(Key('provider-marketplace-card-$id'));
        expect(card, findsOneWidget, reason: id);
        expect(
          _sizeOf(tester, card).width,
          closeTo(width - 2 * AarastV3Density.pageHorizontal, 0.5),
          reason: id,
        );
        final picture = _sizeOf(
          tester,
          _pictureOf(Key('provider-marketplace-card-$id')),
        );
        expect(picture.width / picture.height, closeTo(3 / 2, 0.01));
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('P5 a search stays a list of rows', (tester) async {
    final market = await _pump(tester);
    await market.setCategory('cat-hall');
    await market.setSearch('قاعة');
    await tester.pumpAndSettle();
    expect(find.byType(ProviderRow), findsWidgets);
    expect(find.byKey(const ValueKey('providers-cards')), findsNothing);
  });

  testWidgets('P6 P8 a full-width card keeps every fact: ✓, the rating with '
      'its count, «مميز», the day, the heart, the price whole', (tester) async {
    await _pump(tester, width: 320);
    await tester.tap(find.byKey(const ValueKey('category-chip-cat-hall')));
    await tester.pumpAndSettle();

    Finder inCard(String id, Finder matching) => find.descendant(
      of: find.byKey(Key('provider-marketplace-card-$id')),
      matching: matching,
    );
    expect(
      inCard('saba', find.byKey(const Key('provider-card-verified'))),
      findsOneWidget,
    );
    expect(inCard('saba', find.text('4.8 (63)', findRichText: true)), findsOne);
    expect(
      inCard('saba', find.byKey(const Key('provider-card-featured'))),
      findsOneWidget,
    );
    expect(
      inCard('saba', find.byKey(const Key('provider-heart-saba'))),
      findsOneWidget,
    );
    expect(
      inCard('saba', find.byKey(const Key('provider-heart-saved'))),
      findsOneWidget,
    );
    // The amount keeps a no-break space before its unit (D118).
    expect(inCard('saba', find.text('من 1,800,000 ر.ي')), findsOneWidget);
    expect(inCard('malika', find.text('مغلق يوم عرسك')), findsOneWidget);
    expect(inCard('rayyan', find.text('محجوز يوم عرسك')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('at 320 and 1.3 a long name takes two lines at most and the '
      'price is not cut', (tester) async {
    await _pump(tester, width: 320);
    for (final scope in const [false, true]) {
      if (scope) {
        await tester.tap(find.byKey(const ValueKey('category-chip-cat-hall')));
        await tester.pumpAndSettle();
      }
      final card = scope
          ? const Key('provider-marketplace-card-rayyan')
          : const ValueKey('provider-shelf-rayyan');
      final name = tester.widget<Text>(
        find.descendant(
          of: find.byKey(card),
          matching: find.byKey(const Key('provider-card-name')),
        ),
      );
      expect(name.maxLines, 2);
      expect(name.overflow, TextOverflow.ellipsis);
      final price = find.descendant(
        of: find.byKey(card),
        matching: find.byKey(const Key('provider-card-price')),
      );
      expect(tester.widget<Text>(price).data, 'من 12,500,000 ر.ي');
      final painted = tester.renderObject<RenderParagraph>(
        find.descendant(of: price, matching: find.byType(RichText)),
      );
      expect(painted.didExceedMaxLines, isFalse, reason: 'scope $scope');
    }
    expect(tester.takeException(), isNull);
  });
  // NEW-968: the directory said «محجوز يوم عرسك» to a helper whose wedding
  // it is not. The owner reads «يوم عرسك»; a participant reads the plan's
  // day, «يوم العرس», from the same source as the rest of his pages
  // (JourneyProfile.readerIsOwner, from the open path's role).
  testWidgets('NEW-968 a participant reads the plan\'s day on the cards and '
      'in the filter, never «عرسك»', (tester) async {
    await _pump(tester, width: 360, profile: _participant);
    await tester.tap(find.byKey(const ValueKey('category-chip-cat-hall')));
    await tester.pumpAndSettle();

    Finder inCard(String id, Finder matching) => find.descendant(
      of: find.byKey(Key('provider-marketplace-card-$id')),
      matching: matching,
    );
    expect(inCard('malika', find.text('مغلق يوم العرس')), findsOneWidget);
    expect(inCard('rayyan', find.text('محجوز يوم العرس')), findsOneWidget);
    expect(find.textContaining('عرسك'), findsNothing);

    await tester.tap(find.byKey(const Key('city-filter-trigger')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('providers-hide-busy')), findsOneWidget);
    expect(find.text('إخفاء المحجوزين يوم العرس'), findsOneWidget);
    expect(find.textContaining('عرسك'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('NEW-968 the plan\'s owner still reads «يوم عرسك» on the cards '
      'and in the filter', (tester) async {
    await _pump(tester, width: 360);
    await tester.tap(find.byKey(const ValueKey('category-chip-cat-hall')));
    await tester.pumpAndSettle();
    expect(find.text('مغلق يوم عرسك'), findsOneWidget);
    expect(find.text('محجوز يوم عرسك'), findsOneWidget);

    await tester.tap(find.byKey(const Key('city-filter-trigger')));
    await tester.pumpAndSettle();
    expect(find.text('إخفاء المحجوزين يوم عرسك'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
