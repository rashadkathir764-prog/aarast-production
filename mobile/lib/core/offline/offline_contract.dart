import 'dart:async';
import 'dart:convert';
import 'dart:math';

import '../network/api_client.dart';
import '../utils/app_clock.dart';
import 'cache_policy.dart';
import 'local_database_contract.dart' show keptListMetaKey;
import 'offline_sync_service.dart';
import 'offline_tables.dart';

/// D85: the one contract every feature's data layer follows.
///
/// Reads: the server's answer is kept on the phone, and when the server is
/// out of reach the phone's copy is served; only a phone with no copy at
/// all reports the failure. Writes to the plan's own data are kept on the
/// phone first and sent when the server answers (the sync queue, C58).
/// What needs the other side right now ([OfflineWrites.serverOnly]) says
/// so with the measured cause instead of failing silently.
///
/// Feature data files call these instead of the API client directly; the
/// contract test keeps raw calls from growing back.
class OfflineReads {
  const OfflineReads(this._api, this._offline);

  final ApiClient _api;
  final OfflineSyncService? _offline;

  /// D87: how many times a phone's copy stood in for the server's answer
  /// since the app started. A screen that asked the server and saw this
  /// count rise meanwhile is showing an old copy, and says so; nothing
  /// else can tell a served copy from a fresh answer.
  static int copiesServed = 0;

  /// Called by every path that serves the phone's copy instead of the
  /// server's answer, inside this contract and in the data files that keep
  /// a queue of their own.
  static void noteCopyServed() {
    copiesServed++;
    final mine = Zone.current[_servedHereKey];
    if (mine is _ServedCount) mine.count++;
  }

  static final Object _servedHereKey = Object();

  /// [read] run on its own: how many copies stood in for the server inside
  /// it, and not in another screen's read meanwhile, which the shared count
  /// mixed in (review, 2026-12-09).
  static Future<(T, int)> countCopiesServed<T>(Future<T> Function() read) {
    final mine = _ServedCount();
    return runZoned(
      () async => (await read(), mine.count),
      zoneValues: {_servedHereKey: mine},
    );
  }

  /// A list the server returns as a JSON array (or under [itemsKey] in an
  /// object), kept in [table], scoped by [parentColumn]/[parentId].
  Future<List<Map<String, dynamic>>> list(
    String path, {
    required String table,
    String? parentColumn,
    String? parentId,
    String? itemsKey,
  }) async {
    try {
      final Object? raw = itemsKey == null
          ? await _api.getJsonList(path)
          : (await _api.getJson(path))[itemsKey];
      return await _keepWithWaitingChanges(
        _maps(raw),
        table: table,
        parentColumn: parentColumn,
        parentId: parentId,
      );
    } on Object catch (error) {
      if (!await _servesCache(error)) rethrow;
      final cached = await cachedList(
        table,
        parentColumn: parentColumn,
        parentId: parentId,
      );
      // No copy on the phone: the failure is reported, never an empty list.
      // A list kept empty is a copy (RA-MO-203).
      if (cached.isEmpty && !await listKept(table, parentId: parentId)) {
        rethrow;
      }
      noteCopyServed();
      return cached;
    }
  }

