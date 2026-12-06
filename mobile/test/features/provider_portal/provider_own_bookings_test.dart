import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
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

  Map<String, dynamic> _withMoney(Map<String, dynamic> row) {
    final payments = (row['payments'] as List).cast<Map<String, dynamic>>();
    final received = payments.fold<int>(
      0,
      (sum, p) => sum + (p['amount'] as int),
    );
    final price = row['price'] as int?;
    return {
      ...row,
      'received': received,
      'remaining': price == null ? null : price - received,
    };
  }

  Map<String, dynamic> _payment(int amount, String day) => {
    'id': 'pay-${++_receipt}',
    'amount': amount,
    'paidOn': day,
    'receiptNo': _receipt,
  };

  final asked = <DateTime>[];

  @override
  Future<List<ProviderOwnBooking>> list({DateTime? since}) async {
    if (since != null) asked.add(since);
    return listed();
  }

  List<ProviderOwnBooking> listed() => [
    for (final row in rows) ProviderOwnBooking.fromJson(_withMoney(row)),
  ];

  @override
  Future<ProviderOwnBooking> create(
    ProviderOwnBookingDraft draft, {
    required String reason,
  }) async {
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
  }) async {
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
  }) async {
    removed.add(paymentId);
    final row = rows.firstWhere((r) => r['id'] == id);
    (row['payments'] as List).removeWhere((p) => p['id'] == paymentId);
    return ProviderOwnBooking.fromJson(_withMoney(row));
  }

  /// A booking already on his books, with one payment.
  void seed({
    required DateTime day,
    int price = 1000000,
    int paid = 400000,
    DateTime? nextDueDate,
  }) => rows.add({
    'id': 'own-${rows.length + 1}',
    'eventDate': _day(day),
    'clientName': 'سالم',
    'occasion': 'WEDDING',
    'price': price,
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
  Future<ProviderReceiptProfile> receiptProfile() async =>
      const ProviderReceiptProfile(
        businessName: 'استوديو لمسة',
        phone: '777000111',
        nextReceiptNo: 2,
      );
}

Future<OwnApi> _pump(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(420, 1400);
  addTearDown(tester.view.reset);
  final dashboard = ProviderDashboardProvider(CalendarApi());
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

    // Back on the day: the booking with its money; the day takes no more.
    expect(find.text('عرس محمد الحمدي'), findsOneWidget);
    expect(find.text('1,200,000'), findsOneWidget);
    expect(find.text('400,000'), findsOneWidget);
    expect(find.text('800,000'), findsOneWidget);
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

  Future<void> pumpWith(WidgetTester tester, OwnApi api, Widget child) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 1400);
    addTearDown(tester.view.reset);
    final dashboard = ProviderDashboardProvider(CalendarApi());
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
      ..seed(day: _nextDay(5), price: 900000);
    await pumpWith(tester, api, ProviderLedgerScreen(now: _today));
    expect(find.text('حساباتك'), findsOneWidget);
    expect(find.text('حجوزاتك من خارج التطبيق'), findsOneWidget);
    expect(find.text('ما سجّله العرسان لك'), findsOneWidget);
    expect(find.byKey(const Key('provider-ledger-own-total')), findsOneWidget);
    expect(find.textContaining('400,000'), findsOneWidget);
    // This month: 600,000 left, in the total and its row, said once each.
    expect(find.textContaining('600,000'), findsNWidgets(2));
    // Paging back past the year read asks from that month.
    final old = DateTime(_today.year - 2, _today.month);
    for (var i = 0; i < 24; i++) {
      await tester.tap(find.byKey(const Key('provider-ledger-previous')));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(api.asked.last, old);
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
    });
  });
}
