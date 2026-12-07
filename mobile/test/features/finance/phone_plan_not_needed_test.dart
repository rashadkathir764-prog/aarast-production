import 'dart:convert';
import 'dart:io';

import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/offline/local_database_json.dart';
import 'package:aarast_mobile/core/offline/offline_sync_service.dart';
import 'package:aarast_mobile/core/offline/offline_tables.dart';
import 'package:aarast_mobile/core/utils/app_clock.dart';
import 'package:aarast_mobile/features/finance/data/finance_api.dart';
import 'package:aarast_mobile/features/finance/models/budget_category.dart';
import 'package:aarast_mobile/features/finance/models/money_summary.dart';
import 'package:aarast_mobile/features/finance/models/wedding_cost.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// M32, F11 (docs/project/money/ACCEPTANCE.md): «لا أحتاجه» on a plan kept on
// the phone only. The owner's answer is kept on the item, as the server keeps
// it (D72); the plan's money counts it as the server does (RA-BE-112); taking
// it back counts the item's estimate again.

class _NoNetwork extends ApiClient {
  _NoNetwork() : super(tokenProvider: () async => null);
}

Future<(FinanceApi, JsonLocalDatabase)> _phonePlan({
  required String persona,
  String? budget,
}) async {
  SharedPreferences.setMockInitialValues({});
  final database = JsonLocalDatabase(await SharedPreferences.getInstance());
  await database.initialize();
  final offline = OfflineSyncService(
    database: database,
    apiClient: _NoNetwork(),
  );
  await offline.initialize();
  final api = FinanceApi(
    _NoNetwork(),
    offline: offline,
    localPlanContextLoader: (_) async => LocalFinancePlanContext(
      estimatedBudget: budget,
      currency: 'YER',
      persona: persona,
    ),
  );
  return (api, database);
}

/// A plan of the server's money fixtures, with the server's answers
/// (backend `npm run contracts:money-plan`).
Map<String, dynamic> _fixture(String name) {
  final fixtures =
      jsonDecode(
            File('test/fixtures/money_plan_fixtures.json').readAsStringSync(),
          )
          as Map<String, dynamic>;
  return (fixtures['scenarios'] as List)
      .cast<Map<String, dynamic>>()
      .singleWhere((scenario) => scenario['name'] == name);
}

/// The figures «ما أحتاجها» moves, amounts as numbers.
Map<String, Object?> _figures({
  required MoneyExpected expected,
  required MoneyBudgetSummary budget,
  required MoneyCoverage? coverage,
  required Iterable<MoneyCategorySummary> items,
}) {
  Map<String, Object?> totals(MoneyExpectedTotals totals) => {
    'agreed': moneyValue(totals.agreed),
    'estimateLeft': moneyValue(totals.estimateLeft),
    'expected': moneyValue(totals.expected),
    'unknownCount': totals.unknownCount,
  };
  return {
    'expected': {
      'wedding': totals(expected.wedding),
      'mahr': totals(expected.mahr),
      'total': moneyValue(expected.total),
      'budgetLeft': moneyValue(expected.budgetLeft),
    },
    'budget': {
      'total': moneyValue(budget.total),
      'includesMahr': budget.includesMahr,
      'allocated': moneyValue(budget.allocated),
      'unallocated': moneyValue(budget.unallocated),
      'confirmedCost': moneyValue(budget.confirmedCost),
      'paid': moneyValue(budget.paid),
      'paidByOwner': moneyValue(budget.paidByOwner),
      'paidByOthers': moneyValue(budget.paidByOthers),
      'outstanding': moneyValue(budget.outstanding),
      'count': budget.count,
      'remaining': moneyValue(budget.remaining),
    },
    'coverage': {
      'verdict': coverage?.verdict,
      'cash': moneyValue(coverage?.cash),
      'estimatesLeft': moneyValue(coverage?.estimatesLeft),
      'endAfterEstimates': moneyValue(coverage?.endAfterEstimates),
    },
    'items': {
      for (final item in items)
        item.categoryId: {
          'estimate': moneyValue(item.estimate),
          'fromAllocation': item.estimateFromAllocation,
          'expectedCost': moneyValue(item.expectedCost),
          'estimateLeft': moneyValue(item.estimateLeft),
          'costKnown': item.costKnown,
        },
    },
  };
}