  /// Keeps the server's list as the phone's copy and answers it with the
  /// phone's changes still waiting to be sent.
  ///
  /// RA-MO-342: the server's answer replaced the list, so a row edited,
  /// deleted or added on the phone showed the server's old state (or
  /// vanished) as soon as the server answered, though its change was still
  /// waiting. A row stands for the server's while a change of it waits in
  /// the queue (or was refused and waits for the person), and no longer.
  Future<List<Map<String, dynamic>>> _keepWithWaitingChanges(
    List<Map<String, dynamic>> items, {
    required String table,
    required String? parentColumn,
    required String? parentId,
  }) async {
    final database = _offline?.database;
    if (database == null) return items;
    // Row id → whether its waiting change deletes it.
    final waiting = <String, bool>{};
    for (final change in [
      ...await database.pendingSyncItems(),
      ...await database.blockedSyncItems(),
    ]) {
      final id = change.localEntityId;
      if (id == null ||
          OfflineTables.tableForEntityType(change.entityType) != table) {
        continue;
      }
      waiting[id] = (waiting[id] ?? false) || change.operation == 'delete';
    }
    final serverIds = {for (final item in items) item['id']?.toString()};
    final phoneRows = <String, Map<String, dynamic>>{
      for (final id in waiting.keys.where(serverIds.contains))
        id: ?await database.readCachedItem(table: table, id: id),
    };
    await database.replaceCachedList(
      table: table,
      items: items,
      parentColumn: parentColumn,
      parentId: parentId,
    );
    // The server's rows took the place of the waiting ones: they go back.
    for (final item in items) {
      final id = item['id']?.toString();
      final deleted = waiting[id];
      if (id == null || deleted == null) continue;
      await database.saveCachedItem(
        table: table,
        json: deleted ? item : phoneRows[id] ?? item,
        dirty: true,
        deletedLocally: deleted,
      );
    }
    if (waiting.isEmpty) return items;
    final phoneOnly = [
      for (final row in await database.readCachedList(
        table: table,
        parentColumn: parentColumn,
        parentId: parentId,
      ))
        if (waiting.containsKey(row['id']?.toString()) &&
            !serverIds.contains(row['id']?.toString()))
          row,
    ];
    return [
      for (final item in items)
        if (waiting[item['id']?.toString()] != true)
          phoneRows[item['id']?.toString()] ?? item,
      ...phoneOnly,
    ];
  }

  /// One object kept in [table] under its own `id`.
  Future<Map<String, dynamic>> item(
    String path, {
    required String table,
    required String id,
  }) async {
    try {
      final json = await _api.getJson(path);
      await _offline?.database.saveCachedItem(table: table, json: json);
      return json;
    } on Object catch (error) {
      if (!await _servesCache(error)) rethrow;
      final cached = await cachedItem(table, id);
      if (cached == null) rethrow;
      noteCopyServed();
      return cached;
    }
  }

  /// One JSON object kept whole under [metaKey] (a screen's own payload
  /// that no table models).
  Future<Map<String, dynamic>> blob(
    String path, {
    required String metaKey,
  }) async {
    try {
      final json = await _api.getJson(path);
      await _offline?.database.setMeta(metaKey, jsonEncode(json));
      return json;
    } on Object catch (error) {
      if (!await _servesCache(error)) rethrow;
      final cached = await cachedBlob(metaKey);
      if (cached == null) rethrow;
      noteCopyServed();
      return cached;
    }
  }

  /// A JSON array kept whole under [metaKey]. With [wrapScalars] a list of
  /// plain values (days, ids) is kept as `{'value': …}` rows.
  ///
  /// A list kept empty is a copy (RA-MO-203). With [emptyCopyIsUnknown] it
  /// is not: for a list whose emptiness decides something on its own (the
  /// account's paths send an account with none to the start screen), an
  /// empty copy is no answer, so the failure is reported instead.
  Future<List<Map<String, dynamic>>> blobList(
    String path, {
    required String metaKey,
    String? itemsKey,
    bool wrapScalars = false,
    bool emptyCopyIsUnknown = false,
  }) async {
    try {
      final Object? raw = itemsKey == null
          ? await _api.getJsonList(path)
          : (await _api.getJson(path))[itemsKey];
      final items = wrapScalars && raw is List
          ? [
              for (final value in raw) <String, dynamic>{'value': value},
            ]
          : _maps(raw);
      await _offline?.database.setMeta(metaKey, jsonEncode(items));
      return items;
    } on Object catch (error) {
      if (!await _servesCache(error)) rethrow;
      final cached = await cachedBlobList(metaKey);
      if (cached == null || (emptyCopyIsUnknown && cached.isEmpty)) rethrow;
      noteCopyServed();
      return cached;
    }
  }

