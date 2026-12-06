import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart'
    show JourneySectionTitle;
import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/offline/local_database_json.dart';
import 'package:aarast_mobile/core/offline/offline_sync_service.dart';
import 'package:aarast_mobile/core/offline/offline_tables.dart';
import 'package:aarast_mobile/core/routing/app_router.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/core/utils/app_clock.dart';
import 'package:aarast_mobile/core/utils/plan_day.dart';
import 'package:aarast_mobile/features/finance/data/finance_api.dart';
import 'package:aarast_mobile/features/finance/data/finance_local_data_source.dart';
import 'package:aarast_mobile/features/finance/data/funding_api.dart';
import 'package:aarast_mobile/features/finance/models/wedding_cost.dart';
import 'package:aarast_mobile/features/finance/providers/finance_provider.dart';
import 'package:aarast_mobile/features/finance/providers/funding_provider.dart';
import 'package:aarast_mobile/features/finance/screens/cost_payment_screens.dart';
import 'package:aarast_mobile/features/finance/screens/money_overview_screen.dart';
import 'package:aarast_mobile/features/wedding_plans/data/wedding_plans_api.dart';
import 'package:aarast_mobile/features/wedding_plans/models/dashboard_summary.dart';
import 'package:aarast_mobile/features/wedding_plans/providers/dashboard_summary_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/screen_reader.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../support/app_route_table.dart';
import '../../support/app_text_scale.dart';

// c03 «الدفعات» (D102, D106) on a plan kept on the phone: the dates as a plan
// in time, whose they are, the loans apart, what was paid, and a date's own
// flows (pay less or more, agree a new day).

const _planId = 'guest-plan-payments-tab';

class _NoNetwork extends ApiClient {
  _NoNetwork() : super(tokenProvider: () async => null);
}

String _day(int offset) {
  final today = sanaaToday();
  return DateTime.utc(
    today.year,
    today.month,
    today.day + offset,
  ).toIso8601String();
}

