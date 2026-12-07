import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/offline/local_database_json.dart';
import 'package:aarast_mobile/core/offline/offline_sync_service.dart';
import 'package:aarast_mobile/core/offline/offline_tables.dart';
import 'package:aarast_mobile/core/routing/app_router.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/core/utils/app_clock.dart';
import 'package:aarast_mobile/core/widgets/aarast_pressable.dart';
import 'package:aarast_mobile/features/finance/data/finance_api.dart';
import 'package:aarast_mobile/features/finance/data/finance_local_data_source.dart';
import 'package:aarast_mobile/features/finance/data/funding_api.dart';
import 'package:aarast_mobile/features/finance/models/money_plan.dart';
import 'package:aarast_mobile/features/finance/models/wedding_cost.dart';
import 'package:aarast_mobile/features/finance/providers/finance_provider.dart';
import 'package:aarast_mobile/features/finance/providers/funding_provider.dart';
import 'package:aarast_mobile/features/finance/screens/money_overview_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../support/app_route_table.dart';
import '../../support/app_text_scale.dart';
import '../../support/facts.dart';

// D102-D109 «الملخص» on a plan kept on the phone: every figure comes from the
// phone's copy of the money rules (held to the server's by
// money_plan_parity_test), and every sentence is checked against the plan's
// arithmetic worked out by hand here.

const _planId = 'guest-plan-summary-answer';

class _NoNetwork extends ApiClient {
  _NoNetwork() : super(tokenProvider: () async => null);
}

/// A day [offset] days from the plan's today.
String _day(int offset) {
  final now = appNow();
  return DateTime.utc(now.year, now.month, now.day + offset).toIso8601String();
}

Map<String, dynamic> _cost(
  String id,
  String category,
  String title,
  String total, {
  String cover = 'WHOLE',
  String? part,
  String? payer,
}) => {
  'id': id,
  'budgetCategoryId': category,
  'title': title,
  'totalAmount': total,
  'paidAmount': '0',
  'status': 'PENDING',
  'entryKind': 'AGREEMENT',
  'estimateCover': cover,
  'estimatePart': ?part,
  'payer': ?payer,
};

Map<String, dynamic> _date(String id, String cost, String amount, int day) => {
  'id': id,
  'costId': cost,
  'amount': amount,
  'status': 'PENDING',
  'dueDate': _day(day),
  'createdAt': _day(-30),
};

Map<String, dynamic> _source(
  String id,
  String kind,
  String name,
  String amount, {
  bool pledged = false,
  int? expected,
  List<Map<String, dynamic>> repayments = const [],
}) => {
  'id': id,
  'kind': kind,
  'sourceName': name,
  'contributorName': kind == 'FAMILY_SUPPORT' ? name : null,
  'amount': amount,
  'status': pledged ? 'PLEDGED' : 'RECEIVED',
  'expectedAt': expected == null ? null : _day(expected),
  'repayments': repayments,
};

const _hall = {
  'id': 'c-hall',
  'weddingPlanId': _planId,
  'name': 'القاعة',
  'allocatedAmount': '1200000',
  'estimatedAmount': '1300000',
};

/// A plan on the phone, through the real API and store the app uses.
Future<(FinanceApi, FundingApi)> _plan({
  String? budget = '3000000',
  List<Map<String, dynamic>> items = const [_hall],
  List<Map<String, dynamic>> costs = const [],
  List<Map<String, dynamic>> payments = const [],
  List<Map<String, dynamic>> dates = const [],
  List<Map<String, dynamic>> sources = const [],
}) async {
  SharedPreferences.setMockInitialValues({});
  final database = JsonLocalDatabase(await SharedPreferences.getInstance());
  await database.initialize();
  final offline = OfflineSyncService(
    database: database,
    apiClient: _NoNetwork(),
  );
  await offline.initialize();
  final local = FinanceLocalDataSource(offline);
  if (budget != null || items.isNotEmpty) {
    await local.saveBudget(
      planId: _planId,
      totalBudget: budget,
      currency: 'YER',
      categories: items,
    );
  }
  Future<void> put(String table, Map<String, dynamic> json) => database
      .saveCachedItem(table: table, json: {...json, 'weddingPlanId': _planId});
  for (final cost in costs) {
    await put(OfflineTables.cachedCosts, cost);
  }
  for (final payment in payments) {
    await put(OfflineTables.cachedCostPayments, payment);
  }
  for (final date in dates) {
    await put(OfflineTables.cachedPaymentSchedules, date);
  }
  for (final source in sources) {
    await put(OfflineTables.cachedFundingSources, source);
  }
  return (
    FinanceApi(
      _NoNetwork(),
      offline: offline,
      localPlanContextLoader: (_) async =>
          const LocalFinancePlanContext(currency: 'YER', persona: 'GROOM'),
    ),
    FundingApi(_NoNetwork(), offline: offline),
  );
}

