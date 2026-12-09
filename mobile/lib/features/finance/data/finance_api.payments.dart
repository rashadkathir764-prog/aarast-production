part of 'finance_api.dart';

// Cost payments.
mixin _FinancePaymentsApi on _FinanceApiCore {
  /// D85: the phone's copy of the payments alone, as the first page.
  Future<FinancePage<CostPayment>> cachedPayments(
    String planId, {
    int limit = 30,
  }) async {
    final cached = await _readCachedPlanList(
      OfflineTables.cachedCostPayments,
      planId,
    );
    return _localPage(
      cached.map(CostPayment.fromJson).toList(),
      page: 1,
      limit: limit,
    );
  }

  Future<FinancePage<CostPayment>> getPlanPayments(
    String planId, {
    int page = 1,
    int limit = 30,
  }) async {
    const table = OfflineTables.cachedCostPayments;
    final path = Uri(
      path: '/api/v1/wedding-plans/$planId/cost-payments',
      queryParameters: {'page': '$page', 'limit': '$limit'},
    ).toString();
    if (FinanceLocalDataSource.isLocalGuestPlanId(planId)) {
      final cached = await _readCachedPlanList(table, planId);
      return _localPage(
        cached.map(CostPayment.fromJson).toList(),
        page: page,
        limit: limit,
      );
    }
    try {
      final json = await _apiClient.getJson(path);
      final result = FinancePage<CostPayment>.fromJson(
        json,
        CostPayment.fromJson,
      );
      if (page == 1) {
        await _offline?.database.replaceCachedList(
          table: table,
          items: _listOfMaps(json['items']),
          parentColumn: 'planId',
          parentId: planId,
        );
      } else {
        for (final item in _listOfMaps(json['items'])) {
          await _cache(table, item);
        }
      }
      return result;
    } on Object catch (error) {
      final cached = await _cachedListOnNetworkFailure(
        error,
        table: table,
        planId: planId,
      );
      if (cached != null) {
        return _localPage(
          cached.map(CostPayment.fromJson).toList(),
          page: page,
          limit: limit,
        );
      }
      rethrow;
    }
  }

  Future<CostPayment> getPayment(String paymentId) async {
    if (paymentId.startsWith('local-')) {
      final cached = await _offline?.database.readCachedItem(
        table: OfflineTables.cachedCostPayments,
        id: paymentId,
      );
      if (cached == null) {
        throw const ApiException('لم نجد الدفعة.');
      }
      return CostPayment.fromJson(cached);
    }
    try {
      final json = await _apiClient.getJson('/api/v1/cost-payments/$paymentId');
      await _cache(OfflineTables.cachedCostPayments, json);
      return CostPayment.fromJson(json);
    } on Object catch (error) {
      if (!CachePolicy.shouldUseCache(error) || _offline == null) rethrow;
      await _offline.noteNetworkFailure((error as ApiException).message);
      final cached = await _offline.database.readCachedItem(
        table: OfflineTables.cachedCostPayments,
        id: paymentId,
      );
      if (cached == null) rethrow;
      OfflineReads.noteCopyServed();
      return CostPayment.fromJson(cached);
    }
  }

  Future<List<CostPayment>> getCostPayments(
    String costId, {
    String? planId,
  }) async {
    if (costId.startsWith('local-')) {
      final cached = await _offline?.database.readCachedList(
        table: OfflineTables.cachedCostPayments,
      );
      return (cached ?? const <Map<String, dynamic>>[])
          .where((item) => item['costId']?.toString() == costId)
          .map(CostPayment.fromJson)
          .toList();
    }
    try {
      final items = await _getJsonMapList('/api/v1/costs/$costId/payments');
      for (final item in items) {
        await _cache(OfflineTables.cachedCostPayments, item);
      }
      return items.map(CostPayment.fromJson).toList();
    } on Object catch (error) {
      if (!CachePolicy.shouldUseCache(error) || _offline == null) rethrow;
      OfflineReads.noteCopyServed();
      await _offline.noteNetworkFailure((error as ApiException).message);
      final cached = await _offline.database.readCachedList(
        table: OfflineTables.cachedCostPayments,
      );
      final filtered = cached
          .where((item) => item['costId']?.toString() == costId)
          .toList();
      if (filtered.isEmpty) rethrow;
      return filtered.map(CostPayment.fromJson).toList();
    }
  }

  Future<CostPayment> createPayment({
    required WeddingCost cost,
    required String amount,
    DateTime? paidAt,
    String? method,
    String? note,
  }) async {
    final paymentAmount = FinanceMoneyRules.assertPositive(amount, 'المبلغ');
    FinanceMoneyRules.assertPaymentWithinRemaining(
      cost: {
        'totalAmount': cost.totalAmount,
        'paidAmount': cost.paidAmount,
        'status': cost.status,
      },
      amount: paymentAmount,
    );
    final payload = {
      'amount': amount.trim(),
      if (paidAt != null) 'paidAt': _dateOnly(paidAt),
      if (_nullableTrimmed(method) != null) 'method': method!.trim(),
      if (_nullableTrimmed(note) != null) 'note': note!.trim(),
    };
    final mutation = _mutation(
      'POST',
      '/api/v1/costs/${cost.id}/payments',
      payload,
    );
    if (FinanceLocalDataSource.isLocalGuestPlanId(cost.weddingPlanId)) {
      return _local.createPayment(cost: cost, payload: payload);
    }
    if (cost.id.startsWith('local-')) {
      final local = await _local.createPayment(cost: cost, payload: payload);
      await _queue(
        entityType: 'cost_payment',
        operation: 'create',
        mutation: mutation,
        localId: local.id,
        planId: cost.weddingPlanId,
      );
      return local;
    }
    try {
      final json = await mutation.send();
      await _cache(OfflineTables.cachedCostPayments, json);
      return CostPayment.fromJson(json);
    } on Object catch (error) {
      if (!CachePolicy.shouldQueueReplay(error) || _offline == null) rethrow;
      final local = await _local.createPayment(cost: cost, payload: payload);
      await _queue(
        entityType: 'cost_payment',
        operation: 'create',
        mutation: mutation,
        localId: local.id,
        planId: cost.weddingPlanId,
      );
      return local;
    }
  }

  /// D174-6 (MODEL R8), Q11: the owner's one answer to «نفس المال أم مال
  /// آخر؟» on a payment someone else made for him and money he recorded as
  /// received of the same amount. `SAME` names the received money it came
  /// from ([sourceId]); `OTHER` is never asked again. Without a connection
  /// the answer waits in the queue, as a payment does (D85); the server
  /// works the money out again from it (C2).
  Future<void> answerSameMoney({
    required String paymentId,
    required String planId,
    required bool same,
    String? sourceId,
  }) async {
    if (FinanceLocalDataSource.isLocalGuestPlanId(planId)) {
      return _local.answerSameMoney(
        paymentId: paymentId,
        same: same,
        sourceId: sourceId,
      );
    }
    final mutation = _mutation(
      'PATCH',
      '/api/v1/cost-payments/$paymentId/same-money',
      {
        'answer': same ? 'SAME' : 'OTHER',
        'sourceId': ?(same ? sourceId : null),
      },
    );
    try {
      await mutation.send();
    } on Object catch (error) {
      if (!CachePolicy.shouldQueueReplay(error) || _offline == null) rethrow;
      await _queue(
        entityType: 'cost_payment',
        operation: 'same_money',
        mutation: mutation,
        localId: paymentId,
        planId: planId,
      );
    }
  }

  Future<CostPayment> reversePayment({
    required CostPayment payment,
    required WeddingCost cost,
    required String reason,
  }) async {
    final payload = {'reason': reason.trim()};
    if (payload['reason']!.isEmpty) {
      throw ApiException(
        ReaderVoice.say('اكتب سبب عكس الدفعة.', 'اكتبي سبب عكس الدفعة.'),
      );
    }
    final mutation = _mutation(
      'POST',
      '/api/v1/cost-payments/${payment.id}/reverse',
      payload,
    );
    if (FinanceLocalDataSource.isLocalGuestPlanId(cost.weddingPlanId)) {
      return _local.reversePayment(
        payment: payment,
        cost: cost,
        reason: reason,
      );
    }
    if (payment.id.startsWith('local-')) {
      final local = await _local.reversePayment(
        payment: payment,
        cost: cost,
        reason: reason,
      );
      await _queue(
        entityType: 'cost_payment',
        operation: 'reverse',
        mutation: mutation,
        localId: local.id,
        planId: cost.weddingPlanId,
      );
      return local;
    }
    try {
      final json = await mutation.send();
      await _cache(OfflineTables.cachedCostPayments, json);
      return CostPayment.fromJson(json);
    } on Object catch (error) {
      if (!CachePolicy.shouldQueueReplay(error) || _offline == null) rethrow;
      final local = await _local.reversePayment(
        payment: payment,
        cost: cost,
        reason: reason,
      );
      await _queue(
        entityType: 'cost_payment',
        operation: 'reverse',
        mutation: mutation,
        localId: local.id,
        planId: cost.weddingPlanId,
      );
      return local;
    }
  }
}
