import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/utils/app_clock.dart';
import 'package:aarast_mobile/features/finance/data/finance_api.dart';
import 'package:aarast_mobile/core/routing/app_router.dart';
import 'package:aarast_mobile/features/finance/screens/budget_category_details_screen.dart';
import 'package:aarast_mobile/features/finance/screens/money_budget_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:aarast_mobile/features/finance/data/funding_api.dart';
import 'package:aarast_mobile/features/finance/models/budget_category.dart';
import 'package:aarast_mobile/features/finance/models/funding_source.dart';
import 'package:aarast_mobile/features/finance/models/money_share_text.dart';
import 'package:aarast_mobile/features/finance/models/money_summary.dart';
import 'package:aarast_mobile/features/finance/models/wedding_cost.dart';
import 'package:aarast_mobile/features/finance/providers/finance_provider.dart';
import 'package:aarast_mobile/features/finance/providers/funding_provider.dart';
import 'package:aarast_mobile/features/finance/screens/money_overview_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import '../../support/app_text_scale.dart';

// D114 on the money tab, with the owner's own plan (2026-11-14): budget 7
// million, mahr 2 million of which 500 thousand handed over, nothing else
// agreed. In both modes he agreed 2 million, paid 500 thousand and owes 1.5
// million; the budget has 7 million left with the mahr on its own, 5 with
// the mahr inside it. The server's figures for each mode, as it sends them.

/// [estimateLeft]: what the wedding's items are still expected to cost
/// beyond the agreements (D105); the budget's free part by the estimates
/// (`expected.budgetLeft`) is then less than by the agreements alone.
MoneySummary ownerPlan({required bool inside, int estimateLeft = 0}) {
  final dueDay = appNow().add(const Duration(days: 30));
  final budgetLeft = (inside ? 5000000 : 7000000) - estimateLeft;
  return MoneySummary(
    planId: 'plan-1',
    currency: 'YER',
    budget: MoneyBudgetSummary(
      total: '7000000',
      includesMahr: inside,
      unallocated: inside ? '5000000' : '7000000',
      confirmedCost: inside ? '2000000' : '0',
      paid: inside ? '500000' : '0',
      paidByOwner: inside ? '500000' : '0',
      outstanding: inside ? '1500000' : '0',
      // The mahr is never an agreement with a provider.
      count: 0,
      remaining: inside ? '5000000' : '7000000',
    ),
    costs: const MoneyCostsSummary(
      total: '2000000',
      paid: '500000',
      paidByOwner: '500000',
      outstanding: '1500000',
      count: 1,
    ),
    categories: const [
      MoneyCategorySummary(
        categoryId: 'mahr',
        name: 'المهر',
        confirmedCost: '2000000',
        paid: '500000',
        outstanding: '1500000',
        isMahr: true,
        costsCount: 1,
      ),
      MoneyCategorySummary(categoryId: 'hall', name: 'القاعة'),
    ],
    mahr: const MoneyMahrSummary(
      side: MahrSide.pays,
      total: '2000000',
      settled: '500000',
      remaining: '1500000',
    ),
    expected: MoneyExpected(
      wedding: estimateLeft == 0
          ? const MoneyExpectedTotals(unknownCount: 1)
          : MoneyExpectedTotals(
              estimateLeft: '$estimateLeft',
              expected: '$estimateLeft',
            ),
      mahr: const MoneyExpectedTotals(agreed: '2000000', expected: '2000000'),
      total: '${2000000 + estimateLeft}',
      budgetLeft: '$budgetLeft',
    ),
    outstanding: const MoneyOutstanding(
      total: '1500000',
      owner: '1500000',
      ownerMahr: '1500000',
    ),
    obligations: [
      MoneyObligation(
        kind: MoneyObligationKind.due,
        id: 'mahr-rest',
        weddingCostId: 'mahr-cost',
        title: 'المهر',
        amount: '1500000',
        scheduledAmount: '1500000',
        dueDate: DateTime(dueDay.year, dueDay.month, dueDay.day),
        mahr: true,
      ),
    ],
    permissions: const MoneyPermissions(
      canViewMoney: true,
      canManageMoney: true,
    ),
    funding: const MoneyFundingSummary(),
  );
}