/// The hall: 1,200,000 agreed, 400,000 paid, 300,000 three days late and
/// 500,000 in twelve days.
const _hallCost = [
  {
    'id': 'k-hall',
    'budgetCategoryId': 'c-hall',
    'title': 'قاعة الريان',
    'totalAmount': '1200000',
    'paidAmount': '400000',
    'status': 'PARTIALLY_PAID',
    'entryKind': 'AGREEMENT',
    'estimateCover': 'WHOLE',
  },
];
final _hallPaid = [
  {
    'id': 'p-hall',
    'costId': 'k-hall',
    'amount': '400000',
    'entryType': 'PAYMENT',
    'paidAt': _day(-20),
  },
];
final _hallDates = [
  _date('s-late', 'k-hall', '300000', -3),
  _date('s-next', 'k-hall', '500000', 12),
];

class _Screen {
  _Screen(this.router);
  final GoRouter router;
  String get location => router.state.uri.path;
}

Future<_Screen> _open(
  WidgetTester tester,
  (FinanceApi, FundingApi) apis, {
  double textScale = 1.3,
  JourneyProfile? profile,
}) async {
  tester.view.physicalSize = const Size(320, 760);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  // A second plan in one test gets its own providers, not the first's.
  await tester.pumpWidget(const SizedBox.shrink());
  Widget elsewhere(GoRouterState state) =>
      Scaffold(body: Text(state.uri.path, key: const ValueKey('elsewhere')));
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
          for (final path in const [
            'costs/:costId/schedules/:scheduleId/pay',
            'costs/:costId',
            'costs/new',
            'funding',
            'budget',
          ])
            GoRoute(path: path, builder: (_, state) => elsewhere(state)),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => FinanceProvider(apis.$1)),
        ChangeNotifierProvider(create: (_) => FundingProvider(apis.$2)),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: appTextScaler(textScale)),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: profile == null
                ? child!
                : JourneyProfileScope(profile: profile, child: child!),
          ),
        ),
      ),
    ),
  );
  // The store answers off the test clock.
  for (var i = 0; i < 12; i++) {
    await tester.runAsync(pumpEventQueue);
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pumpAndSettle();
  return _Screen(router);
}

const _hero = ValueKey('money-summary-hero');

String _textsUnder(WidgetTester tester, Finder parent) => tester
    .widgetList<Text>(find.descendant(of: parent, matching: find.byType(Text)))
    .map((text) => text.data ?? text.textSpan?.toPlainText() ?? '')
    .join(' ');

/// Opens «كيف حسبناها؟» from the summary's hero (D176: a tap on the hero
/// opens it; it was the verdict's tag on the old green card).
Future<void> _openHowCounted(WidgetTester tester) async {
  await tester.tap(find.byKey(_hero));
  await tester.pumpAndSettle();
  expect(find.byType(JourneySheetBody), findsOneWidget);
}

/// The verdict as the reader gets it: the hero's words, then what it rests
/// on, which «كيف حسبناها؟» says.
Future<String> _coverText(WidgetTester tester) async {
  // The hero is the list's first child: back to the top.
  await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
  await tester.pumpAndSettle();
  final hero = find.byKey(_hero);
  expect(hero, findsOneWidget);
  final card = _textsUnder(tester, hero);
  await _openHowCounted(tester);
  final sheet = _textsUnder(tester, find.byType(JourneySheetBody));
  Navigator.of(tester.element(find.byType(JourneySheetBody))).pop();
  await tester.pumpAndSettle();
  return '$card $sheet';
}