MoneyCategorySummary _item(MoneySummary summary, String id) =>
    summary.categories.singleWhere((item) => item.categoryId == id);

/// Today in Sana'a is [day] (D11), whatever zone the test runs in.
void _today(int year, int month, int day, {int hour = 9, int minute = 0}) {
  pinAppClock(DateTime.utc(year, month, day, hour, minute));
  addTearDown(resetAppClock);
}

void main() {
  test('S11 not-needed item expects nothing on a phone plan', () async {
    final s11 = _fixture('S11: an item not needed');
    final input = s11['input'] as Map<String, dynamic>;
    final server = s11['answer'] as Map<String, dynamic>;
    final today = DateTime.parse(input['today'] as String);
    _today(today.year, today.month, today.day);
    // The plan's rows below carry no payment dates; S11 has none.
    expect(input['schedules'], isEmpty);

    const planId = 'local-guest-s11';
    final (api, database) = await _phonePlan(
      persona: input['mahrPays'] == true ? 'GROOM' : 'BRIDE',
      budget: input['budget'] as String?,
    );
    Future<void> keep(String table, Map<String, dynamic> row) =>
        database.saveCachedItem(
          table: table,
          json: {...row, 'weddingPlanId': planId},
          dirty: true,
        );
    final items = (input['items'] as List).cast<Map<String, dynamic>>();
    for (final item in items) {
      await keep(OfflineTables.cachedBudgetCategories, {
        'id': item['id'],
        'name': item['id'],
        'kind': item['kind'],
        'allocatedAmount': item['allocatedAmount'],
        'estimatedAmount': item['estimatedAmount'],
      });
    }
    for (final cost in (input['costs'] as List).cast<Map<String, dynamic>>()) {
      final total = num.parse(cost['totalAmount'] as String);
      final paid = num.parse(cost['paid'] as String);
      await keep(OfflineTables.cachedCosts, {
        'id': cost['id'],
        'budgetCategoryId': cost['budgetCategoryId'],
        'title': cost['title'],
        'totalAmount': cost['totalAmount'],
        'paidAmount': cost['paid'],
        'remainingAmount': '${total - paid}',
        'status': paid >= total ? 'PAID' : 'OPEN',
        'payer': cost['payer'],
        'payerName': cost['payerName'],
        'entryKind': 'AGREEMENT',
        'estimateCover': cost['estimateCover'],
        'estimatePart': cost['estimatePart'],
      });
      if (paid > 0) {
        await keep(OfflineTables.cachedCostPayments, {
          'id': '${cost['id']}-paid',
          'costId': cost['id'],
          'amount': cost['paid'],
          'entryType': 'PAYMENT',
          'paidAt': '${input['today']}T06:00:00.000Z',
        });
      }
    }
    for (final source
        in (input['sources'] as List).cast<Map<String, dynamic>>()) {
      await keep(OfflineTables.cachedFundingSources, source);
    }
    // The owner's answer, the one way it is given.
    for (final item in items) {
      if (item['notNeeded'] != true) continue;
      await api.setBudgetItemSuggestion(
        weddingPlanId: planId,
        categoryId: item['id'] as String,
        choice: 'NOT_NEEDED',
      );
    }

    final phone = await api.getMoneySummary(planId);

    // F11: what is left of the budget, as the account says it.
    expect(moneyValue(phone.expected?.budgetLeft), 3400000);
    expect(moneyValue(_item(phone, 'music').expectedCost), 0);
    expect(
      _figures(
        expected: phone.expected!,
        budget: phone.budget,
        coverage: phone.coverage,
        items: phone.categories,
      ),
      _figures(
        expected: MoneyExpected.fromJson(
          server['expected'] as Map<String, dynamic>,
        ),
        budget: MoneyBudgetSummary.fromJson(
          server['budget'] as Map<String, dynamic>,
        ),
        coverage: MoneyCoverage.fromJson(server['coverage']),
        items: [
          for (final item
              in (server['items'] as List).cast<Map<String, dynamic>>())
            MoneyCategorySummary.fromJson({...item, 'categoryId': item['id']}),
        ],
      ),
    );
    // The answer as the server serves it with its item: kept off the home.
    expect(_item(phone, 'music').suggestion, 'NOT_NEEDED');
    expect(_item(phone, 'music').suggestionHidden, isTrue);
    expect(_item(phone, 'kiswa').suggestion, isNull);
    expect(_item(phone, 'kiswa').suggestionHidden, isFalse);
  });

  group('the answer on a plan kept on the phone', () {
    const planId = 'local-guest-answer';

    Future<(FinanceApi, BudgetCategory, BudgetCategory)> plan() async {
      _today(2026, 12, 4);
      final (api, _) = await _phonePlan(persona: 'GROOM');
      await api.replaceMoneyBudget(
        planId: planId,
        totalBudget: '5000000',
        currency: 'YER',
        categories: const [
          (id: null, name: 'القاعة', allocatedAmount: null),
          (id: null, name: 'الفرقة', allocatedAmount: null),
        ],
      );
      final saved = await api.getBudgetCategories(planId);
      final hall = saved.singleWhere((item) => item.name == 'القاعة');
      final band = saved.singleWhere((item) => item.name == 'الفرقة');
      await api.setItemEstimate(category: hall, estimatedAmount: '2000000');
      await api.setItemEstimate(category: band, estimatedAmount: '500000');
      return (api, hall, band);
    }

    test('«لا أحتاجه» is kept through a budget save; taken back, the item '
        'counts again', () async {
      final (api, hall, band) = await plan();
      Future<MoneySummary> money() => api.getMoneySummary(planId);
      expect(moneyValue((await money()).expected?.budgetLeft), 2500000);

      await api.setBudgetItemSuggestion(
        weddingPlanId: planId,
        categoryId: band.id,
        choice: 'NOT_NEEDED',
      );
      var summary = await money();
      expect(moneyValue(summary.expected?.budgetLeft), 3000000);
      expect(moneyValue(_item(summary, band.id).expectedCost), 0);
      expect(_item(summary, band.id).costKnown, isTrue);
      expect(_item(summary, band.id).suggestion, 'NOT_NEEDED');
      expect(_item(summary, band.id).suggestionHidden, isTrue);

      // The budget shared out again names the items, never the answer.
      await api.replaceMoneyBudget(
        planId: planId,
        totalBudget: '5000000',
        currency: 'YER',
        categories: [
          (id: hall.id, name: hall.name, allocatedAmount: '2000000'),
          (id: band.id, name: band.name, allocatedAmount: null),
        ],
      );
      summary = await money();
      expect(_item(summary, band.id).suggestion, 'NOT_NEEDED');
      expect(moneyValue(summary.expected?.budgetLeft), 3000000);

      await api.setBudgetItemSuggestion(
        weddingPlanId: planId,
        categoryId: band.id,
        choice: null,
      );
      summary = await money();
      expect(moneyValue(summary.expected?.budgetLeft), 2500000);
      expect(moneyValue(_item(summary, band.id).expectedCost), 500000);
      expect(_item(summary, band.id).suggestion, isNull);
      expect(_item(summary, band.id).suggestionHidden, isFalse);
    });

    test('«لاحقًا» keeps the estimate and is answered for a week', () async {
      final (api, _, band) = await plan();
      await api.setBudgetItemSuggestion(
        weddingPlanId: planId,
        categoryId: band.id,
        choice: 'LATER',
      );
      var summary = await api.getMoneySummary(planId);
      expect(moneyValue(summary.expected?.budgetLeft), 2500000);
      expect(_item(summary, band.id).suggestion, 'LATER');
      expect(_item(summary, band.id).suggestionHidden, isTrue);

      _today(2026, 12, 11, hour: 8, minute: 59);
      summary = await api.getMoneySummary(planId);
      expect(_item(summary, band.id).suggestionHidden, isTrue);

      _today(2026, 12, 11, hour: 9, minute: 1);
      summary = await api.getMoneySummary(planId);
      expect(_item(summary, band.id).suggestion, 'LATER');
      expect(_item(summary, band.id).suggestionHidden, isFalse);
    });

    test('an item not on the plan is not answered, and none is made', () async {
      final (api, _, _) = await plan();
      await expectLater(
        api.setBudgetItemSuggestion(
          weddingPlanId: planId,
          categoryId: 'local-budget-category-gone',
          choice: 'NOT_NEEDED',
        ),
        throwsStateError,
      );
      expect(await api.getBudgetCategories(planId), hasLength(2));
    });
  });
}
