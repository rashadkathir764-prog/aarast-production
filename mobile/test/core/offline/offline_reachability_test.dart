import 'dart:async';
import 'dart:typed_data';

import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/network/server_reachability.dart';
import 'package:aarast_mobile/core/offline/local_database_json.dart';
import 'package:aarast_mobile/core/offline/offline_contract.dart';
import 'package:aarast_mobile/core/offline/offline_tables.dart';
import 'package:aarast_mobile/core/offline/offline_status_widgets.dart';
import 'package:aarast_mobile/core/offline/offline_sync_service.dart';
import 'package:aarast_mobile/core/offline/sync_status.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// D84: «بدون نت» is a measured state that ends with the first answer from
// the server, and the banner says the measured cause.

Future<OfflineSyncService> _service(
  ServerReachability reachability, {
  ApiClient? apiClient,
}) async {
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  final database = JsonLocalDatabase(preferences);
  await database.initialize();
  final service = OfflineSyncService(
    database: database,
    apiClient: apiClient ?? ApiClient(tokenProvider: () async => null),
    reachability: reachability,
  );
  await service.refreshStatus();
  return service;
}

/// `/slow` waits until [timeOutSlow], then times out as dio does; anything
/// else is answered at once.
class _SlowAndFastAdapter implements HttpClientAdapter {
  final _slow = Completer<void>();

  void timeOutSlow() => _slow.complete();

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path.endsWith('/slow')) {
      await _slow.future;
      throw DioException.receiveTimeout(
        timeout: const Duration(seconds: 12),
        requestOptions: options,
      );
    }
    return ResponseBody.fromString(
      '{}',
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Future<void> _pumpBanner(
  WidgetTester tester,
  OfflineSyncService service, {
  OfflineAudience audience = OfflineAudience.couple,
}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 640);
  addTearDown(tester.view.reset);
  return tester.pumpWidget(
    ChangeNotifierProvider<OfflineSyncService>.value(
      value: service,
      child: MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: OfflineStatusBanner(audience: audience)),
      ),
    ),
  );
}

