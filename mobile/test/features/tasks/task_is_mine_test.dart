import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/offline/local_database_json.dart';
import 'package:aarast_mobile/core/offline/offline_sync_service.dart';
import 'package:aarast_mobile/core/offline/offline_tables.dart';
import 'package:aarast_mobile/features/tasks/tasks_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// A partner reads every task of the plan, so «لي» is what the
// server says is the reader's own (`isMine`), and it survives the phone's
// copy of the tasks.

class _Server extends ApiClient {
  _Server({this.offline = false}) : super(tokenProvider: () async => 'token');

  /// No connection: the new task waits on the phone.
  final bool offline;

  @override
  Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, dynamic> body,
  ) async => {
    'id': 'task-1',
    'weddingPlanId': 'plan-1',
    ...body,
    'isMine': true,
    'createdAt': '2026-12-05T00:00:00.000Z',
    'updatedAt': '2026-12-05T00:00:00.000Z',
  };

  @override
  Future<Map<String, dynamic>> patchJson(
    String path,
    Map<String, dynamic> body,
  ) async => {
    'id': 'task-1',
    'weddingPlanId': 'plan-1',
    'title': 'اطلب الورد',
    'status': 'TODO',
    'priority': 'MEDIUM',
    ...body,
    'isMine': true,
    'createdAt': '2026-12-05T00:00:00.000Z',
    'updatedAt': '2026-12-05T00:00:01.000Z',
  };

  @override
  Future<Map<String, dynamic>> mutateJson(
    String path,
    Map<String, dynamic> data, {
    required String method,
    required String clientRequestId,
  }) async {
    if (offline) {
      throw const ApiException('ما وصلنا للخادم.', isNetworkFailure: true);
    }
    return method == 'POST' ? postJson(path, data) : patchJson(path, data);
  }
}

WeddingTask _task(Map<String, dynamic> extra) => WeddingTask.fromJson({
  'id': 't',
  'weddingPlanId': 'plan-1',
  'title': 'x',
  ...extra,
});

Future<(TaskTimelineApi, JsonLocalDatabase)> _api({
  bool offline = false,
}) async {
  SharedPreferences.setMockInitialValues({});
  final database = JsonLocalDatabase(await SharedPreferences.getInstance());
  await database.initialize();
  final server = _Server(offline: offline);
  final sync = OfflineSyncService(database: database, apiClient: server);
  await sync.initialize();
  return (TaskTimelineApi(server, offline: sync), database);
}

void main() {
  test('the server says whose the task is, and a copy keeps it', () {
    expect(_task({'isMine': true}).isMine, isTrue);
    expect(_task({'isMine': false}).isMine, isFalse);
    expect(_task(const {}).isMine, isNull);
    expect(_task({'isMine': true}).copyWith(title: 'y').isMine, isTrue);
  });

  test('a participant\'s own task is what the server says', () {
    // Given to the reader, but the server knows better (it never is false
    // for a task given to them; the field wins either way).
    expect(
      _task({
        'isMine': false,
        'assigneeUserId': 'saleh',
      }).isParticipantOwnFor('saleh'),
      isFalse,
    );
    // Added by the reader for someone else.
    expect(
      _task({
        'isMine': true,
        'assigneeUserId': 'noura',
      }).isParticipantOwnFor('saleh'),
      isTrue,
    );
  });

  test('a server that does not say counts only a task given to the reader', () {
    expect(
      _task({'assigneeUserId': 'saleh'}).isParticipantOwnFor('saleh'),
      isTrue,
    );
    // Nobody named: the plan's task, never the participant's.
    expect(_task(const {}).isParticipantOwnFor('saleh'), isFalse);
    expect(
      _task({'assigneeUserId': 'noura'}).isParticipantOwnFor('saleh'),
      isFalse,
    );
    expect(_task(const {}).isParticipantOwnFor(null), isFalse);
  });

  test('a task given on keeps, in the phone\'s copy, that it is the '
      'reader\'s', () async {
    final (api, database) = await _api();

    final task = await api.createTask(
      weddingPlanId: 'plan-1',
      title: 'اطلب الورد',
      assigneeUserId: 'noura',
      assigneeName: 'نورة',
    );

    expect(task.id, 'task-1');
    final cached = await database.readCachedList(
      table: OfflineTables.cachedTasks,
    );
    expect(cached.single['isMine'], isTrue);
    expect(
      WeddingTask.fromJson(cached.single).isParticipantOwnFor('saleh'),
      isTrue,
    );
  });

  test('a task added without a connection is the reader\'s own', () async {
    final (api, database) = await _api(offline: true);

    final task = await api.createTask(
      weddingPlanId: 'plan-1',
      title: 'اطلب الورد',
      responsibleName: 'خالي',
    );

    expect(task.isMine, isTrue);
    final cached = await database.readCachedList(
      table: OfflineTables.cachedTasks,
    );
    expect(cached.single['isMine'], isTrue);
  });
}