Future<void> _scrollTo(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

void main() {
  group('«الملخص» says what is on him and whether his money covers it', () {
    // Cash 900,000 (savings 900,000 + loan 400,000 − 400,000 paid). With
    // the father's 500,000 on day 10: 600 (late, today) → 1,100 → 600
    // (day 12) → 250 (photographer, day 25) → 50 (repayment, day 60) →
    // −150 (repayment, day 120) → −950 (the mahr, undated, last).
    Future<(FinanceApi, FundingApi)> twoDips() => _plan(
      items: const [
        _hall,
        {
          'id': 'c-photo',
          'weddingPlanId': _planId,
          'name': 'التصوير',
          'allocatedAmount': '400000',
          'estimatedAmount': '500000',
        },
        {
          'id': 'c-mahr',
          'weddingPlanId': _planId,
          'name': 'المهر',
          'kind': 'MAHR',
          'allocatedAmount': '800000',
        },
      ],
      costs: [
        ..._hallCost,
        _cost(
          'k-photo',
          'c-photo',
          'المصور',
          '350000',
          cover: 'PART',
          part: '300000',
        ),
        _cost('k-mahr', 'c-mahr', 'المهر', '800000'),
      ],
      payments: _hallPaid,
      dates: [..._hallDates, _date('s-photo', 'k-photo', '350000', 25)],
      sources: [
        _source('f-save', 'SAVINGS', 'مدخراتي', '900000'),
        _source(
          'f-father',
          'FAMILY_SUPPORT',
          'أبوي',
          '500000',
          pledged: true,
          expected: 10,
        ),
        _source(
          'f-loan',
          'LOAN',
          'سلفة من خالي',
          '400000',
          repayments: [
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
        ),
      ],
    );

    testWidgets(
      'short: the whole gap, from the day it starts, as the home says',
      (tester) async {
        final apis = await tester.runAsync(twoDips);
        await _open(tester, apis!);

        // 800,000 hall + 350,000 photographer + 800,000 mahr: 1,950,000,
        // whole (D173; it read «2 مليون», a half rounded up). Changed on
        // purpose (D176, D184 (5)): the compact hero writes the figure with
        // its «ر.ي» under «عليك حتى العرس»; with no wedding day every date
        // is before it (D186).
        expect(
          tester
              .widget<Text>(find.byKey(const ValueKey('money-hero-figure')))
              .data,
          '1,950,000 ر.ي',
        );
        expect(
          find.descendant(
            of: find.byKey(_hero),
            matching: find.text('عليك حتى العرس'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(_hero),
            matching: find.textContaining('مليون'),
          ),
          findsNothing,
        );
        // The verdict beside the figure: «ينقصك» with the whole amount.
        expect(
          _textsUnder(
            tester,
            find.byKey(const ValueKey('money-hero-verdict')),
          ),
          contains('ينقصك 1,450,000'),
        );
        // MODEL R3: «أول نقص» says that day's amount, not the whole gap.
        await _scrollTo(tester, find.byKey(const ValueKey('money-line-cash')));
        expect(
          _textsUnder(tester, find.byKey(const ValueKey('money-line-cash'))),
          contains('أول نقص 250,000'),
        );
        final cover = await _coverText(tester);
        // D103: what is missing is the deepest fall, the home's shortfall,
        // said from its first day; never the first day's own amount.
        // Changed on purpose (D174-3): from the money in hand alone, the
        // father's promise apart: 900 → 600 (late) → 100 (day 12) → −250
        // (the photographer, day 25, the first day short) → −450 → −650 (the
        // repayments) → −1,450 (the mahr, undated, before the wedding). It
        // was 950,000 from the loan's day, the promise counted.
        expect(cover, contains('ينقصك 1,450,000'));
        expect(cover, contains('يبدأ'));
        expect(cover, contains('(المصور)'));
        // The verdict itself (the hero's), not the first day's amount.
        expect(
          _textsUnder(
            tester,
            find.byKey(const ValueKey('money-hero-verdict')),
          ),
          isNot(contains('250,000')),
        );
        expect(cover, contains('معك 900,000'));
        expect(cover, contains('800,000'));
        // MONEY_TERMS and the money reference say «بلا موعد» (2026-12-06).
        expect(cover, contains('عليك بلا موعد'));
        final provider = tester
            .element(find.byType(MoneyOverviewScreen))
            .read<FinanceProvider>();
        // The home's figure is the same 1,450,000.
        expect(moneyValue(provider.summary.funding?.shortfall), 1450000);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('the late date comes first, and is paid on its own page', (
      tester,
    ) async {
      final apis = await tester.runAsync(twoDips);
      final screen = await _open(tester, apis!);

      // Changed on purpose (EXPERIENCE §3.1, BUILD_PLAN B6 «overdue is a row
      // state»): no loud red card; the late date leads «ادفع قريبًا», its
      // state a colour, an icon and a word on its row.
      expect(find.byKey(const ValueKey('money-late-due')), findsNothing);
      final late = find.byKey(const ValueKey('money-due-s-late'));
      expect(late, findsOneWidget);
      expect(
        find.descendant(of: late, matching: find.textContaining('قاعة الريان')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: late, matching: find.textContaining('متأخرة منذ')),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(late).dy,
        lessThan(
          tester.getTopLeft(find.byKey(const ValueKey('money-due-s-next'))).dy,
        ),
      );

      // The whole row is the one target (EXPERIENCE §2): it opens the
      // payment filled with what the date asks.
      await tester.tap(late);
      await tester.pumpAndSettle();
      expect(
        screen.location,
        AppRouter.moneySchedulePay(_planId, 'k-hall', 's-late'),
      );
    });

    testWidgets('«كيف حسبناها؟» walks the account line by line', (
      tester,
    ) async {
      final apis = await tester.runAsync(twoDips);
      await _open(tester, apis!);

      // Changed on purpose (D176): the hero itself opens it.
      await _openHowCounted(tester);
      // His lines on their days, the father's promise among them, and the
      // undated mahr last: 7 steps.
      String step(int index) => tester
          .widget<JourneyListRow>(
            find.byKey(ValueKey('money-counted-step-$index')),
          )
          .title;
      expect(
        [for (var index = 0; index < 7; index++) step(index)],
        [
          'قاعة الريان',
          'أبوي',
          'قاعة الريان',
          'المصور',
          'سلفة من خالي',
          'سلفة من خالي',
          'المهر',
        ],
      );
      expect(find.byKey(const ValueKey('money-counted-step-7')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('what needs him, apart from paying', (tester) async {
      final apis = await tester.runAsync(twoDips);
      await _open(tester, apis!);
      final undated = find.byKey(const ValueKey('money-line-undated-k-mahr'));
      await _scrollTo(tester, undated);

      // The mahr has no date: its line asks for one.
      expect(
        find.descendant(of: undated, matching: find.text('المهر: بلا موعد')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: undated, matching: find.textContaining('800,000')),
        findsOneWidget,
      );
      // Changed on purpose (EXPERIENCE §3.1, §3.3): an item over its
      // allocation is said on its row in «البنود», not again in the summary.
      expect(find.text('بند «التصوير» فوق المخصص له'), findsNothing);
      expect(find.textContaining('«القاعة» فوق'), findsNothing);
    });

    // UX critique (m01_overview): a figure rounded («من 2.4 مليون») beside
    // one written whole. Changed on purpose (D168, D176): «دفعت X من Y» is
    // gone; the hero's columns are the prep budget's, each whole.
    testWidgets('the hero\'s columns are written whole, never rounded', (
      tester,
    ) async {
      final apis = await tester.runAsync(twoDips);
      await _open(tester, apis!);

      // Budget 3,000,000; paid 400,000 on the hall; expected 1,200,000 +
      // (350,000 + 500,000 − 300,000) = 1,750,000; free 1,250,000. The mahr
      // is outside the budget (D170).
      final columns = _textsUnder(
        tester,
        find.byKey(const ValueKey('money-hero-columns')),
      );
      expect(columns, contains('دُفع 400,000 ر.ي'));
      expect(columns, contains('متاح منها 1,250,000 ر.ي'));
      expect(columns, contains('الميزانية 3,000,000 ر.ي'));
      expect(columns, isNot(contains('مليون')));
      expect(find.byKey(const ValueKey('money-share-paid')), findsNothing);
    });

    // UX critique: every summary line that opens something carries the
    // chevron, in one slot, so the amounts stand on one edge (V11).
    testWidgets('a row that opens something shows it', (tester) async {
      final apis = await tester.runAsync(twoDips);
      await _open(tester, apis!);
      final box = find.byKey(const ValueKey('money-summary-lines'));
      await _scrollTo(tester, box);

      final rows = find.descendant(
        of: box,
        matching: find.byType(AarastPressable),
      );
      final chevrons = find.descendant(
        of: box,
        matching: find.byIcon(LucideIcons.chevronLeft),
      );
      expect(chevrons, findsWidgets);
      expect(
        tester.widgetList(chevrons).length,
        tester
            .widgetList<AarastPressable>(rows)
            .where((row) => row.onTap != null)
            .length,
      );
    });

    testWidgets('three figures on their own lines, never added together', (
      tester,
    ) async {
      final apis = await tester.runAsync(twoDips);
      await _open(tester, apis!);
      final loans = find.byKey(const ValueKey('money-line-loans'));
      await _scrollTo(tester, loans);

      // Changed on purpose (D168, EXPERIENCE §3.1): «الصورة كاملة» and
      // «المتبقي على الاتفاقات كلها» are gone; the loans are a line apart
      // from what is on him (D102).
      expect(find.byKey(const ValueKey('money-whole-left')), findsNothing);
      expect(find.byKey(const ValueKey('money-whole-picture')), findsNothing);
      expect(
        find.descendant(of: loans, matching: find.textContaining('400,000')),
        findsOneWidget,
      );

      // A row opens its tab from the top, not where the summary was.
      await tester.tap(loans);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('money-tabs')), findsOneWidget);
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('money-tabs'))).dy,
        greaterThan(0),
      );
      expect(tester.takeException(), isNull);
    });

    // The lead's parts (the mahr's rest, his agreements) when there are
    // both; one part alone would say the lead's figure twice.
    testWidgets('the lead is split only when it has two parts', (tester) async {
      final both = await tester.runAsync(twoDips);
      await _open(tester, both!);
      // Changed on purpose (D176, D184 (5)): the hero is the approved card's
      // content, and the mahr's and the agreements' parts are not in it; the
      // mahr is its own row in «البنود».
      expect(find.textContaining(facts('للمهر 800,000')), findsNothing);
      expect(find.textContaining(facts('لاتفاقاتك 1,150,000')), findsNothing);

      final hallOnly = await tester.runAsync(
        () => _plan(costs: _hallCost, payments: _hallPaid, dates: _hallDates),
      );
      await _open(tester, hallOnly!);
      expect(find.textContaining('للمهر'), findsNothing);
      expect(find.textContaining('لاتفاقاتك'), findsNothing);
    });

    // The loan is the owner's debt: «عليك» to him, «على العريس» to anyone
    // helping, as «الدفعات» says it.
    testWidgets('a loan is the owner\'s debt, said to the reader', (
      tester,
    ) async {
      final apis = await tester.runAsync(twoDips);
      await _open(tester, apis!);
      // Changed on purpose (EXPERIENCE §3.1): the loans are the summary's
      // line «سُلف تردّها», not a row of «الصورة كاملة».
      var loans = find.byKey(const ValueKey('money-line-loans'));
      await _scrollTo(tester, loans);
      expect(
        find.descendant(of: loans, matching: find.text('سُلف تردّها')),
        findsOneWidget,
      );

      final again = await tester.runAsync(twoDips);
      await _open(
        tester,
        again!,
        profile: JourneyProfile.of(
          planPersona: 'GROOM',
          readerFeminine: true,
          readerIsOwner: false,
        ),
      );
      loans = find.byKey(const ValueKey('money-line-loans'));
      await _scrollTo(tester, loans);
      expect(
        find.descendant(of: loans, matching: find.text('سُلف يردّها العريس')),
        findsOneWidget,
      );
    });

    // D103, D105: the verdict «يكفي ... ويبقى» is the money in hand alone.
    // Changed on purpose (D174, MODEL R3): so is the estimates' «if» (Z), as
    // «ينقصك» is; the promise is no part of it (it read «يبقى معك 400,000 إن
    // وصل أبوي في موعده» and «ينقصك 100,000 حتى إن وصل أبوي»).
    testWidgets('the estimates\' «if» is the money in hand\'s, as «ينقصك» is', (
      tester,
    ) async {
      // Cash 1,100,000 (1,500,000 − 400,000 paid); 800,000 due on day 12
      // leaves 300,000. أبوي's 600,000 on day 30 makes it 900,000.
      Future<(FinanceApi, FundingApi)> plan(String photo) => _plan(
        items: [
          _hall,
          {
            'id': 'c-photo',
            'weddingPlanId': _planId,
            'name': 'التصوير',
            'estimatedAmount': photo,
          },
        ],
        costs: _hallCost,
        payments: _hallPaid,
        dates: [_date('s-next', 'k-hall', '800000', 12)],
        sources: [
          _source('f-save', 'SAVINGS', 'مدخراتي', '1500000'),
          _source(
            'f-father',
            'FAMILY_SUPPORT',
            'أبوي',
            '600000',
            pledged: true,
            expected: 30,
          ),
        ],
      );
      // «من وين» keeps the «if» on its card only as a shortfall; the
      // sentence itself is always in «كيف حسبناها؟» (Rashad 2026-11-17).
      Future<String> ifLine() async {
        await tester.tap(find.text('من أين'));
        await tester.pumpAndSettle();
        final link = find.byKey(const ValueKey('money-sources-how-counted'));
        await _scrollTo(tester, link);
        tester.widget<JourneyTextAction>(link).onPressed!();
        await tester.pumpAndSettle();
        final line = tester
            .widgetList<Text>(
              find.descendant(
                of: find.byType(JourneySheetBody),
                matching: find.byType(Text),
              ),
            )
            .map((text) => text.data ?? '')
            .firstWhere((data) => data.contains('بتقديراتك'));
        Navigator.of(tester.element(find.byType(JourneySheetBody))).pop();
        await tester.pumpAndSettle();
        return line;
      }

      // The photographer at 500,000: 300,000 − 500,000 by the wedding.
      await _open(tester, (await tester.runAsync(() => plan('500000')))!);
      // The card says «يكفي»; «ويبقى 300,000» is the sentence in «كيف
      // حسبناها؟» (Rashad, 2026-11-17).
      expect(find.text('يكفي'), findsOneWidget);
      // MODEL R3 (Z): under «يكفي», the summary's own line says it too.
      final estimates = find.byKey(const ValueKey('money-line-estimates'));
      await _scrollTo(tester, estimates);
      expect(
        _textsUnder(tester, estimates),
        allOf(contains('ينقصك بالتقديرات'), contains('200,000')),
      );
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
      await tester.pumpAndSettle();
      var words = await ifLine();
      expect(words, contains('ينقصك 200,000'));
      expect(words, isNot(contains('إن وصل')));

      // At 150,000 it fits: 300,000 − 150,000.
      await _open(tester, (await tester.runAsync(() => plan('150000')))!);
      words = await ifLine();
      expect(words, contains('يبقى معك 150,000'));
      expect(words, isNot(contains('إن وصل')));
    });

    // RA-BE-115: the money in hand covers everything, so no «ينقصك» is
    // raised for a promised loan whose repayment is set before it arrives.
    testWidgets('no shortfall beside a verdict that the money covers it', (
      tester,
    ) async {
      final summary = await tester.runAsync(() async {
        final apis = await _plan(
          costs: [_cost('k-hall', 'c-hall', 'قاعة الريان', '900')],
          dates: [_date('s-hall', 'k-hall', '900', 20)],
          sources: [
            _source('f-save', 'SAVINGS', 'مدخراتي', '1000'),
            _source(
              'f-loan',
              'LOAN',
              'سلفة من خالي',
              '300',
              pledged: true,
              expected: 30,
              repayments: [
                {
                  'id': 'r-early',
                  'amount': '300',
                  'dueDate': _day(25),
                  'status': 'PLANNED',
                },
              ],
            ),
          ],
        );
        return apis.$1.getMoneySummary(_planId);
      });
      expect(summary!.coverage?.verdict, MoneyCoverageVerdict.covered);
      expect(
        summary.warnings.where((w) => w.type == 'FUNDING_SHORTFALL'),
        isEmpty,
      );
      expect(summary.funding?.shortfall, isNull);
    });

    testWidgets('covered only if the promise arrives on its day', (
      tester,
    ) async {
      // Cash 500,000 (900,000 in, 400,000 paid on the hall): 200 (late,
      // today) → 700 (father, day 10) → 200 (day 12). Without the father:
      // −300,000 on day 12.
      final apis = await tester.runAsync(
        () => _plan(
          costs: _hallCost,
          payments: _hallPaid,
          dates: _hallDates,
          sources: [
            _source('f-save', 'SAVINGS', 'مدخراتي', '900000'),
            _source(
              'f-father',
              'FAMILY_SUPPORT',
              'أبوي',
              '500000',
              pledged: true,
              expected: 10,
            ),
          ],
        ),
      );
      await _open(tester, apis!);

      final cover = await _coverText(tester);
      // The hero's verdict, then the sheet's sentence.
      expect(cover, contains('يكفي إن وصل الموعود'));
      expect(cover, contains('يكفي إن وصل موعود أبوي'));
      expect(cover, contains('بدونه ينقصك 300,000'));
      expect(cover, contains('(قاعة الريان)'));
      // EXPERIENCE §3.1: the condition is its own line, by name.
      final pledges = find.byKey(const ValueKey('money-line-pledges'));
      await _scrollTo(tester, pledges);
      expect(
        _textsUnder(tester, pledges),
        allOf(contains('يكفي مع الموعود'), contains('إن وصل موعود أبوي')),
      );
    });

    testWidgets('covered: what is left after every date', (tester) async {
      final apis = await tester.runAsync(
        () => _plan(
          costs: _hallCost,
          payments: _hallPaid,
          dates: _hallDates,
          sources: [_source('f-save', 'SAVINGS', 'مدخراتي', '2000000')],
        ),
      );
      await _open(tester, apis!);

      final cover = await _coverText(tester);
      // «معك» 1,600,000 (2,000,000 in, 400,000 paid), less 300,000 and
      // 500,000.
      expect(cover, contains('معك 1,600,000\u{00a0}ر.ي'));
      expect(cover, contains('يكفي دفعاتك في مواعيدها'));
      expect(cover, contains('ويبقى 800,000'));
      expect(cover, contains('يكفي'));
      // Changed on purpose (EXPERIENCE §3.1): the late date is a row state.
      expect(find.byKey(const ValueKey('money-due-s-late')), findsOneWidget);
    });

    testWidgets('nothing left on him', (tester) async {
      final apis = await tester.runAsync(
        () => _plan(
          costs: [
            {..._hallCost.single, 'paidAmount': '1200000', 'status': 'PAID'},
          ],
          payments: [
            {..._hallPaid.single, 'amount': '1200000'},
          ],
          sources: [_source('f-save', 'SAVINGS', 'مدخراتي', '1500000')],
        ),
      );
      await _open(tester, apis!);

      // D163: «لا شيء عليك» stands in the hero's figure.
      expect(
        find.descendant(
          of: find.byKey(_hero),
          matching: find.text('لا شيء عليك'),
        ),
        findsOneWidget,
      );
      expect(await _coverText(tester), contains('لا شيء عليك، ومعك 300,000'));
      expect(find.byKey(const ValueKey('money-due-s-late')), findsNothing);
      expect(find.byKey(const ValueKey('money-coming-dues')), findsNothing);
    });

    testWidgets('first days: the steps, and no claim about cover', (
      tester,
    ) async {
      final apis = await tester.runAsync(() => _plan(budget: null));
      final screen = await _open(tester, apis!);
      // An empty plan opens on «البنود»; the summary is one tap away.
      await tester.tap(find.byKey(const ValueKey('journey-tab-0')));
      await tester.pumpAndSettle();

      // No verdict: nothing is on him yet, so the hero claims nothing.
      expect(find.byKey(const ValueKey('money-hero-verdict')), findsNothing);
      await _scrollTo(tester, find.byKey(const ValueKey('money-first-steps')));
      expect(find.byKey(const ValueKey('money-first-steps')), findsOneWidget);
      // Changed on purpose (D176): the old card's «هل يكفي مالك؟» tag is
      // gone; with no budget the summary's line opens the budget (J4).
      final noBudget = find.byKey(const ValueKey('money-line-no-budget'));
      await _scrollTo(tester, noBudget);
      await tester.tap(noBudget);
      await tester.pumpAndSettle();
      expect(screen.location, AppRouter.moneyBudget(_planId));
    });

    // Changed on purpose (EXPERIENCE §3.1 item 4): «يحتاج انتباهك» and its
    // «الكل» are gone; each line shows when it has something to say, and an
    // item over its allocation is said in «البنود».
    testWidgets('each thing to see is its own line', (
      tester,
    ) async {
      // No budget; the father's promise is late; two items over their
      // share; the mahr has no date.
      final apis = await tester.runAsync(
        () => _plan(
          budget: null,
          items: const [
            {
              'id': 'c-a',
              'weddingPlanId': _planId,
              'name': 'الكوشة',
              'allocatedAmount': '100000',
            },
            {
              'id': 'c-b',
              'weddingPlanId': _planId,
              'name': 'الفستان',
              'allocatedAmount': '100000',
            },
            {
              'id': 'c-mahr',
              'weddingPlanId': _planId,
              'name': 'المهر',
              'kind': 'MAHR',
            },
          ],
          costs: [
            _cost('k-a', 'c-a', 'الكوشة', '200000'),
            _cost('k-b', 'c-b', 'الفستان', '300000'),
            _cost('k-mahr', 'c-mahr', 'المهر', '800000'),
          ],
          dates: [
            _date('s-a', 'k-a', '200000', 5),
            _date('s-b', 'k-b', '300000', 9),
          ],
          sources: [
            _source('f-save', 'SAVINGS', 'مدخراتي', '100000'),
            _source(
              'f-father',
              'FAMILY_SUPPORT',
              'أبوي',
              '500000',
              pledged: true,
              expected: -4,
            ),
          ],
        ),
      );
      await _open(tester, apis!);
      final box = find.byKey(const ValueKey('money-summary-lines'));
      await _scrollTo(tester, box);

      for (final key in const [
        'money-line-pledge-f-father',
        'money-line-undated-k-mahr',
        'money-line-no-budget',
      ]) {
        final line = find.byKey(ValueKey(key));
        await _scrollTo(tester, line);
        expect(line, findsOneWidget, reason: key);
      }
      expect(find.textContaining('فوق المخصص له'), findsNothing);
      expect(find.text('الكل (5)'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('«أخفِ المبالغ» hides every figure on the summary', (
      tester,
    ) async {
      final apis = await tester.runAsync(twoDips);
      await _open(tester, apis!);
      final provider = tester
          .element(find.byType(MoneyOverviewScreen))
          .read<FinanceProvider>();
      provider.toggleAmountsVisibility();
      await tester.pumpAndSettle();

      // Changed on purpose (EXPERIENCE §4): the mark is «•••••••».
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('money-hero-figure')))
            .data,
        '•••••••',
      );
      expect(find.textContaining('950,000'), findsNothing);
      expect(find.textContaining('300,000'), findsNothing);
      expect(find.textContaining('1,450,000'), findsNothing);
      // Q10, D184 (1): the verdict keeps its word.
      expect(
        _textsUnder(tester, find.byKey(const ValueKey('money-hero-verdict'))),
        contains('ينقصك'),
      );
    });

    // RA-MO-320: every line of the sheet was rounded to a tenth of a million,
    // so 2.6 million less 1,250,000 read «−1.3 مليون، يبقى 1.4 مليون». A line
    // is one record (written whole), a balance and the verdict's figures are
    // sums (shortened only when nothing is lost): the lines add up on screen.
    testWidgets('«كيف حسبناها؟» writes lines whole and balances sum-safe', (
      tester,
    ) async {
      final apis = await tester.runAsync(
        () => _plan(
          costs: [_cost('k-a', 'c-hall', 'قاعة الريان', '1250000')],
          dates: [_date('s-a', 'k-a', '1250000', 5)],
          sources: [_source('f-save', 'SAVINGS', 'مدخراتي', '2600000')],
        ),
      );
      await _open(tester, apis!);

      await _openHowCounted(tester);

      final sheet = find.byType(JourneySheetBody);
      String textOf(Finder under) => tester
          .widgetList<Text>(
            find.descendant(of: under, matching: find.byType(Text)),
          )
          .map((text) => text.data ?? text.textSpan?.toPlainText() ?? '')
          .join('\n');
      final step = find.byKey(const ValueKey('money-counted-step-0'));
      final line = textOf(step);
      expect(line, contains('−1,250,000'));
      expect(line, contains('يبقى 1,350,000'));
      // The sheet never says the tenth of a million the lines do not add to.
      final all = textOf(sheet);
      expect(all, isNot(contains('1.3')));
      expect(all, isNot(contains('1.4')));
      expect(all, contains('ويبقى 1,350,000'));
      expect(tester.takeException(), isNull);
    });
  });
}
