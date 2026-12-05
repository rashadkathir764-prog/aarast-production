import '../../../core/utils/plan_day.dart';
import 'money_plan.dart';
import 'wedding_cost.dart';

export 'money_plan.dart';

class MoneySummary {
  const MoneySummary({
    required this.planId,
    this.currency = 'YER',
    this.currencyLocked,
    this.budgetVersion,
    this.budget = const MoneyBudgetSummary(),
    this.costs = const MoneyCostsSummary(),
    this.paymentSchedules = const MoneySchedulesSummary(),
    this.categories = const [],
    this.warnings = const [],
    this.permissions = const MoneyPermissions(),
    this.funding,
    this.mahr,
    this.payers = const [],
    this.expected,
    this.outstanding,
    this.obligations = const [],
    this.duesByMonth,
    this.coverage,
    this.family,
    this.bookingFellThrough = const [],
    this.duplicateSuspects = const [],
  });

  factory MoneySummary.empty(String planId, {String currency = 'YER'}) {
    return MoneySummary(planId: planId, currency: currency);
  }

  factory MoneySummary.fromJson(Map<String, dynamic> json) {
    return MoneySummary(
      planId:
          json['planId']?.toString() ?? json['weddingPlanId']?.toString() ?? '',
      currency: json['currency']?.toString() ?? 'YER',
      currencyLocked: json['currencyLocked'] is bool
          ? json['currencyLocked'] as bool
          : null,
      budgetVersion: switch (json['budgetVersion']) {
        final String version when version.isNotEmpty => version,
        _ => null,
      },
      budget: MoneyBudgetSummary.fromJson(_map(json['budget'])),
      costs: MoneyCostsSummary.fromJson(_map(json['costs'])),
      paymentSchedules: MoneySchedulesSummary.fromJson(
        _map(json['paymentSchedules']),
      ),
      categories: _listOfMaps(
        json['categories'],
      ).map(MoneyCategorySummary.fromJson).toList(),
      warnings: _listOfMaps(
        json['warnings'],
      ).map(MoneyWarning.fromJson).toList(),
      permissions: MoneyPermissions.fromJson(_map(json['permissions'])),
      funding: json['funding'] is Map
          ? MoneyFundingSummary.fromJson(_map(json['funding']))
          : null,
      mahr: json['mahr'] is Map
          ? MoneyMahrSummary.fromJson(_map(json['mahr']))
          : null,
      payers: _listOfMaps(
        json['payers'],
      ).map(MoneyPayerSummary.fromJson).toList(),
      expected: json['expected'] is Map
          ? MoneyExpected.fromJson(_map(json['expected']))
          : null,
      outstanding: json['outstanding'] is Map
          ? MoneyOutstanding.fromJson(_map(json['outstanding']))
          : null,
      obligations: [
        for (final line in _listOfMaps(json['obligations']))
          ?MoneyObligation.fromJson(line),
      ],
      duesByMonth: json['duesByMonth'] is Map
          ? MoneyDuesByMonth.fromJson(_map(json['duesByMonth']))
          : null,
      coverage: MoneyCoverage.fromJson(json['coverage']),
      family: json['family'] is List
          ? _listOfMaps(json['family']).map(MoneyContributor.fromJson).toList()
          : null,
      bookingFellThrough: [
        for (final item in _listOfMaps(json['bookingFellThrough']))
          ?MoneyBookingFellThrough.fromJson(item),
      ],
      duplicateSuspects: [
        for (final item in _listOfMaps(json['duplicateSuspects']))
          ?MoneyDuplicateSuspect.fromJson(item),
      ],
    );
  }

  final String planId;
  final String currency;

  /// RA-BE-23: the server's rule for when [currency] no longer changes (any
  /// agreement or funding source, the mahr's included). Null from a server
  /// before it, for a reader who is not the owner, or for a plan kept on the
  /// phone; see [currencyFixed].
  final bool? currencyLocked;

