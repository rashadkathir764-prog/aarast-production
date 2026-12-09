import 'dart:async';

import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/features/notifications/data/notifications_api.dart';
import 'package:aarast_mobile/features/notifications/models/aarast_notification.dart';
import 'package:aarast_mobile/features/notifications/providers/notifications_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('notifications API sends plan pagination and parses metadata', () async {
    final client = _NotificationsApiClient();
    final page = await NotificationsApi(
      client,
    ).getNotifications(weddingPlanId: 'plan-1', page: 2, limit: 15);

    final uri = Uri.parse(client.lastPath!);
    expect(uri.path, '/api/v1/notifications');
    expect(uri.queryParameters['weddingPlanId'], 'plan-1');
    expect(uri.queryParameters['page'], '2');
    expect(uri.queryParameters['limit'], '15');
    expect(page.items.single.id, 'n-api');
    expect(page.total, 21);
    expect(page.totalPages, 2);
    expect(page.hasMore, false);
  });

  test(
    'notifications provider appends pages without duplicate records',
    () async {
      final api = _PagedNotificationsApi();
      final provider = NotificationsProvider(api);

      await provider.loadNotifications(weddingPlanId: 'plan-1');
      expect(provider.notifications.map((item) => item.id), ['n-1', 'n-2']);
      expect(provider.hasMore, true);

      await provider.loadMore(weddingPlanId: 'plan-1');
      expect(provider.notifications.map((item) => item.id), [
        'n-1',
        'n-2',
        'n-3',
      ]);
      expect(provider.hasMore, false);
      expect(api.requestedPages, [1, 2]);
    },
  );

  // Review 2026-12-09: a pull to refresh while the next page was on its way
  // put the old next page after the new list.
  test('a next page asked before a refresh is dropped', () async {
    final api = _PagedNotificationsApi()..holdNextPage = true;
    final provider = NotificationsProvider(api);
    await provider.loadNotifications(weddingPlanId: 'plan-1');

    final more = provider.loadMore(weddingPlanId: 'plan-1');
    await provider.loadNotifications(weddingPlanId: 'plan-1');
    api.releaseNextPage();
    await more;

    expect(provider.notifications.map((item) => item.id), ['n-1', 'n-2']);
    expect(provider.hasMore, true);
  });

  // Review 2026-12-09: offline, the answer to «read» is the phone's stub,
  // which emptied the notification's title and words.
  test('a notification read offline keeps its title and words', () async {
    final api = _PagedNotificationsApi();
    final provider = NotificationsProvider(api);
    await provider.loadNotifications(weddingPlanId: 'plan-1');

    expect(await provider.markRead(provider.notifications.first), isTrue);
    final read = provider.notifications.first;
    expect(read.title, 'n-1');
    expect(read.body, 'body');
    expect(read.readAt, isNotNull);
  });
}

class _NotificationsApiClient extends ApiClient {
  _NotificationsApiClient() : super(tokenProvider: () async => null);

  String? lastPath;

  @override
  Future<Map<String, dynamic>> getJson(String path) async {
    lastPath = path;
    return {
      'items': [
        {
          'id': 'n-api',
          'userId': 'user-1',
          'type': 'GENERAL',
          'title': 'title',
          'body': 'body',
          'createdAt': '2026-07-11T00:00:00.000Z',
          'updatedAt': '2026-07-11T00:00:00.000Z',
        },
      ],
      'page': 2,
      'limit': 15,
      'total': 21,
      'totalPages': 2,
      'hasMore': false,
    };
  }
}

class _PagedNotificationsApi extends NotificationsApi {
  _PagedNotificationsApi() : super(ApiClient(tokenProvider: () async => null));

  final List<int> requestedPages = [];
  bool holdNextPage = false;
  final _held = Completer<void>();
  void releaseNextPage() => _held.complete();

  @override
  Future<AarastNotification> markRead(String id) async {
    // As the queued write answers offline: its local stub.
    return AarastNotification.fromJson({
      'id': id,
      'readAt': '2026-07-12T00:00:00.000Z',
    });
  }

  @override
  Future<NotificationsPage> getNotifications({
    String? weddingPlanId,
    int page = 1,
    int limit = 20,
  }) async {
    requestedPages.add(page);
    if (page != 1 && holdNextPage) await _held.future;
    if (page == 1) {
      return NotificationsPage(
        items: [_notification('n-1'), _notification('n-2')],
        page: 1,
        limit: limit,
        total: 3,
        totalPages: 2,
        hasMore: true,
      );
    }
    return NotificationsPage(
      items: [_notification('n-2'), _notification('n-3')],
      page: 2,
      limit: limit,
      total: 3,
      totalPages: 2,
      hasMore: false,
    );
  }

  @override
  Future<int> getUnreadCount({String? weddingPlanId}) async => 3;
}

AarastNotification _notification(String id) {
  final now = DateTime.utc(2026, 7, 11);
  return AarastNotification(
    id: id,
    userId: 'user-1',
    weddingPlanId: 'plan-1',
    type: 'GENERAL',
    title: id,
    body: 'body',
    createdAt: now,
    updatedAt: now,
  );
}