/// The hall: 1,200,000, 400,000 paid (100,000 of it towards the next date):
/// 300,000 three days late, 400,000 of 500,000 in 12 days, and the 100,000
/// left beyond its dates with no date. The photographer: 350,000 in 25 days, paid by the father. The mahr:
/// 800,000 with no date. A loan of 400,000: 200,000 back in 60 and in 120
/// days. An old payment of 50,000, taken back.
/// [firstPageOnly]: the payments come a page at a time, and only the newest
/// one is read yet (as on an account plan with many payments).
/// [mahrDeferredDay]: 300,000 of the mahr deferred to that day; the money
/// rules then know the wedding's day ([weddingDate]) as the account's do.
Future<FinanceProvider> _plan({
  bool firstPageOnly = false,
  int? mahrDeferredDay,
  DateTime? weddingDate,
  int? hallRestDay,
}) async {
  SharedPreferences.setMockInitialValues({});
  final database = JsonLocalDatabase(await SharedPreferences.getInstance());
  await database.initialize();
  final offline = OfflineSyncService(
    database: database,
    apiClient: _NoNetwork(),
  );
  await offline.initialize();
  await FinanceLocalDataSource(offline).saveBudget(
    planId: _planId,
    totalBudget: '3000000',
    currency: 'YER',
    categories: const [
      {'id': 'c-hall', 'weddingPlanId': _planId, 'name': 'القاعة'},
      {'id': 'c-photo', 'weddingPlanId': _planId, 'name': 'التصوير'},
      {
        'id': 'c-mahr',
        'weddingPlanId': _planId,
        'name': 'المهر',
        'kind': 'MAHR',
      },
    ],
  );
  Future<void> put(String table, Map<String, dynamic> json) => database
      .saveCachedItem(table: table, json: {...json, 'weddingPlanId': _planId});
  Map<String, dynamic> cost(
    String id,
    String item,
    String title,
    String total,
    String paid, {
    String? payer,
    String? payerName,
  }) => {
    'id': id,
    'budgetCategoryId': item,
    'title': title,
    'totalAmount': total,
    'paidAmount': paid,
    'status': paid == '0' ? 'PENDING' : 'PARTIALLY_PAID',
    'entryKind': 'AGREEMENT',
    'estimateCover': 'WHOLE',
    'payer': ?payer,
    'payerName': ?payerName,
    'createdAt': _day(-40),
  };
  await put(
    OfflineTables.cachedCosts,
    cost('k-hall', 'c-hall', 'قاعة الريان', '1200000', '400000'),
  );
  await put(
    OfflineTables.cachedCosts,
    cost(
      'k-photo',
      'c-photo',
      'المصور',
      '350000',
      '0',
      payer: 'FAMILY',
      payerName: 'أبوي',
    ),
  );
  await put(OfflineTables.cachedCosts, {
    ...cost('k-mahr', 'c-mahr', 'المهر', '800000', '0'),
    if (mahrDeferredDay != null) ...{
      'mahrDeferredAmount': '300000',
      'mahrDeferredDueDate': _day(mahrDeferredDay),
    },
  });
  for (final payment in [
    {'id': 'p-1', 'amount': '300000', 'paidAt': _day(-20)},
    {
      'id': 'p-2',
      'amount': '100000',
      'paidAt': _day(-2),
      'lowersScheduleId': 's-next',
    },
    {
      'id': 'p-old',
      'amount': '50000',
      'paidAt': _day(-30),
      'reversedById': 'p-rev',
    },
    {
      'id': 'p-rev',
      'amount': '50000',
      'paidAt': _day(-29),
      'entryType': 'REVERSAL',
      'reversalOfId': 'p-old',
    },
  ]) {
    await put(OfflineTables.cachedCostPayments, {
      'costId': 'k-hall',
      'entryType': 'PAYMENT',
      ...payment,
    });
  }
  // Own reminder days: the hall's next date's has passed (two days ago),
  // the photographer's is still to come.
  for (final (id, costId, amount, day, remind) in [
    ('s-late', 'k-hall', '300000', -3, null),
    ('s-next', 'k-hall', '400000', 12, -2),
    ('s-photo', 'k-photo', '350000', 25, 20),
    // The hall's 100,000 left beyond its dates, on a day of its own.
    if (hallRestDay != null) ('s-rest', 'k-hall', '100000', hallRestDay, null),
  ]) {
    await put(OfflineTables.cachedPaymentSchedules, {
      'id': id,
      'costId': costId,
      'amount': amount,
      'status': 'PENDING',
      'dueDate': _day(day),
      'remindAt': ?(remind == null ? null : _day(remind)),
      'createdAt': _day(-40),
    });
  }
  for (final source in [
    {
      'id': 'f-save',
      'kind': 'SAVINGS',
      'sourceName': 'مدخراتي',
      'amount': '2000000',
      'status': 'RECEIVED',
      'repayments': const [],
    },
    {
      'id': 'f-loan',
      'kind': 'LOAN',
      'sourceName': 'سلفة من خالي',
      'amount': '400000',
      'status': 'RECEIVED',
      'repayments': [
        {
          'id': 'r-1',
          'amount': '200000',
          'dueDate': _day(60),
          'status': 'PLANNED',
        },
        {
          'id': 'r-2',
          'amount': '200000',
          'dueDate': _day(120),
          'status': 'PLANNED',
        },
      ],
    },
  ]) {
    await put(OfflineTables.cachedFundingSources, source);
  }
  final api = FinanceApi(
    _NoNetwork(),
    offline: offline,
    localPlanContextLoader: (_) async => LocalFinancePlanContext(
      currency: 'YER',
      persona: 'GROOM',
      weddingDate: weddingDate,
    ),
  );
  return firstPageOnly ? _FirstPage(api) : FinanceProvider(api);
}

/// Only the newest payment read so far; older ones wait for «دفعات أقدم».
class _FirstPage extends FinanceProvider {
  _FirstPage(super.api);

  @override
  List<CostPayment> get payments => [
    for (final payment in super.payments)
      if (payment.id == 'p-2') payment,
  ];

  @override
  bool get hasMorePayments => true;
}

class _App {
  _App(this.router);
  final GoRouter router;
  String get location => router.state.uri.toString();
}

/// The plan's home summary, for the wedding's day the months run to.
class _Home extends DashboardSummaryProvider {
  _Home(this.weddingDate)
    : super(weddingPlansApi: WeddingPlansApi(_NoNetwork()));

  final DateTime weddingDate;

  @override
  DashboardSummary? get summary => DashboardSummary(
    planId: _planId,
    title: 'عرس محمد',
    status: 'PLANNING',
    progressPercentage: 0,
    weddingDate: weddingDate,
    daysRemaining: null,
    totalTasks: 0,
    completedTasks: 0,
    overdueTasks: 0,
    todayTasks: 0,
    guestCount: 0,
    confirmedGuests: 0,
    providerCount: 0,
    quoteRequestsCount: 0,
    participantCount: 1,
    unreadNotificationsCount: 0,
    importantItems: const [],
    planProviders: const [],
    importantNotifications: const [],
    permissions: const DashboardPermissionSummary(
      isOwner: true,
      role: 'OWNER',
      canViewMoney: true,
      canManageTasks: true,
      canManageGuests: true,
      canManageProviders: true,
      canManageMembers: true,
      canManageMoney: true,
      canManagePlan: true,
    ),
  );
}