void main() {
  test('the first answer from the server ends the offline state', () async {
    final reachability = ServerReachability();
    final service = await _service(reachability);
    reachability.noteFailure(
      ReachabilityFailure(
        cause: ReachabilityCause.timeout,
        at: DateTime(2026, 11, 3),
      ),
    );
    await service.noteNetworkFailure('الخادم تأخر في الرد');
    expect(service.state, SyncState.offline);

    reachability.noteReached();
    await Future<void>.delayed(Duration.zero);

    expect(service.state, isNot(SyncState.offline));
    expect(service.lastError, isNull);
  });

  testWidgets('a slow server is not «بدون نت»', (tester) async {
    final reachability = ServerReachability();
    final service = await _service(reachability);
    reachability.noteFailure(
      ReachabilityFailure(
        cause: ReachabilityCause.timeout,
        at: DateTime(2026, 11, 3),
      ),
    );
    await service.noteNetworkFailure('الخادم تأخر في الرد');
    await _pumpBanner(tester, service);

    expect(find.textContaining('بدون نت'), findsNothing);
    // Changed on purpose (Q-32, critique ع3, 2026-11-16): no «الخادم».
    // Changed on purpose (UX critique): the guests are kept too, so the
    // line no longer names only the money and the tasks.
    expect(
      find.text('لا نستطيع الوصول الآن. ما تفعله يُحفظ في جوالك'),
      findsOneWidget,
    );
    expect(find.text('تأخر الرد · اضغط للفحص'), findsOneWidget);
  });

  testWidgets('the provider is told what his phone keeps: his offers', (
    tester,
  ) async {
    final reachability = ServerReachability();
    final service = await _service(reachability);
    reachability.noteFailure(
      ReachabilityFailure(
        cause: ReachabilityCause.timeout,
        at: DateTime(2026, 11, 3),
      ),
    );
    await service.noteNetworkFailure('الخادم تأخر في الرد');
    await _pumpBanner(tester, service, audience: OfflineAudience.provider);

    expect(
      find.text('لا نستطيع الوصول الآن. عروضك تُحفظ في جوالك'),
      findsOneWidget,
    );
  });

  // RA-MO-23: one line cut the sentence at «المال والمها…», so the half that
  // reassures («تنحفظ في جوالك») was the half nobody read.
  testWidgets('the whole sentence is read on a narrow phone', (tester) async {
    final reachability = ServerReachability();
    final service = await _service(reachability);
    reachability.noteFailure(
      ReachabilityFailure(
        cause: ReachabilityCause.timeout,
        at: DateTime(2026, 11, 3),
      ),
    );
    await service.noteNetworkFailure('الخادم تأخر في الرد');
    await _pumpBanner(tester, service);

    // The test font cannot measure Arabic as the app draws it; the picture
    // with the app's font is test/prototype/now_home (home_offline.png),
    // which shows the sentence whole on two lines.
    final sentence = tester.widget<Text>(
      find.text('لا نستطيع الوصول الآن. ما تفعله يُحفظ في جوالك'),
    );
    expect(sentence.maxLines, greaterThanOrEqualTo(2));
  });

  // RA-MO-23: an unknown cause read «ما قدرنا نوصل للخادم» under «ما نقدر
  // نوصل للخادم الحين»: the same fact twice.
  testWidgets('a cause that adds nothing is not said again', (tester) async {
    final reachability = ServerReachability();
    final service = await _service(reachability);
    reachability.noteFailure(
      ReachabilityFailure(
        cause: ReachabilityCause.unknown,
        at: DateTime(2026, 11, 3),
      ),
    );
    await service.noteNetworkFailure('ما قدرنا نوصل للخادم');
    await _pumpBanner(tester, service);

    expect(find.textContaining('ما قدرنا نوصل للخادم'), findsNothing);
    expect(find.text('اضغط للفحص'), findsOneWidget);
  });

  // Owner's phone, 2026-12-05: the banner said «لا نستطيع الوصول الآن» with
  // «تأخر الرد» while the internet worked and the screens had just loaded.
  // One slow read out of several timed out after the others had answered.
  test('one slow request is not the server out of reach', () async {
    final reachability = ServerReachability();
    final adapter = _SlowAndFastAdapter();
    final api = ApiClient(
      tokenProvider: () async => null,
      reachability: reachability,
    )..dio.httpClientAdapter = adapter;
    final service = await _service(reachability, apiClient: api);
    final reads = OfflineReads(api, service);

    // Both reads leave together, as a screen's reads do; the fast one is
    // answered, then the slow one times out.
    final slow = reads
        .list('/api/v1/slow', table: OfflineTables.cachedGuests)
        .then<Object?>((value) => value, onError: (Object error) => error);
    await api.getJson('/api/v1/fast');
    adapter.timeOutSlow();
    expect(await slow, isA<ApiException>());

    // The banner shows on SyncState.offline (tests above).
    expect(service.state, isNot(SyncState.offline));
    expect(service.serverOutOfReach, isFalse);
  });

  // The failure is told to the sync service after the server answered
  // another request: «offline» was entered with the server reachable, and no
  // answer ever ended it, since only a change of reachability does.
  test('an answer after the failure does not leave the app offline', () async {
    final reachability = ServerReachability();
    final service = await _service(reachability);
    reachability.noteFailure(
      ReachabilityFailure(
        cause: ReachabilityCause.timeout,
        at: DateTime(2026, 12, 5),
      ),
    );
    reachability.noteReached();
    await service.noteNetworkFailure('تأخر الرد');
    reachability.noteReached();
    await Future<void>.delayed(Duration.zero);

    expect(service.state, isNot(SyncState.offline));
  });

  testWidgets('a phone without net is «بدون نت»', (tester) async {
    final reachability = ServerReachability();
    final service = await _service(reachability);
    reachability.noteFailure(
      ReachabilityFailure(
        cause: ReachabilityCause.noNetwork,
        at: DateTime(2026, 11, 3),
      ),
    );
    await service.noteNetworkFailure('ما فيه نت');
    await _pumpBanner(tester, service);

    expect(
      find.text('بلا اتصال. ما تفعله يُحفظ في جوالك حتى يعود'),
      findsOneWidget,
    );
    expect(find.text('لا اتصال في الجوال الآن · اضغط للفحص'), findsOneWidget);
  });
}
