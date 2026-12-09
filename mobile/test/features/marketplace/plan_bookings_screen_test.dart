import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/features/marketplace/data/marketplace_api.dart';
import 'package:aarast_mobile/features/marketplace/models/marketplace_models.dart';
import 'package:aarast_mobile/features/marketplace/providers/marketplace_provider.dart';
import 'package:aarast_mobile/features/marketplace/screens/plan_bookings_screen.dart';
import 'package:aarast_mobile/features/wedding_plans/data/wedding_plans_api.dart';
import 'package:aarast_mobile/features/wedding_plans/models/dashboard_summary.dart';
import 'package:aarast_mobile/features/wedding_plans/providers/dashboard_summary_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../support/facts.dart';

// w34 «الحجوزات»: booked, waiting, declined and cancelled, each with its
// next step.

final _now = DateTime(2026, 10, 16, 12);

QuoteRequest _quote(
  String id,
  String provider,
  String category,
  Map<String, Object?> booking, {
  String status = 'ACCEPTED',
}) => QuoteRequest(
  id: id,
  providerId: 'provider-$id',
  weddingPlanId: 'plan-1',
  status: status,
  lifecycleStatus: status,
  provider: ProviderSummary(
    id: 'provider-$id',
    businessName: provider,
    ratingAverage: 0,
    ratingCount: 0,
  ),
  service: MarketplaceService(
    id: 'service-$id',
    providerId: 'provider-$id',
    title: category,
    category: ProviderCategory(id: 'cat-$id', nameAr: category),
    isActive: true,
  ),
  booking: MarketplaceBooking.fromJson({
    'id': 'booking-$id',
    'quoteRequestId': id,
    'providerId': 'provider-$id',
    'eventDate': '2027-01-21',
    ...booking,
  }),
);

final _quotes = [
  _quote('cancel', 'عدسة سبأ', 'التصوير', {
    'status': 'CANCELLED',
    'cancelledBy': 'CUSTOMER',
    'cancelledAt': '2026-10-15T09:00:00.000',
  }),
  _quote('band', 'الفنان أيمن القاضي', 'الفنان والفرقة', {
    'status': 'DECLINED',
    'note': 'مشغول ذاك اليوم',
    'declinedAt': '2026-10-15T09:00:00.000',
  }),
  _quote('qat', 'مقوّت الروضة', 'القات', {
    'status': 'REQUESTED',
    'createdAt': '2026-10-15T09:00:00.000',
  }),
  _quote('hall', 'قاعة سبأ', 'القاعة', {
    'status': 'CONFIRMED',
    'confirmedAt': '2026-10-15T09:00:00.000',
  }),
];

/// The plan's summary, as the home read it, with the reader's money right.
class _Summary extends DashboardSummaryProvider {
  _Summary({required bool managesMoney})
    : _summary = DashboardSummary.fromJson({
        'planId': 'plan-1',
        'permissions': {
          'canManageProviders': true,
          'canManageMoney': managesMoney,
        },
      }),
      super(
        weddingPlansApi: WeddingPlansApi(
          ApiClient(tokenProvider: () async => null),
        ),
      );

  final DashboardSummary _summary;

  @override
  DashboardSummary? get summary => _summary;
}

Future<(_Marketplace, List<Object?>)> _pump(
  WidgetTester tester, {
  List<QuoteRequest>? quotes,
  DashboardSummaryProvider? summary,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(420, 1400);
  addTearDown(tester.view.reset);
  final marketplace = _Marketplace(quotes ?? _quotes);
  final popped = <Object?>[];
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
          body: TextButton(
            onPressed: () async =>
                popped.add(await context.push<String>('/bookings')),
            child: const Text('open'),
          ),
        ),
      ),
      GoRoute(
        path: '/bookings',
        builder: (_, _) =>
            PlanBookingsScreen(weddingPlanId: 'plan-1', now: _now),
      ),
    ],
    errorBuilder: (context, state) =>
        Scaffold(body: Text('opened ${state.uri}')),
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ProviderMarketplaceProvider>.value(
          value: marketplace,
        ),
        if (summary != null)
          ChangeNotifierProvider<DashboardSummaryProvider>.value(
            value: summary,
          ),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return (marketplace, popped);
}

