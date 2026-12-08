import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/offline/local_database_json.dart';
import 'package:aarast_mobile/core/offline/offline_sync_service.dart';
import 'package:aarast_mobile/core/offline/offline_tables.dart';
import 'package:aarast_mobile/core/routing/app_router.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/core/utils/plan_day.dart';
import 'package:aarast_mobile/features/finance/data/finance_api.dart';
import 'package:aarast_mobile/features/finance/data/finance_local_data_source.dart';
import 'package:aarast_mobile/features/finance/data/funding_api.dart';
import 'package:aarast_mobile/features/finance/models/funding_source.dart';
import 'package:aarast_mobile/features/finance/models/wedding_cost.dart';
import 'package:aarast_mobile/features/finance/providers/finance_provider.dart';
import 'package:aarast_mobile/features/finance/providers/funding_provider.dart';
import 'package:aarast_mobile/features/finance/screens/money_overview_screen.dart';
import 'package:aarast_mobile/features/finance/widgets/funding_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/screen_reader.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../support/app_route_table.dart';
import '../../support/app_text_scale.dart';
import '../../support/facts.dart';

// c05 «من وين» (D103, D104, D108) on a plan kept on the phone: what he holds
// and how, against what is on him; what reached him, what is promised and
// whether it arrived; the family person by person; the loans.

const _planId = 'guest-plan-sources-tab';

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

/// In: savings 900,000; the father's support 500,000 (recorded as «أبوي»,
/// no contributor named); a loan of 400,000 (200,000 paid back, 200,000 in
/// 60 days). Promised: the father 300,000 in 10 days; the uncle's gift
/// 200,000 with no day. Out of his own money: 400,000 on the hall. The
/// photographer (350,000) is the father's, 100,000 of it paid.
/// «معك» = 1,800,000 − 400,000 − 200,000 = 1,200,000.
Future<(FinanceProvider, FundingProvider)> _plan({
  String persona = 'GROOM',
  bool withSuspect = false,
  // 100,000 paid on a band's agreement cancelled since, not taken back.
  bool cancelledPaid = false,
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
    ],
  );
  Future<void> put(String table, Map<String, dynamic> json) => database
      .saveCachedItem(table: table, json: {...json, 'weddingPlanId': _planId});
  await put(OfflineTables.cachedCosts, {
    'id': 'k-hall',
    'budgetCategoryId': 'c-hall',
    'title': 'قاعة الريان',
    'totalAmount': '1200000',
    'paidAmount': '400000',
    'status': 'PARTIALLY_PAID',
    'entryKind': 'AGREEMENT',
    'estimateCover': 'WHOLE',
  });
  await put(OfflineTables.cachedCosts, {
    'id': 'k-photo',
    'budgetCategoryId': 'c-photo',
    'title': 'المصور',
    'totalAmount': '350000',
    'paidAmount': '100000',
    'status': 'PARTIALLY_PAID',
    'entryKind': 'AGREEMENT',
    'estimateCover': 'WHOLE',
    'payer': 'FAMILY',
    'payerName': 'أبوي',
  });
  if (cancelledPaid) {
    await put(OfflineTables.cachedCosts, {
      'id': 'k-band',
      'budgetCategoryId': 'c-hall',
      'title': 'الفرقة',
      'totalAmount': '300000',
      'paidAmount': '100000',
      'status': 'CANCELLED',
      'entryKind': 'AGREEMENT',
      'estimateCover': 'PART',
    });
  }
  for (final (id, costId, amount) in [
    ('p-hall', 'k-hall', '400000'),
    ('p-photo', 'k-photo', '100000'),
    if (cancelledPaid) ('p-band', 'k-band', '100000'),
  ]) {
    await put(OfflineTables.cachedCostPayments, {
      'id': id,
      'costId': costId,
      'amount': amount,
      'entryType': 'PAYMENT',
      'paidAt': _day(-20),
    });
  }
  for (final (id, amount, day) in [
    ('s-late', '300000', -3),
    ('s-next', '500000', 12),
  ]) {
    await put(OfflineTables.cachedPaymentSchedules, {
      'id': id,
      'costId': 'k-hall',
      'amount': amount,
      'status': 'PENDING',
      'dueDate': _day(day),
      'createdAt': _day(-30),
    });
  }
  for (final source in [
    {
      'id': 'f-save',
      'kind': 'SAVINGS',
      'sourceName': 'مدخراتي',
      'amount': '900000',
      'status': 'RECEIVED',
    },
    {
      'id': 'f-father',
      'kind': 'FAMILY_SUPPORT',
      'sourceName': 'أبوي',
      'amount': '500000',
      'status': 'RECEIVED',
    },
    {
      'id': 'f-promise',
      'kind': 'FAMILY_SUPPORT',
      'sourceName': 'أبوي',
      'amount': '300000',
      'status': 'PLEDGED',
      'expectedAt': _day(10),
    },
    {
      'id': 'f-uncle',
      'kind': 'GIFT',
      'sourceName': 'خالي',
      'amount': '200000',
      'status': 'PLEDGED',
    },
    // MODEL R8: the aunt's 100,000 reached him a day before the
    // photographer's 100,000 was paid «from the father»: maybe one money.
    if (withSuspect)
      {
        'id': 'f-aunt',
        'kind': 'GIFT',
        'sourceName': 'عمتي',
        'amount': '100000',
        'status': 'RECEIVED',
        'receivedAt': _day(-21),
      },
    {
      'id': 'f-loan',
      'kind': 'LOAN',
      'sourceName': 'سلفة من صاحبي',
      'amount': '400000',
      'status': 'RECEIVED',
      'repayments': [
        {
          'id': 'r-1',
          'fundingSourceId': 'f-loan',
          'amount': '200000',
          'dueDate': _day(-10),
          'status': 'PAID',
        },
        {
          'id': 'r-2',
          'fundingSourceId': 'f-loan',
          'amount': '200000',
          'dueDate': _day(60),
          'status': 'PLANNED',
        },
      ],
    },
  ]) {
    await put(OfflineTables.cachedFundingSources, {
      'repayments': const [],
      ...source,
    });
  }
  return (
    FinanceProvider(
      FinanceApi(
        _NoNetwork(),
        offline: offline,
        localPlanContextLoader: (_) async =>
            LocalFinancePlanContext(currency: 'YER', persona: persona),
      ),
    ),
    FundingProvider(FundingApi(_NoNetwork(), offline: offline)),
  );
}