class _Api extends FinanceApi {
  _Api(this.inside, [this.estimateLeft = 0])
    : super(ApiClient(tokenProvider: () async => null));

  final bool inside;
  final int estimateLeft;

  @override
  Future<MoneySummary> getMoneySummary(String planId) async =>
      ownerPlan(inside: inside, estimateLeft: estimateLeft);

  @override
  Future<List<BudgetCategory>> getBudgetCategories(String planId) async => [
    BudgetCategory.fromJson({
      'id': 'mahr',
      'weddingPlanId': planId,
      'name': 'المهر',
      'kind': 'MAHR',
    }),
    BudgetCategory(id: 'hall', weddingPlanId: planId, name: 'القاعة'),
  ];

  @override
  Future<FinancePage<WeddingCost>> getCosts(
    String planId, {
    int page = 1,
    int limit = 30,
    String? status,
    String? categoryId,
    String? search,
    String? payer,
  }) async {
    final items = [
      WeddingCost.fromJson({
        'id': 'mahr-cost',
        'weddingPlanId': planId,
        'budgetCategoryId': 'mahr',
        'title': 'المهر',
        'totalAmount': '2000000',
        'paidAmount': '500000',
        'remainingAmount': '1500000',
        'status': 'OPEN',
        'payer': 'GROOM',
      }),
    ];
    return FinancePage(
      items: items,
      page: 1,
      pageSize: 30,
      total: items.length,
      totalPages: 1,
    );
  }

  @override
  Future<FinancePage<CostPayment>> getPlanPayments(
    String planId, {
    int page = 1,
    int limit = 30,
  }) async => const FinancePage(
    items: [],
    page: 1,
    pageSize: 30,
    total: 0,
    totalPages: 1,
  );

  @override
  Future<List<PaymentSchedule>> getDuePaymentSchedules(String planId) async =>
      const [];
}

/// Keeps what a budget save sent, and answers with the plan in its new mode.
class _SavingApi extends _Api {
  _SavingApi(super.inside);

  final sent = <bool?>[];

  @override
  Future<MoneyBudgetReplaceResult> replaceMoneyBudget({
    required String planId,
    required String? totalBudget,
    required String currency,
    required List<({String? id, String name, String? allocatedAmount})>
    categories,
    String? expectedBudgetVersion,
    bool? budgetIncludesMahr,
  }) async {
    sent.add(budgetIncludesMahr);
    return MoneyBudgetReplaceResult(
      summary: ownerPlan(inside: budgetIncludesMahr ?? inside),
      categories: [
        BudgetCategory(id: 'hall', weddingPlanId: planId, name: 'القاعة'),
      ],
      idMap: const {},
    );
  }
}

class _FundingApi extends FundingApi {
  _FundingApi() : super(ApiClient(tokenProvider: () async => null));

  @override
  Future<List<FundingSource>> getFundingSources(String weddingPlanId) async =>
      const [];
}