  /// D112 (Q-4): what the budget held when the server answered (its total,
  /// currency and items), for the plan's owner. A budget save sends it back
  /// and is refused when the budget changed since. Null for any other
  /// reader, an older server, and a picture the phone worked out itself.
  final String? budgetVersion;

  /// Whether the currency is fixed: the server's word, else (an older
  /// server, a phone-only plan) whether an agreement exists.
  bool get currencyFixed => currencyLocked ?? costs.count > 0;

  final MoneyBudgetSummary budget;
  final MoneyCostsSummary costs;
  final MoneySchedulesSummary paymentSchedules;
  final List<MoneyCategorySummary> categories;
  final List<MoneyWarning> warnings;
  final MoneyPermissions permissions;

  /// Money in versus money committed. Only the plan owner receives it.
  final MoneyFundingSummary? funding;

  /// The plan's mahr as the server reads it (a06, C1): the groom's agreement
  /// with the bride's family, or the bride's mahr coming in. Null before it
  /// is recorded, or for a reader who may not see it.
  final MoneyMahrSummary? mahr;

  /// G14: what each payer agreed to and paid, by each item's payer.
  final List<MoneyPayerSummary> payers;

  /// D105, D109: what the wedding is expected to cost. Null from a server
  /// before D102.
  final MoneyExpected? expected;

  /// D102: what is left to pay, and on whom.
  final MoneyOutstanding? outstanding;

  /// D102, D106: everything still to pay, one line each (loans: the owner's).
  final List<MoneyObligation> obligations;

  /// D102: the wedding's dues by month.
  final MoneyDuesByMonth? duesByMonth;

  /// D103: whether the owner's money covers what is on him, in time. Null
  /// for anyone but the owner, and before a source of money is recorded.
  final MoneyCoverage? coverage;

  /// D108: the family, person by person (the owner's only).
  final List<MoneyContributor>? family;

  /// RA-BE-138 (Q-34 (ب)): the agreements whose booking the provider
  /// declined or cancelled. They stay in «اتفقت على»; «يحتاج انتباهك» names
  /// them with «احذف البند؟». Empty from an older server.
  final List<MoneyBookingFellThrough> bookingFellThrough;

  /// D174-6 (MODEL R8): «قد يكون مكررًا» until the owner answers «نفس المال؟».
  /// Empty for anyone else, and from a server before contract 2.
  final List<MoneyDuplicateSuspect> duplicateSuspects;

  /// The groom's mahr item (outside the budget), if the plan has one.
  MoneyCategorySummary? get mahrCategory =>
      categories.where((category) => category.isMahr).firstOrNull;

  /// The wedding's own items: every item but the mahr's (C1).
  List<MoneyCategorySummary> get weddingCategories => [
    for (final category in categories)
      if (!category.isMahr) category,
  ];

  String get weddingPlanId => planId;
  bool get hasAnyData =>
      moneyValue(budget.total) > 0 ||
      moneyValue(costs.total) > 0 ||
      categories.isNotEmpty ||
      paymentSchedules.upcomingCount > 0 ||
      paymentSchedules.overdueCount > 0;
  bool get hasBudget => budget.total != null;

  /// D114: the wedding's own agreements, what was paid and what is left of
  /// them, the mahr apart, whichever way the budget counts it. With the mahr
  /// outside the budget they are [budget]'s figures; inside, the groom's
  /// mahr ([mahr], which pays) is taken back out of them.
  num get weddingAgreed => _weddingOnly(budget.confirmedCost, mahr?.total);
  num get weddingPaid => _weddingOnly(budget.paid, mahr?.settled);
  num get weddingOutstanding =>
      _weddingOnly(budget.outstanding, mahr?.remaining);

  num _weddingOnly(String inBudget, String? ofMahr) {
    final value = moneyValue(inBudget);
    if (!budget.includesMahr || mahr?.side != MahrSide.pays) return value;
    return value - moneyValue(ofMahr);
  }