Future<void> _open(
  WidgetTester tester,
  (FinanceProvider, FundingProvider) providers, {
  String personaCode = 'groom',
}) async {
  tester.view.physicalSize = const Size(320, 760);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: AppRouter.money(_planId),
    routes: [
      GoRoute(
        path: appRoute('/wedding-plans/:id/money'),
        builder: (_, _) => MoneyOverviewScreen(
          weddingPlanId: _planId,
          personaCode: personaCode,
        ),
        routes: [
          for (final path in const ['funding', 'payers'])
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
        ChangeNotifierProvider.value(value: providers.$1),
        ChangeNotifierProvider.value(value: providers.$2),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: appTextScaler(1.3)),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: JourneyProfileScope(
              profile: personaCode == 'bride'
                  ? JourneyProfile.bride
                  : JourneyProfile.groom,
              child: child!,
            ),
          ),
        ),
      ),
    ),
  );
  await _settle(tester);
  await tester.tap(find.byKey(const ValueKey('journey-tab-3')));
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.runAsync(pumpEventQueue);
    await tester.pump(const Duration(milliseconds: 50));
  }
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
  testWidgets('«معك» and how, against what is on him, and the cover', (
    tester,
  ) async {
    final providers = await tester.runAsync(_plan);
    await _open(tester, providers!);

    final hero = find.byKey(const ValueKey('money-cash-hero'));
    expect(_said(tester, hero), contains('1,200,000\u{00a0}ر.ي'));
    // In 1,800,000; out of it, 400,000 on the hall and 200,000 paid back.
    expect(_said(tester, hero), contains('وصلك 1,800,000\u{00a0}ر.ي'));
    expect(_said(tester, hero), isNot(contains('مليون')));
    // Changed on purpose (EXPERIENCE §3.4, MODEL R1): «وصلك − دفعت أنت −
    // سددت», each part apart (400,000 and 200,000, the 600,000 that left).
    expect(_said(tester, hero), contains('دفعت أنت 400,000'));
    expect(_said(tester, hero), contains('سددت 200,000'));
    // The photographer is the father's: only the hall is on him.
    expect(_said(tester, hero), contains('من العرس 800,000'));
    expect(_said(tester, hero), contains('سُلف تردّها 200,000'));
    // The card gives the verdict as the summary does (D113); its sentences
    // are in «كيف حسبناها؟» (Rashad 2026-11-17).
    expect(_said(tester, hero), contains('يكفي'));
    expect(_said(tester, hero), isNot(contains('موعود خالي')));
    tester
        .widget<JourneyTextAction>(
          find.byKey(const ValueKey('money-sources-how-counted')),
        )
        .onPressed!();
    await tester.pumpAndSettle();
    final sheet = _said(tester, find.byType(JourneySheetBody));
    // 900 after the late 300; 400 after the hall's 500; 200 after the
    // repayment: covered without the promises, with the loan.
    expect(sheet, contains('يكفي دفعاتك وسداد السُّلفة في مواعيدها'));
    expect(sheet, contains('ويبقى 200,000'));
    // The uncle's gift has no day: left out, and said.
    expect(sheet, contains('موعود خالي'));
    expect(tester.takeException(), isNull);
  });

  // Review 2026-12-06 (MODEL R1, V2-5): 100,000 paid on an agreement
  // cancelled since left his money: «معك» took it out, «دفعت أنت» did not,
  // and «وصلك − دفعت أنت − سددت» under it did not add up to it.
  testWidgets('a cancelled agreement\'s payment is in «دفعت أنت», said '
      'apart, and «معك» adds up', (tester) async {
    final providers = await tester.runAsync(() => _plan(cancelledPaid: true));
    await _open(tester, providers!);

    final hero = find.byKey(const ValueKey('money-cash-hero'));
    // 1,800,000 − 500,000 − 200,000.
    expect(_said(tester, hero), contains('1,100,000\u{00a0}ر.ي'));
    expect(_said(tester, hero), contains('دفعت أنت 500,000'));
    expect(
      _said(tester, hero),
      contains('منها على اتفاق ملغى 100,000\u{00a0}ر.ي'),
    );
  });

  testWidgets('what reached him, what is promised; it arrived', (tester) async {
    final providers = await tester.runAsync(_plan);
    await _open(tester, providers!);
    final (finance, _) = providers;

    final received = find.byKey(const ValueKey('money-sources-received'));
    await _show(tester, received);
    for (final id in ['f-save', 'f-father', 'f-loan']) {
      expect(
        find.descendant(
          of: received,
          matching: find.byKey(ValueKey('money-source-$id')),
        ),
        findsOneWidget,
        reason: id,
      );
    }
    // «مدخراتي» is not said twice.
    expect(
      find.descendant(of: received, matching: find.text('مدخراتي')),
      findsOneWidget,
    );

    final promise = find.byKey(const ValueKey('money-source-f-promise'));
    await _show(tester, promise);
    expect(_said(tester, promise), contains('موعده'));
    final uncle = find.byKey(const ValueKey('money-source-f-uncle'));
    expect(_said(tester, uncle), contains('لم يُحدد موعده'));

    await tester.tap(
      find.byKey(const ValueKey('money-pledge-arrived-f-promise')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('money-pledge-arrived-yes')));
    await _settle(tester);
    // 1,200,000 + 300,000.
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('money-cash-figure'))).data,
      contains('1,500,000\u{00a0}ر.ي'),
    );
    expect(moneyValue(finance.summary.funding?.availableCash), 1500000);
  });

  testWidgets('the family, person by person; the loan and its way back', (
    tester,
  ) async {
    final providers = await tester.runAsync(_plan);
    await _open(tester, providers!);

    // «أبوي»: his support (named only as the source), what he paid the
    // photographer, what is left on it, and his promise: one person.
    final father = find.byKey(const ValueKey('money-family-0'));
    await _show(tester, father);
    final said = _said(tester, father);
    expect(said, contains('أبوي'));
    // Each label held together, the line free to break before its figure.
    expect(said, contains(facts('وصلك 500,000\u{a0}ر.ي')));
    expect(said, contains(facts('مدفوع للمحلات 100,000\u{a0}ر.ي')));
    expect(said, contains(facts('المتبقي 250,000\u{a0}ر.ي')));
    expect(said, contains(facts('موعود 300,000\u{a0}ر.ي')));
    expect(said, contains('600,000')); // 500,000 + 100,000 to date
    // The uncle only promised: that is his figure, not «0».
    final uncle = find.byKey(const ValueKey('money-family-1'));
    expect(_said(tester, uncle), contains('200,000'));
    expect(_said(tester, uncle), contains('موعود'));
    // No standalone zero (a «0» not part of a larger figure).
    expect(
      _said(tester, uncle),
      isNot(contains(RegExp(r'(?<![\d,])0\u00a0ر\.ي'))),
    );

    final loan = find.byKey(const ValueKey('money-loan-track-f-loan'));
    await _show(tester, loan);
    expect(_said(tester, loan), contains('المتبقي 200,000'));
    expect(_said(tester, loan), contains('القادمة'));
    expect(_said(tester, loan), contains('✓'));
  });

  testWidgets('the source form offers the names the plan already has', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: SingleChildScrollView(
              child: FundingSourceFormSheet(knownPeople: ['أبوي', 'خالي']),
            ),
          ),
        ),
      ),
    );
    // Family support is the default kind: the names are offered.
    await tester.tap(find.byKey(const ValueKey('funding-person-1')));
    await tester.pump();
    expect(find.text('خالي'), findsWidgets);
    final field = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(const ValueKey('funding-name')),
        matching: find.byType(EditableText),
      ),
    );
    expect(field.controller.text, 'خالي');
    // Savings are no one's: no names.
    await tester.tap(
      find.byKey(const ValueKey('funding-kind-${FundingKind.savings}')),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('funding-person-0')), findsNothing);
  });

  // RA-MO-71: the bride, owner of her plan, read «سُلف تردّها».
  testWidgets('the bride\'s loans speak to her', (tester) async {
    final providers = await tester.runAsync(() => _plan(persona: 'BRIDE'));
    await _open(tester, providers!, personaCode: 'bride');

    final hero = find.byKey(const ValueKey('money-cash-hero'));
    expect(_said(tester, hero), contains('سُلف تردّينها 200,000'));
  });

  // RA-MO-361: «وصلت؟» on a promise was hidden in the row's one label; a
  // screen reader's double tap opened the source instead.
  testWidgets('a screen reader reaches «وصلت؟» on a promise', (tester) async {
    final semantics = tester.ensureSemantics();
    final providers = await tester.runAsync(_plan);
    await _open(tester, providers!);
    final arrived = find.byKey(
      const ValueKey('money-pledge-arrived-f-promise'),
    );
    await _show(tester, arrived);
    expectEveryButtonActs();

    await pressSpoken(tester, arrived, label: 'وصل؟');
    expect(
      find.byKey(const ValueKey('money-pledge-arrived-yes')),
      findsOneWidget,
    );
    semantics.dispose();
  });

  // MODEL R8, Q11 (D184): «نفس المال أم مال آخر؟» is asked once; «نفس
  // المال» makes the payment his (it leaves «معك»), and it is not asked again.
  testWidgets('the same money is asked once and answered', (tester) async {
    final providers = await tester.runAsync(() => _plan(withSuspect: true));
    await _open(tester, providers!);
    final hero = find.byKey(const ValueKey('money-cash-hero'));
    // 1,800,000 + the aunt's 100,000 − 400,000 − 200,000.
    expect(_said(tester, hero), contains('1,300,000'));
    final question = find.byKey(const ValueKey('money-same-money-p-photo'));
    await _show(tester, question);
    expect(find.byKey(const ValueKey('money-same-money-p-photo')), findsOne);
    expect(_said(tester, question), contains('عمتي'));
    expect(_said(tester, question), contains('100,000'));

    await tester.tap(
      find.byKey(const ValueKey('money-same-money-yes-p-photo')),
    );
    await _settle(tester);
    expect(
      find.byKey(const ValueKey('money-same-money-p-photo')),
      findsNothing,
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 4000));
    await tester.pumpAndSettle();
    // The aunt's money went on the photographer: «معك» is 1,200,000 again.
    expect(_said(tester, hero), contains('1,200,000'));
  });

  testWidgets('«مال آخر» is never asked again', (tester) async {
    final providers = await tester.runAsync(() => _plan(withSuspect: true));
    await _open(tester, providers!);
    final question = find.byKey(const ValueKey('money-same-money-p-photo'));
    await _show(tester, question);
    await tester.tap(find.byKey(const ValueKey('money-same-money-no-p-photo')));
    await _settle(tester);
    expect(question, findsNothing);
    final hero = find.byKey(const ValueKey('money-cash-hero'));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 4000));
    await tester.pumpAndSettle();
    expect(_said(tester, hero), contains('1,300,000'));
  });
}