Future<_App> _open(
  WidgetTester tester,
  FinanceProvider provider, {
  DateTime? weddingDate,
}) async {
  tester.view.physicalSize = const Size(320, 760);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: AppRouter.money(_planId),
    routes: [
      GoRoute(
        path: appRoute('/wedding-plans/:id/money'),
        builder: (_, _) => const MoneyOverviewScreen(
          weddingPlanId: _planId,
          personaCode: 'groom',
        ),
        routes: [
          GoRoute(
            path: 'costs/:costId/schedules/:scheduleId/pay',
            builder: (_, state) => PayPaymentScheduleScreen(
              weddingPlanId: _planId,
              costId: state.pathParameters['costId']!,
              scheduleId: state.pathParameters['scheduleId']!,
            ),
          ),
          for (final path in const [
            'costs/:costId',
            'payments/:paymentId',
            'funding',
            'payers',
            'costs/create',
          ])
            GoRoute(
              path: path,
              builder: (_, state) => Scaffold(body: Text(state.uri.toString())),
            ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: provider),
        ChangeNotifierProvider(
          create: (_) => FundingProvider(FundingApi(_NoNetwork())),
        ),
        if (weddingDate != null)
          ChangeNotifierProvider<DashboardSummaryProvider>(
            create: (_) => _Home(weddingDate),
          ),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: appTextScaler(1.3)),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: child!,
          ),
        ),
      ),
    ),
  );
  await _settle(tester);
  return _App(router);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.runAsync(pumpEventQueue);
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pumpAndSettle();
}

Future<void> _payments(WidgetTester tester) async {
  // Changed on purpose (EXPERIENCE §1, the approved pictures): «الدفعات» is
  // the second section, after «الملخص».
  await tester.tap(find.byKey(const ValueKey('journey-tab-1')));
  await tester.pumpAndSettle();
}