  /// Categories whose confirmed costs passed their allocation, from the
  /// server's CATEGORY_EXCEEDED warnings, with the overrun amount.
  List<({String name, String? overrun})> get exceededCategories => [
    for (final warning in warnings)
      if (warning.type == 'CATEGORY_EXCEEDED')
        (
          name:
              categories
                  .where(
                    (category) => category.categoryId == warning.categoryId,
                  )
                  .firstOrNull
                  ?.name ??
              'بند',
          overrun: warning.amount,
        ),
  ];

  double get confirmedRatio {
    final total = moneyValue(budget.total);
    if (total <= 0) return 0;
    return (moneyValue(budget.confirmedCost) / total).clamp(0.0, 10.0);
  }

  String get healthStatus {
    if (!hasBudget) return 'UNSET';
    if (moneyValue(budget.remaining) < 0) return 'OVER_BUDGET';
    if (warnings.any((warning) => warning.severity == 'DANGER')) {
      return 'DANGER';
    }
    if (confirmedRatio >= .85 ||
        warnings.any((warning) => warning.severity == 'WARNING')) {
      return 'WARNING';
    }
    return 'SAFE';
  }
}

/// D174-6 (MODEL R8): money he recorded as received from the family and a
/// payment someone else made for him, of one amount within three days.
class MoneyDuplicateSuspect {
  const MoneyDuplicateSuspect({
    required this.sourceId,
    required this.paymentId,
    required this.amount,
  });

  static MoneyDuplicateSuspect? fromJson(Map<String, dynamic> json) {
    final sourceId = json['sourceId']?.toString() ?? '';
    final paymentId = json['paymentId']?.toString() ?? '';
    if (sourceId.isEmpty || paymentId.isEmpty) return null;
    return MoneyDuplicateSuspect(
      sourceId: sourceId,
      paymentId: paymentId,
      amount: json['amount']?.toString() ?? '0',
    );
  }

  final String sourceId;
  final String paymentId;
  final String amount;
}

/// RA-BE-138: one agreement whose booking fell through, as the server names it.
class MoneyBookingFellThrough {
  const MoneyBookingFellThrough({
    required this.weddingCostId,
    required this.title,
    required this.amount,
  });

  /// Null for a row without its agreement's id (nothing to open).
  static MoneyBookingFellThrough? fromJson(Map<String, dynamic> json) {
    final id = json['weddingCostId']?.toString() ?? '';
    if (id.isEmpty) return null;
    return MoneyBookingFellThrough(
      weddingCostId: id,
      title: json['title']?.toString() ?? '',
      amount: json['amount']?.toString() ?? '0',
    );
  }

  final String weddingCostId;
  final String title;
  final String amount;
}

class MoneyFundingSummary {
  const MoneyFundingSummary({
    this.total = '0',
    this.received = '0',
    this.pledged = '0',
    this.spent = '0',
    this.availableCash = '0',
    this.unrecordedSpend = '0',
    this.shortfall,
    this.loanTotal = '0',
    this.loanRepaid = '0',
    this.loanOutstanding = '0',
    this.loanDebt = '0',
    this.loanUnplanned = const [],
    this.overdueLoanRepayments = 0,
    this.overduePledges = 0,
    this.sourcesCount = 0,
  });

  factory MoneyFundingSummary.fromJson(Map<String, dynamic> json) {
    return MoneyFundingSummary(
      total: json['total']?.toString() ?? '0',
      received: json['received']?.toString() ?? '0',
      pledged: json['pledged']?.toString() ?? '0',
      spent: json['spent']?.toString() ?? '0',
      availableCash: json['availableCash']?.toString() ?? '0',
      unrecordedSpend: json['unrecordedSpend']?.toString() ?? '0',
      loanDebt: json['loanDebt']?.toString() ?? '0',
      loanUnplanned: [
        for (final loan in _listOfMaps(json['loanUnplanned']))
          (
            sourceId: loan['sourceId']?.toString() ?? '',
            amount: loan['amount']?.toString() ?? '0',
          ),
      ],
      shortfall: _nullableString(json['shortfall']),
      loanTotal: json['loanTotal']?.toString() ?? '0',
      loanRepaid: json['loanRepaid']?.toString() ?? '0',
      loanOutstanding: json['loanOutstanding']?.toString() ?? '0',
      overdueLoanRepayments:
          int.tryParse(json['overdueLoanRepayments']?.toString() ?? '') ?? 0,
      overduePledges:
          int.tryParse(json['overduePledges']?.toString() ?? '') ?? 0,
      sourcesCount: int.tryParse(json['sourcesCount']?.toString() ?? '') ?? 0,
    );
  }

