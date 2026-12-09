import 'package:aarast_mobile/core/l10n/aarast_text.dart';
import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/features/marketplace/models/marketplace_models.dart';
import 'package:aarast_mobile/features/provider_portal/data/provider_own_bookings.dart';
import 'package:aarast_mobile/features/provider_portal/providers/provider_dashboard_provider.dart';
import 'package:aarast_mobile/features/provider_portal/providers/provider_own_bookings_provider.dart';
import 'package:aarast_mobile/features/provider_portal/screens/provider_ledger_screen.dart';
import 'package:aarast_mobile/features/provider_portal/screens/provider_own_booking_screen.dart';
import 'package:aarast_mobile/features/provider_portal/screens/provider_portal_tabs.dart';
import 'package:aarast_mobile/features/provider_portal/screens/provider_receipt_screen.dart';
import 'package:aarast_mobile/features/provider_portal/screens/provider_receipt_settings_screen.dart';
import 'package:aarast_mobile/features/provider_portal/widgets/provider_calendar_parts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'provider_calendar_test.dart' show CalendarApi;

// D189: a booking he took outside Aarast, written from the day sheet, takes
// the day, shows its money, records a payment and opens its receipt.

final _today = providerToday();
final _next = DateTime(_today.year, _today.month + 1);
DateTime _nextDay(int day) => DateTime(_next.year, _next.month, day);
String _day(DateTime day) =>
    '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

class OwnApi extends ProviderOwnBookingsApi {
  OwnApi() : super(ApiClient(tokenProvider: () async => null));

  final rows = <Map<String, dynamic>>[];
  final sent = <Map<String, dynamic>>[];
  var _receipt = 0;

  /// As the server answers: live payments, the removed ones apart.
  Map<String, dynamic> _withMoney(Map<String, dynamic> row) {
    final all = (row['payments'] as List).cast<Map<String, dynamic>>();
    final payments = [
      for (final p in all)
        if (p['deletedAt'] == null) p,
    ];
    final received = payments.fold<int>(
      0,
      (sum, p) => sum + (p['amount'] as int),
    );
    final price = row['price'] as int?;
    return {
      ...row,
      'payments': payments,
      'deletedPayments': [
        for (final p in all)
          if (p['deletedAt'] != null) p,
      ],
      'received': received,
      'remaining': price == null ? null : price - received,
    };
  }

  /// The request ids the writes came with (D189 (6)).
  final requestIds = <String?>[];

  /// How many of the next reads or writes fail as with no network.
  var failReads = 0;
  var failWrites = 0;

  void _maybeFail({required bool write}) {
    if (write ? failWrites-- > 0 : failReads-- > 0) {
      throw ApiException('offline', isNetworkFailure: true);
    }
  }

  Map<String, dynamic> _payment(int amount, String day) => {
    'id': 'pay-${++_receipt}',
    'amount': amount,
    'paidOn': day,
    'receiptNo': _receipt,
  };

  var reads = 0;

  @override
  Future<List<ProviderOwnBooking>> list() async {
    reads++;
    _maybeFail(write: false);
    return listed();
  }

  List<ProviderOwnBooking> listed() => [
    for (final row in rows) ProviderOwnBooking.fromJson(_withMoney(row)),
  ];

  @override
  Future<ProviderOwnBooking> create(
    ProviderOwnBookingDraft draft, {
    required String reason,
    String? clientRequestId,
  }) async {
    requestIds.add(clientRequestId);
    _maybeFail(write: true);
    final body = draft.toJson(create: true);
    sent.add(body);
    final deposit = body['deposit'] as int?;
    final row = <String, dynamic>{
      ...body,
      'id': 'own-${rows.length + 1}',
      'payments': [if (deposit != null) _payment(deposit, _day(_today))],
    };
    rows.add(row);
    return ProviderOwnBooking.fromJson(_withMoney(row));
  }

  @override
  Future<ProviderOwnBooking> addPayment(
    String id, {
    required int amount,
    required DateTime paidOn,
    required String reason,
    String? clientRequestId,
  }) async {
    requestIds.add(clientRequestId);
    final row = rows.firstWhere((r) => r['id'] == id);
    (row['payments'] as List).add(_payment(amount, _day(paidOn)));
    return ProviderOwnBooking.fromJson(_withMoney(row));
  }

