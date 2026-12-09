import 'package:aarast_mobile/core/maps/map_pin.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/features/marketplace/models/marketplace_models.dart';
import 'package:aarast_mobile/features/marketplace/models/provider_portfolio.dart';
import 'package:aarast_mobile/features/marketplace/widgets/provider_details_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../support/app_text_scale.dart';

// f03 «صفحة المزود», on the prototype's own provider (استوديو ضوء صنعاء).
//
// Changed on purpose (2026-11-26, REFINEMENT_SPEC 2.7, the final providers
// proposal): the identity is the name with ✓, then «الكيان · المدينة» (one
// dot), the rating and how he answers; ONE price line «من X» over his
// services and packages together (it was the services' range), with «ضمن
// بندك»; a package's lines read with commas, not a chain of dots; a service
// row says its price, not «من»; the price's age left the page (the element
// removed: the request asks the provider for his price anyway); the words
// are the arb part's MSA.

/// A no-break space: an amount keeps its unit on its line.
const _nb = ' ';

final _now = DateTime(2026, 10, 24, 12);

void main() {
  testWidgets('g02 data saver keeps the page photo from loading', (
    tester,
  ) async {
    await _pumpView(tester, dataSaver: true);

    expect(find.byType(Image), findsNothing);
    expect(
      find.byKey(const ValueKey('provider-media-fallback')),
      findsOneWidget,
    );
  });

  testWidgets('f03 shows the provider as the prototype does', (tester) async {
    await _pumpView(tester, withinBudget: true, portfolio: _twoPhotos);

    expect(
      find.textContaining('استوديو ضوء صنعاء', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) => widget is Icon && widget.semanticLabel == 'موثّق',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('4.8', findRichText: true), findsOneWidget);
    expect(find.text('التصوير · صنعاء'), findsOneWidget);
    expect(find.text('يردّ عادة خلال ساعتين'), findsOneWidget);
    expect(find.text('من 350,000$_nbر.ي · ضمن بندك'), findsOneWidget);
    expect(find.textContaining('آخر تحديث للسعر'), findsNothing);
    expect(find.text('الباقات'), findsOneWidget);
    expect(find.text('صور فقط'), findsOneWidget);
    expect(find.text('مصور واحد، 300 صورة'), findsOneWidget);
    expect(find.text('350,000$_nbر.ي'), findsOneWidget);
    expect(find.text('صور وفيديو'), findsOneWidget);
    expect(find.text('مصورين، فيلم 10 دقائق، ألبوم'), findsOneWidget);
    // His work photos first, then the cover; the counter says which.
    expect(find.text('1 من 3'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('الخدمات'),
      300,
      scrollable: _page,
    );
    expect(find.text('450,000$_nbر.ي'), findsOneWidget);
    expect(find.text('600,000$_nbر.ي'), findsOneWidget);

    // Dropped by the classification (no data behind them), and the old
    // page's extras that are not in the prototype.
    expect(find.textContaining('دفعوا فعلًا'), findsNothing);
    expect(find.textContaining('من 11 عرس'), findsNothing);
    expect(find.textContaining('فاضي'), findsNothing);
    expect(find.textContaining('متاح'), findsNothing);
    expect(find.textContaining('مرجع تخطيطي'), findsNothing);
    expect(find.byTooltip('مشاركة'), findsNothing);
    expect(find.bySemanticsLabel('إضافة إلى المفضلة'), findsNothing);
    expect(find.textContaining('التقييمات'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('NEW-985: a service he offers as its own package is said '
      'once, as the package', (tester) async {
    await _pumpView(
      tester,
      packages: const [
        ProviderPackage(
          id: 'package-photos',
          providerId: 'provider-1',
          serviceId: 'service-photos',
          title: 'تصوير صور',
          price: '450000',
          currency: 'YER',
          isActive: true,
        ),
      ],
      services: [_photoService('service-photos', '450000', _now)],
    );

    expect(find.text('الباقات'), findsOneWidget);
    expect(find.text('تصوير صور'), findsOneWidget);
    expect(find.text('الخدمات'), findsNothing);
  });

  testWidgets('D88: a provider with a logo and no cover shows the logo, as '
      'the list does', (tester) async {
    await _pumpView(
      tester,
      withinBudget: true,
      provider: _provider(coverUrl: null, logoUrl: 'https://img.test/logo.jpg'),
    );

    // Changed on purpose (2026-11-26): no photo, no photo block; the logo
    // is whole beside his name, never stretched over a photo's frame.
    expect(find.byType(Image), findsOneWidget);
    expect(tester.widget<Image>(find.byType(Image)).fit, BoxFit.contain);
    expect(find.byKey(const ValueKey('provider-details-photos')), findsNothing);
  });

  testWidgets('B-16: the approved portfolio photos join the count and the '
      'links show', (tester) async {
    await _pumpView(tester, portfolio: _twoPhotos);

    expect(find.text('1 من 3'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('provider-social-tiktok')),
      300,
      scrollable: _page,
    );
    expect(find.text('روابط أعماله'), findsOneWidget);
    expect(find.byKey(const ValueKey('provider-social-tiktok')), findsOne);
    expect(find.byKey(const ValueKey('provider-social-facebook')), findsOne);
    expect(
      find.byKey(const ValueKey('provider-social-instagram')),
      findsNothing,
    );
  });

  testWidgets('D62: the services\' own photos, never reviewed, are not shown', (
    tester,
  ) async {
    // Both services carry a photo; without a portfolio only the cover shows.
    await _pumpView(tester);

    // One photo needs no counter, nor «كل الصور».
    expect(find.byType(Image), findsOneWidget);
    expect(
      find.byKey(const ValueKey('provider-details-photo-count')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('provider-details-all-photos')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('provider-social-tiktok')), findsNothing);
  });

  testWidgets('back and a package lead where they should', (tester) async {
    var backs = 0;
    final opened = <String?>[];
    await _pumpView(tester, onBack: () => backs++, onOpenOffer: opened.add);

    await tester.tap(find.byTooltip('رجوع'));
    await tester.tap(find.text('صور وفيديو'));
    await tester.pump();

    expect(backs, 1);
    expect(opened, ['service-video']);
  });

  testWidgets('the photo opens the full gallery', (tester) async {
    await _pumpView(tester);

    await tester.tap(find.bySemanticsLabel('افتح الصور'));
    await tester.pump();

    // The page's own photos and the gallery over them.
    expect(find.byType(PageView), findsNWidgets(2));
  });

  testWidgets('without packages the priced services are the offers', (
    tester,
  ) async {
    await _pumpView(tester, packages: const []);

    expect(find.text('الباقات'), findsNothing);
    expect(find.text('الخدمات'), findsOneWidget);
    expect(find.text('600,000$_nbر.ي'), findsOneWidget);
    expect(find.text('تصوير كامل'), findsOneWidget);
    expect(find.text('من 450,000$_nbر.ي'), findsOneWidget);
    expect(find.textContaining('ضمن بندك'), findsNothing);
  });

  testWidgets('nothing priced says «السعر عند الطلب» once, no offers', (
    tester,
  ) async {
    await _pumpView(
      tester,
      provider: _provider(withResponses: false, address: null),
      services: const [],
      packages: const [],
    );

    // A claimed provider with no price says so in the price line.
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('provider-details-price')))
          .data,
      'السعر عند الطلب',
    );
    expect(find.text('الباقات'), findsNothing);
    expect(find.textContaining('يردّ عادة'), findsNothing);
    // The cover is the only photo left: no counter for one.
    expect(find.byType(Image), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // D181 (L1): the place he picked on the map opens outside the app from
  // «افتح الخريطة», under the address card kept as it was; with no place
  // picked the card says the address alone.
  testWidgets('his picked place opens the phone\'s map at it', (tester) async {
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    final opened = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'launch') {
            opened.add((call.arguments as Map)['url'] as String);
          }
          return true;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );
    final location = find.byKey(const ValueKey('provider-details-location'));
    final map = find.byKey(const ValueKey('provider-details-map'));

    await _pumpView(tester, provider: _provider(address: 'حدة'));
    await tester.scrollUntilVisible(location, 300, scrollable: _page);
    expect(map, findsNothing);

    await _pumpView(
      tester,
      provider: _provider(
        address: 'حدة',
        latitude: 15.3542,
        longitude: 44.2067,
      ),
    );
    await tester.scrollUntilVisible(location, 300, scrollable: _page);
    expect(
      find.descendant(of: location, matching: find.text('صنعاء، حدة')),
      findsOneWidget,
    );
    await tester.tap(map);
    await tester.pumpAndSettle();
    expect(opened, [const MapPin(15.3542, 44.2067).mapLink]);
  });

  // The real app read «صنعاء، حدة، صنعاء»: the city from his record, then
  // an address that names it again.
  testWidgets('the city is not said twice when his address names it', (
    tester,
  ) async {
    final location = find.byKey(const ValueKey('provider-details-location'));

    await _pumpView(tester, provider: _provider(address: 'حدة، صنعاء'));
    await tester.scrollUntilVisible(location, 300, scrollable: _page);
    expect(
      find.descendant(of: location, matching: find.text('حدة، صنعاء')),
      findsOneWidget,
    );

    // An address that names no city still gets it.
    await _pumpView(tester, provider: _provider(address: 'حدة'));
    await tester.scrollUntilVisible(location, 300, scrollable: _page);
    expect(
      find.descendant(of: location, matching: find.text('صنعاء، حدة')),
      findsOneWidget,
    );
  });

  testWidgets('a service without a price is listed, «السعر عند الطلب»', (
    tester,
  ) async {
    await _pumpView(
      tester,
      packages: const [],
      services: const [
        MarketplaceService(
          id: 'service-drone',
          providerId: 'provider-1',
          title: 'تصوير بالدرون',
          isActive: true,
        ),
      ],
    );
    expect(find.text('تصوير بالدرون'), findsOneWidget);
    // The service's row and the page's price line both say it.
    expect(find.text('السعر عند الطلب'), findsNWidgets(2));
  });

  // The page is the only place an offer's description is read: its tap asks
  // for a price, so a cut line was lost (2026-12-06).
  testWidgets('an offer\'s description is read whole at 320 and 1.3', (
    tester,
  ) async {
    const about =
        'من المغرب حتى منتصف الليل، الكوشة والإضاءة معها، وضيافة القهوة '
        'والحلويات للضيوف، ومكان مستقل للنساء بمدخله.';
    await _pumpView(
      tester,
      width: 320,
      textScale: 1.3,
      packages: const [],
      services: const [
        MarketplaceService(
          id: 'service-hall',
          providerId: 'provider-1',
          title: 'القاعة الكبرى ليلة كاملة',
          description: about,
          isActive: true,
          basePrice: '1800000',
          currency: 'YER',
        ),
      ],
    );

    final cut = tester
        .renderObjectList<RenderParagraph>(find.byType(RichText))
        .where((paragraph) => paragraph.didExceedMaxLines)
        .map((paragraph) => paragraph.text.toPlainText())
        .where((text) => text.contains('المغرب'));
    expect(cut, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the heart on the photos saves him', (tester) async {
    var taps = 0;
    await _pumpView(tester, onFavorite: () => taps++);
    await tester.tap(find.byKey(const ValueKey('provider-details-favorite')));
    expect(taps, 1);
    expect(find.bySemanticsLabel('إضافة إلى المفضلة'), findsOneWidget);
  });

  testWidgets('the counter follows the photo shown', (tester) async {
    await _pumpView(tester, portfolio: _twoPhotos);
    expect(find.text('1 من 3'), findsOneWidget);
    await tester.drag(
      find.byKey(const ValueKey('provider-details-photos')),
      const Offset(400, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('2 من 3'), findsOneWidget);
  });

  testWidgets('three reviews, then «كل التقييمات» shows the rest', (
    tester,
  ) async {
    await _pumpView(
      tester,
      reviews: [
        for (var i = 1; i <= 5; i++)
          ProviderReview(id: 'review-$i', rating: 5, userName: 'زبون $i'),
      ],
    );
    final all = find.byKey(const ValueKey('provider-details-all-reviews'));
    await tester.scrollUntilVisible(all, 300, scrollable: _page);
    expect(find.text('كل التقييمات (5)'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('provider-details-review-review-4')),
      findsNothing,
    );
    await tester.tap(all);
    await tester.pump();
    expect(all, findsNothing);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('provider-details-review-review-5')),
      300,
      scrollable: _page,
    );
  });

  testWidgets('more than five reviews: the summary with how the stars '
      'spread; five or fewer: none', (tester) async {
    const summary = ProviderReviewSummary(
      average: 4.6,
      count: 12,
      distribution: {1: 0, 2: 1, 3: 1, 4: 2, 5: 8},
    );
    await _pumpView(
      tester,
      reviews: const [ProviderReview(id: 'review-1', rating: 5)],
      reviewSummary: summary,
    );
    final box = find.byKey(const ValueKey('provider-details-review-summary'));
    await tester.scrollUntilVisible(box, 300, scrollable: _page);
    expect(find.text('12 تقييمًا'), findsOneWidget);
    expect(find.text('كل التقييمات (12)'), findsOneWidget);

    await _pumpView(
      tester,
      reviews: const [ProviderReview(id: 'review-1', rating: 5)],
      reviewSummary: const ProviderReviewSummary(
        average: 5,
        count: 5,
        distribution: {1: 0, 2: 0, 3: 0, 4: 0, 5: 5},
      ),
    );
    expect(box, findsNothing);
  });

  testWidgets('an old price is said as «من X», without its age', (
    tester,
  ) async {
    await _pumpView(
      tester,
      services: [
        _photoService(
          'service-old',
          '450000',
          _now.subtract(const Duration(days: 120)),
        ),
      ],
      packages: const [],
    );

    expect(find.text('من 450,000$_nbر.ي'), findsOneWidget);
    expect(find.textContaining('آخر تحديث للسعر'), findsNothing);
  });

  testWidgets('a failed refresh over an older copy offers a retry', (
    tester,
  ) async {
    var retries = 0;
    await _pumpView(
      tester,
      detailsErrorMessage: 'تعذر تحديث المزود.',
      onRetryDetails: () => retries++,
    );

    expect(
      find.byKey(const ValueKey('provider-details-stale')),
      findsOneWidget,
    );
    await tester.tap(find.text('أعد المحاولة'));
    expect(retries, 1);
  });

  // B-09: the published reviews with the provider's published reply under
  // each.
  testWidgets('the reviews read with the provider reply under each', (
    tester,
  ) async {
    await _pumpView(
      tester,
      reviews: [
        ProviderReview(
          id: 'review-1',
          rating: 4,
          userName: 'خالد',
          comment: 'الفيلم وصل بعد أسبوعين بالضبط',
          reply: const ProviderReviewReply(
            body: 'شكرًا يا خالد، ونعتذر عن التأخير.',
          ),
        ),
        const ProviderReview(id: 'review-2', rating: 5, userName: 'سالم'),
        const ProviderReview(id: 'review-3', rating: 1, status: 'HIDDEN'),
      ],
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('provider-details-review-reply-review-1')),
      300,
      scrollable: _page,
    );
    expect(find.text('التقييمات'), findsOneWidget);
    expect(find.text('الفيلم وصل بعد أسبوعين بالضبط'), findsOneWidget);
    expect(find.text('ردّ استوديو ضوء صنعاء'), findsOneWidget);
    expect(find.text('شكرًا يا خالد، ونعتذر عن التأخير.'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('provider-details-review-review-2')),
      findsOneWidget,
    );
    // A review the team hid is not shown.
    expect(
      find.byKey(const ValueKey('provider-details-review-review-3')),
      findsNothing,
    );
  });

  testWidgets('RA-ST-05: another reader\'s review has a report flag, the '
      'reader\'s own has none', (tester) async {
    final reported = <String>[];
    await _pumpView(
      tester,
      readerUserId: 'user-me',
      onReportReview: (review) => reported.add(review.id),
      reviews: const [
        ProviderReview(
          id: 'review-other',
          rating: 1,
          userId: 'user-other',
          userName: 'خالد',
          comment: 'كلام ما له أساس',
        ),
        ProviderReview(
          id: 'review-mine',
          rating: 5,
          userId: 'user-me',
          userName: 'أنا',
        ),
      ],
    );
    final flag = find.byKey(
      const ValueKey('provider-details-review-report-review-other'),
    );
    await tester.scrollUntilVisible(flag, 300, scrollable: _page);
    expect(
      find.byKey(const ValueKey('provider-details-review-report-review-mine')),
      findsNothing,
    );
    expect(tester.getSize(flag).height, greaterThanOrEqualTo(48));

    await tester.tap(flag);
    expect(reported, ['review-other']);
  });

  testWidgets('without a report action the reviews show no flag', (
    tester,
  ) async {
    await _pumpView(
      tester,
      reviews: const [
        ProviderReview(id: 'review-1', rating: 4, userName: 'سالم'),
      ],
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('provider-details-review-review-1')),
      300,
      scrollable: _page,
    );
    expect(
      find.byKey(const ValueKey('provider-details-review-report-review-1')),
      findsNothing,
    );
  });

  testWidgets('f03 stays readable at 320px and 1.3 text', (tester) async {
    await _pumpView(tester, width: 320, textScale: 1.3, withinBudget: true);

    expect(tester.takeException(), isNull);
    expect(
      find.textContaining('استوديو ضوء صنعاء', findRichText: true),
      findsOneWidget,
    );
  });
}

/// The page's own scroll, not the photos' sideways one.
final _page = find.byWidgetPredicate(
  (widget) =>
      widget is Scrollable && widget.axisDirection == AxisDirection.down,
);

MarketplaceProvider _provider({
  bool withResponses = true,
  String? address = 'حدة',
  String? coverUrl = 'https://img.test/cover.jpg',
  String? logoUrl,
  double? latitude,
  double? longitude,
}) => MarketplaceProvider(
  id: 'provider-1',
  businessName: 'استوديو ضوء صنعاء',
  ownerName: 'مالك الاستوديو',
  ratingAverage: 4.8,
  ratingCount: 63,
  city: const MarketplaceCity(id: 'city-sanaa', nameAr: 'صنعاء'),
  address: address,
  latitude: latitude,
  longitude: longitude,
  coverUrl: coverUrl,
  logoUrl: logoUrl,
  verifiedAt: DateTime(2026, 9, 1),
  responsiveness: withResponses
      ? const ProviderResponsiveness(
          sampleSize: 11,
          answeredPercent: 100,
          typicalResponseHours: 2,
        )
      : null,
);

MarketplaceService _photoService(String id, String price, DateTime updated) =>
    MarketplaceService(
      id: id,
      providerId: 'provider-1',
      title: id == 'service-video' ? 'تصوير كامل' : 'تصوير صور',
      isActive: true,
      basePrice: price,
      currency: 'YER',
      priceUpdatedAt: updated,
      category: const ProviderCategory(id: 'cat-photo', nameAr: 'التصوير'),
      images: [
        ProviderServiceImage(
          id: '$id-image',
          imageUrl: 'https://img.test/$id.jpg',
        ),
      ],
    );

final _twoPhotos = PublicPortfolio.fromJson({
  'items': [
    {'id': 'p1', 'imageUrl': 'https://x.test/p1.jpg', 'album': 'الزفة'},
    {'id': 'p2', 'imageUrl': 'https://x.test/p2.jpg', 'album': 'الدرون'},
  ],
  'socialLinks': {
    'tiktok': 'https://www.tiktok.com/@daw',
    'facebook': 'https://www.facebook.com/daw.sanaa',
  },
});

final _services = [
  _photoService(
    'service-photos',
    '450000',
    _now.subtract(const Duration(days: 30)),
  ),
  _photoService(
    'service-video',
    '600000',
    _now.subtract(const Duration(days: 21)),
  ),
];

const _packages = [
  ProviderPackage(
    id: 'package-photos',
    providerId: 'provider-1',
    serviceId: 'service-photos',
    title: 'صور فقط',
    items: 'مصور واحد\n300 صورة',
    price: '350000',
    currency: 'YER',
    isActive: true,
  ),
  ProviderPackage(
    id: 'package-video',
    providerId: 'provider-1',
    serviceId: 'service-video',
    title: 'صور وفيديو',
    items: 'مصورين\nفيلم 10 دقائق\nألبوم',
    price: '550000',
    currency: 'YER',
    isActive: true,
  ),
];

Future<void> _pumpView(
  WidgetTester tester, {
  MarketplaceProvider? provider,
  List<MarketplaceService>? services,
  List<ProviderPackage> packages = _packages,
  bool withinBudget = false,
  VoidCallback? onBack,
  ValueChanged<String?>? onOpenOffer,
  String? detailsErrorMessage,
  VoidCallback? onRetryDetails,
  double width = 384,
  double textScale = 1,
  bool dataSaver = false,
  List<ProviderReview> reviews = const [],
  ProviderReviewSummary? reviewSummary,
  PublicPortfolio? portfolio,
  ValueChanged<ProviderReview>? onReportReview,
  String? readerUserId,
  VoidCallback? onFavorite,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 1400);
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: appTextScaler(textScale)),
        child: child!,
      ),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: ProviderDetailsView(
            provider: provider ?? _provider(),
            services: services ?? _services,
            packages: packages,
            onBack: onBack ?? () {},
            onOpenOffer: onOpenOffer ?? (_) {},
            withinBudget: withinBudget,
            detailsErrorMessage: detailsErrorMessage,
            onRetryDetails: onRetryDetails,
            now: _now,
            dataSaver: dataSaver,
            reviews: reviews,
            reviewSummary: reviewSummary,
            portfolio: portfolio,
            onReportReview: onReportReview,
            readerUserId: readerUserId,
            onFavorite: onFavorite,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}