  /// Pledged plus received.
  final String total;
  final String received;
  final String pledged;

  /// D59: what the owner's own money paid (c05 «صرفت»): received is spent
  /// plus in hand.
  final String spent;

  /// «معك» (D104, MODEL R1): received, less what the owner's own money paid
  /// (on agreements cancelled since too), less what he repaid on loans;
  /// never below zero. What someone else paid for the owner never left the
  /// owner's hands (D59), unless he answered «نفس المال» (D174-6).
  final String availableCash;

  /// MODEL R1: «سجّلت دفعات أكثر مما وصلك بـ», what «معك» would be below 0.
  final String unrecordedSpend;

  /// D174-3 (contract 2): what the money in hand lacks by the wedding day,
  /// promised money apart; null when it covers.
  final String? shortfall;

  /// MODEL R2, R7: «سُلف تردّها»: planned repayments and what has no plan.
  final String loanDebt;

  /// R7: «بلا مواعيد سداد», loan by loan (in no walk).
  final List<({String sourceId, String amount})> loanUnplanned;
  final String loanTotal;

  /// What he repaid on loans (it left his hands, D104).
  final String loanRepaid;
  final String loanOutstanding;
  final int overdueLoanRepayments;

  /// Promised money whose day passed without it arriving («متأخر»).
  final int overduePledges;
  final int sourcesCount;

  /// RA-MO-171 (D86): «وصلك» and «معك» on the same list the sections under
  /// them sum ([listedReceived], the received sources the phone holds),
  /// when it holds one; else this summary's own. Offline the summary is the
  /// server's last copy, without a source added since, and the head said
  /// one figure while its section said another. «معك» is what came in less
  /// what left (D104), never below zero.
  ({num received, num cash}) headOn(num? listedReceived) {
    if (listedReceived == null) {
      return (received: moneyValue(received), cash: moneyValue(availableCash));
    }
    final left = listedReceived - moneyValue(spent) - moneyValue(loanRepaid);
    return (received: listedReceived, cash: left < 0 ? 0 : left);
  }
}

/// The plan's mahr (a06, C1), one shape for both sides.
class MoneyMahrSummary {
  const MoneyMahrSummary({
    required this.side,
    required this.total,
    required this.settled,
    required this.remaining,
    this.nextDueAt,
    this.complete = false,
    this.deferredAmount,
    this.deferredDueDate,
  });

  /// The mahr as the server sends it, or null when it does not say whose
  /// side it is on (RA-MO-321): a missing or unknown side was read as
  /// «يدفع», and a bride's mahr, which she receives, was drawn as one she
  /// pays.
  static MoneyMahrSummary? fromJson(Map<String, dynamic> json) {
    final side = switch (json['side']?.toString()) {
      'PAYS' => MahrSide.pays,
      'RECEIVES' => MahrSide.receives,
      _ => null,
    };
    if (side == null) return null;
    return MoneyMahrSummary(
      side: side,
      total: json['total']?.toString() ?? '0',
      settled: json['settled']?.toString() ?? '0',
      remaining: json['remaining']?.toString() ?? '0',
      // A day, read as the server keeps it (Sana'a).
      nextDueAt: planDayFromJson(json['nextDueAt']),
      complete: json['complete'] == true,
      deferredAmount: json['deferred'] is Map
          ? _nullableString((json['deferred'] as Map)['amount'])
          : null,
      deferredDueDate: json['deferred'] is Map
          ? planDayFromJson((json['deferred'] as Map)['dueDate'])
          : null,
    );
  }