  final removed = <String>[];

  @override
  Future<ProviderOwnBooking> removePayment(
    String id,
    String paymentId, {
    required String reason,
    String? clientRequestId,
  }) async {
    requestIds.add(clientRequestId);
    removed.add(paymentId);
    final row = rows.firstWhere((r) => r['id'] == id);
    // Kept as removed: its number is never given again.
    for (final p in (row['payments'] as List).cast<Map<String, dynamic>>()) {
      if (p['id'] == paymentId) p['deletedAt'] = '2027-01-01T00:00:00.000Z';
    }
    return ProviderOwnBooking.fromJson(_withMoney(row));
  }

  @override
  Future<ProviderOwnBooking> cancel(
    String id, {
    required String reason,
    String? clientRequestId,
  }) async {
    requestIds.add(clientRequestId);
    final row = rows.firstWhere((r) => r['id'] == id);
    row['cancelledAt'] = '2027-01-01T00:00:00.000Z';
    return ProviderOwnBooking.fromJson(_withMoney(row));
  }

  /// A booking already on his books, with one payment.
  void seed({
    required DateTime day,
    int price = 1000000,
    int paid = 400000,
    DateTime? nextDueDate,
    String currency = 'YER',
  }) => rows.add({
    'id': 'own-${rows.length + 1}',
    'eventDate': _day(day),
    'clientName': 'سالم',
    'occasion': 'WEDDING',
    'price': price,
    'currency': currency,
    'nextDueAmount': ?(nextDueDate == null ? null : 200000),
    'nextDueDate': ?(nextDueDate == null ? null : _day(nextDueDate)),
    'payments': [_payment(paid, _day(_today))],
  });

  ProviderReceiptProfile? savedReceipt;

  @override
  Future<ProviderReceiptProfile> saveReceiptProfile(
    ProviderReceiptProfile profile, {
    required String reason,
  }) async => savedReceipt = profile;

  @override
  Future<ProviderReceiptProfile> receiptProfile() async {
    _maybeFail(write: false);
    return _profile;
  }

  static const _profile = ProviderReceiptProfile(
    businessName: 'استوديو لمسة',
    phone: '777000111',
    nextReceiptNo: 2,
  );
}

/// D189 (8): one who works each day in a morning and an evening.
class PeriodApi extends CalendarApi {
  PeriodApi({this.status = 'ACTIVE', this.byPeriod = true});

  final String status;
  bool byPeriod;
  final saved = <bool>[];

  ProviderDashboardProfile get _profile => ProviderDashboardProfile(
    id: 'provider-1',
    businessName: 'استوديو ضوء صنعاء',
    status: status,
    ratingAverage: 0,
    ratingCount: 0,
    bookingByPeriod: byPeriod,
  );

  @override
  Future<ProviderDashboardProfile> getProfile() async => _profile;

  @override
  Future<ProviderDashboardProfile> updateBookingByPeriod(bool value) async {
    saved.add(value);
    byPeriod = value;
    return _profile;
  }
}

Future<OwnApi> _pump(WidgetTester tester, {bool byPeriod = false}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(420, 1400);
  addTearDown(tester.view.reset);
  final dashboard = ProviderDashboardProvider(
    byPeriod ? PeriodApi() : CalendarApi(),
  );
  await dashboard.loadDashboard();
  final ownApi = OwnApi();
  final own = ProviderOwnBookingsProvider(ownApi);
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: ProviderCalendarTab(),
          ),
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ProviderDashboardProvider>.value(
          value: dashboard,
        ),
        ChangeNotifierProvider<ProviderOwnBookingsProvider>.value(value: own),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        routerConfig: router,
        locale: const Locale('ar'),
        localizationsDelegates: const [
          DefaultMaterialLocalizations.delegate,
          DefaultWidgetsLocalizations.delegate,
        ],
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('provider-calendar-next')));
  await tester.pumpAndSettle();
  return ownApi;
}