  // --- the phone's copy alone, for screens that show it before asking ---

  /// RA-MO-203: whether the server's list for [table] under [parentId] was
  /// kept on this phone, even empty: an empty copy is still a copy.
  Future<bool> listKept(String table, {String? parentId}) =>
      listKeptOn(_offline, table, parentId: parentId);

  /// [listKept] for the data files that read their copy themselves.
  static Future<bool> listKeptOn(
    OfflineSyncService? offline,
    String table, {
    String? parentId,
  }) async {
    final database = offline?.database;
    if (database == null) return false;
    return await database.getMeta(keptListMetaKey(table, parentId)) != null;
  }

  Future<List<Map<String, dynamic>>> cachedList(
    String table, {
    String? parentColumn,
    String? parentId,
  }) async {
    final rows = await _offline?.database.readCachedList(
      table: table,
      parentColumn: parentColumn,
      parentId: parentId,
    );
    return rows ?? const [];
  }

  Future<Map<String, dynamic>?> cachedItem(String table, String id) =>
      _offline?.database.readCachedItem(table: table, id: id) ??
      Future.value(null);

  Future<Map<String, dynamic>?> cachedBlob(String metaKey) async {
    final raw = await _offline?.database.getMeta(metaKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } on FormatException {
      await _offline?.database.deleteMeta(metaKey);
      return null;
    }
  }

  /// Rewrites the phone's copy of a blob (a row kept on the phone joins the
  /// list the screens read).
  Future<void> putBlob(String metaKey, Map<String, dynamic> json) async {
    await _offline?.database.setMeta(metaKey, jsonEncode(json));
  }

  /// Rewrites one row of the phone's copy (dirty: it waits for its queued
  /// create to carry it).
  Future<void> putRow(String table, Map<String, dynamic> json) async {
    await _offline?.database.saveCachedItem(
      table: table,
      json: json,
      dirty: true,
    );
  }

  Future<List<Map<String, dynamic>>?> cachedBlobList(String metaKey) async {
    final raw = await _offline?.database.getMeta(metaKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is List ? _maps(decoded) : null;
    } on FormatException {
      await _offline?.database.deleteMeta(metaKey);
      return null;
    }
  }

  /// A transport failure with a sync service to tell: the phone's copy is
  /// served and the failure is measured (D84), never swallowed.
  Future<bool> _servesCache(Object error) async {
    final offline = _offline;
    if (offline == null || !CachePolicy.shouldUseCache(error)) return false;
    await offline.noteNetworkFailure((error as ApiException).message);
    return true;
  }

  static List<Map<String, dynamic>> _maps(Object? raw) => [
    if (raw is List)
      for (final item in raw)
        if (item is Map) Map<String, dynamic>.from(item),
  ];
}

/// The create a queued row would be sent as, when it is edited before the
/// server named it: the same endpoint, the merged payload.
class PendingCreate {
  const PendingCreate({required this.endpoint, required this.payload});

  final String endpoint;
  final Map<String, dynamic> payload;
}

class OfflineWrites {
  const OfflineWrites(this._api, this._offline);

  final ApiClient _api;
  final OfflineSyncService? _offline;

  static final _random = Random();

  /// An id for a row made on the phone before the server named it.
  static String localId(String entity) =>
      'queued-$entity-${appNow().microsecondsSinceEpoch}-${_random.nextInt(1 << 20)}';

  static bool isLocalId(String id) => id.startsWith('queued-');