  /// D171, D174-2: the groom's deferred part (مؤخّر) as agreed, and its one
  /// day (null: none set). Null without one, on the bride's side, and from
  /// a server before contract 2.
  final String? deferredAmount;
  final DateTime? deferredDueDate;

  /// The groom pays it to the bride's family; the bride receives it.
  final MahrSide side;
  final String total;

  /// Handed over (the groom) or received (the bride).
  final String settled;
  final String remaining;

  /// When the rest is due (the groom) or expected (the bride).
  final DateTime? nextDueAt;
  final bool complete;
}

enum MahrSide { pays, receives }

/// G14: one payer's agreements and payments («الوالد دفع 2,200,000 ر.ي»).
class MoneyPayerSummary {
  const MoneyPayerSummary({
    this.payer,
    this.payerName,
    this.ownerMoney = true,
    this.agreed = '0',
    this.paid = '0',
    this.outstanding = '0',
    this.costsCount = 0,
  });

  factory MoneyPayerSummary.fromJson(Map<String, dynamic> json) {
    return MoneyPayerSummary(
      payer: _nullableString(json['payer']),
      payerName: _nullableString(json['payerName']),
      ownerMoney: json['ownerMoney'] != false,
      agreed: json['agreed']?.toString() ?? '0',
      paid: json['paid']?.toString() ?? '0',
      outstanding: json['outstanding']?.toString() ?? '0',
      costsCount: intOrNull(json['costsCount']) ?? 0,
    );
  }

  /// GROOM, BRIDE, FAMILY, SHARED, OTHER, or null when no payer was set.
  final String? payer;
  final String? payerName;

  /// D59 (the server's rule): the group's payments came out of the plan
  /// owner's own money; false when someone else paid for the owner.
  final bool ownerMoney;
  final String agreed;
  final String paid;
  final String outstanding;
  final int costsCount;
}

class MoneyBudgetSummary {
  const MoneyBudgetSummary({
    this.total,
    this.allocated = '0',
    this.unallocated,
    this.confirmedCost = '0',
    this.paid = '0',
    this.paidByOwner = '0',
    this.paidByOthers = '0',
    this.outstanding = '0',
    this.count = 0,
    this.remaining,
    this.includesMahr = false,
    this.prepBudget,
    this.marriageBudget,
  });

  factory MoneyBudgetSummary.fromJson(Map<String, dynamic> json) {
    return MoneyBudgetSummary(
      // D114: a server before it does not send it: the mahr is outside.
      includesMahr: json['includesMahr'] == true,
      prepBudget: _nullableString(json['prepBudget']),
      marriageBudget: _nullableString(json['marriageBudget']),
      total: _nullableString(json['total'] ?? json['amount']),
      allocated: json['allocated']?.toString() ?? '0',
      unallocated: _nullableString(json['unallocated']),
      confirmedCost: json['confirmedCost']?.toString() ?? '0',
      paid: json['paid']?.toString() ?? '0',
      paidByOwner: json['paidByOwner']?.toString() ?? '0',
      paidByOthers: json['paidByOthers']?.toString() ?? '0',
      outstanding: json['outstanding']?.toString() ?? '0',
      count: intOrNull(json['count']) ?? 0,
      remaining: _nullableString(json['remaining']),
    );
  }

  final String? total;

  /// D170 (MODEL R4): «ميزانية التجهيزات», never with the mahr; null without
  /// a budget, while the mahr inside it is not agreed, and from a server
  /// before contract 2.
  final String? prepBudget;

  /// «ميزانية الزواج»: the prep budget and the mahr; null while either is
  /// unknown.
  final String? marriageBudget;

  /// D114: the groom counts the mahr inside the budget, so [confirmedCost],
  /// [paid], [outstanding], [remaining] and [unallocated] hold it. False on
  /// a plan that receives the mahr, and from a server before D114.
  final bool includesMahr;
  final String allocated;

  /// The budget less the allocations (and the mahr's expected cost when
  /// [includesMahr]); negative when the allocations no longer fit.
  final String? unallocated;

