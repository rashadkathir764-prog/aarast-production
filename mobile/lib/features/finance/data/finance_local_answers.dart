part of 'finance_local_data_source.dart';

/// D72 (backend `LATER_DAYS`): «بعدين» keeps an item answered for a week.
const _answeredLaterFor = Duration(days: 7);

/// D72 on a plan kept on the phone: the owner's answer to an item, kept on
/// the item and read from it as the server does (backend
/// `budget-item-suggestion-policy.ts`), so the plan's money counts it (M32).
extension LocalBudgetItemAnswers on FinanceLocalDataSource {
  /// «ما أحتاجها» (`NOT_NEEDED`) until it is taken back, «بعدين» (`LATER`)
  /// for a week; null takes it back. Nothing else of the item changes. An
  /// item that is not on the plan is not answered (the server's 404).
  Future<void> answerBudgetItem({
    required String weddingPlanId,
    required String categoryId,
    required String? choice,
  }) async {
    final cached = await _read(
      OfflineTables.cachedBudgetCategories,
      categoryId,
    );
    if (cached == null ||
        cached['weddingPlanId']?.toString() != weddingPlanId) {
      throw StateError('Item $categoryId is not on plan $weddingPlanId.');
    }
    final now = appNow();
    await _save(OfflineTables.cachedBudgetCategories, {
      ...cached,
      'suggestion': choice,
      'suggestionUntil': choice == 'LATER'
          ? now.add(_answeredLaterFor).toUtc().toIso8601String()
          : null,
      'updatedAt': now.toIso8601String(),
    }, dirty: true);
  }

  /// MODEL R8, Q11 (D184) on a plan kept on the phone, as the server's
  /// `PATCH /cost-payments/:id/same-money`: «نفس المال» ties the payment to
  /// the money received (it leaves «معك»); «مال آخر» marks it checked. Either
  /// way the question is not asked again.
  Future<void> answerSameMoney({
    required String paymentId,
    required bool same,
    String? sourceId,
  }) async {
    final cached = await _read(OfflineTables.cachedCostPayments, paymentId);
    if (cached == null) {
      throw StateError('Payment $paymentId is not on the phone.');
    }
    final now = appNow();
    await _save(OfflineTables.cachedCostPayments, {
      ...cached,
      if (same) 'viaOwnerSourceId': sourceId,
      'duplicateCheckedAt': now.toUtc().toIso8601String(),
    }, dirty: true);
  }
}

/// D72: the owner's answer kept on an item, `NOT_NEEDED` or `LATER`; null
/// when it has none.
String? _answerOf(Map<String, dynamic> item) => switch (item['suggestion']) {
  'NOT_NEEDED' => 'NOT_NEEDED',
  'LATER' => 'LATER',
  _ => null,
};

/// D72 (backend `isBudgetItemSuggestionHidden`): «ما أحتاجها» keeps the item
/// answered until it is taken back, «بعدين» until its week is over.
bool _answerHides(Map<String, dynamic> item, DateTime now) =>
    switch (_answerOf(item)) {
      'NOT_NEEDED' => true,
      'LATER' =>
        DateTime.tryParse(
              item['suggestionUntil']?.toString() ?? '',
            )?.isAfter(now) ??
            false,
      _ => false,
    };
