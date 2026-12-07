import 'dart:io';
import 'dart:typed_data';

import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/network/server_reachability.dart';
import 'package:aarast_mobile/core/offline/local_database_json.dart';
import 'package:aarast_mobile/core/offline/offline_sync_service.dart';
import 'package:aarast_mobile/features/finance/data/finance_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Down implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    throw DioException(
      requestOptions: options,
      type: DioExceptionType.connectionError,
      error: const SocketException('Connection refused'),
    );
  }

  @override
  void close({bool force = false}) {}
}

Future<FinanceApi> _apiWithNoNetwork() async {
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  final database = JsonLocalDatabase(preferences);
  await database.initialize();
  final reachability = ServerReachability();
  final apiClient = ApiClient(
    tokenProvider: () async => 'token',
    reachability: reachability,
  );
  apiClient.dio.httpClientAdapter = _Down();
  final offline = OfflineSyncService(
    database: database,
    apiClient: apiClient,
    reachability: reachability,
  );
  await offline.refreshStatus();
  return FinanceApi(apiClient, offline: offline);
}

// RA-MO-173 (batch 4): recording the mahr was a bare request; with no
// network it failed with no word of why it cannot wait on the phone (D85).
void main() {
  // RA-MO-158 (batch 3): the home's «ما أحتاجها» and «بعدين» likewise.
  test('a suggestion answered without the server says why', () async {
    final api = await _apiWithNoNetwork();
    Object? failure;
    try {
      await api.setBudgetItemSuggestion(
        weddingPlanId: 'plan-1',
        categoryId: 'category-1',
        choice: 'LATER',
      );
    } on Object catch (error) {
      failure = error;
    }
    final exception = failure! as ApiException;
    expect(exception.isNetworkFailure, isTrue);
    // Changed on purpose (Q-32): why it needs the net, without «الخادم».
    expect(exception.message, contains('الاقتراحات نرتبها عندنا'));
  });

  // Changed on purpose (BUILD_PLAN B5, D85): the mahr waits on the phone
  // and is sent with the first answer, under one request id; it no longer
  // fails for want of a connection.
  test('the mahr without the server waits on the phone', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final database = JsonLocalDatabase(preferences);
    await database.initialize();
    final reachability = ServerReachability();
    final apiClient = ApiClient(
      tokenProvider: () async => 'token',
      reachability: reachability,
    );
    apiClient.dio.httpClientAdapter = _Down();
    final offline = OfflineSyncService(
      database: database,
      apiClient: apiClient,
      reachability: reachability,
    );
    await offline.refreshStatus();
    final api = FinanceApi(apiClient, offline: offline);

    final answer = await api.recordMahr(
      'plan-1',
      total: '2500000',
      settled: '1100000',
      deferredAmount: '1000000',
    );

    expect(answer, isNull, reason: 'kept on the phone, no answer yet');
    final pending = await database.pendingSyncItems();
    final mahr = pending.singleWhere((item) => item.entityType == 'mahr');
    expect(mahr.endpoint, '/api/v1/wedding-plans/plan-1/mahr');
    expect(mahr.payload['total'], '2500000');
    expect(mahr.payload['deferred'], {'amount': '1000000', 'dueDate': null});
  });

  // Review 2026-12-06 (B5): the screens did not know the mahr waited, so
  // it was recorded again; a second POST under a new request id was
  // refused by the server once the first landed (409) and stopped the
  // queue, the corrected amounts lost.
  test('a second mahr while the first waits takes its place, never a '
      'second record', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final database = JsonLocalDatabase(preferences);
    await database.initialize();
    final reachability = ServerReachability();
    final apiClient = ApiClient(
      tokenProvider: () async => 'token',
      reachability: reachability,
    );
    apiClient.dio.httpClientAdapter = _Down();
    final offline = OfflineSyncService(
      database: database,
      apiClient: apiClient,
      reachability: reachability,
    );
    await offline.refreshStatus();
    final api = FinanceApi(apiClient, offline: offline);

    expect(api.mahrWaitsOnPhone('plan-1'), isFalse);
    await api.recordMahr('plan-1', total: '2500000', settled: '0');
    expect(api.mahrWaitsOnPhone('plan-1'), isTrue);
    expect(api.mahrWaitsOnPhone('plan-2'), isFalse);

    // Corrected before it was sent: the waiting record carries the new one.
    final again = await api.recordMahr(
      'plan-1',
      total: '3000000',
      settled: '500000',
    );
    expect(again, isNull);
    var waiting = (await database.pendingSyncItems())
        .where((item) => item.entityType == 'mahr')
        .toList();
    expect(waiting, hasLength(1));
    expect(waiting.single.payload['total'], '3000000');
    expect(waiting.single.payload['settled'], '500000');

    // Once it may be on the server, a third is refused on the phone.
    await database.markSyncItemSending(waiting.single.id);
    await database.markSyncItemFailed(waiting.single.id, 'timeout');
    await offline.refreshStatus();
    expect(api.mahrWaitsOnPhone('plan-1'), isTrue);
    await expectLater(
      api.recordMahr('plan-1', total: '4000000', settled: '0'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          contains('ما زال ينتظر الاتصال'),
        ),
      ),
    );
    waiting = (await database.pendingSyncItems())
        .where((item) => item.entityType == 'mahr')
        .toList();
    expect(waiting, hasLength(1));
    expect(waiting.single.payload['total'], '3000000');
  });
}