  /// The wedding's agreements: the mahr item is outside the budget (C1),
  /// unless [includesMahr].
  final String confirmedCost;

  /// What was paid of the budget's agreements (c01 «عرسك · دفعت»).
  final String paid;

  /// D59: of [paid], what the owner's own money paid and what others paid.
  final String paidByOwner;
  final String paidByOthers;

  /// The budget's agreements not paid yet.
  final String outstanding;

  /// How many wedding agreements there are, the mahr's never among them
  /// (RA-MO-147: «سجّل أول اتفاق» means the first with a provider).
  final int count;
  final String? remaining;
}

class MoneyCostsSummary {
  const MoneyCostsSummary({
    this.total = '0',
    this.paid = '0',
    this.paidByOwner = '0',
    this.paidByOthers = '0',
    this.paidOnCancelled = '0',
    this.outstanding = '0',
    this.count = 0,
  });

  factory MoneyCostsSummary.fromJson(Map<String, dynamic> json) {
    return MoneyCostsSummary(
      total: json['total']?.toString() ?? '0',
      paid: json['paid']?.toString() ?? '0',
      paidByOwner: json['paidByOwner']?.toString() ?? '0',
      paidByOthers: json['paidByOthers']?.toString() ?? '0',
      paidOnCancelled: json['paidOnCancelled']?.toString() ?? '0',
      outstanding: json['outstanding']?.toString() ?? '0',
      count: intOrNull(json['count']) ?? 0,
    );
  }

  /// MODEL R1: «منها على اتفاق ملغى», what his money paid on agreements
  /// cancelled since.
  final String paidOnCancelled;

  final String total;

  /// Every payment, whoever made it.
  final String paid;

  /// D59: what the owner's own money paid («دفعت أنت»).
  final String paidByOwner;

  /// D59: what the other party, the family or others paid for the owner
  /// («دفع عنك …»), by payer in [MoneySummary.payers].
  final String paidByOthers;
  final String outstanding;
  final int count;
}

class MoneySchedulesSummary {
  const MoneySchedulesSummary({
    this.totalCount = 0,
    this.upcomingCount = 0,
    this.overdueCount = 0,
    this.paidCount = 0,
    this.next,
  });

  factory MoneySchedulesSummary.fromJson(Map<String, dynamic> json) {
    return MoneySchedulesSummary(
      totalCount: intOrNull(json['totalCount']) ?? 0,
      upcomingCount: intOrNull(json['upcomingCount']) ?? 0,
      overdueCount: intOrNull(json['overdueCount']) ?? 0,
      paidCount: intOrNull(json['paidCount']) ?? 0,
      next: json['next'] is Map
          ? PaymentSchedule.fromJson(
              Map<String, dynamic>.from(json['next'] as Map),
            )
          : null,
    );
  }

  final int totalCount;
  final int upcomingCount;
  final int overdueCount;
  final int paidCount;
  final PaymentSchedule? next;
}

class MoneyCategorySummary {
  const MoneyCategorySummary({
    required this.categoryId,
    required this.name,
    this.allocatedAmount,
    this.confirmedCost = '0',
    this.paid = '0',
    this.outstanding = '0',
    this.remainingAllocation,
    this.costsCount = 0,
    this.isMahr = false,
    this.providerCategoryIds = const [],
    this.estimatedAmount,
    this.estimate,
    this.estimateFromAllocation = false,
    this.expectedCost,
    this.estimateLeft,
    this.costKnown,
    this.suggestion,
    this.suggestionHidden = false,
  });