void main() {
  testWidgets('lists every booking state in the design order', (tester) async {
    await _pump(tester);

    expect(find.text('الحجوزات'), findsOneWidget);
    expect(find.text('محجوز'), findsOneWidget);
    expect(
      find.text(facts('أكّدوا 15 أكتوبر · نذكّركم قبله بأسبوع وبيوم')),
      findsOneWidget,
    );
    expect(find.text('ينتظر تأكيدهم'), findsOneWidget);
    expect(find.text('طلبت أمس'), findsOneWidget);
    expect(find.text('اعتذر المزوّد'), findsOneWidget);
    expect(find.text('اعتذر: مشغول ذاك اليوم'), findsOneWidget);
    expect(find.text('ملغي'), findsOneWidget);
    expect(find.text(facts('ألغيته أنت أمس')), findsOneWidget);
    // «ذكّرهم» is dropped: the provider has nothing to receive it.
    expect(find.text('ذكّرهم'), findsNothing);

    final order = [
      'قاعة سبأ',
      'مقوّت الروضة',
      'الفنان أيمن القاضي',
      'عدسة سبأ',
    ].map((name) => tester.getTopLeft(find.text(name)).dy).toList();
    expect(order, [...order]..sort());
  });

  testWidgets('a declined booking goes back to find others of its kind', (
    tester,
  ) async {
    final (_, popped) = await _pump(tester);

    await tester.tap(
      find.byKey(const ValueKey('booking-find-others-booking-band')),
    );
    await tester.pumpAndSettle();

    // G40: the declined kind's category; «المزودين» searches its item.
    expect(popped, ['cat-band']);
  });

  // RA-MO-245: the button sent the request with no day, and the server
  // booked the day the request was first made for. It asks «نطلب الحجز؟»
  // like the requests page, and sends the day the person saw.
  testWidgets('asking again shows the day first, and sends that day', (
    tester,
  ) async {
    final (marketplace, _) = await _pump(tester);

    await tester.tap(find.text('اطلب الحجز مجددًا'));
    await tester.pumpAndSettle();
    expect(find.text('نطلب الحجز؟'), findsOneWidget);
    expect(marketplace.asked, isEmpty);

    await tester.tap(find.byKey(const ValueKey('booking-request')));
    await tester.pumpAndSettle();

    expect(marketplace.asked, ['cancel']);
    // The cancelled booking's own day, with no plan day to prefer.
    expect(marketplace.askedDays, [DateTime(2027, 1, 21)]);
  });

  // Q-65 (أ), D127: asking again puts the agreement in the money, so a
  // helper without the money right is told who can, with no button.
  testWidgets('Q-65: without the money right, «اطلب حجز مرة ثانية» is not '
      'offered and the card says who can', (tester) async {
    await _pump(tester, summary: _Summary(managesMoney: false));

    expect(find.text('اطلب الحجز مجددًا'), findsNothing);
    expect(
      find.byKey(const ValueKey('booking-ask-again-by-money-booking-cancel')),
      findsOneWidget,
    );
  });

  testWidgets('Q-65: with the money right, asking again is offered', (
    tester,
  ) async {
    await _pump(tester, summary: _Summary(managesMoney: true));

    expect(find.text('اطلب الحجز مجددًا'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('booking-ask-again-by-money-booking-cancel')),
      findsNothing,
    );
  });

  // RA-MO-247: both fell under «ملغي · لغيته أنت».
  testWidgets('«ما صار» and an expired request are not «لغيته أنت»', (
    tester,
  ) async {
    await _pump(
      tester,
      quotes: [
        _quote('absent', 'استوديو ضوء صنعاء', 'التصوير', {
          'status': 'CONFIRMED',
          'lifecycleStatus': 'NOT_HAPPENED',
          'notHappenedReason': 'WE_DID_NOT_ATTEND',
        }),
        _quote('stopped', 'قاعة سبأ', 'القاعة', {
          'status': 'EXPIRED',
          'lifecycleStatus': 'EXPIRED',
        }),
      ],
    );

    expect(find.textContaining('ألغيته أنت'), findsNothing);
    expect(find.text('ملغي'), findsNothing);
    expect(find.text('لم يتمّ'), findsOneWidget);
    expect(find.text('قالوا إنهم لم يحضروا'), findsOneWidget);
    // Their own absence leaves the review open (RA-BE-46).
    expect(
      find.byKey(const ValueKey('booking-rate-booking-absent')),
      findsOneWidget,
    );
    expect(find.text('انتهى'), findsOneWidget);
    expect(find.text('انتهى الطلب، المزوّد موقوف مؤقتًا'), findsOneWidget);
    // B-42: it may be asked again once he is back.
    expect(
      find.byKey(const ValueKey('booking-ask-again-booking-stopped')),
      findsOneWidget,
    );
  });

  testWidgets('a booking whose day passed asks for a rating', (tester) async {
    await _pump(
      tester,
      quotes: [
        _quote('studio', 'استوديو ضوء صنعاء', 'التصوير', {
          'status': 'CONFIRMED',
          'lifecycleStatus': 'COMPLETED',
        }),
      ],
    );

    expect(find.text('تمّ'), findsOneWidget);
    await tester.tap(find.text('قيّمهم'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'opened /wedding-plans/plan-1/providers/reviews?provider=provider-studio',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a plan with no bookings says so', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 1400);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ChangeNotifierProvider<ProviderMarketplaceProvider>.value(
        value: _Marketplace(const []),
        child: MaterialApp(
          home: PlanBookingsScreen(weddingPlanId: 'plan-1', now: _now),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('لم تحجز عند أحد بعد'), findsOneWidget);
  });

  // RA-MO-260 (D87): a copy on the phone was shown as if it were current.
  testWidgets('an old copy of the bookings says so', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 1400);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ChangeNotifierProvider<ProviderMarketplaceProvider>.value(
        value: _Marketplace(_quotes, stale: true),
        child: MaterialApp(
          home: PlanBookingsScreen(weddingPlanId: 'plan-1', now: _now),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('journey-list-notice-offline')),
      findsOneWidget,
    );
    expect(find.text('قاعة سبأ'), findsOneWidget);
  });

  testWidgets('while the requests load, no bookings is not «none»', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 1400);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ChangeNotifierProvider<ProviderMarketplaceProvider>.value(
        value: _Marketplace(const [], loading: true),
        child: MaterialApp(
          home: PlanBookingsScreen(weddingPlanId: 'plan-1', now: _now),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('لم تحجز عند أحد بعد'), findsNothing);
    expect(find.byKey(const ValueKey('journey-list-loading')), findsOneWidget);
  });
}

class _Marketplace extends ProviderMarketplaceProvider {
  _Marketplace(this._quotes, {this.loading = false, this.stale = false})
    : super(MarketplaceApi(ApiClient(tokenProvider: () async => null)));

  final List<QuoteRequest> _quotes;
  final bool loading;
  final bool stale;

  @override
  bool get quoteRequestsStale => stale;

  @override
  bool get isLoadingQuoteRequests => loading;
  final asked = <String>[];
  final askedDays = <DateTime?>[];

  @override
  List<QuoteRequest> get quoteRequests => _quotes;

  @override
  bool get isSubmitting => false;

  @override
  Future<void> loadScopedQuoteRequests() async {}

  @override
  Future<bool> requestBooking(QuoteRequest quote, {DateTime? eventDate}) async {
    asked.add(quote.id);
    askedDays.add(eventDate);
    return true;
  }
}
