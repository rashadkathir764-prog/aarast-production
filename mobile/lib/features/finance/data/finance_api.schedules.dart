part of 'finance_api.dart';

/// RA-MO-344: the payment date's fields the server checks an edit or a delete
/// against (the server's list, `SCHEDULE_CHECKABLE_FIELDS`).
const _checkableScheduleFields = {'amount', 'dueDate', 'note', 'remindAt'};

// Payment schedules.
mixin _FinanceSchedulesApi on _FinanceApiCore {
  /// D85: the phone's copy of the due schedules alone.
  Future<List<PaymentSchedule>> cachedDueSchedules(String planId) async {
    final cached = await _readCachedPlanList(
      OfflineTables.cachedPaymentSchedules,
      planId,
    );
    return _dueSchedules(cached);
  }

  Future<List<PaymentSchedule>> getDuePaymentSchedules(String planId) async {
    const table = OfflineTables.cachedPaymentSchedules;
    if (FinanceLocalDataSource.isLocalGuestPlanId(planId)) {
      final cached = await _readCachedPlanList(table, planId);
      return _dueSchedules(cached);
    }
    try {
      final items = await _getJsonMapList(
        '/api/v1/wedding-plans/$planId/payment-schedules/due',
      );
      // D86: the due ones join the phone's copy; the paid and the far ones
      // a cost's own read kept are not thrown away.
      for (final item in items) {
        await _cache(table, item);
      }
      return items.map(PaymentSchedule.fromJson).toList();
    } on Object catch (error) {
      final cached = await _cachedListOnNetworkFailure(
        error,
        table: table,
        planId: planId,
      );
      if (cached != null) return _dueSchedules(cached);
      rethrow;
    }
  }

  Future<List<PaymentSchedule>> getCostSchedules(
    String costId, {
    String? planId,
  }) async {
    if (costId.startsWith('local-')) {
      return _cachedSchedulesForCost(costId);
    }
    try {
      final items = await _getJsonMapList(
        '/api/v1/costs/$costId/payment-schedules',
      );
      for (final item in items) {
        await _cache(OfflineTables.cachedPaymentSchedules, item);
      }
      return items.map(PaymentSchedule.fromJson).toList();
    } on Object catch (error) {
      if (!CachePolicy.shouldUseCache(error) || _offline == null) rethrow;
      OfflineReads.noteCopyServed();
      await _offline.noteNetworkFailure((error as ApiException).message);
      final cached = await _cachedSchedulesForCost(costId);
      if (cached.isEmpty) rethrow;
      return cached;
    }
  }

  Future<PaymentSchedule> createSchedule({
    required WeddingCost cost,
    required String amount,
    required DateTime dueDate,
    String? note,
  }) async {
    final payload = {
      'amount': amount.trim(),
      'dueDate': _dateOnly(dueDate),
      if (_nullableTrimmed(note) != null) 'note': note!.trim(),
    };
    final mutation = _mutation(
      'POST',
      '/api/v1/costs/${cost.id}/payment-schedules',
      payload,
    );
    FinanceMoneyRules.assertPositive(amount, 'المبلغ');
    if (FinanceLocalDataSource.isLocalGuestPlanId(cost.weddingPlanId)) {
      return _local.createSchedule(cost: cost, payload: payload);
    }
    if (cost.id.startsWith('local-')) {
      final local = await _local.createSchedule(cost: cost, payload: payload);
      await _queue(
        entityType: 'payment_schedule',
        operation: 'create',
        mutation: mutation,
        localId: local.id,
        planId: cost.weddingPlanId,
      );
      return local;
    }
    try {
      final json = await mutation.send();
      await _cache(OfflineTables.cachedPaymentSchedules, json);
      return PaymentSchedule.fromJson(json);
    } on Object catch (error) {
      if (!CachePolicy.shouldQueueReplay(error) || _offline == null) rethrow;
      final local = await _local.createSchedule(cost: cost, payload: payload);
      await _queue(
        entityType: 'payment_schedule',
        operation: 'create',
        mutation: mutation,
        localId: local.id,
        planId: cost.weddingPlanId,
      );
      return local;
    }
  }

  Future<PaymentSchedule> updateSchedule({
    required PaymentSchedule schedule,
    required WeddingCost cost,
    required String amount,
    required DateTime dueDate,
    String? note,
    Object? remindAt = const _Keep(),
  }) async {
    final payload = {
      'amount': amount.trim(),
      'dueDate': _dateOnly(dueDate),
      'note': _nullableTrimmed(note),
      // D106: its own reminder day (null: back to the default); omitted
      // when not touched, so a server before D106 receives what it knows.
      if (remindAt is DateTime) 'remindAt': _dateOnly(remindAt),
      if (remindAt == null) 'remindAt': null,
    };
    // RA-MO-240: as an agreement's edit (RA-MO-239), a date's edit sends
    // what the person changed: moving its day from a copy a little old
    // brought back an amount or a note the partner had changed since. The
    // phone's own copy is still rewritten from the whole date.
    final onServer =
        !schedule.id.startsWith('local-') &&
        !FinanceLocalDataSource.isLocalGuestPlanId(cost.weddingPlanId);
    final changes = <String, dynamic>{
      for (final entry in payload.entries)
        if (!onServer ||
            !switch (entry.key) {
              'amount' =>
                num.tryParse('${entry.value}') != null &&
                    num.tryParse('${entry.value}') ==
                        num.tryParse(schedule.amount),
              'dueDate' => entry.value == _dateOnly(schedule.dueDate),
              'note' => entry.value == _nullableTrimmed(schedule.note),
              _ => false,
            })
          entry.key: entry.value,
    };
    if (onServer && changes.isEmpty) return schedule;
    // RA-MO-344: what the edit was made from, for the fields it changes
    // (the server's list in WeddingCostsService.updateSchedule).
    if (onServer) {
      final read = await OfflineWrites(_apiClient, _offline).lastRead(
        entityType: 'payment_schedule',
        table: OfflineTables.cachedPaymentSchedules,
        id: schedule.id,
        fields: changes.keys.where(_checkableScheduleFields.contains),
      );
      if (read != null) changes['expected'] = read;
    }
    final mutation = _mutation(
      'PATCH',
      '/api/v1/payment-schedules/${schedule.id}',
      changes,
    );
    if (FinanceLocalDataSource.isLocalGuestPlanId(cost.weddingPlanId)) {
      return _local.updateSchedule(
        schedule: schedule,
        cost: cost,
        payload: payload,
      );
    }
    // RA-MO-90: an older change to this date still waiting goes first.
    if (schedule.id.startsWith('local-') || await _waitsInQueue(schedule.id)) {
      final local = await _local.updateSchedule(
        schedule: schedule,
        cost: cost,
        payload: payload,
      );
      await _queue(
        entityType: 'payment_schedule',
        operation: 'update',
        mutation: mutation,
        localId: schedule.id,
        planId: cost.weddingPlanId,
      );
      return local;
    }
    try {
      final json = await mutation.send();
      await _cache(OfflineTables.cachedPaymentSchedules, json);
      return PaymentSchedule.fromJson(json);
    } on Object catch (error) {
      if (!CachePolicy.shouldQueueReplay(error) || _offline == null) rethrow;
      final local = await _local.updateSchedule(
        schedule: schedule,
        cost: cost,
        payload: payload,
      );
      await _queue(
        entityType: 'payment_schedule',
        operation: 'update',
        mutation: mutation,
        localId: schedule.id,
        planId: cost.weddingPlanId,
      );
      return local;
    }
  }

  Future<void> deleteSchedule(PaymentSchedule schedule) async {
    if (!schedule.isPending) {
      throw const ApiException('الموعد المدفوع أو الملغي لا يُحذف.');
    }
    // RA-MO-344: what the delete was made from, as an edit's (a date the
    // server has not named, or one whose change still waits, reads nothing).
    final read =
        schedule.id.startsWith('local-') ||
            FinanceLocalDataSource.isLocalGuestPlanId(schedule.weddingPlanId)
        ? null
        : await OfflineWrites(_apiClient, _offline).lastRead(
            entityType: 'payment_schedule',
            table: OfflineTables.cachedPaymentSchedules,
            id: schedule.id,
            fields: _checkableScheduleFields,
          );
    final mutation = _mutation(
      'DELETE',
      '/api/v1/payment-schedules/${schedule.id}',
      {'expected': ?read},
    );
    if (FinanceLocalDataSource.isLocalGuestPlanId(schedule.weddingPlanId)) {
      await _local.markDeleted(
        table: OfflineTables.cachedPaymentSchedules,
        id: schedule.id,
      );
      await _local.refreshScheduleDuesOf(schedule.costId);
      return;
    }
    if (schedule.id.startsWith('local-')) {
      await _local.markDeleted(
        table: OfflineTables.cachedPaymentSchedules,
        id: schedule.id,
      );
      await _local.refreshScheduleDuesOf(schedule.costId);
      await _queue(
        entityType: 'payment_schedule',
        operation: 'delete',
        mutation: mutation,
        localId: schedule.id,
        planId: _requiredPlanId(schedule.weddingPlanId),
      );
      return;
    }
    try {
      await mutation.send();
      await _local.markDeleted(
        table: OfflineTables.cachedPaymentSchedules,
        id: schedule.id,
      );
    } on Object catch (error) {
      if (!CachePolicy.shouldQueueReplay(error) || _offline == null) rethrow;
      await _local.markDeleted(
        table: OfflineTables.cachedPaymentSchedules,
        id: schedule.id,
      );
      await _queue(
        entityType: 'payment_schedule',
        operation: 'delete',
        mutation: mutation,
        localId: schedule.id,
        planId: _requiredPlanId(schedule.weddingPlanId),
      );
    }
  }

  Future<PaymentSchedule> cancelSchedule(PaymentSchedule schedule) async {
    if (schedule.isCancelled) return schedule;
    if (!schedule.isPending) {
      throw const ApiException('تُعكس الدفعة أولًا قبل إلغاء موعد الدفع.');
    }
    final mutation = _mutation(
      'POST',
      '/api/v1/payment-schedules/${schedule.id}/cancel',
      const {},
    );
    if (FinanceLocalDataSource.isLocalGuestPlanId(schedule.weddingPlanId)) {
      return _cancelScheduleLocally(schedule);
    }
    if (schedule.id.startsWith('local-')) {
      final local = await _cancelScheduleLocally(schedule);
      await _queue(
        entityType: 'payment_schedule',
        operation: 'cancel',
        mutation: mutation,
        localId: schedule.id,
        planId: _requiredPlanId(schedule.weddingPlanId),
      );
      return local;
    }
    try {
      final json = await mutation.send();
      await _cache(OfflineTables.cachedPaymentSchedules, json);
      return PaymentSchedule.fromJson(json);
    } on Object catch (error) {
      if (!CachePolicy.shouldQueueReplay(error) || _offline == null) rethrow;
      final local = await _cancelScheduleLocally(schedule);
      await _queue(
        entityType: 'payment_schedule',
        operation: 'cancel',
        mutation: mutation,
        localId: schedule.id,
        planId: _requiredPlanId(schedule.weddingPlanId),
      );
      return local;
    }
  }

  Future<CostPayment> paySchedule({
    required PaymentSchedule schedule,
    required WeddingCost cost,
    DateTime? paidAt,
    String? method,
    String? note,
    String? amount,
  }) async {
    final payload = {
      // D106: what was paid, when it is not what the date asks for.
      if (_nullableTrimmed(amount) != null) 'amount': amount!.trim(),
      if (paidAt != null) 'paidAt': _dateOnly(paidAt),
      if (_nullableTrimmed(method) != null) 'method': method!.trim(),
      if (_nullableTrimmed(note) != null) 'note': note!.trim(),
    };
    final mutation = _mutation(
      'POST',
      '/api/v1/payment-schedules/${schedule.id}/pay',
      payload,
    );
    if (FinanceLocalDataSource.isLocalGuestPlanId(cost.weddingPlanId)) {
      return _local.paySchedule(
        schedule: schedule,
        cost: cost,
        payload: payload,
      );
    }
    if (schedule.id.startsWith('local-')) {
      final local = await _local.paySchedule(
        schedule: schedule,
        cost: cost,
        payload: payload,
      );
      await _queue(
        entityType: 'payment_schedule',
        operation: 'pay',
        mutation: mutation,
        localId: local.id,
        planId: cost.weddingPlanId,
      );
      return local;
    }
    try {
      final json = await mutation.send();
      if (json['payment'] is! Map || json['schedule'] is! Map) {
        throw const FormatException('Invalid payment schedule pay response.');
      }
      final paymentJson = Map<String, dynamic>.from(json['payment'] as Map);
      final scheduleJson = Map<String, dynamic>.from(json['schedule'] as Map);
      await _cache(OfflineTables.cachedCostPayments, paymentJson);
      await _cache(OfflineTables.cachedPaymentSchedules, scheduleJson);
      // D106: paid more than the date asked: the rest, on the agreement.
      if (json['extraPayment'] is Map) {
        await _cache(
          OfflineTables.cachedCostPayments,
          Map<String, dynamic>.from(json['extraPayment'] as Map),
        );
      }
      return CostPayment.fromJson(paymentJson);
    } on Object catch (error) {
      if (!CachePolicy.shouldQueueReplay(error) || _offline == null) rethrow;
      final local = await _local.paySchedule(
        schedule: schedule,
        cost: cost,
        payload: payload,
      );
      await _queue(
        entityType: 'payment_schedule',
        operation: 'pay',
        mutation: mutation,
        localId: local.id,
        planId: cost.weddingPlanId,
      );
      return local;
    }
  }

  Future<List<PaymentSchedule>> _cachedSchedulesForCost(String costId) async {
    final cached = await _offline?.database.readCachedList(
      table: OfflineTables.cachedPaymentSchedules,
    );
    return (cached ?? const <Map<String, dynamic>>[])
        .where((item) => item['costId']?.toString() == costId)
        .map(PaymentSchedule.fromJson)
        .toList();
  }

  Future<PaymentSchedule> _cancelScheduleLocally(
    PaymentSchedule schedule,
  ) async {
    final json = _paymentScheduleJson(
      schedule,
      status: 'CANCELLED',
      paidAt: null,
      updatedAt: appNow(),
    );
    await _offline?.database.saveCachedItem(
      table: OfflineTables.cachedPaymentSchedules,
      json: json,
      dirty: true,
    );
    await _offline?.refreshStatus();
    return PaymentSchedule.fromJson(json);
  }
}

/// «Leave it as it is»: a parameter that may also be set to null on purpose.
class _Keep {
  const _Keep();
}
