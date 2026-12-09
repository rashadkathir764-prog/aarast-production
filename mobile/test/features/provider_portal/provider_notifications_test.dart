import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/features/notifications/data/notifications_api.dart';
import 'package:aarast_mobile/features/notifications/models/aarast_notification.dart';
import 'package:aarast_mobile/features/notifications/providers/notifications_provider.dart';
import 'package:aarast_mobile/features/provider_portal/providers/provider_dashboard_provider.dart';
import 'package:aarast_mobile/features/provider_portal/screens/provider_notifications_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'provider_requests_test.dart'
    show RequestsApi, bookingJson, offerJson, pumpHarness, quoteJson;
import '../../support/app_route_table.dart';
import '../../support/facts.dart';

// Provider slice 3 (D39): p42, his notices, each opening its case. Lines
// are written from the request the notice names; deposit, postpone and hold
// notices do not exist and are never shown. B-19: each notice carries the
// route of its own screen, which the phone opens as written; a booking
// request is its own type and every booking step names itself. B-09: a new
// review reads «تقييم جديد» and opens p27.

AarastNotification _notice(
  String id,
  String type, {
  String title = 'عنوان',
  String body = 'نص',
  String? quoteId = 'quote-1',
  String? audience = 'PROVIDER',
  String? routeTarget,
  Map<String, dynamic> extra = const {},
  bool read = false,
}) => AarastNotification.fromJson({
  'id': id,
  'userId': 'provider-user',
  'type': type,
  'title': title,
  'body': body,
  'routeTarget':
      routeTarget ??
      (quoteId == null ? '/provider/dashboard' : '/provider/requests/$quoteId'),
  'data': {
    'quoteRequestId': ?quoteId,
    'recipientAudience': ?audience,
    ...extra,
  },
  'readAt': read ? '2026-10-01T10:00:00.000Z' : null,
  'createdAt': '2026-10-01T09:00:00.000Z',
  'updatedAt': '2026-10-01T09:00:00.000Z',
});

class _NoticesApi extends NotificationsApi {
  _NoticesApi(this.items) : super(ApiClient(tokenProvider: () async => null));

  final List<AarastNotification> items;
  final read = <String>[];

  /// Notices past the first page: the server has them, the list does not.
  final Map<String, AarastNotification> older = {};
  final opened = <String>[];

  @override
  Future<AarastNotification> getNotification(String id) async {
    final notice =
        items.where((item) => item.id == id).firstOrNull ?? older[id];
    if (notice == null) {
      throw const ApiException('غير موجود', statusCode: 404);
    }
    return notice;
  }

  @override
  Future<void> markOpened(String id) async => opened.add(id);

  @override
  Future<NotificationsPage> getNotifications({
    String? weddingPlanId,
    int page = 1,
    int limit = 20,
  }) async => NotificationsPage(
    items: items,
    page: 1,
    limit: limit,
    total: items.length,
    totalPages: 1,
    hasMore: false,
  );

  @override
  Future<int> getUnreadCount({String? weddingPlanId}) async =>
      items.where((item) => item.isUnread).length;

  @override
  Future<AarastNotification> markRead(String id) async {
    read.add(id);
    final index = items.indexWhere((item) => item.id == id);
    final updated = items[index].copyWith(readAt: DateTime(2026, 10, 2));
    items[index] = updated;
    return updated;
  }
}

RequestsApi _requests() {
  final asked = bookingJson(id: 'booking-2', quoteId: 'quote-2');
  return RequestsApi(
    quotes: [
      quoteJson(name: 'سلمى السقاف'),
      quoteJson(
        id: 'quote-2',
        status: 'ACCEPTED',
        offers: [offerJson(status: 'ACCEPTED')],
        booking: asked,
      ),
      quoteJson(
        id: 'quote-3',
        name: 'فهد العمري',
        status: 'ACCEPTED',
        eventDate: '2027-02-04',
        offers: [offerJson(status: 'ACCEPTED')],
        booking: bookingJson(
          id: 'booking-3',
          quoteId: 'quote-3',
          status: 'CANCELLED',
          day: '2027-02-04',
        ),
      ),
    ],
    bookings: [asked],
  );
}