Future<void> _show(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

String _said(WidgetTester tester, Finder of) => [
  for (final text in tester.widgetList<Text>(
    find.descendant(of: of, matching: find.byType(Text)),
  ))
    text.data ?? text.textSpan?.toPlainText() ?? '',
].join(' ');

void main() {
  testWidgets('a plan in time: late, by month, no date; the loans apart', (
    tester,
  ) async {
    final provider = await tester.runAsync(_plan);
    await _open(tester, provider!);
    await _payments(tester);

    // Changed on purpose (D176, EXPERIENCE §3.2): the hero replaces the
    // total's box. On him up to the wedding (no wedding day: every date,
    // D186): 300,000 + 400,000 + 100,000 (hall, no date) + 800,000 (mahr) =
    // 1,600,000, whole (D173); the overdue 300,000 beside it; the father's
    // 350,000 is «على غيرك», out of the bar.
    final total = find.byKey(const ValueKey('money-payments-hero'));
    expect(_said(tester, total), isNot(contains('مليون')));
    expect(_said(tester, total), contains('1,600,000\u{00a0}ر.ي'));
    expect(_said(tester, total), contains('متأخر 300,000'));
    expect(_said(tester, total), contains('على غيرك 350,000'));
    expect(find.byKey(const ValueKey('money-due-total')), findsNothing);

    final late = find.byKey(const ValueKey('money-due-late'));
    expect(
      find.descendant(
        of: late,
        matching: find.byKey(const ValueKey('money-due-s-late')),
      ),
      findsOneWidget,
    );
    // The partly paid date says so.
    final next = find.byKey(const ValueKey('money-due-s-next'));
    await _show(tester, next);
    expect(_said(tester, next), contains('دُفع 100,000'));
    expect(_said(tester, next), contains('من 500,000'));

    final undated = find.byKey(const ValueKey('money-due-undated'));
    await _show(tester, undated);
    expect(_said(tester, undated), contains('المهر'));
    expect(_said(tester, undated), contains('قاعة الريان'));
    // Its rows do not repeat the group's «بلا موعد» as a stamp (seen on a
    // phone, 2026-12-06).
    expect(
      find.descendant(of: undated, matching: find.text('بلا\nموعد')),
      findsNothing,
    );

    // The loan: its own group («سداد السلف», D102), said to be a debt and
    // not a wedding cost.
    final loan = find.byKey(const ValueKey('money-loans'));
    await _show(tester, loan);
    expect(
      find.descendant(of: loan, matching: find.text('سلفة من خالي')),
      findsNWidgets(2),
    );
    expect(
      find.text(
        'دين عليك، وليس من تكاليف العرس: لا يدخل في «دفعات العرس» ولا في تكلفته.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('whose: the father\'s date apart from his own', (tester) async {
    final provider = await tester.runAsync(_plan);
    await _open(tester, provider!);
    await _payments(tester);

    await tester.tap(find.byKey(const ValueKey('money-pay-who-FAMILY|أبوي')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('money-due-s-photo')), findsOneWidget);
    expect(find.byKey(const ValueKey('money-due-s-late')), findsNothing);
    // A loan is his debt, not the father's.
    expect(find.byKey(const ValueKey('money-loans')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('money-pay-who-owner')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('money-due-s-photo')), findsNothing);
    expect(find.byKey(const ValueKey('money-due-s-late')), findsOneWidget);
  });

  // RA-MO-64: the father's last date gone, his chip left the row and its
  // filter stayed on, so the tab was empty with nothing to undo it.
  testWidgets('a payer with nothing left takes his filter with him', (
    tester,
  ) async {
    final provider = await tester.runAsync(_plan);
    await _open(tester, provider!);
    await _payments(tester);

    await tester.tap(find.byKey(const ValueKey('money-pay-who-FAMILY|أبوي')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('money-due-s-late')), findsNothing);

    // The photographer's agreement, all of it the father's, goes.
    final gone = await tester.runAsync(
      () => provider.deleteCost(provider.costById('k-photo')!),
    );
    expect(gone, isTrue);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('money-pay-who-FAMILY|أبوي')),
      findsNothing,
    );
    expect(find.textContaining('لا دفعات عرس على'), findsNothing);
    expect(find.byKey(const ValueKey('money-due-s-late')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a date opens its pay page; what has no date, its agreement', (
    tester,
  ) async {
    final provider = await tester.runAsync(_plan);
    final app = await _open(tester, provider!);
    await _payments(tester);

    // Changed on purpose (EXPERIENCE §2): the whole row is the one target,
    // no separate «سجّل».
    await _show(tester, find.byKey(const ValueKey('money-due-s-late')));
    expect(find.byKey(const ValueKey('money-due-pay-s-late')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('money-due-s-late')));
    await _settle(tester);
    expect(
      app.location,
      AppRouter.moneySchedulePay(_planId, 'k-hall', 's-late'),
    );
    app.router.pop();
    await tester.pumpAndSettle();

    final undated = find.byKey(const ValueKey('money-due-k-mahr'));
    await _show(tester, undated);
    await tester.tap(undated);
    await tester.pumpAndSettle();
    expect(app.location, AppRouter.moneyCostDetails(_planId, 'k-mahr'));
  });

  testWidgets('paying less lowers the date, on its own page', (tester) async {
    final provider = await tester.runAsync(_plan);
    final app = await _open(tester, provider!);
    await _payments(tester);
    await _show(tester, find.byKey(const ValueKey('money-due-s-late')));
    await tester.tap(find.byKey(const ValueKey('money-due-s-late')));
    await _settle(tester);

    await tester.enterText(
      find.byKey(const Key('cost-payment-amount')),
      '100000',
    );
    await tester.pump();
    expect(
      find.text(
        'تُسجَّل جزءًا من الموعد، ويبقى عليه 200,000\u00a0ر.ي في اليوم نفسه',
      ),
      findsOneWidget,
    );
    await tester.ensureVisible(find.byKey(const ValueKey('payment-save')));
    await tester.tap(find.byKey(const ValueKey('payment-save')));
    await _settle(tester);

    final late = provider.summary.obligations.singleWhere(
      (line) => line.id == 's-late',
    );
    expect(moneyValue(late.amount), 200000);
    expect(moneyValue(late.paidTowards), 100000);
    expect(app.location, isNot(contains('/pay')));
  });

  // Changed on purpose (EXPERIENCE §3.1, B6): the late red card is gone; a
  // new day is agreed from the date's own page, which its row opens (D106).
  testWidgets('a new day agreed from the late date: no longer late', (
    tester,
  ) async {
    final provider = await tester.runAsync(_plan);
    await _open(tester, provider!);

    await _show(tester, find.byKey(const ValueKey('money-due-s-late')));
    await tester.tap(find.byKey(const ValueKey('money-due-s-late')));
    await _settle(tester);
    await tester.ensureVisible(find.byKey(const ValueKey('payment-move')));
    await tester.tap(find.byKey(const ValueKey('payment-move')));
    await _settle(tester);
    expect(find.byKey(const ValueKey('money-move-save')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('money-move-week')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('money-move-save')));
    await _settle(tester);

    final late = provider.summary.obligations.singleWhere(
      (line) => line.id == 's-late',
    );
    expect(late.isOverdue, isFalse);
    expect(
      planDayToJson(late.rescheduledFrom!),
      planDayToJson(DateTime.parse(_day(-3))),
    );
    expect(find.byKey(const ValueKey('money-late-due')), findsNothing);
  });

  testWidgets('what was paid, newest first; a reversed one struck', (
    tester,
  ) async {
    final provider = await tester.runAsync(_plan);
    await _open(tester, provider!);
    await _payments(tester);
    // RA-MO-172 (D59): every payment is listed, others' too. Changed on
    // purpose (EXPERIENCE §3.2): «المدفوع، منك ومن غيرك» is the tab's last
    // group, three rows then «كل المدفوع», not a segment of its own.
    final list = find.byKey(const ValueKey('money-paid-list'));
    await _show(tester, list);
    expect(list, findsOneWidget);
    expect(find.text('المدفوع، منك ومن غيرك'), findsOneWidget);
    final all = find.byKey(const ValueKey('money-paid-all'));
    if (all.evaluate().isNotEmpty) {
      await _show(tester, all);
      await tester.tap(all);
      await tester.pumpAndSettle();
    }
    // The reversal itself is not a payment of its own.
    expect(find.byKey(const ValueKey('money-paid-p-rev')), findsNothing);
    final old = find.byKey(const ValueKey('money-paid-p-old'));
    await _show(tester, old);
    expect(_said(tester, old), contains('عُكست'));
    final p2 = tester
        .getTopLeft(find.byKey(const ValueKey('money-paid-p-2')))
        .dy;
    final p1 = tester
        .getTopLeft(find.byKey(const ValueKey('money-paid-p-1')))
        .dy;
    expect(p2, lessThan(p1));
    // 300,000 + 100,000; the reversed 50,000 does not count: the group's
    // total, on its title.
    expect(
      find.descendant(
        of: find.descendant(
          of: list,
          matching: find.byType(JourneySectionTitle),
        ),
        matching: find.textContaining('400,000'),
      ),
      findsOneWidget,
    );
  });

  // RA-MO-70: «اللي اندفع» added up the payments read so far, a page at a
  // time, and read as the total; it changed with «دفعات أقدم».
  testWidgets('what was paid is the plan\'s total, not the page read', (
    tester,
  ) async {
    final provider = await tester.runAsync(() => _plan(firstPageOnly: true));
    await _open(tester, provider!);
    await _payments(tester);
    final list = find.byKey(const ValueKey('money-paid-list'));
    await _show(tester, list);

    // The page holds 100,000; the plan paid 400,000: the group's title.
    final title = find.descendant(
      of: find.descendant(of: list, matching: find.byType(JourneySectionTitle)),
      matching: find.textContaining('400,000'),
    );
    expect(title, findsOneWidget);
  });

  // RA-MO-74: a reminder day that passed still read «نذكّرك 5 نوفمبر».
  testWidgets('a row says its reminder day only while it is to come', (
    tester,
  ) async {
    final provider = await tester.runAsync(_plan);
    await _open(tester, provider!);
    await _payments(tester);

    final next = find.byKey(const ValueKey('money-due-s-next'));
    await _show(tester, next);
    expect(_said(tester, next), isNot(contains('نذكّرك')));
    final photo = find.byKey(const ValueKey('money-due-s-photo'));
    await _show(tester, photo);
    expect(_said(tester, photo), contains('نذكّرك'));
  });

  // RA-MO-361: «سجّل» on a date was hidden in the row's one label. Changed
  // on purpose (EXPERIENCE §2): the whole row is the one target, so the
  // screen reader presses the row, which it reads with its date and amount.
  testWidgets('a screen reader reaches the payment of a date', (tester) async {
    final semantics = tester.ensureSemantics();
    final provider = await tester.runAsync(_plan);
    final app = await _open(tester, provider!);
    await _payments(tester);
    final pay = find.byKey(const ValueKey('money-due-s-late'));
    await _show(tester, pay);
    expectEveryButtonActs();

    expect(tester.getSemantics(pay).label, contains('قاعة الريان'));
    await pressSpoken(tester, pay);
    await _settle(tester);
    expect(
      app.location,
      AppRouter.moneySchedulePay(_planId, 'k-hall', 's-late'),
    );
    semantics.dispose();
  });

  // RA-MO-355: «بعد العرس» began with the month after the wedding's, so a
  // date two days after it, in its own month, read «شهر العرس».
  testWidgets('«بعد العرس» starts the day after the wedding', (tester) async {
    pinAppClock(DateTime.utc(2027, 1, 5, 9));
    addTearDown(resetAppClock);
    final provider = await tester.runAsync(_plan);
    // The photographer's date is the 30th, two days after the wedding.
    await _open(tester, provider!, weddingDate: DateTime(2027, 1, 28));
    await _payments(tester);

    final after = find.byKey(const ValueKey('money-due-after'));
    await _show(tester, after);
    expect(
      find.descendant(
        of: after,
        matching: find.byKey(const ValueKey('money-due-s-photo')),
      ),
      findsOneWidget,
    );
    final month = find.byKey(const ValueKey('money-due-month-2027-1'));
    await _show(tester, month);
    expect(
      find.descendant(
        of: month,
        matching: find.byKey(const ValueKey('money-due-s-next')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: month,
        matching: find.byKey(const ValueKey('money-due-s-photo')),
      ),
      findsNothing,
    );
  });

  // RA-MO-355: after the wedding every date fell in one «بعد العرس» column,
  // so a year of payments read as one month.
  testWidgets('after the wedding the dates are by their own months', (
    tester,
  ) async {
    pinAppClock(DateTime.utc(2027, 1, 5, 9));
    addTearDown(resetAppClock);
    final provider = await tester.runAsync(_plan);
    await _open(tester, provider!, weddingDate: DateTime(2026, 12, 20));
    await _payments(tester);

    expect(find.byKey(const ValueKey('money-due-after')), findsNothing);
    final month = find.byKey(const ValueKey('money-due-month-2027-1'));
    await _show(tester, month);
    for (final id in ['s-next', 's-photo']) {
      expect(
        find.descendant(
          of: month,
          matching: find.byKey(ValueKey('money-due-$id')),
        ),
        findsOneWidget,
      );
    }
    expect(tester.takeException(), isNull);
  });

  // Review 2026-12-06 (MODEL R2, R6): a deferred mahr dated by the wedding
  // is in «عليك حتى العرس» (the hero's figure). The list put every deferred
  // mahr under «بعد العرس», so its total there said 300,000 the hero did
  // not.
  testWidgets('a deferred mahr dated before the wedding is in its month, '
      'not after the wedding', (tester) async {
    pinAppClock(DateTime.utc(2027, 1, 5, 9));
    addTearDown(resetAppClock);
    final wedding = DateTime(2027, 1, 28);
    final provider = await tester.runAsync(
      () => _plan(mahrDeferredDay: 10, weddingDate: wedding),
    );
    await _open(tester, provider!, weddingDate: wedding);
    await _payments(tester);

    final deferred = find.byKey(const ValueKey('money-due-k-mahr-deferred'));
    final month = find.byKey(const ValueKey('money-due-month-2027-1'));
    await _show(tester, month);
    expect(
      find.descendant(of: month, matching: deferred),
      findsOneWidget,
    );
    final after = find.byKey(const ValueKey('money-due-after'));
    if (after.evaluate().isNotEmpty) {
      expect(find.descendant(of: after, matching: deferred), findsNothing);
    }
  });

  // The same in «الملخص»: «عليك بعد العرس» named the deferred mahr under it
  // whenever there was one, dated by the wedding or paid.
  testWidgets('«عليك بعد العرس» names the deferred mahr only when it falls '
      'after the wedding', (tester) async {
    pinAppClock(DateTime.utc(2027, 1, 5, 9));
    addTearDown(resetAppClock);
    final wedding = DateTime(2027, 1, 28);
    // The hall's rest on 4 February, after the wedding: the line is there.
    final provider = await tester.runAsync(
      () => _plan(mahrDeferredDay: 10, weddingDate: wedding, hallRestDay: 30),
    );
    await _open(tester, provider!, weddingDate: wedding);

    final line = find.byKey(const ValueKey('money-line-after'));
    await _show(tester, line);
    expect(_said(tester, line), isNot(contains('مؤخّر المهر')));
  });
}
