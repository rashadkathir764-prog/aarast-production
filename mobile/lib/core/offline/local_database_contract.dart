import 'local_plan_id.dart';
import 'offline_tables.dart';
import 'sync_queue.dart';

/// RA-MO-203: the meta key that says the server's list for [table] under
/// [parentId] was kept on this phone, even empty. Without it a plan with no
/// tasks read offline had «no copy» and showed an error, not «ما فيه مهام».
/// Ends with the parent id, so a plan's markers go with the plan.
String keptListMetaKey(String table, String? parentId) =>
    'kept-list:$table:${parentId ?? '*'}';

/// Every [keptListMetaKey] of [planId] ends with this.
String keptListPlanSuffix(String planId) => ':$planId';

const keptListPrefix = 'kept-list:';

/// RA-MO-319: a plan kept on this phone only (made before signing in). It
/// belongs to no account, so wiping an account's data off the phone keeps
/// it: its guests, tasks and money live in the phone's tables, not in the
/// queue, and nothing else holds them.
bool isPhonePlanId(Object? planId) {
  final value = planId?.toString().trim() ?? '';
  return value.isNotEmpty && isLocalPlanId(value);
}

/// RA-MO-336: the meta keys of [planId]'s money on the phone: its budget,
/// the money picture, the funding, and the «list kept» marker of each money
/// table (left behind, a marker reads the wiped list as «kept empty»).
List<String> planMoneyMetaKeys(String planId) => [
  'money_budget:$planId',
  'money-summary:$planId',
  'money-funding:$planId',
  'funding:$planId',
  for (final table in OfflineTables.planMoneyCacheTables)
    keptListMetaKey(table, planId),
];

/// The column that names a row's plan in a plan-scoped [table].
String planColumnOf(String table) =>
    table == OfflineTables.cachedWeddingPlans ? 'id' : 'planId';

/// RA-MO-319: a meta key of a phone plan: a plan's own keys (its budget, its
/// copies, its «list kept» markers) end with `:<planId>`.
bool isPhonePlanMetaKey(String key) =>
    isPhonePlanId(key.substring(key.lastIndexOf(':') + 1));

abstract class LocalDatabase {
  Future<void> initialize();

  Future<void> setMeta(String key, String value);

  Future<String?> getMeta(String key);

  Future<void> deleteMeta(String key);

  Future<void> saveCachedItem({
    required String table,
    required Map<String, dynamic> json,
    bool dirty = false,
    bool deletedLocally = false,
    DateTime? now,
  });

  Future<void> replaceCachedList({
    required String table,
    required List<Map<String, dynamic>> items,
    String? parentColumn,
    String? parentId,
    bool preserveDirty = true,
  });

  Future<List<Map<String, dynamic>>> readCachedList({
    required String table,
    String? parentColumn,
    String? parentId,
  });

  Future<Map<String, dynamic>?> readCachedItem({
    required String table,
    required String id,
  });

  Future<void> markCachedItemClean({
    required String table,
    required String id,
    Map<String, dynamic>? remoteJson,
  });

  Future<void> replaceCachedItemId({
    required String table,
    required String localId,
    required Map<String, dynamic> remoteJson,
  });

  Future<SyncQueueItem> enqueueSync({
    required String entityType,
    required String operation,
    required String endpoint,
    required String method,
    required Map<String, dynamic> payload,

    /// Explicit queue ownership. Plan-scoped entity types require a non-null
    /// id; account-scoped types require an explicit null.
    required String? planId,
    String? localEntityId,
    bool replacePendingForEntity = false,
    bool replaceAllPendingForEntity = false,
    String? clientRequestId,
    DateTime? queueCreatedAt,
  });

  Future<List<SyncQueueItem>> pendingSyncItems();

  Future<List<SyncQueueItem>> blockedSyncItems();

  /// The item waits for another try. [spendsAttempt] false (RA-MO-343): the
  /// failure said «not now» (no network, a gateway down, too many requests),
  /// nothing about the change, so its retry budget stays as it was.
  Future<void> markSyncItemFailed(
    String id,
    String error, {
    bool spendsAttempt = true,
  });

