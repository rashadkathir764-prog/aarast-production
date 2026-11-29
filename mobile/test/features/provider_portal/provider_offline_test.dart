import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/offline/offline_contract.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/core/utils/app_clock.dart';
import 'package:aarast_mobile/features/marketplace/models/marketplace_models.dart';
import 'package:aarast_mobile/features/provider_portal/data/provider_offer_queue.dart';
import 'package:aarast_mobile/features/provider_portal/providers/provider_dashboard_provider.dart';
import 'package:aarast_mobile/features/provider_portal/screens/provider_portal_tabs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/memory_sensitive_value_vault.dart';

import 'provider_requests_test.dart'
    show RequestsApi, bookingJson, offerJson, quoteJson;

// Provider slice 3 (D39): p43 without the network. What was read stays
// with its time, a new offer waits on the phone and goes once the network
// is back (a second create is refused by the server, F6), and confirming a
// booking says it needs the network.

class OfflineApi extends RequestsApi {
  OfflineApi({super.quotes, super.bookings});

  bool offline = false;

  /// The server is out of reach and the phone has a copy: the contract
  /// serves it without failing (D85), and counts it (D87).
  bool copy = false;
  bool alreadyExists = false;

  /// What the server answers for the requests from now on, when set.
  List<Map<String, dynamic>>? replaced;

  static const _noNetwork = ApiException('بدون نت', isNetworkFailure: true);

  @override
  Future<List<QuoteRequest>> getQuoteRequests() async {
    final answer = replaced;
    if (answer == null) return super.getQuoteRequests();
    return [for (final quote in answer) QuoteRequest.fromJson(quote)];
  }

  @override
  Future<ProviderDashboardProfile> getProfile() {
    if (offline) throw _noNetwork;
    if (copy) OfflineReads.noteCopyServed();
    return super.getProfile();
  }

  @override
  Future<ProviderReview> replyToReview({
    required String reviewId,
    required String body,
  }) {
    if (offline) throw _noNetwork;
    return super.replyToReview(reviewId: reviewId, body: body);
  }

  @override
  Future<QuoteOffer> createQuoteOffer({
    required String quoteRequestId,
    required String message,
    required String amount,
    required String currency,
    String? title,
    DateTime? validUntil,
    List<QuoteOfferLine>? lines,
    int? deliveryDays,
  }) {
    if (offline) throw _noNetwork;
    if (alreadyExists) {
      throw const ApiException(
        'x',
        statusCode: 409,
        serverCode: 'QUOTE_OFFER_ALREADY_EXISTS',
      );
    }
    return super.createQuoteOffer(
      quoteRequestId: quoteRequestId,
      message: message,
      amount: amount,
      currency: currency,
      title: title,
      validUntil: validUntil,
    );
  }
}

OfflineApi _api() {
  final asked = bookingJson(id: 'booking-2', quoteId: 'quote-2');
  return OfflineApi(
    quotes: [
      quoteJson(name: 'عادل الريمي'),
      quoteJson(
        id: 'quote-2',
        status: 'ACCEPTED',
        offers: [offerJson(status: 'ACCEPTED')],
        booking: asked,
      ),
    ],
    bookings: [asked],
  );
}

Future<ProviderOfferSend> _offerOffline(
  ProviderDashboardProvider dashboard,
  OfflineApi api,
) {
  api.offline = true;
  return dashboard.createQuoteOffer(
    quoteRequestId: 'quote-1',
    message: 'تصوير ليلة كاملة',
    amount: '550000',
    currency: 'YER',
    title: 'صور وفيديو',
  );
}