void main() {
  testWidgets('a booking from outside takes the day and shows what is left', (
    tester,
  ) async {
    final api = await _pump(tester);
    await tester.tap(find.byKey(const Key('provider-calendar-day-14')));
    await tester.pumpAndSettle();
    expect(find.text('سجّل حجزًا'), findsOneWidget);

    await tester.tap(find.byKey(const Key('provider-day-record')));
    await tester.pumpAndSettle();
    expect(find.byType(ProviderOwnBookingScreen), findsOneWidget);
    expect(find.text('حجز جديد'), findsOneWidget);

    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('own-booking-name')),
        matching: find.byType(EditableText),
      ),
      'محمد الحمدي',
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('own-booking-phone')),
        matching: find.byType(EditableText),
      ),
      '777123456',
    );
    await tester.tap(find.byKey(const Key('own-period-evening')));
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('own-booking-price')),
        matching: find.byType(EditableText),
      ),
      '1200000',
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('own-booking-deposit')),
        matching: find.byType(EditableText),
      ),
      '400000',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('own-booking-save')));
    await tester.pumpAndSettle();

    expect(api.sent.single['eventDate'], _day(_nextDay(14)));
    expect(api.sent.single['period'], 'EVENING');
    expect(api.sent.single['deposit'], 400000);

    expect(
      api.sent.single['currency'],
      'YER',
      reason: 'rials when he picks none',
    );

    // Back on the day: the booking with its money; the day takes no more.
    expect(find.text('عرس محمد الحمدي'), findsOneWidget);
    expect(find.textContaining('1,200,000'), findsOneWidget);
    expect(find.textContaining('400,000'), findsOneWidget);
    expect(find.textContaining('800,000'), findsOneWidget);
    expect(find.byKey(const Key('provider-day-record')), findsNothing);
    expect(find.byKey(const Key('provider-day-close')), findsNothing);

    // A payment, then its receipt.
    await tester.tap(find.byKey(const Key('own-booking-pay')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('own-payment-amount')),
        matching: find.byType(EditableText),
      ),
      '300000',
    );
    await tester.tap(find.byKey(const Key('own-payment-save')));
    await tester.pumpAndSettle();
    expect(find.byType(ProviderReceiptScreen), findsOneWidget);
    expect(find.byKey(const Key('own-receipt-paper')), findsOneWidget);
    expect(find.text('استوديو لمسة'), findsOneWidget);
    expect(find.textContaining('ثلاثمئة ألف'), findsOneWidget);
    expect(find.textContaining('500,000'), findsOneWidget);
  });

  testWidgets('the receipt header is read, then saved', (tester) async {
    final api = OwnApi();
    final own = ProviderOwnBookingsProvider(api);
    await tester.pumpWidget(
      ChangeNotifierProvider<ProviderOwnBookingsProvider>.value(
        value: own,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Directionality(
            textDirection: TextDirection.rtl,
            child: ProviderReceiptSettingsScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('استوديو لمسة'), findsOneWidget);
    // One receipt was issued (next is 2): the first number is locked.
    expect(find.textContaining('السند القادم رقم 2'), findsOneWidget);
    await tester.tap(find.byKey(const Key('own-receipt-settings-save')));
    await tester.pumpAndSettle();
    expect(api.savedReceipt?.businessName, 'استوديو لمسة');
  });

  Future<void> pumpWith(
    WidgetTester tester,
    OwnApi api,
    Widget child, {
    CalendarApi? portal,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 1400);
    addTearDown(tester.view.reset);
    final dashboard = ProviderDashboardProvider(portal ?? CalendarApi());
    await dashboard.loadDashboard();
    final own = ProviderOwnBookingsProvider(api);
    await own.load();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ProviderDashboardProvider>.value(
            value: dashboard,
          ),
          ChangeNotifierProvider<ProviderOwnBookingsProvider>.value(value: own),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(body: child),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('his ledger leads with his own bookings and what is owed', (
    tester,
  ) async {
    final api = OwnApi()
      ..seed(day: DateTime(_today.year, _today.month, 28))
      ..seed(day: _nextDay(5), price: 900000)
      ..seed(day: DateTime(_today.year - 2, _today.month, 3), price: 700000);
    await pumpWith(tester, api, ProviderLedgerScreen(now: _today));
    expect(find.text('حساباتك'), findsOneWidget);
    expect(find.text('حجوزاتك من خارج التطبيق'), findsOneWidget);
    expect(find.text('ما سجّله العرسان لك'), findsOneWidget);
    expect(find.byKey(const Key('provider-ledger-own-total')), findsOneWidget);
    expect(find.textContaining('400,000'), findsOneWidget);
    // This month: 600,000 left, in the total and its row, said once each.
    expect(find.textContaining('600,000'), findsNWidgets(2));
    // D189 (10): no year limit: a wedding two years back is in its month.
    for (var i = 0; i < 24; i++) {
      await tester.tap(find.byKey(const Key('provider-ledger-previous')));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('provider-ledger-own-own-3')), findsOneWidget);
    for (var i = 0; i < 24; i++) {
      await tester.tap(find.byKey(const Key('provider-ledger-next')));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    // Another month's money owed is listed apart.
    expect(find.text('باقي لك في أشهر أخرى'), findsOneWidget);
    expect(find.byKey(const Key('provider-ledger-owed-own-2')), findsOneWidget);
    expect(find.byKey(const Key('provider-ledger-owed-own-1')), findsNothing);
  });

  testWidgets('D189 (1): bookings not read say so with a retry, never «none»', (
    tester,
  ) async {
    final api = OwnApi()
      ..seed(day: _nextDay(5))
      ..failReads = 2; // the first read and the screen's own
    await pumpWith(tester, api, ProviderLedgerScreen(now: _nextDay(1)));
    expect(find.byKey(const Key('provider-own-load-error')), findsOneWidget);
    expect(find.byKey(const Key('provider-ledger-own-empty')), findsNothing);
    await tester.tap(find.byKey(const Key('provider-own-load-retry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('provider-own-load-error')), findsNothing);
    expect(find.byKey(const Key('provider-ledger-own-own-1')), findsOneWidget);
  });

  testWidgets(
    'D189 (2): a cancelled booking stays in his ledger, with its money and receipts',
    (tester) async {
      final api = OwnApi()..seed(day: _nextDay(5));
      api.rows.single['cancelledAt'] = '2027-01-01T00:00:00.000Z';
      await pumpWith(tester, api, ProviderLedgerScreen(now: _nextDay(1)));
      // What he received on it is still his; nothing more is owed on it.
      expect(find.textContaining('400,000'), findsWidgets);
      expect(find.textContaining('600,000'), findsNothing);
      expect(find.textContaining('ملغى'), findsOneWidget);
      await tester.tap(find.byKey(const Key('provider-ledger-own-own-1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('own-booking-cancelled')), findsOneWidget);
      expect(find.byKey(const Key('own-booking-receipt')), findsOneWidget);
      expect(find.byKey(const Key('own-booking-pay')), findsNothing);
      expect(find.byKey(const Key('own-booking-edit')), findsNothing);
    },
  );

  testWidgets(
    'D189 (4): a receipt reads as issued, not as the booking stands',
    (tester) async {
      final api = OwnApi()..seed(day: _nextDay(10), price: 2000000);
      final payment = (api.rows.single['payments'] as List).single as Map;
      payment['currency'] = 'YER';
      payment['receipt'] = {
        'businessName': 'استوديو الأمس',
        'clientName': 'سالم الأول',
        'occasion': 'WEDDING',
        'eventDate': _day(_nextDay(10)),
        'price': 1000000,
        'remainingAfter': 600000,
        'currency': 'YER',
      };
      final booking = ProviderOwnBooking.fromJson(api._withMoney(api.rows[0]));
      await pumpWith(
        tester,
        api,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => ProviderReceiptScreen.open(
              context,
              booking: booking,
              payment: booking.payments.single,
            ),
            child: const Text('open'),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('استوديو الأمس'), findsOneWidget);
      expect(find.text('استوديو لمسة'), findsNothing);
      expect(find.textContaining('سالم الأول'), findsWidgets);
      expect(find.textContaining('1,000,000'), findsOneWidget);
      expect(find.textContaining('2,000,000'), findsNothing);
      expect(find.textContaining('600,000'), findsOneWidget);
    },
  );

  testWidgets(
    'D189 (5): an unread receipt header is never saved over from an empty form',
    (tester) async {
      final api = OwnApi()..failReads = 1;
      final own = ProviderOwnBookingsProvider(api);
      await tester.pumpWidget(
        ChangeNotifierProvider<ProviderOwnBookingsProvider>.value(
          value: own,
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: ProviderReceiptSettingsScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('own-receipt-settings-error')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('own-receipt-settings-save')));
      await tester.pumpAndSettle();
      expect(api.savedReceipt, isNull);
      await tester.tap(find.byKey(const Key('own-receipt-settings-retry')));
      await tester.pumpAndSettle();
      expect(find.text('استوديو لمسة'), findsOneWidget);
    },
  );

  testWidgets(
    'D189 (6): a booking resent after a dropped connection keeps its request id',
    (tester) async {
      final api = OwnApi()..failWrites = 1;
      await pumpWith(
        tester,
        api,
        Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                ProviderOwnBookingScreen.open(context, day: _nextDay(12)),
            child: const Text('open'),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('own-booking-name')), 'سالم');
      for (var i = 0; i < 2; i++) {
        await tester.ensureVisible(find.byKey(const Key('own-booking-save')));
        await tester.tap(find.byKey(const Key('own-booking-save')));
        await tester.pumpAndSettle();
      }
      expect(api.requestIds, hasLength(2));
      expect(api.requestIds.first, isNotNull);
      expect(api.requestIds.last, api.requestIds.first);
      expect(api.rows, hasLength(1));
    },
  );

  testWidgets('home shows a late payment and his own wedding this week', (
    tester,
  ) async {
    final api = OwnApi()
      ..seed(
        day: _today.add(const Duration(days: 2)),
        nextDueDate: _today.subtract(const Duration(days: 1)),
      );
    await pumpWith(tester, api, ProviderHomeTab(onOpenTab: (_) {}));
    expect(find.text('دفعات حان موعدها'), findsOneWidget);
    expect(find.byKey(const Key('provider-home-due-own-1')), findsOneWidget);
    expect(find.textContaining('تأخرت منذ'), findsOneWidget);
    expect(find.byKey(const Key('provider-home-own-own-1')), findsOneWidget);
  });

  // NEW-991: an empty week said «لا عرس مؤكد» and nothing more.
  testWidgets('an empty week shows his next confirmed wedding after it', (
    tester,
  ) async {
    final api = OwnApi()..seed(day: _today.add(const Duration(days: 20)));
    await pumpWith(tester, api, ProviderHomeTab(onOpenTab: (_) {}));
    expect(find.text('لا عرس مؤكد عندك هذا الأسبوع.'), findsOneWidget);
    expect(find.text('أقرب عرس مؤكد'), findsOneWidget);
    expect(find.byKey(const Key('provider-home-own-own-1')), findsOneWidget);
  });

  // NEW-991: his last 30 days on his home, from the summary «أداؤك» reads.
  testWidgets('home shows his last 30 days and opens «أداؤك»', (tester) async {
    final api = OwnApi()..seed(day: _today.add(const Duration(days: 2)));
    await pumpWith(
      tester,
      api,
      ProviderHomeTab(onOpenTab: (_) {}),
      portal: _StatsApi(),
    );
    expect(find.text('أداؤك في آخر 30 يومًا'), findsOneWidget);
    expect(find.text('27 طلبًا · 9 عروض مقبولة'), findsOneWidget);
  });

  test('NEW-991: the performance line counts in Arabic, never «1 قبلوا»', () {
    expect(aarastText.ownHomePerformanceLine(6, 1), '6 طلبات · عرض واحد مقبول');
    expect(aarastText.ownHomePerformanceLine(1, 2), 'طلب واحد · عرضان مقبولان');
    expect(
      aarastText.ownHomePerformanceLine(0, 0),
      'لا طلبات · لا عرض مقبول بعد',
    );
  });

  testWidgets('a payment written by mistake is removed from its receipt', (
    tester,
  ) async {
    final api = OwnApi()..seed(day: _nextDay(10));
    final booking = ProviderOwnBooking.fromJson(api._withMoney(api.rows[0]));
    await pumpWith(
      tester,
      api,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => ProviderReceiptScreen.open(
            context,
            booking: booking,
            payment: booking.payments.single,
          ),
          child: const Text('open'),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('own-receipt-remove')));
    await tester.tap(find.byKey(const Key('own-receipt-remove')));
    await tester.pumpAndSettle();
    expect(find.textContaining('لا يُعطى لدفعة أخرى'), findsOneWidget);
    await tester.tap(find.byKey(const Key('own-receipt-remove-confirm')));
    await tester.pumpAndSettle();
    expect(api.removed, ['pay-1']);
    expect(find.byType(ProviderReceiptScreen), findsNothing);
  });

  test('a draft sends only what he wrote', () {
    final draft = ProviderOwnBookingDraft(
      eventDate: DateTime(2027, 1, 14),
      clientName: '  سالم ',
      clientPhone: ' ',
      deposit: 0,
    );
    final body = draft.toJson(create: true);
    expect(body, {
      'eventDate': '2027-01-14',
      'clientName': 'سالم',
      'occasion': 'WEDDING',
      'currency': 'YER',
    });
  });

  // D195 (3): a booking in dollars is sent, shown and totalled in dollars.

  testWidgets(
    'a booking recorded in dollars is sent with USD and shown in دولار',
    (tester) async {
      final api = await _pump(tester);
      await tester.tap(find.byKey(const Key('provider-calendar-day-14')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('provider-day-record')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('own-booking-name')),
          matching: find.byType(EditableText),
        ),
        'محمد الحمدي',
      );
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('own-booking-price')),
          matching: find.byType(EditableText),
        ),
        '2000',
      );
      // The chooser sits right under the price, rials picked to begin with.
      expect(find.text('عملة السعر'), findsOneWidget);
      final usd = find.byKey(const Key('provider-own-booking-currency-USD'));
      await tester.ensureVisible(usd);
      await tester.tap(usd);
      await tester.pumpAndSettle();
      // Its amounts' fields now say dollars.
      expect(
        find.descendant(
          of: find.byKey(const Key('own-booking-price')),
          matching: find.text('دولار'),
        ),
        findsOneWidget,
      );
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('own-booking-deposit')),
          matching: find.byType(EditableText),
        ),
        '500',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('own-booking-save')));
      await tester.pumpAndSettle();

      expect(api.sent.single['currency'], 'USD');
      expect(api.sent.single['price'], 2000);
      // The day sheet's card names dollars with each figure, never rials.
      final card = find.byKey(const Key('own-booking-own-1'));
      expect(
        find.descendant(of: card, matching: find.textContaining('دولار')),
        findsNWidgets(3),
      );
      expect(
        find.descendant(of: card, matching: find.textContaining('ر.ي')),
        findsNothing,
      );
    },
  );

  test('his own booking reads its currency; an old row is in rials', () {
    expect(
      ProviderOwnBooking.fromJson({
        'id': 'a',
        'eventDate': '2027-01-14',
        'clientName': 'x',
        'currency': 'USD',
      }).currency,
      'USD',
    );
    expect(
      ProviderOwnBooking.fromJson({
        'id': 'b',
        'eventDate': '2027-01-14',
        'clientName': 'x',
      }).currency,
      'YER',
    );
    final draft = ProviderOwnBookingDraft(
      eventDate: DateTime(2027, 1, 14),
      clientName: 'سالم',
      price: 2000,
      currency: 'USD',
    );
    expect(draft.toJson(create: true)['currency'], 'USD');
    expect(draft.toJson(create: false)['currency'], 'USD');
  });

  testWidgets(
    'his month in two currencies shows two totals apart, never one sum',
    (tester) async {
      final month = DateTime(_today.year, _today.month, 28);
      final api = OwnApi()
        ..seed(day: month)
        ..seed(day: month, price: 3000, paid: 1000, currency: 'USD');
      await pumpWith(tester, api, ProviderLedgerScreen(now: _today));

      final rials = find.byKey(const Key('provider-ledger-own-total-YER'));
      final dollars = find.byKey(const Key('provider-ledger-own-total-USD'));
      expect(rials, findsOneWidget);
      expect(dollars, findsOneWidget);
      expect(
        find.descendant(of: rials, matching: find.textContaining('400,000')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: rials, matching: find.textContaining('600,000')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: dollars, matching: find.textContaining('1,000')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: dollars, matching: find.textContaining('2,000')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: dollars, matching: find.textContaining('دولار')),
        findsNWidgets(2),
      );
      // No figure adds the two: 401,000 received, 602,000 left.
      expect(find.textContaining('401,000'), findsNothing);
      expect(find.textContaining('602,000'), findsNothing);
      expect(
        find.byKey(const Key('provider-ledger-own-each-currency')),
        findsOneWidget,
      );
    },
  );

  test('totals are one per currency, in the product order', () {
    ProviderOwnBooking at(String currency, int price, int received) =>
        ProviderOwnBooking(
          id: currency,
          eventDate: DateTime(2027),
          clientName: 'x',
          price: price,
          received: received,
          currency: currency,
        );
    final totals = ownTotalsByCurrency([
      at('USD', 100, 40),
      at('YER', 1000, 300),
      at('USD', 50, 50),
      at('SAR', 70, 0),
    ]);
    expect(totals.map((t) => t.currency), ['YER', 'SAR', 'USD']);
    expect(totals.last.received, 90);
    expect(totals.last.left, 60);
  });

  group('D189 (8) two periods a day', () {
    final day = DateTime(2027, 1, 21);
    MarketplaceBooking confirmed() => MarketplaceBooking.fromJson({
      'id': 'b',
      'quoteRequestId': 'q',
      'providerId': 'provider-1',
      'eventDate': '2027-01-21',
      'status': 'CONFIRMED',
    });

    test('a morning booking leaves the evening open', () {
      final info = ProviderDay(
        day: day,
        confirmed: const [],
        asked: const [],
        closed: false,
        own: 1,
        ownMorning: 1,
        byPeriod: true,
      );
      expect(info.leftMorning, 0);
      expect(info.leftEvening, 1);
      expect(info.hasRoom, isTrue, reason: 'he can still record an evening');
      expect(info.state, ProviderDayState.room);
      expect(info.placesLeft, 1);
      expect(
        info.takesNoMore,
        isTrue,
        reason: 'a couple books the whole day, and the morning is taken',
      );
    });

    test('a morning and an evening fill the day', () {
      final info = ProviderDay(
        day: day,
        confirmed: const [],
        asked: const [],
        closed: false,
        own: 2,
        ownMorning: 1,
        ownEvening: 1,
        byPeriod: true,
      );
      expect(info.hasRoom, isFalse);
      expect(info.state, ProviderDayState.booked);
    });

    test('an Aarast booking holds both periods', () {
      final info = ProviderDay(
        day: day,
        confirmed: [confirmed()],
        asked: const [],
        closed: false,
        byPeriod: true,
      );
      expect(info.leftMorning, 0);
      expect(info.leftEvening, 0);
      expect(info.state, ProviderDayState.booked);
    });

    test('without periods one booking fills a day of one', () {
      final info = ProviderDay(
        day: day,
        confirmed: const [],
        asked: const [],
        closed: false,
        own: 1,
        ownMorning: 1,
      );
      expect(info.hasRoom, isFalse);
      expect(info.state, ProviderDayState.booked);
    });

    testWidgets('the form offers morning and evening, and asks for one', (
      tester,
    ) async {
      final api = await _pump(tester, byPeriod: true);
      await tester.tap(find.byKey(const Key('provider-calendar-day-14')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('provider-day-record')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('own-period-morning')), findsOneWidget);
      expect(find.byKey(const Key('own-period-evening')), findsOneWidget);
      expect(find.byKey(const Key('own-period-afternoon')), findsNothing);

      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('own-booking-name')),
          matching: find.byType(EditableText),
        ),
        'محمد الحمدي',
      );
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('own-booking-price')),
          matching: find.byType(EditableText),
        ),
        '1200000',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('own-booking-save')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('own-period-required')), findsOneWidget);
      expect(api.sent, isEmpty, reason: 'nothing is sent without a period');

      await tester.tap(find.byKey(const Key('own-period-morning')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('own-period-required')), findsNothing);
      await tester.tap(find.byKey(const Key('own-booking-save')));
      await tester.pumpAndSettle();
      expect(api.sent.single['period'], 'MORNING');

      // The calendar counts the evening left; the day says each period.
      expect(
        find.descendant(
          of: find.byKey(const Key('provider-calendar-day-14')),
          matching: find.text('باقي 1'),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('الصباح محجوز، والمساء متاح'), findsOneWidget);
      expect(find.byKey(const Key('provider-day-record')), findsOneWidget);
    });
  });

  testWidgets('D189 (11) a deposit asks the day it came, and sends it', (
    tester,
  ) async {
    final api = await _pump(tester);
    await tester.tap(find.byKey(const Key('provider-calendar-day-14')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('provider-day-record')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('own-booking-deposit-day')), findsNothing);
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('own-booking-name')),
        matching: find.byType(EditableText),
      ),
      'محمد الحمدي',
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('own-booking-price')),
        matching: find.byType(EditableText),
      ),
      '1200000',
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('own-booking-deposit')),
        matching: find.byType(EditableText),
      ),
      '400000',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('own-booking-deposit-day')), findsOneWidget);
    await tester.tap(find.byKey(const Key('own-booking-save')));
    await tester.pumpAndSettle();
    expect(api.sent.single['depositPaidOn'], isNotNull);
  });

  group('D189 (7) his records while his profile is not open', () {
    Future<void> pumpEntry(WidgetTester tester, String status) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(420, 1400);
      addTearDown(tester.view.reset);
      final dashboard = ProviderDashboardProvider(
        PeriodApi(status: status, byPeriod: false),
      );
      await dashboard.loadDashboard();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<ProviderDashboardProvider>.value(
              value: dashboard,
            ),
            ChangeNotifierProvider<ProviderOwnBookingsProvider>.value(
              value: ProviderOwnBookingsProvider(OwnApi()),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            locale: const Locale('ar'),
            home: const Scaffold(
              body: Directionality(
                textDirection: TextDirection.rtl,
                child: ProviderOwnRecordsEntry(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    for (final status in ['PENDING', 'NEEDS_CHANGES', 'SUSPENDED']) {
      testWidgets('$status opens his calendar, without closing days', (
        tester,
      ) async {
        await pumpEntry(tester, status);
        await tester.tap(find.byKey(const Key('provider-own-records-entry')));
        await tester.pumpAndSettle();
        expect(find.byType(ProviderOwnCalendarScreen), findsOneWidget);
        expect(
          find.byKey(const Key('provider-calendar-close-days')),
          findsNothing,
          reason: 'closing days is the market\'s, for an active profile only',
        );
        await tester.tap(find.byKey(const Key('provider-calendar-back')));
        await tester.pumpAndSettle();
        expect(find.byType(ProviderOwnCalendarScreen), findsNothing);
      });
    }

    testWidgets('a refused profile keeps no records', (tester) async {
      await pumpEntry(tester, 'REJECTED');
      expect(find.byKey(const Key('provider-own-records-entry')), findsNothing);
    });
  });
}

/// NEW-991: a summary with his last 30 days.
class _StatsApi extends CalendarApi {
  @override
  Future<ProviderDashboardSummary> getSummary() async =>
      ProviderDashboardSummary.fromJson({
        'stats': {
          'windowDays': 30,
          'profileViews': 14,
          'quoteRequests': 27,
          'offersAccepted': 9,
          'offersDecided': 27,
          'acceptanceRate': 33,
          'upcomingBookings': 5,
          'completedBookings': 2,
        },
      });
}
