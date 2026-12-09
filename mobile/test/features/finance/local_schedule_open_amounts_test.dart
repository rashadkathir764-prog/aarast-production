import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/offline/local_database_json.dart';
import 'package:aarast_mobile/core/offline/offline_sync_service.dart';
import 'package:aarast_mobile/core/offline/offline_tables.dart';
import 'package:aarast_mobile/features/finance/data/finance_local_data_source.dart';
import 'package:aarast_mobile/features/finance/models/wedding_cost.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// D174 (MODEL R2, critique L5), review 2026-12-09: a plan kept on the phone
// reads its payment dates as the account does. A hall of 1,000,000 with two
// dates, 600,000 on 10 January and 400,000 on 10 February, and 300,000 paid
// straight on the agreement: the earliest date asks for 300,000, the next
// for its 400,000. Each date alone asked for 600,000 and 400,000, which is
// 1,000,000 for 700,000 still owed.

const _planId = 'local-guest-plan';

Future<(FinanceLocalDataSource, LocalDatabaseJsonLike)> _local() async {
  SharedPreferences.setMockInitialValues({});
  final database = JsonLocalDatabase(await SharedPreferences.getInstance());
  await database.initialize();
  final offline = OfflineSyncService(
    database: database,
    apiClient: ApiClient(tokenProvider: () async => null),
  );
  await offline.initialize();
  return (FinanceLocalDataSource(offline), database);
}

typedef LocalDatabaseJsonLike = JsonLocalDatabase;

void main() {
  test(
    'a payment straight on the agreement comes off the earliest date',
    () async {
      final (local, database) = await _local();
      final hall = await local.createCost(
        weddingPlanId: _planId,
        payload: {'title': 'القاعة', 'totalAmount': '1000000'},
      );
      await local.createSchedule(
        cost: hall,
        payload: {'amount': '600000', 'dueDate': '2027-01-10'},
      );
      await local.createSchedule(
        cost: hall,
        payload: {'amount': '400000', 'dueDate': '2027-02-10'},
      );

      await local.createPayment(
        cost: hall,
        payload: {'amount': '300000', 'paidAt': '2026-12-01'},
      );

      final rows = await database.readCachedList(
        table: OfflineTables.cachedPaymentSchedules,
      );
      final due = {
        for (final row in rows)
          PaymentSchedule.fromJson(row).dueDate.month: moneyValue(
            PaymentSchedule.fromJson(row).dueAmount,
          ),
      };
      expect(due, {1: 300000, 2: 400000});
    },
  );
  test('two dates on one day: the one made first is the earliest', () async {
    final (local, database) = await _local();
    final hall = await local.createCost(
      weddingPlanId: _planId,
      payload: {'title': 'القاعة', 'totalAmount': '1000000'},
    );
    final first = await local.createSchedule(
      cost: hall,
      payload: {'amount': '600000', 'dueDate': '2027-01-10T00:00:00.000'},
    );
    await local.createSchedule(
      cost: hall,
      payload: {'amount': '400000', 'dueDate': '2027-01-10T00:00:00.000'},
    );
    await local.createPayment(
      cost: hall,
      payload: {'amount': '300000', 'paidAt': '2026-12-01'},
    );
    final rows = await database.readCachedList(
      table: OfflineTables.cachedPaymentSchedules,
    );
    final due = {
      for (final row in rows)
        row['id'] == first.id ? 'first' : 'second': moneyValue(
          PaymentSchedule.fromJson(row).dueAmount,
        ),
    };
    expect(due, {'first': 300000, 'second': 400000});
  });
  Future<Map<String, num>> dues(LocalDatabaseJsonLike database) async {
    final rows = await database.readCachedList(
      table: OfflineTables.cachedPaymentSchedules,
    );
    return {
      for (final row in rows)
        if (row['status'] == 'PENDING')
          row['amount'].toString(): moneyValue(
            PaymentSchedule.fromJson(row).dueAmount,
          ),
    };
  }

  test('dates added after a payment ask for what is owed among them', () async {
    final (local, database) = await _local();
    final hall = await local.createCost(
      weddingPlanId: _planId,
      payload: {'title': 'القاعة', 'totalAmount': '1000000'},
    );
    await local.createPayment(
      cost: hall,
      payload: {'amount': '300000', 'paidAt': '2026-12-01'},
    );
    await local.createSchedule(
      cost: hall,
      payload: {'amount': '600000', 'dueDate': '2027-01-10'},
    );
    final second = await local.createSchedule(
      cost: hall,
      payload: {'amount': '400000', 'dueDate': '2027-02-10'},
    );
    expect(moneyValue(second.dueAmount), 400000);
    expect(await dues(database), {'600000': 300000, '400000': 400000});
  });

  test(
    'a date whose amount is changed moves what the others ask for',
    () async {
      final (local, database) = await _local();
      final hall = await local.createCost(
        weddingPlanId: _planId,
        payload: {'title': 'القاعة', 'totalAmount': '1000000'},
      );
      await local.createSchedule(
        cost: hall,
        payload: {'amount': '600000', 'dueDate': '2027-01-10'},
      );
      final second = await local.createSchedule(
        cost: hall,
        payload: {'amount': '400000', 'dueDate': '2027-02-10'},
      );
      await local.createPayment(
        cost: hall,
        payload: {'amount': '300000', 'paidAt': '2026-12-01'},
      );
      await local.updateSchedule(
        schedule: second,
        cost: hall,
        payload: {'amount': '200000'},
      );
      // 800,000 of dates for 700,000 owed: 100,000 comes off the earliest.
      expect(await dues(database), {'600000': 500000, '200000': 200000});
    },
  );
}