  /// The plan's own data: sent now when the server answers; otherwise kept
  /// on the phone as [localJson] (dirty) and queued for the first answer.
  /// Returns the server's row, or [localJson] while it waits.
  Future<Map<String, dynamic>> queued({
    required String entityType,
    required String operation,
    required String method,
    required String endpoint,
    required Map<String, dynamic> payload,
    required Map<String, dynamic> localJson,
    String? table,
    String? metaKey,
    String? planId,
    String? localEntityId,
    bool replacePendingForEntity = false,
    PendingCreate? pendingCreate,
  }) async {
    assert(table != null || metaKey != null, 'a table or a meta key');
    final database = _offline?.database;
    final id = localJson['id']?.toString() ?? '';
    // A row the server has not named yet only changes on the phone while
    // its create was never sent: the create carries the latest shape, and
    // deleting the row drops it. Once the create was sent the server may
    // have the row (its answer lost, or still on the wire), so the change
    // goes after the create as its own (RA-MO-30): never a second create
    // under a new request id, never a dropped create left on the server.
    if (database != null && id.isNotEmpty && isLocalId(id)) {
      if (operation == 'delete') {
        if (await database.discardUnsentLocalEntity(
          table: table ?? '',
          entityType: entityType,
          entityId: id,
        )) {
          await _offline?.refreshStatus();
          return localJson;
        }
      } else if (operation != 'create') {
        final create = pendingCreate;
        if (create == null) {
          throw StateError(
            '$entityType $operation on a queued row needs pendingCreate',
          );
        }
        if (await database.rewriteUnsentSyncItem(
          entityType: entityType,
          operation: 'create',
          localEntityId: id,
          planId: planId,
          endpoint: create.endpoint,
          payload: create.payload,
        )) {
          if (table != null) {
            await database.saveCachedItem(
              table: table,
              json: localJson,
              dirty: true,
            );
          } else if (metaKey != null) {
            await database.setMeta(metaKey, jsonEncode(localJson));
          }
          await _offline?.refreshStatus();
          return localJson;
        }
      }
      if (operation != 'create') {
        return _keepOnPhone(
          database: database,
          entityType: entityType,
          operation: operation,
          method: method,
          endpoint: endpoint,
          payload: payload,
          table: table,
          metaKey: metaKey,
          localJson: localJson,
          planId: planId,
          localEntityId: id,
          replacePendingForEntity: true,
        );
      }
    }
    if (!const {'POST', 'PATCH', 'PUT', 'DELETE'}.contains(method)) {
      throw ArgumentError.value(method, 'method');
    }
    // Audit MOB-08: an older change of this row still waits (refused by a
    // server error, waiting for the network, or in a pass). Sent now, this
    // one went first and the older one replayed after it and won. It waits
    // behind the older one instead (merged into it while that one was never
    // sent), so the queue sends them in the order they were made.
    final entityId = localEntityId ?? id;
    if (database != null && operation != 'create' && entityId.isNotEmpty) {
      final pending = await database.pendingSyncItems();
      final behind = pending.any(
        (item) =>
            item.entityType == entityType && item.localEntityId == entityId,
      );
      if (behind) {
        return _keepOnPhone(
          database: database,
          entityType: entityType,
          operation: operation,
          method: method,
          endpoint: endpoint,
          payload: payload,
          table: table,
          metaKey: metaKey,
          localJson: localJson,
          planId: planId,
          localEntityId: entityId,
          replacePendingForEntity: true,
        );
      }
    }
    // RA-MO-86: one request id from this first try to the queue's resend.
    // A try that fails in transport (a timeout after the server wrote, a
    // reset) may have reached the server, which tells a resend from a new
    // request only by this id; under a new one the row was made twice.
    final requestId = ApiClient.newClientRequestId();
    final json = await send(
      method: method,
      endpoint: endpoint,
      payload: payload,
      requestId: requestId,
    );
    if (json == null) {
      return _keepOnPhone(
        database: database,
        entityType: entityType,
        operation: operation,
        method: method,
        endpoint: endpoint,
        payload: payload,
        table: table,
        metaKey: metaKey,
        localJson: localJson,
        planId: planId,
        localEntityId: localEntityId,
        replacePendingForEntity: replacePendingForEntity,
        sentRequestId: requestId,
      );
    }
    final row = json.isEmpty ? localJson : json;
    if (operation == 'delete') {
      if (table != null) {
        await database?.discardLocalEntity(
          table: table,
          entityType: entityType,
          entityId: id,
        );
      } else if (metaKey != null) {
        await database?.deleteMeta(metaKey);
      }
    } else if (table != null) {
      await database?.saveCachedItem(table: table, json: row);
    } else if (metaKey != null) {
      await database?.setMeta(metaKey, jsonEncode(row));
    }
    return row;
  }