Future<void> _pump(
  WidgetTester tester, {
  required bool inside,
  double width = 390,
  int estimateLeft = 0,
}) async {
  tester.view.physicalSize = Size(width, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<FinanceProvider>(
          create: (_) => FinanceProvider(_Api(inside, estimateLeft)),
        ),
        ChangeNotifierProvider<FundingProvider>(
          create: (_) => FundingProvider(_FundingApi()),
        ),
      ],
      child: const MaterialApp(
        home: JourneyProfileScope(
          profile: JourneyProfile.groom,
          child: MoneyOverviewScreen(
            weddingPlanId: 'plan-1',
            personaCode: 'GROOM',
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final hero = find.byKey(const ValueKey('money-share-hero'));
  // The card read in order: since 2026-11-17 a figure's label and its figure
  // are two texts on one line, so «الميزانية 7» is read across them.
  Finder inHero(WidgetTester tester, String text) {
    final texts = tester
        .widgetList<Text>(
          find.descendant(of: hero, matching: find.byType(Text)),
        )
        .map((t) => (t.data ?? '').replaceAll(' ', ' '))
        .join(' ');
    return texts.contains(text)
        ? find.byKey(const ValueKey('money-share-hero'))
        : find.byKey(const ValueKey('__absent__'));
  }

  // Changed on purpose (Rashad 2026-11-17): the budget's four figures moved
  // from the green card to «الصورة كاملة», on paper.
  Finder inBudget(WidgetTester tester, String text) {
    final box = find.byKey(const ValueKey('money-whole-budget'));
    final texts = tester
        .widgetList<Text>(find.descendant(of: box, matching: find.byType(Text)))
        .map((t) => (t.data ?? '').replaceAll(' ', ' '))
        .join(' ');
    return texts.contains(text)
        ? box
        : find.byKey(const ValueKey('__absent__'));
  }

  // Audit 2026-11-29 (MONEY-04): «متاح منها» is what is left of the budget
  // by the current estimates (MONEY_TERMS `expected.budgetLeft`), as the
  // items tab and the home say it. The summary said 7 million free of a
  // budget whose items are still expected to take 3 million of it.
  testWidgets('the budget\'s free part counts the estimates still open', (
    tester,
  ) async {
    await _pump(tester, inside: false, estimateLeft: 3000000);

    expect(inBudget(tester, 'متاح منها 4'), findsOneWidget);
    expect(inBudget(tester, 'متاح منها 7'), findsNothing);
  });

  group('the top card reads complete', () {
    testWidgets('inside: what is on him, then the budget with the mahr in '
        'it', (tester) async {
      await _pump(tester, inside: true);

      expect(inHero(tester, 'المتبقي عليك'), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('money-share-figure')))
            .data,
        startsWith('1.5'),
      );
      expect(inBudget(tester, 'الميزانية 7'), findsOneWidget);
      // Changed on purpose (UX critique): «المتبقي» is what is left to pay;
      // what of the budget is not set against yet is «متاح منها».
      expect(inBudget(tester, 'متاح منها 5'), findsOneWidget);
      expect(inBudget(tester, 'المتبقي منها'), findsNothing);
      expect(inBudget(tester, 'باقي منها'), findsNothing);
      // «منها المهر» is the note under «اتفقت على»'s figure.
      // D136: the digits lead, «2 مليون», right after «على» too.
      expect(inBudget(tester, 'اتفقت على 2 مليون'), findsOneWidget);
      expect(inBudget(tester, 'منها المهر 2 مليون'), findsOneWidget);
      expect(inBudget(tester, 'دفعت 500'), findsOneWidget);
      expect(inBudget(tester, 'برّا الميزانية'), findsNothing);
      expect(inBudget(tester, 'خارج الميزانية'), findsNothing);
      // No figure that is all mahr is called the wedding's.
      expect(inHero(tester, 'العرس'), findsNothing);
      expect(inBudget(tester, 'العرس'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('on its own: the budget untouched, the mahr its own line', (
      tester,
    ) async {
      await _pump(tester, inside: false);

      expect(inHero(tester, 'المتبقي عليك'), findsOneWidget);
      expect(inBudget(tester, 'الميزانية 7'), findsOneWidget);
      expect(inBudget(tester, 'متاح منها 7'), findsOneWidget);
      expect(inBudget(tester, 'اتفقت على 2 مليون'), findsOneWidget);
      expect(inBudget(tester, 'منها المهر'), findsNothing);
      // The mahr's line says where it is counted; what is left of it is
      // the green card's «باقي المهر», said once.
      final line = find.byKey(const ValueKey('money-share-mahr-line'));
      expect(line, findsOneWidget);
      final words = tester.widget<Text>(line).data!;
      expect(words, contains('خارج الميزانية'));
      // All that is left on him is the mahr here: «كله للمهر».
      expect(inHero(tester, 'كله للمهر'), findsOneWidget);
      expect(inHero(tester, 'العرس'), findsNothing);
    });

    testWidgets('320 wide at text scale 1.3, both modes', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = appTextScaler(
        1.3,
      ).scale(1);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final inside in [true, false]) {
        await _pump(tester, inside: inside, width: 320);
        expect(tester.takeException(), isNull, reason: 'inside: $inside');
      }
    });
  });

  testWidgets('«سجّل أول اتفاق» waits for a provider: the mahr is not one', (
    tester,
  ) async {
    await _pump(tester, inside: false);

    final step = find.byKey(const ValueKey('money-first-step-2'));
    expect(step, findsOneWidget);
    expect(find.descendant(of: step, matching: find.text('تم')), findsNothing);
  });

  testWidgets('the rows under it never call the mahr the wedding\'s', (
    tester,
  ) async {
    await _pump(tester, inside: false);

    expect(find.text('الدفعات القادمة'), findsOneWidget);
    expect(find.text('دفعات العرس القادمة'), findsNothing);
    // Changed on purpose (Rashad 2026-11-17): all of it is on him, so
    // «المتبقي على الاتفاقات كلها» would be the green card's figure again; and
    // with no estimate the cost is «اتفقت على» in the budget box.
    expect(find.text('المتبقي على الاتفاقات كلها'), findsNothing);
    expect(find.text('باقي على العرس كله'), findsNothing);
    expect(find.text('التكلفة المتوقعة'), findsNothing);
    expect(find.text('تكلفة العرس المسجّلة'), findsNothing);
    // What is there instead: the cost is «اتفقت على» in the budget box.
    expect(inBudget(tester, 'اتفقت على 2 مليون'), findsOneWidget);
  });

  group('«البنود» follows the mode', () {
    Future<void> openItems(WidgetTester tester, {required bool inside}) async {
      await _pump(tester, inside: inside);
      await tester.tap(find.text('البنود'));
      await tester.pumpAndSettle();
    }

    testWidgets('inside: the box holds the mahr, its section says so', (
      tester,
    ) async {
      await openItems(tester, inside: true);

      final box = find.byKey(const ValueKey('money-items-budget'));
      expect(
        find.descendant(of: box, matching: find.text('الميزانية، فيها المهر')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: box,
          matching: find.textContaining('المهر 2 مليون'),
        ),
        findsWidgets,
      );
      final status = tester
          .widget<Text>(find.byKey(const ValueKey('money-items-budget-status')))
          .data!;
      expect(status, contains('المهر 2 مليون'));
      expect(status, contains('متاح منها 5'));
      expect(find.text('من الميزانية'), findsOneWidget);
      expect(find.text('خارج الميزانية'), findsNothing);
      // Changed on purpose (Rashad 2026-11-17): the recorded-cost card that
      // said «والمهر 2 …» again is gone; the box and the section say it.
      expect(find.textContaining('وهو خارج الميزانية'), findsNothing);
      expect(find.textContaining('والمهر 2 مليون'), findsNothing);
      expect(find.textContaining('والمهر 2 مليون'), findsNothing);
    });

    testWidgets('on its own: as before', (tester) async {
      await openItems(tester, inside: false);

      expect(find.text('ميزانية العرس'), findsOneWidget);
      // The mahr's section says where it is counted, once.
      expect(find.text('خارج الميزانية'), findsOneWidget);
      expect(find.textContaining('وهو خارج الميزانية'), findsNothing);
    });
  });

  group('w19 «توزيع الميزانية»', () {
    Future<_SavingApi> pumpBudget(
      WidgetTester tester, {
      required bool inside,
      JourneyProfile profile = JourneyProfile.groom,
    }) async {
      tester.view.physicalSize = const Size(390, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final api = _SavingApi(inside);
      final router = GoRouter(
        initialLocation: '/budget',
        routes: [
          GoRoute(
            path: '/budget',
            builder: (_, _) => const MoneyBudgetScreen(weddingPlanId: 'plan-1'),
          ),
          GoRoute(
            path: AppRouter.money('plan-1'),
            builder: (_, _) => const Scaffold(body: Text('المال')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider<FinanceProvider>(
          create: (_) => FinanceProvider(api),
          child: MaterialApp.router(
            routerConfig: router,
            builder: (context, child) =>
                JourneyProfileScope(profile: profile, child: child!),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return api;
    }

    testWidgets('inside: the head says so, the reserve is after the mahr', (
      tester,
    ) async {
      await pumpBudget(tester, inside: true);

      expect(find.textContaining('فيها المهر'), findsWidgets);
      expect(find.textContaining('المهر وحده'), findsNothing);
      // 7 million less the 2 million mahr: 5 million to give the items.
      final box = find.byKey(const ValueKey('money-budget-reserve'));
      expect(
        find.descendant(of: box, matching: find.textContaining('5')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('money-budget-mahr-note')), findsOne);
    });

    testWidgets('the sheet asks, in his numbers, and the save sends it', (
      tester,
    ) async {
      final api = await pumpBudget(tester, inside: false);

      await tester.tap(find.byKey(const ValueKey('money-budget-reserve')));
      await tester.pumpAndSettle();
      expect(find.text('المهر وحده، خارج الميزانية'), findsNothing);
      expect(find.text('المهر من الميزانية؟'), findsOneWidget);
      expect(
        find.text('من الميزانية 7 ملايين: 2 مليون للمهر، و5 ملايين للعرس'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('mahr-budget-inside')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('money-budget-total-done')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('money-budget-save')));
      await tester.pumpAndSettle();

      expect(api.sent, [true]);
    });

    // The keyboard up on a 320 phone hides the choice under the budget:
    // the first «تم» brings it into view, the next closes the sheet.
    testWidgets('the keyboard up: the first «تم» shows the choice', (
      tester,
    ) async {
      await pumpBudget(tester, inside: false);
      tester.view.physicalSize = const Size(320, 700);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('money-budget-reserve')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('money-budget-total')),
        '8000000',
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();

      final choice = find.byKey(const ValueKey('mahr-budget-choice'));
      bool shown() {
        if (choice.evaluate().isEmpty) return false;
        final rect = tester.getRect(choice);
        final view = tester.getRect(
          find.ancestor(of: choice, matching: find.byType(Scrollable)).first,
        );
        return rect.top >= view.top - 0.5 &&
            rect.bottom <= view.bottom + 0.5 &&
            rect.bottom <= 700 - tester.view.viewInsets.bottom;
      }

      expect(shown(), isFalse, reason: 'the keyboard hides it');
      final done = find.byKey(const ValueKey('money-budget-total-done'));
      await tester.tap(done);
      await tester.pumpAndSettle();
      expect(done, findsOneWidget);
      // The press closes the keyboard, and the system takes its space back
      // (the test's own inset stays until it is reset). Changed on purpose:
      // this used to ask for the whole choice above a keyboard still up,
      // which held only while the choice was short enough; with the line
      // that says why the press did not close the sheet it is not.
      expect(tester.testTextInput.isVisible, isFalse);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(shown(), isTrue);
      expect(
        find.byKey(const ValueKey('mahr-budget-choice-prompt')),
        findsOneWidget,
        reason: 'a press that did not close the sheet says why',
      );

      await tester.tap(done);
      await tester.pumpAndSettle();
      expect(done, findsNothing);
    });

    // From the review of this branch: «تم» was spent on showing the
    // choice even when the total was not touched, and nothing said so.
    testWidgets('the total as it was: «تم» closes at the first press', (
      tester,
    ) async {
      await pumpBudget(tester, inside: false);
      tester.view.physicalSize = const Size(320, 700);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('money-budget-reserve')));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();

      final done = find.byKey(const ValueKey('money-budget-total-done'));
      await tester.tap(done);
      await tester.pumpAndSettle();
      expect(done, findsNothing);
    });

    testWidgets('an untouched answer is not sent', (tester) async {
      final api = await pumpBudget(tester, inside: false);

      await tester.tap(find.byKey(const ValueKey('money-budget-save')));
      await tester.pumpAndSettle();
      expect(api.sent, [null]);
    });

    testWidgets('a bride\'s plan is never asked', (tester) async {
      await pumpBudget(tester, inside: false, profile: JourneyProfile.bride);

      await tester.tap(find.byKey(const ValueKey('money-budget-reserve')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('mahr-budget-choice')), findsNothing);
    });

    // From the review of this branch: the server lets only a plan that
    // pays the mahr count it in its budget, and a plan that names neither
    // a groom nor a bride pays none. It was asked all the same (anything
    // that is not a bride's was taken for a groom's), the server refused
    // the answer, and the whole budget save was lost with it.
    testWidgets('a plan that names no groom is not asked', (tester) async {
      await pumpBudget(
        tester,
        inside: false,
        profile: JourneyProfile.of(planPersona: null, readerFeminine: false),
      );

      await tester.tap(find.byKey(const ValueKey('money-budget-reserve')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('mahr-budget-choice')), findsNothing);
    });

    test('only a groom\'s plan pays the mahr', () {
      expect(JourneyProfile.groom.paysMahr, isTrue);
      expect(JourneyProfile.bride.paysMahr, isFalse);
      expect(JourneyProfile.fromPersona('GROOM').paysMahr, isTrue);
      expect(JourneyProfile.fromPersona(' groom ').paysMahr, isTrue);
      expect(JourneyProfile.fromPersona(null).paysMahr, isFalse);
      expect(JourneyProfile.fromPersona('BRIDE').paysMahr, isFalse);
      expect(
        JourneyProfile.of(planPersona: 'GROOM', readerFeminine: true).paysMahr,
        isTrue,
      );
      // The same plan read by someone else is still the groom's.
      expect(JourneyProfile.groom.readBy(feminine: true).paysMahr, isTrue);
    });
  });

  group('the shared summary follows the mode', () {
    test('inside: the mahr in the agreed, and what is left of the budget', () {
      final text = moneyShareText(
        ownerPlan(inside: true),
        planTitle: 'عرس محمد',
        hideAmounts: false,
      );
      expect(text, contains('• الميزانية: 7\u00a0ملايين\u00a0ر.ي، فيها المهر'));
      expect(text, contains('• المتبقي من الميزانية: 5\u00a0ملايين\u00a0ر.ي'));
      expect(
        text,
        contains('• المهر (من الميزانية): 2\u{00a0}مليون\u{00a0}ر.ي'),
      );
      // Two millions are a word, never «2» beside a plural (D129).
      expect(
        text,
        isNot(contains('• المهر (من الميزانية): 2\u00a0ملايين\u00a0ر.ي')),
      );
      expect(text, isNot(contains('خارج الميزانية')));
    });

    test('on its own: the mahr outside, the budget untouched', () {
      final text = moneyShareText(
        ownerPlan(inside: false),
        planTitle: 'عرس محمد',
        hideAmounts: false,
      );
      expect(text, contains('• الميزانية: 7\u00a0ملايين\u00a0ر.ي'));
      expect(text, isNot(contains('فيها المهر')));
      expect(text, contains('• المتبقي من الميزانية: 7\u00a0ملايين\u00a0ر.ي'));
      expect(
        text,
        contains('• المهر (خارج الميزانية): 2\u{00a0}مليون\u{00a0}ر.ي'),
      );
      expect(
        text,
        isNot(contains('• المهر (خارج الميزانية): 2\u00a0ملايين\u00a0ر.ي')),
      );
    });
  });

  // The mahr item's own page said «خارج الميزانية» whatever the plan chose.
  group('the mahr item\'s page says where the mahr is counted', () {
    Future<void> openMahrItem(WidgetTester tester, {required bool inside}) {
      tester.view.physicalSize = const Size(390, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      return tester.pumpWidget(
        ChangeNotifierProvider<FinanceProvider>(
          create: (_) => FinanceProvider(_Api(inside)),
          child: const MaterialApp(
            home: JourneyProfileScope(
              profile: JourneyProfile.groom,
              child: BudgetCategoryDetailsScreen(
                weddingPlanId: 'plan-1',
                categoryId: 'mahr',
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('inside the budget', (tester) async {
      await openMahrItem(tester, inside: true);
      await tester.pumpAndSettle();

      expect(find.text('من الميزانية'), findsOneWidget);
      expect(find.text('خارج الميزانية'), findsNothing);
    });

    testWidgets('on its own', (tester) async {
      await openMahrItem(tester, inside: false);
      await tester.pumpAndSettle();

      expect(find.text('خارج الميزانية'), findsOneWidget);
      expect(find.text('من الميزانية'), findsNothing);
    });
  });
}