  factory MoneyCategorySummary.fromJson(Map<String, dynamic> json) {
    final providerCategoryIds = json['providerCategoryIds'];
    return MoneyCategorySummary(
      categoryId: json['categoryId']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      isMahr: json['kind']?.toString() == 'MAHR',
      allocatedAmount: _nullableString(json['allocatedAmount']),
      confirmedCost: json['confirmedCost']?.toString() ?? '0',
      paid: json['paid']?.toString() ?? '0',
      outstanding: json['outstanding']?.toString() ?? '0',
      remainingAllocation: _nullableString(json['remainingAllocation']),
      costsCount: intOrNull(json['costsCount']) ?? 0,
      providerCategoryIds: providerCategoryIds is List
          ? [for (final id in providerCategoryIds) ?stringOrNull(id)]
          : const [],
      estimatedAmount: _nullableString(json['estimatedAmount']),
      estimate: _nullableString(json['estimate']),
      estimateFromAllocation: json['estimateSource'] == 'ALLOCATION',
      expectedCost: _nullableString(json['expectedCost']),
      estimateLeft: _nullableString(json['estimateLeft']),
      costKnown: json['costKnown'] is bool ? json['costKnown'] as bool : null,
      suggestion: switch (json['suggestion']) {
        'NOT_NEEDED' => 'NOT_NEEDED',
        'LATER' => 'LATER',
        _ => null,
      },
      suggestionHidden: json['suggestionHidden'] == true,
    );
  }

  /// D72: the owner's answer to the home's suggestion of this item,
  /// `NOT_NEEDED` («لا أحتاجه») or `LATER` («لاحقًا»); null: not answered.
  final String? suggestion;

  /// The answer keeps it off the home now (a LATER past its week does
  /// not).
  final bool suggestionHidden;

  final String categoryId;
  final String name;
  final String? allocatedAmount;
  final String confirmedCost;
  final String paid;
  final String outstanding;
  final String? remainingAllocation;
  final int costsCount;

  /// The groom's mahr item: outside the wedding budget (C1).
  final bool isMahr;

  /// D109: the owner's own estimate («تقديرك»), apart from the allocation.
  final String? estimatedAmount;

  /// The estimate the rules use: his, else the allocation
  /// ([estimateFromAllocation]). Null: none (or a server before D109).
  final String? estimate;
  final bool estimateFromAllocation;

  /// D105: agreements plus the estimate they have not settled.
  final String? expectedCost;
  final String? estimateLeft;

  /// An estimate or an agreement for the whole covers it (or it is not
  /// needed). Null from a server before D105.
  final bool? costKnown;

  /// G40: the directory categories whose accepted offers land in this item,
  /// from the server (acceptance's own rule). Empty: no provider is searched
  /// for it, so it has no «ابحث» (also offline, where it is not known).
  final List<String> providerCategoryIds;
}

class MoneyWarning {
  const MoneyWarning({
    required this.type,
    required this.severity,
    this.categoryId,
    this.amount,
    this.count,
    this.message,
  });

  factory MoneyWarning.fromJson(Map<String, dynamic> json) {
    return MoneyWarning(
      type: json['type']?.toString() ?? '',
      severity: json['severity']?.toString() ?? 'WARNING',
      categoryId: _nullableString(json['categoryId']),
      amount: _nullableString(json['amount']),
      count: intOrNull(json['count']),
      message: _nullableString(json['message']),
    );
  }

  final String type;
  final String severity;
  final String? categoryId;
  final String? amount;
  final int? count;
  final String? message;
}

class MoneyPermissions {
  const MoneyPermissions({
    this.canViewMoney = false,
    this.canManageMoney = false,
    this.canRecordPrivateCost = false,
  });

  factory MoneyPermissions.fromJson(Map<String, dynamic> json) {
    return MoneyPermissions(
      canViewMoney: json['canViewMoney'] == true,
      canManageMoney: json['canManageMoney'] == true,
      canRecordPrivateCost: json['canRecordPrivateCost'] == true,
    );
  }

  final bool canViewMoney;
  final bool canManageMoney;

  /// V1 checklist 4.10: the owner or the partner may record a cost that only
  /// they see.
  final bool canRecordPrivateCost;
}

Map<String, dynamic> _map(Object? value) {
  return value is Map ? Map<String, dynamic>.from(value) : const {};
}

List<Map<String, dynamic>> _listOfMaps(Object? value) {
  if (value is! List) return const [];
  return value
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList();
}

String? _nullableString(Object? value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}