  /// RA-MO-344: what this phone last read of the [fields] an edit of row
  /// [id] changes, sent as `expected`: the server refuses the edit only
  /// when one of those fields changed since (the partner's edit, the
  /// guest's own answer), never for another change to the row. Only fields
  /// the server can check are given ([fields] is the caller's list of them).
  ///
  /// None while a change of the row still waits: the phone's copy holds the
  /// phone's values then, and the waiting change carries its own (an edit
  /// merged into it keeps them; one queued after it would be refused for the
  /// waiting change's own landing). None for a row the server has not named.
  ///
  /// RA-MO-344: while a change of the row waits refused as changed elsewhere,
  /// the read it was made from is still the phone's last read of the row:
  /// a new edit carries that change's `expected`, so it is refused too
  /// instead of going over what changed elsewhere.
  ///
  /// A delete that REPLACES the row's waiting changes ([replacingWaiting]: a
  /// guest's or a task's) is made from the read the oldest of them was made
  /// from, so it carries that change's `expected`, or none when it had none.
  Future<Map<String, Object?>?> lastRead({
    required String entityType,
    required String table,
    required String id,
    required Iterable<String> fields,
    bool replacingWaiting = false,
  }) async {
    final database = _offline?.database;
    if (database == null || isLocalId(id) || id.startsWith('local-')) {
      return null;
    }
    final blocked = await database.blockedSyncItems();
    for (final change in blocked) {
      if (change.entityType != entityType ||
          change.localEntityId != id ||
          !change.refusedAsChangedElsewhere) {
        continue;
      }
      final expected = change.payload['expected'];
      if (expected is Map) return Map<String, Object?>.from(expected);
    }
    final pending = await database.pendingSyncItems();
    for (final change in [...pending, ...blocked]) {
      if (change.entityType != entityType || change.localEntityId != id) {
        continue;
      }
      if (!replacingWaiting) return null;
      for (final waiting in pending) {
        if (waiting.entityType != entityType || waiting.localEntityId != id) {
          continue;
        }
        final expected = waiting.payload['expected'];
        return expected is Map ? Map<String, Object?>.from(expected) : null;
      }
      return null;
    }
    final row = await database.readCachedItem(table: table, id: id);
    if (row == null) return null;
    final read = {
      for (final field in fields)
        if (row.containsKey(field)) field: row[field],
    };
    return read.isEmpty ? null : read;
  }

  /// The one first try of a change the phone keeps (the plan's own data).
  /// Answers the server's row, or null when the change is to wait on the
  /// phone: the caller queues it under [requestId], the id this try went
  /// under, so a resend of a try the server took is not a second change.
  ///
  /// RA-MO-340: while the server is known out of reach no try is made, so
  /// «حفظ بدون نت» does not wait out a timeout first.
  ///
  /// RA-MO-341: every write path that keeps a change on the phone makes its
  /// try here, so a try and its resend are one request to the server. A
  /// server error (5xx) waits too: the server may have done the change, and
  /// a resend under the same id is answered with its first answer.
  Future<Map<String, dynamic>?> send({
    required String method,
    required String endpoint,
    required Map<String, dynamic> payload,
    required String requestId,
  }) async {
    final offline = _offline;
    if (offline != null && offline.serverOutOfReach) return null;
    try {
      return await _api.mutateJson(
        endpoint,
        payload,
        method: method,
        clientRequestId: requestId,
      );
    } on Object catch (error) {
      if (offline == null || !CachePolicy.shouldQueueReplay(error)) rethrow;
      if ((error as ApiException).isNetworkFailure) {
        await offline.noteNetworkFailure(error.message);
      }
      return null;
    }
  }