Future<void> _pumpTab(
  WidgetTester tester,
  ProviderDashboardProvider dashboard,
) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(420, 1400);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ChangeNotifierProvider<ProviderDashboardProvider>.value(
      value: dashboard,
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: ProviderRequestsTab(),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

late SharedPreferences _preferences;
late MemorySensitiveValueVault _vault;

Future<ProviderOfferQueue> _queue() =>
    ProviderOfferQueue.open(_vault, _preferences);

/// Unmounts the tab and stops the dashboard's retry.
Future<void> _done(
  WidgetTester tester,
  ProviderDashboardProvider dashboard,
) async {
  await tester.pumpWidget(const SizedBox());
  dashboard.dispose();
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    _preferences = await SharedPreferences.getInstance();
    _vault = MemorySensitiveValueVault();
  });

  testWidgets('without the network the lists stay, with the time they were '
      'read, and confirming waits for the network', (tester) async {
    final api = _api();
    final dashboard = ProviderDashboardProvider(
      api,
      offerQueue: await _queue(),
    );
    await tester.runAsync(dashboard.loadDashboard);
    api.offline = true;
    await tester.runAsync(dashboard.loadDashboard);
    expect(dashboard.isOffline, isTrue);

    await _pumpTab(tester, dashboard);
    expect(find.byKey(const Key('provider-offline-bar')), findsOne);
    expect(
      find.text(
        'بلا اتصال. العرض الذي ترسله يُحفظ في جوالك ويصل حين يعود الاتصال.',
      ),
      findsOne,
    );
    expect(find.text('تأكيد الحجز يحتاج إلى الإنترنت'), findsOne);
    expect(find.text('آخر تحديث قبل لحظات'), findsOne);
    // The lists read before are still there.
    expect(find.text('عادل الريمي'), findsOne);
    await _done(tester, dashboard);
  });

  testWidgets('a profile served from the phone\'s copy says offline and keeps '
      'the time of the last real read', (tester) async {
    final api = _api();
    final dashboard = ProviderDashboardProvider(
      api,
      offerQueue: await _queue(),
    );
    await tester.runAsync(dashboard.loadDashboard);
    final readAt = dashboard.lastUpdatedAt;
    expect(readAt, isNotNull);
    api.copy = true;
    await tester.runAsync(dashboard.loadDashboard);
    expect(dashboard.isOffline, isTrue);
    expect(dashboard.lastUpdatedAt, readAt);
    expect(dashboard.errorMessage, isNull);
    await _done(tester, dashboard);
  });

  testWidgets('a change that needs the server says so, as measured', (
    tester,
  ) async {
    final api = _api();
    final dashboard = ProviderDashboardProvider(
      api,
      offerQueue: await _queue(),
    );
    await tester.runAsync(dashboard.loadDashboard);
    api.offline = true;
    final saved = await tester.runAsync(
      () => dashboard.replyToReview('review-1', 'شكرًا'),
    );
    expect(saved, isFalse);
    expect(
      dashboard.errorMessage,
      // Changed on purpose (Q-32, critique ب3/ب6): no «الخادم», nothing
      // said to a man or a woman.
      'لا اتصال الآن. ردك يحتاج إلى الإنترنت، فأعد المحاولة حين يعود.',
    );
    await _done(tester, dashboard);
  });

  testWidgets('an offer sent without the network waits on the phone', (
    tester,
  ) async {
    final api = _api();
    final dashboard = ProviderDashboardProvider(
      api,
      offerQueue: await _queue(),
    );
    await tester.runAsync(dashboard.loadDashboard);
    final result = (await tester.runAsync(
      () => _offerOffline(dashboard, api),
    ))!;
    expect(result, ProviderOfferSend.queued);
    expect(dashboard.queuedOfferFor('quote-1'), isNotNull);
    expect(api.created, isEmpty);

    await _pumpTab(tester, dashboard);
    expect(find.text('عرضك لعادل ينتظر الاتصال'), findsOne);
    expect(find.text('محفوظ في جوالك، ويُرسل حين يعود الاتصال'), findsOne);

    // It is kept on the phone, not only in memory, and sealed (MOB-05):
    // its price is never in plain preferences.
    expect(_vault.values[ProviderOfferQueue.vaultKey], contains('quote-1'));
    expect(
      _preferences.getKeys().where(
        (key) => key.startsWith(ProviderOfferQueue.legacyPrefix),
      ),
      isEmpty,
    );
    // A new start reads it back from the sealed copy.
    final reopened = await tester.runAsync(_queue);
    expect(reopened!.read('provider-1').single.quoteRequestId, 'quote-1');
    await _done(tester, dashboard);
  });

  test('the waiting offer goes once the network is back, once', () async {
    final api = _api();
    final dashboard = ProviderDashboardProvider(
      api,
      offerQueue: await _queue(),
    );
    await dashboard.loadDashboard();
    await _offerOffline(dashboard, api);

    api.offline = false;
    await dashboard.loadDashboard();
    expect(api.created.single.message, 'تصوير ليلة كاملة');
    expect(dashboard.queuedOffers, isEmpty);
    expect(dashboard.isOffline, isFalse);
    expect(
      dashboard.quoteRequests.firstWhere((q) => q.id == 'quote-1').status,
      'RESPONDED',
    );
    // A later read sends nothing again.
    await dashboard.loadDashboard();
    expect(api.created, hasLength(1));
    dashboard.dispose();
  });

  test('an offer the server already holds counts as sent', () async {
    final api = _api();
    final dashboard = ProviderDashboardProvider(
      api,
      offerQueue: await _queue(),
    );
    await dashboard.loadDashboard();
    await _offerOffline(dashboard, api);

    api
      ..offline = false
      ..alreadyExists = true;
    await dashboard.loadDashboard();
    expect(dashboard.queuedOffers, isEmpty);
    expect(dashboard.errorMessage, isNull);
    dashboard.dispose();
  });

  test('a request no longer waiting drops its offer unsent', () async {
    final api = _api();
    final dashboard = ProviderDashboardProvider(
      api,
      offerQueue: await _queue(),
    );
    await dashboard.loadDashboard();
    await _offerOffline(dashboard, api);

    // He answered from another phone meanwhile.
    await api.updateQuoteRequestStatus(
      quoteRequestId: 'quote-1',
      status: 'CANCELLED',
    );
    api.offline = false;
    await dashboard.loadDashboard();
    expect(api.created, isEmpty);
    expect(dashboard.queuedOffers, isEmpty);
    dashboard.dispose();
  });

  test('after he withdrew his offer, the offer kept offline goes', () async {
    final api = OfflineApi(
      quotes: [
        quoteJson(
          name: 'عادل الريمي',
          status: 'VIEWED',
          offers: [offerJson(status: 'WITHDRAWN')],
        ),
      ],
    );
    final dashboard = ProviderDashboardProvider(
      api,
      offerQueue: await _queue(),
    );
    await dashboard.loadDashboard();
    await _offerOffline(dashboard, api);

    api.offline = false;
    await dashboard.loadDashboard();
    expect(api.created.single.message, 'تصوير ليلة كاملة');
    expect(dashboard.queuedOffers, isEmpty);
    expect(dashboard.droppedOffers, isEmpty);
    dashboard.dispose();
  });

  // RA-MO-302: the offer reached the server and its answer was lost, so the
  // phone kept it; the next read found it on the request and said «ما
  // أرسلنا عرضك المحفوظ… رديت عليه».
  test('an offer the server took while its answer was lost is sent', () async {
    final api = _api();
    final dashboard = ProviderDashboardProvider(
      api,
      offerQueue: await _queue(),
    );
    await dashboard.loadDashboard();
    await _offerOffline(dashboard, api);

    api
      ..offline = false
      ..replaced = [
        quoteJson(
          name: 'عادل الريمي',
          status: 'RESPONDED',
          offers: [offerJson()],
        ),
      ];
    await dashboard.loadDashboard();
    expect(api.created, isEmpty);
    expect(dashboard.queuedOffers, isEmpty);
    expect(dashboard.droppedOffers, isEmpty);

    // Another offer on it (his other phone) is still said.
    await _offerOffline(dashboard, api);
    api
      ..offline = false
      ..replaced = [
        quoteJson(
          name: 'عادل الريمي',
          status: 'RESPONDED',
          offers: [
            {...offerJson(), 'amount': '600000'},
          ],
        ),
      ];
    await dashboard.loadDashboard();
    expect(
      dashboard.droppedOffers.single.reason,
      ProviderOfferDropReason.alreadyAnswered,
    );
    dashboard.dispose();
  });

  testWidgets('an offer that cannot go is said, with why, until he closes it', (
    tester,
  ) async {
    final api = _api();
    final dashboard = ProviderDashboardProvider(
      api,
      offerQueue: await _queue(),
    );
    await tester.runAsync(dashboard.loadDashboard);
    await tester.runAsync(() => _offerOffline(dashboard, api));
    await tester.runAsync(
      () => api.updateQuoteRequestStatus(
        quoteRequestId: 'quote-1',
        status: 'CANCELLED',
      ),
    );
    api.offline = false;
    await tester.runAsync(dashboard.loadDashboard);
    expect(api.created, isEmpty);
    expect(dashboard.queuedOffers, isEmpty);
    expect(
      dashboard.droppedOffers.single.reason,
      ProviderOfferDropReason.cancelled,
    );

    await _pumpTab(tester, dashboard);
    expect(
      // Critique ب4: the customer may be the bride.
      find.text('لم نرسل عرضك المحفوظ لعادل: ألغوا الطلب'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('provider-dropped-offers-dismiss')));
    await tester.pump();
    expect(find.byKey(const Key('provider-dropped-offers')), findsNothing);
    await _done(tester, dashboard);
  });

  test(
    'a request whose seven days ended keeps its offer, and says so',
    () async {
      final api = _api();
      final dashboard = ProviderDashboardProvider(
        api,
        offerQueue: await _queue(),
      );
      await dashboard.loadDashboard();
      await _offerOffline(dashboard, api);

      // The network comes back after the request's deadline.
      api
        ..offline = false
        ..replaced = [
          quoteJson(
            name: 'عادل الريمي',
            createdAt: appNow().subtract(const Duration(days: 8)),
          ),
        ];
      await dashboard.loadDashboard();
      expect(api.created, isEmpty);
      expect(
        dashboard.droppedOffers.single.reason,
        ProviderOfferDropReason.expired,
      );
      expect(
        dashboard.quoteRequests.single.status,
        'EXPIRED',
        reason: 'the server takes no answer past the deadline',
      );
      dashboard.dispose();
    },
  );

  test(
    'with no place on the phone, an offline offer fails and says so',
    () async {
      final api = _api();
      final dashboard = ProviderDashboardProvider(api);
      await dashboard.loadDashboard();
      expect(await _offerOffline(dashboard, api), ProviderOfferSend.failed);
      expect(dashboard.errorMessage, isNotNull);
      expect(dashboard.queuedOffers, isEmpty);
      dashboard.dispose();
    },
  );

  test('a booking change without the network is said, not kept', () async {
    final api = _BookingOfflineApi();
    final dashboard = ProviderDashboardProvider(
      api,
      offerQueue: await _queue(),
    );
    expect(
      await dashboard.decideBooking(bookingId: 'booking-2', action: 'confirm'),
      isFalse,
    );
    expect(dashboard.lastChangeOffline, isTrue);
    dashboard.dispose();
  });
}

class _BookingOfflineApi extends RequestsApi {
  @override
  Future<MarketplaceBooking> decideBooking({
    required String bookingId,
    required String action,
    String? note,
    List<QuoteOfferLine>? lines,
    int? deliveryDays,
  }) async => throw const ApiException('بدون نت', isNetworkFailure: true);
}