  /// RA-MO-30: the item is about to go on the wire. Marks it
  /// [SyncQueueItem.sent] and answers false, changing nothing, when it is
  /// gone or no longer waiting (rewritten or dropped meanwhile), so the
  /// caller skips it. One statement.
  Future<bool> markSyncItemSending(String id);

  /// A [SyncQueueItem.sent] row left by a pass that never finished (the app
  /// killed mid-request, the session changed, the server asked for an
  /// update) is otherwise never sent again, refused or dropped. Called before
  /// a pass reads the queue, when no other pass can be sending: every such
  /// row becomes [SyncQueueItem.failed]. It stays "may be on server"
  /// (RA-MO-30), is resent under the same request id so the server replays
  /// its first answer, and its retry budget is not spent. Answers how many
  /// rows came back. One statement.
  Future<int> recoverInterruptedSyncItems();

  /// RA-MO-30: rewrites the waiting [operation] item of [localEntityId] in
  /// place (same request id, same place in the queue) only when the server
  /// cannot have it (`!mayBeOnServer`): never sent, or refused on its only
  /// attempt (then requeued). Answers false, changing nothing, otherwise:
  /// the caller queues a separate change after it. One statement.
  Future<bool> rewriteUnsentSyncItem({
    required String entityType,
    required String operation,
    required String localEntityId,
    required String? planId,
    required String endpoint,
    required Map<String, dynamic> payload,
  });

  /// RA-MO-30: [discardLocalEntity], only when the entity's create cannot be
  /// on the server. Answers false, changing nothing, when it may be: the
  /// caller queues a delete after it. One transaction.
  Future<bool> discardUnsentLocalEntity({
    required String table,
    required String entityType,
    required String entityId,
  });

  /// Marks an item as permanently rejected so it is never auto-replayed.
  /// [code] is the server's code for the refusal, when it gave one.
  Future<void> markSyncItemBlocked(String id, String error, {String? code});

  /// Explicitly requeues permanently blocked work after the user requests a
  /// retry. Automatic sync must never replay blocked items. An item that
  /// may be on the server stays marked so (RA-MO-30): it comes back
  /// [SyncQueueItem.failed], the rest [SyncQueueItem.queued]. An item
  /// refused as changed elsewhere
  /// ([SyncQueueItem.refusedAsChangedElsewhere]) stays blocked: made from
  /// an old read, it is refused again.
  Future<int> requeueBlockedSyncItems();

  /// Removes a local-only entity and every unsynced operation for it. Mobile
  /// implementations must perform this as one transaction.
  Future<void> discardLocalEntity({
    required String table,
    required String entityType,
    required String entityId,
  });

  /// Deletes one guest/account plan graph while preserving user and other
  /// plan cache rows.
  Future<void> deletePlanGraph(String planId);

  /// RA-MO-336: removes only [planId]'s money from the phone (its budget,
  /// agreements, payments, dates, funding and the home's summary, with
  /// their meta), keeping the plan and everything that is not money. For a
  /// participant whose right to the money was withdrawn. The sync queue is
  /// not touched: what waits in it is refused by the server and reaches the
  /// person as a change that did not go through.
  Future<void> deletePlanMoney(String planId);

  Future<void> markSyncItemSynced(String id);

  /// After a queued create syncs and the server assigns a real id, every
  /// still-pending payload/endpoint referencing the local id must be
  /// rewritten — otherwise dependent writes replay with ids the server
  /// has never seen and fail forever.
  Future<void> rewriteQueuedReferences({
    required String localId,
    required String remoteId,
  });

  Future<int> pendingSyncCount();

  Future<Set<String>> pendingEntityKeys();

  /// Deletes every cached row, every queued sync item and all local meta,
  /// except a phone plan's rows and meta ([isPhonePlanId], RA-MO-319).
  ///
  /// Called on logout and when a different account signs in on the same
  /// device, so financial data never leaks across accounts.
  Future<void> wipeAll();

  /// Deletes every cached row and all local meta except [keepMetaKey] and a
  /// phone plan's rows and meta (RA-MO-319), and keeps the queued sync
  /// items (C58). Used when a session expires: the
  /// queue replays only when the same account signs in again, and any other
  /// account wipes it first.
  Future<void> wipeCacheKeepingQueue({required String keepMetaKey});
}