  Future<Map<String, dynamic>> _keepOnPhone({
    required dynamic database,
    required String entityType,
    required String operation,
    required String method,
    required String endpoint,
    required Map<String, dynamic> payload,
    required String? table,
    required String? metaKey,
    required Map<String, dynamic> localJson,
    required String? planId,
    required String? localEntityId,
    required bool replacePendingForEntity,

    /// The id a try of exactly this change was already sent under, when one
    /// was; the queue resends under it.
    String? sentRequestId,
  }) async {
    if (table != null) {
      await database.saveCachedItem(
        table: table,
        json: localJson,
        dirty: true,
        deletedLocally: operation == 'delete',
      );
    } else if (metaKey != null) {
      await database.setMeta(metaKey, jsonEncode(localJson));
    }
    // RA-MO-31: an edit replaces the waiting edit of the same row, so it
    // carries that edit's fields too (the newest value wins); a second,
    // partial edit (an answer) never drops the first one (a name). Under a
    // new request id: the waiting one may be on the server already.
    final sentPayload = method == 'PATCH' && replacePendingForEntity
        ? <String, dynamic>{
            for (final waiting in [
              ...await database.pendingSyncItems(),
              ...await database.blockedSyncItems(),
            ])
              if (waiting.entityType == entityType &&
                  waiting.operation == operation &&
                  waiting.localEntityId == localEntityId)
                ...waiting.payload,
            ...payload,
          }
        : payload;
    // The sent id stands only for the body that was sent: a body that took
    // a waiting edit's fields is another request (the server refuses one id
    // for two bodies).
    final sameBody = jsonEncode(sentPayload) == jsonEncode(payload);
    await database.enqueueSync(
      entityType: entityType,
      operation: operation,
      endpoint: endpoint,
      method: method,
      payload: sentPayload,
      planId: planId,
      localEntityId: localEntityId,
      replacePendingForEntity: replacePendingForEntity,
      clientRequestId: sameBody ? sentRequestId : null,
    );
    await _offline?.refreshStatus();
    return localJson;
  }

  /// Needs the other side now (a code, an invite, a message, a request to
  /// a provider): when the server is out of reach the failure names the
  /// measured cause and why it cannot wait on the phone.
  Future<Map<String, dynamic>> serverOnly({
    required String reason,
    required String method,
    required String path,
    Map<String, dynamic>? body,
    String? clientRequestId,
  }) async {
    try {
      if (clientRequestId != null) {
        // G38: a resend of the same request is answered with the first
        // answer, never a second effect.
        return await _api.mutateJson(
          path,
          body ?? const {},
          method: method,
          clientRequestId: clientRequestId,
        );
      }
      return switch (method) {
        'GET' => await _api.getJson(path),
        'POST' => await _api.postJson(path, body ?? const {}),
        'PATCH' => await _api.patchJson(path, body ?? const {}),
        'PUT' => await _api.putJson(path, body ?? const {}),
        'DELETE' => await _api.deleteJson(path),
        _ => throw ArgumentError.value(method, 'method'),
      };
    } on ApiException catch (error) {
      if (!error.isNetworkFailure) rethrow;
      await _offline?.noteNetworkFailure(error.message);
      throw ApiException(
        '${error.message} $reason',
        isNetworkFailure: true,
        transportCause: error.transportCause,
        statusCode: error.statusCode,
        serverCode: error.serverCode,
      );
    }
  }
}

class _ServedCount {
  int count = 0;
}