/// The router of the last [_pump], to send a second push tap.
late GoRouter _router;

Future<_NoticesApi> _pump(
  WidgetTester tester,
  List<AarastNotification> items, {
  String? openId,
  List<AarastNotification> older = const [],
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(420, 1200);
  addTearDown(tester.view.reset);
  final api = _NoticesApi(items);
  for (final notice in older) {
    api.older[notice.id] = notice;
  }
  final notices = NotificationsProvider(api);
  final dashboard = ProviderDashboardProvider(_requests());
  await dashboard.loadDashboard();
  final router = GoRouter(
    initialLocation: '/notices',
    routes: [
      GoRoute(path: '/', builder: (_, _) => const SizedBox()),
      GoRoute(
        path: '/notices',
        builder: (_, state) => ProviderNotificationsScreen(
          openNotificationId: state.uri.queryParameters['open'] ?? openId,
        ),
      ),
      GoRoute(
        path: appRoute('/provider/requests/:id'),
        builder: (_, state) =>
            Scaffold(body: Text('طلب ${state.pathParameters['id']}')),
      ),
      GoRoute(
        path: appRoute('/conversations/:id'),
        builder: (_, state) =>
            Scaffold(body: Text('محادثة ${state.pathParameters['id']}')),
      ),
      GoRoute(
        path: appRoute('/provider/reviews/:id'),
        builder: (_, state) =>
            Scaffold(body: Text('تقييم ${state.pathParameters['id']}')),
      ),
      GoRoute(
        path: appRoute('/provider/dashboard'),
        builder: (_, state) => Scaffold(
          body: Text('البوابة ${state.uri.queryParameters['tab'] ?? ''}'),
        ),
      ),
      GoRoute(
        path: appRoute('/notifications'),
        builder: (_, state) => Scaffold(
          body: Text('صندوق الحساب ${state.uri.queryParameters['open']}'),
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  _router = router;
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<NotificationsProvider>.value(value: notices),
        ChangeNotifierProvider<ProviderDashboardProvider>.value(
          value: dashboard,
        ),
      ],
      child: MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return api;
}

void main() {
  testWidgets('his notices read from their requests; the groom\'s are not '
      'here', (tester) async {
    await _pump(tester, [
      _notice('n1', 'QUOTE_REQUEST_SUBMITTED'),
      _notice(
        'n2',
        'BOOKING_REQUESTED',
        title: 'طلب حجز من محمد',
        quoteId: 'quote-2',
        extra: {'bookingId': 'booking-2', 'bookingEvent': 'REQUESTED'},
      ),
      _notice(
        'n3',
        'BOOKING_UPDATED',
        title: 'انلغى حجز فهد',
        quoteId: 'quote-3',
        extra: {'bookingEvent': 'CANCELLED'},
        read: true,
      ),
      _notice('n4', 'QUOTE_ACCEPTED', quoteId: 'quote-2', read: true),
      _notice(
        'n5',
        'BOOKING_UPDATED',
        title: 'تذكير بحجز',
        quoteId: 'quote-2',
        extra: {'daysUntil': 1},
        read: true,
      ),
      _notice(
        'n6',
        'QUOTE_OFFER_RECEIVED',
        title: 'وصل عرض سعر',
        audience: 'CUSTOMER',
      ),
    ]);

    expect(find.text('الإشعارات'), findsOne);
    expect(find.text('كل إشعار يفتح طلبه'), findsOne);
    expect(find.text('طلب جديد من سلمى'), findsOne);
    expect(find.text(facts('صور وفيديو · 21 يناير')), findsWidgets);
    // RA-MO-303 (2026-11-13): the customer may be a bride.
    expect(find.text('طلب حجز من محمد'), findsOne);
    expect(find.text('أكّد الحجز'), findsWidgets);
    // Critique ب4: the customer may be the bride, «them».
    expect(find.text('فهد ألغوا الحجز'), findsOne);
    expect(find.text('4 فبراير · أُلغي الحجز'), findsOne);
    expect(find.text('محمد قبلوا عرضك'), findsOne);
    expect(find.text('عرس محمد غدًا'), findsOne);
    // The customer's notice stays on his own list.
    expect(find.text('وصل عرض سعر'), findsNothing);
    // Unread ones carry the dot.
    expect(find.byKey(const Key('provider-notice-unread-n1')), findsOne);
    expect(find.byKey(const Key('provider-notice-unread-n3')), findsNothing);
    for (final missing in ['دفعة', 'أجّل', 'المبدئي']) {
      expect(find.textContaining(missing), findsNothing, reason: missing);
    }
  });

  testWidgets('a notice is read and opens its request', (tester) async {
    final api = await _pump(tester, [
      _notice(
        'n2',
        'BOOKING_REQUESTED',
        title: 'طلب حجز من محمد',
        quoteId: 'quote-2',
        extra: {'bookingId': 'booking-2', 'bookingEvent': 'REQUESTED'},
      ),
    ]);
    await tester.tap(find.byKey(const Key('provider-notice-n2')));
    await tester.pumpAndSettle();
    expect(api.read, ['n2']);
    expect(find.text('طلب quote-2'), findsOne);
  });

  // RA-MO-357: a push tap names its notice; it opens as a tap on its row
  // does and is marked read; one not in his list leaves the inbox as it is.
  testWidgets('a push tap opens its notice and marks it read', (tester) async {
    final api = await _pump(tester, [
      _notice('n2', 'BOOKING_REQUESTED', quoteId: 'quote-2'),
      _notice('n3', 'BOOKING_REQUESTED', quoteId: 'quote-3'),
    ], openId: 'n3');
    expect(api.read, ['n3']);
    expect(find.text('طلب quote-3'), findsOne);
  });

  // Review 2026-12-09: a second push tapped while his inbox was on the
  // screen did nothing: the screen had opened its one notice already.
  testWidgets('a second push tap on his open inbox opens that notice', (
    tester,
  ) async {
    final api = await _pump(tester, [
      _notice('n2', 'BOOKING_REQUESTED', quoteId: 'quote-2'),
      _notice('n3', 'BOOKING_REQUESTED', quoteId: 'quote-3'),
    ]);
    _router.go('/notices?open=n3');
    await tester.pumpAndSettle();
    expect(api.read, ['n3']);
    expect(find.text('طلب quote-3'), findsOne);
  });

  // Review 2026-12-09: a second tap while one opened pushed the page twice.
  testWidgets('a double tap on a notice opens its page once', (tester) async {
    await _pump(tester, [
      _notice('n2', 'BOOKING_REQUESTED', quoteId: 'quote-2'),
    ]);
    final row = find.byKey(const Key('provider-notice-n2'));
    await tester.tap(row);
    await tester.tap(row, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('طلب quote-2'), findsOne);
    _router.pop();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('provider-notice-n2')), findsOne);
  });

  testWidgets('a push tap for a notice gone says so, on his inbox', (
    tester,
  ) async {
    final api = await _pump(tester, [
      _notice('n2', 'BOOKING_REQUESTED', quoteId: 'quote-2'),
    ], openId: 'gone');
    expect(api.read, isEmpty);
    expect(find.byKey(const Key('provider-notice-n2')), findsOne);
    expect(find.text('لم يعد هذا متاحًا'), findsOne);
    await tester.pump(const Duration(seconds: 5));
  });

  // The notice was looked for in his first page alone.
  testWidgets('a push tap for a notice past his first page opens it, and '
      'the server hears it was opened', (tester) async {
    final api = await _pump(
      tester,
      [_notice('n2', 'BOOKING_REQUESTED', quoteId: 'quote-2')],
      openId: 'n-old',
      older: [_notice('n-old', 'BOOKING_REQUESTED', quoteId: 'quote-3')],
    );
    expect(find.text('طلب quote-3'), findsOne);
    expect(api.opened, ['n-old']);
  });

  testWidgets('a push tap for a notice of his plan, not his portal, opens '
      'the account\'s inbox on it', (tester) async {
    await _pump(
      tester,
      const [],
      openId: 'n-plan',
      older: [
        _notice(
          'n-plan',
          'TASK_ASSIGNED',
          quoteId: null,
          audience: null,
          routeTarget: '/wedding-plans/plan-1/tasks',
        ),
      ],
    );
    expect(find.text('صندوق الحساب n-plan'), findsOne);
  });

  testWidgets('a message opens its chat', (tester) async {
    await _pump(tester, [
      _notice(
        'n7',
        'CHAT_MESSAGE_RECEIVED',
        quoteId: null,
        routeTarget: '/conversations/chat-1',
        extra: {'conversationId': 'chat-1'},
      ),
    ]);
    expect(find.text('رسالة جديدة'), findsOne);
    await tester.tap(find.byKey(const Key('provider-notice-n7')));
    await tester.pumpAndSettle();
    expect(find.text('محادثة chat-1'), findsOne);
  });

  // B-09 (p42): «تقييم جديد · 4 نجوم من خالد» opens p27.
  testWidgets('a new review reads as p42 draws it and opens p27', (
    tester,
  ) async {
    await _pump(tester, [
      _notice(
        'n9',
        'REVIEW_RECEIVED',
        title: 'تقييم جديد',
        body: '4 نجوم من خالد',
        quoteId: null,
        routeTarget: '/provider/reviews/review-1',
        extra: {'reviewId': 'review-1'},
      ),
    ]);
    expect(find.text('تقييم جديد'), findsOne);
    expect(find.text('4 نجوم من خالد'), findsOne);
    await tester.tap(find.byKey(const Key('provider-notice-n9')));
    await tester.pumpAndSettle();
    expect(find.text('تقييم review-1'), findsOne);
  });

  // B-19: his account's notices (no audience: the server shows a provider
  // notice only to an operational provider) and his featured placement's
  // are his too, and open the portal or «ملفي».
  testWidgets(
    'his account and placement notices are his and open their screens',
    (tester) async {
      await _pump(tester, [
        _notice(
          'n10',
          'PROVIDER_APPROVED',
          title: 'اعتمدنا ملفك',
          body: 'ملف الاستوديو صار ظاهر للعرسان.',
          quoteId: null,
          audience: null,
        ),
        _notice(
          'n11',
          'LISTING_PLAN_CHANGED',
          title: 'تفعّل ظهورك المميز',
          body: 'من اليوم لين 31 ديسمبر.',
          quoteId: null,
          routeTarget: '/provider/dashboard?tab=profile',
        ),
      ]);
      expect(find.text('اعتمدنا ملفك'), findsOne);
      expect(find.text('تفعّل ظهورك المميز'), findsOne);
      await tester.tap(find.byKey(const Key('provider-notice-n11')));
      await tester.pumpAndSettle();
      expect(find.text('البوابة profile'), findsOne);
    },
  );

  testWidgets('a request not in his list keeps the server\'s words', (
    tester,
  ) async {
    await _pump(tester, [
      _notice(
        'n8',
        'QUOTE_REQUEST_SUBMITTED',
        title: 'طلب عرض سعر جديد',
        body: 'وصلك طلب عرض سعر جديد.',
        quoteId: 'quote-gone',
      ),
    ]);
    expect(find.text('طلب عرض سعر جديد'), findsOne);
    expect(find.text('وصلك طلب عرض سعر جديد.'), findsOne);
  });

  testWidgets('the home bell opens his notices', (tester) async {
    await pumpHarness(tester, _requests(), home: (_) {});
    await tester.tap(find.byKey(const Key('provider-home-notifications')));
    await tester.pumpAndSettle();
    expect(find.text('تنبيهات المزود'), findsOne);
  });

  testWidgets('with no notice, it says so', (tester) async {
    await _pump(tester, []);
    expect(find.text('لم يصلك إشعار بعد'), findsOne);
  });
}
