import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/offline/local_database_json.dart';
import 'package:aarast_mobile/core/offline/offline_sync_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// w41's list of changes still on the phone (audit MOB-16): an amount with a
// decimal part lost its point («1500.50» read 150,050), and nine kinds of
// change the queue carries read «التغيير المحلي».
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<List<String>> titlesOf(
    List<(String type, Map<String, dynamic> payload)> changes,
  ) async {
    final database = JsonLocalDatabase(await SharedPreferences.getInstance());
    await database.initialize();
    final offline = OfflineSyncService(
      database: database,
      apiClient: ApiClient(tokenProvider: () async => 'token'),
    );
    await offline.ensureCacheOwner('user-1');
    var n = 0;
    for (final (type, payload) in changes) {
      n++;
      await database.enqueueSync(
        entityType: type,
        operation: 'create',
        endpoint: '/api/v1/x/$n',
        method: 'POST',
        payload: payload,
        planId: 'plan-1',
        localEntityId: 'local-$n',
      );
    }
    return [
      for (final change in await offline.loadPendingChanges()) change.title,
    ];
  }

  test('an amount is written by the money\'s one number writer', () async {
    final titles = await titlesOf([
      ('cost_payment', {'amount': '150000'}),
      ('cost_payment', {'amount': '1500.50'}),
    ]);

    expect(titles.first, 'الدفعة: 150,000');
    expect(titles.last, isNot(contains('150,050')));
    expect(titles.last, startsWith('الدفعة: 1,50'));
  });

  test('every kind of change the queue carries says what it is', () async {
    final titles = await titlesOf([
      ('guest', {'name': 'أحمد'}),
      ('guest_group', {'name': 'أهل العريس'}),
      ('plan_event', {'title': 'الملكة'}),
      ('funding_source', {'sourceName': 'مدخراتي', 'amount': '500000'}),
      ('guest_invitation_card', <String, dynamic>{}),
    ]);

    expect(titles, [
      'ضيف: أحمد',
      'مجموعة ضيوف: أهل العريس',
      'مناسبة: الملكة',
      'مصدر المال: 500,000',
      'إضافة بطاقة الدعوة',
    ]);
    expect(titles.any((title) => title.contains('التغيير المحلي')), isFalse);
  });
}
