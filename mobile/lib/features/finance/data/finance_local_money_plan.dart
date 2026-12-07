// The money tab's rules for a plan kept on the phone (D103-D109, D174), the
// twin of the server's (backend `modules/finance/domain`: expected-cost-policy,
// money-timeline-policy, family-contributions-policy; composed by
// money-plan-policy). An account plan never uses this: the server works its
// money out (C2). The answers are in the server's own JSON shape, so one
// model reads both; `money_plan_parity_test.dart` holds the two to the same
// answers on the server's fixtures (`money_plan_fixtures.json`), the
// independent oracle's plans among them (docs/project/money/ACCEPTANCE.md).
//
// Amounts are whole cents (int), so no sum drifts the way doubles do; days
// are Sana'a days as YYYY-MM-DD, compared as text.

part 'finance_local_money_plan.timeline.dart';
part 'finance_local_money_plan.family.dart';

/// One plan's money as the phone keeps it, in the fixtures' shape:
/// `{today, weddingDate, budget, mahrPays, budgetIncludesMahr, items, costs,
/// schedules, payments, sources}` (`budgetIncludesMahr` missing is false,
/// D114; `weddingDate` missing or null: one horizon, D186; `payments`
/// missing: none answered «نفس المال؟» or suspected). Amounts are decimal
/// strings, days YYYY-MM-DD; `sources` is null for a reader who may not see
/// them.
Map<String, dynamic> localMoneyPlan(Map<String, dynamic> input) {
  final plan = _Plan.fromJson(input);
  return plan.answer();
}

int _cents(Object? value) {
  final text = value?.toString().replaceAll(',', '').trim() ?? '';
  final parsed = num.tryParse(text);
  return parsed == null ? 0 : (parsed * 100).round();
}

int? _centsOrNull(Object? value) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty || num.tryParse(text) == null ? null : _cents(text);
}

String _money(int cents) {
  final negative = cents < 0;
  final abs = cents.abs();
  final whole = abs ~/ 100;
  final part = abs % 100;
  final text = part == 0
      ? '$whole'
      : part % 10 == 0
      ? '$whole.${part ~/ 10}'
      : '$whole.${part.toString().padLeft(2, '0')}';
  return negative ? '-$text' : text;
}

String? _day(Object? value) {
  final text = value?.toString().trim() ?? '';
  if (text.isEmpty) return null;
  final parsed = DateTime.tryParse(text);
  if (parsed == null) return null;
  final day = parsed.isUtc ? parsed.add(const Duration(hours: 3)) : parsed;
  return '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';
}

String? _text(Object? value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}

int _min(int a, int b) => a < b ? a : b;
int _max(int a, int b) => a > b ? a : b;

class _Item {
  _Item(this.json)
    : id = json['id'].toString(),
      mahr = json['kind'] == 'MAHR',
      allocated = _centsOrNull(json['allocatedAmount']),
      estimated = _centsOrNull(json['estimatedAmount']),
      notNeeded = json['notNeeded'] == true;

  final Map<String, dynamic> json;
  final String id;
  final bool mahr;
  final int? allocated;
  final int? estimated;
  final bool notNeeded;
}

class _Cost {
  _Cost(Map<String, dynamic> json)
    : id = json['id'].toString(),
      itemId = json['budgetCategoryId'].toString(),
      title = json['title']?.toString() ?? '',
      total = _cents(json['totalAmount']),
      paid = _cents(json['paid']),
      payer = _text(json['payer']),
      payerName = _text(json['payerName']),
      ownerMoney = json['ownerMoney'] != false,
      part = json['estimateCover'] == 'PART',
      estimatePart = _centsOrNull(json['estimatePart']),
      deferred = json['mahrDeferred'] is Map
          ? _centsOrNull((json['mahrDeferred'] as Map)['amount'])
          : null,
      deferredDue = json['mahrDeferred'] is Map
          ? _day((json['mahrDeferred'] as Map)['dueDate'])
          : null,
      cancelled = json['cancelled'] == true;

  final String id;
  final String itemId;
  final String title;
  final int total;
  final int paid;
  final String? payer;
  final String? payerName;
  final bool ownerMoney;

  /// Missing: WHOLE, as every agreement written before D105.
  final bool part;
  final int? estimatePart;

  /// D171 (MODEL R6): the mahr's deferred part as agreed, and its day.
  final int? deferred;
  final String? deferredDue;

  /// MODEL R1: counts only in what his money paid on it.
  final bool cancelled;
  bool mahr = false;
}

class _Schedule {
  _Schedule(Map<String, dynamic> json, this.order)
    : id = json['id'].toString(),
      costId = json['weddingCostId'].toString(),
      amount = _cents(json['amount']),
      due = _day(json['dueDate'])!,
      status = json['status']?.toString() ?? 'PENDING',
      note = _text(json['note']),
      remindAt = _day(json['remindAt']),
      rescheduledFrom = _day(json['rescheduledFrom']),
      partlyPaid = _cents(json['partlyPaid']),
      createdAt = json['createdAt']?.toString() ?? '';

  final int order;
  final String id;
  final String costId;
  final int amount;
  final String due;
  final String status;
  final String? note;
  final String? remindAt;
  final String? rescheduledFrom;
  final int partlyPaid;
  final String createdAt;
}

/// A live payment (not reversed) of a live agreement (MODEL R8).
class _Payment {
  _Payment(Map<String, dynamic> json)
    : id = json['id'].toString(),
      costId = json['weddingCostId'].toString(),
      amount = _cents(json['amount']),
      paidAt = _day(json['paidAt']),
      viaOwnerSourceId = _text(json['viaOwnerSourceId']),
      checkedAt = _day(json['duplicateCheckedAt']);

  final String id;
  final String costId;
  final int amount;
  final String? paidAt;

  /// D174-6: answered «نفس المال»: this received source paid it.
  final String? viaOwnerSourceId;

  /// The day either answer was given; null: not asked yet.
  final String? checkedAt;
}

class _Repayment {
  _Repayment(Map<String, dynamic> json)
    : id = json['id'].toString(),
      amount = _cents(json['amount']),
      due = _day(json['dueDate']),
      status = json['status']?.toString() ?? 'PLANNED',
      note = _text(json['note']);

  final String id;
  final int amount;
  final String? due;
  final String status;
  final String? note;
}

class _Source {
  _Source(Map<String, dynamic> json)
    : id = json['id'].toString(),
      kind = json['kind']?.toString() ?? 'OTHER',
      name = json['sourceName']?.toString() ?? '',
      contributor = _text(json['contributorName']),
      amount = _cents(json['amount']),
      received = json['status'] != 'PLEDGED',
      expected = _day(json['expectedAt']),
      receivedAt = _day(json['receivedAt']),
      repayments = [
        for (final item in json['repayments'] as List? ?? const [])
          if (item is Map) _Repayment(Map<String, dynamic>.from(item)),
      ];

  final String id;
  final String kind;
  final String name;
  final String? contributor;
  final int amount;
  final bool received;
  final String? expected;
  final String? receivedAt;
  final List<_Repayment> repayments;
}

class _Line {
  _Line({
    required this.kind,
    required this.id,
    required this.title,
    required this.amount,
    this.costId,
    this.itemId,
    this.sourceId,
    this.note,
    int? scheduled,
    this.paidTowards = 0,
    this.due,
    this.today = '',
    this.remindAt,
    this.rescheduledFrom,
    this.payer,
    this.payerName,
    this.ownerMoney = true,
    this.mahr = false,
  }) : scheduled = scheduled ?? amount;

  final String kind;
  final String id;
  final String title;
  final int amount;
  final String? costId;
  final String? itemId;
  final String? sourceId;
  final String? note;
  final int scheduled;
  final int paidTowards;
  final String? due;
  final String today;
  final String? remindAt;
  final String? rescheduledFrom;
  final String? payer;
  final String? payerName;
  final bool ownerMoney;
  final bool mahr;

  /// D174-1: BY_WEDDING, AFTER_WEDDING or UNDATED_AFTER_WEDDING.
  String horizon = 'BY_WEDDING';

  bool get overdue => due != null && due!.compareTo(today) < 0;

  Map<String, dynamic> toJson() => {
    'kind': kind,
    'id': id,
    'weddingCostId': costId,
    'budgetCategoryId': itemId,
    'fundingSourceId': sourceId,
    'title': title,
    'note': note,
    'amount': _money(amount),
    'scheduledAmount': _money(scheduled),
    'paidTowards': _money(paidTowards),
    'dueDate': due,
    'isOverdue': overdue,
    'remindAt': remindAt,
    'rescheduledFrom': rescheduledFrom,
    'payer': payer,
    'payerName': payerName,
    'ownerMoney': ownerMoney,
    'mahr': mahr,
    'horizon': horizon,
  };
}

class _Step {
  _Step({
    required this.kind,
    required this.id,
    required this.date,
    required this.at,
    required this.stage,
    required this.late,
    required this.title,
    required this.note,
    required this.amount,
    required this.inflow,
    required this.order,
  });

  final String kind;
  final String id;

  /// The day it counts on; null: an undated rest, «قبل العرس».
  final String? date;

  /// The walk's order: the day, then out, in, the undated rest (MODEL R3).
  final String at;
  final int stage;
  final bool late;
  final String title;
  final String? note;
  final int amount;
  final bool inflow;
  final int order;
  int balance = 0;
}

class _Short {
  const _Short(this.date, this.amount, this.title, this.id, this.kind);
  final String? date;
  final int amount;
  final String title;
  final String id;
  final String kind;

  Map<String, dynamic> toJson() => {
    'date': date,
    'amount': _money(amount),
    'title': title,
    'id': id,
    'kind': kind,
  };
}

class _Run {
  _Run(this.steps, this.firstShort, this.deepest, this.end);
  final List<_Step> steps;
  final _Short? firstShort;
  final _Short? deepest;
  final int end;

  /// What it lacks at its deepest point; 0 when it never falls short.
  int get deficit => deepest?.amount ?? 0;

  Map<String, dynamic> toJson() => {
    'firstShort': firstShort?.toJson(),
    'deepest': deepest?.toJson(),
    'end': _money(end),
  };
}

class _Plan {
  _Plan._({
    required this.today,
    required this.weddingDate,
    required this.budget,
    required this.mahrPays,
    required this.budgetIncludesMahr,
    required this.items,
    required this.costs,
    required this.cancelledCosts,
    required this.schedules,
    required this.payments,
    required this.sources,
  });

  factory _Plan.fromJson(Map<String, dynamic> json) {
    List<Map<String, dynamic>> maps(Object? value) => [
      for (final item in value as List? ?? const [])
        if (item is Map) Map<String, dynamic>.from(item),
    ];
    final items = maps(json['items']).map(_Item.new).toList();
    final mahrItems = {
      for (final item in items)
        if (item.mahr) item.id,
    };
    final allCosts = maps(json['costs']).map(_Cost.new).toList();
    for (final cost in allCosts) {
      cost.mahr = mahrItems.contains(cost.itemId);
    }
    final costs = [
      for (final cost in allCosts)
        if (!cost.cancelled) cost,
    ];
    final live = {for (final cost in costs) cost.id};
    final rawSchedules = maps(json['schedules']);
    return _Plan._(
      today: _day(json['today'])!,
      weddingDate: _day(json['weddingDate']),
      budget: _centsOrNull(json['budget']),
      mahrPays: json['mahrPays'] == true,
      budgetIncludesMahr: json['budgetIncludesMahr'] == true,
      items: items,
      costs: costs,
      cancelledCosts: [
        for (final cost in allCosts)
          if (cost.cancelled) cost,
      ],
      schedules: [
        for (var i = 0; i < rawSchedules.length; i++)
          _Schedule(rawSchedules[i], i),
      ],
      payments: [
        for (final payment in maps(json['payments']).map(_Payment.new))
          if (live.contains(payment.costId)) payment,
      ],
      sources: json['sources'] is List
          ? maps(json['sources']).map(_Source.new).toList()
          : null,
    );
  }

  final String today;

  /// D174-1: the wedding day; null: none set (one horizon, D186).
  final String? weddingDate;
  final int? budget;
  final bool mahrPays;

  /// D114: the owner counts the mahr inside the budget; read only where he
  /// pays it (backend money-plan-policy).
  final bool budgetIncludesMahr;
  final List<_Item> items;

  /// The live agreements.
  final List<_Cost> costs;

  /// MODEL R1: «منها على اتفاق ملغى».
  final List<_Cost> cancelledCosts;
  final List<_Schedule> schedules;
  final List<_Payment> payments;
  final List<_Source>? sources;

  // ------------------------------------------------------------ D105, D109

  Map<String, dynamic> _expectedItem(_Item? item, List<_Cost> itemCosts) {
    final estimate = item?.estimated ?? item?.allocated;
    final source = item?.estimated != null
        ? 'ESTIMATE'
        : item?.allocated != null
        ? 'ALLOCATION'
        : null;
    final agreed = itemCosts.fold<int>(0, (sum, cost) => sum + cost.total);
    final whole = itemCosts.any((cost) => !cost.part);
    final parts = itemCosts.fold<int>(
      0,
      (sum, cost) => cost.part ? sum + (cost.estimatePart ?? cost.total) : sum,
    );
    final int estimateLeft;
    // RA-BE-112: an item the owner does not need («ما أحتاجها») expects
    // nothing beyond what was agreed in it.
    if (whole || estimate == null || (item?.notNeeded ?? false)) {
      estimateLeft = 0;
    } else {
      estimateLeft = estimate - _min(parts, estimate);
    }
    // As on the server: «ما أحتاجها» expects nothing beyond what was
    // agreed, whatever was recorded in it (RA-BE-122).
    final known = whole || estimate != null || (item?.notNeeded ?? false);
    return {
      'estimate': estimate,
      'estimateSource': source,
      'agreed': agreed,
      'estimateLeft': estimateLeft,
      'expected': agreed + estimateLeft,
      'costKnown': known,
    };
  }

  Map<String, dynamic> _sum(Iterable<Map<String, dynamic>> rows) {
    var agreed = 0, left = 0, expected = 0, unknown = 0;
    for (final row in rows) {
      agreed += row['agreed'] as int;
      left += row['estimateLeft'] as int;
      expected += row['expected'] as int;
      if (row['costKnown'] != true) unknown += 1;
    }
    return {
      'agreed': agreed,
      'estimateLeft': left,
      'expected': expected,
      'unknownCount': unknown,
    };
  }

  Map<String, dynamic> _totalsJson(Map<String, dynamic> totals) => {
    'agreed': _money(totals['agreed'] as int),
    'estimateLeft': _money(totals['estimateLeft'] as int),
    'expected': _money(totals['expected'] as int),
    'unknownCount': totals['unknownCount'],
  };

  // ------------------------------------------------------------------ R8

  /// D174-6: per agreement, what payments answered «نفس المال» paid of it
  /// (someone else's agreement, money that passed through his hands).
  Map<String, int> _throughOwner() {
    final byId = {for (final cost in costs) cost.id: cost};
    final out = <String, int>{};
    for (final payment in payments) {
      final cost = byId[payment.costId];
      if (cost == null || payment.viaOwnerSourceId == null) continue;
      if (cost.ownerMoney) continue;
      out[cost.id] = (out[cost.id] ?? 0) + payment.amount;
    }
    return out;
  }

  int _paidByOwner(Iterable<_Cost> rows, Map<String, int> throughOwner) =>
      rows.fold<int>(
        0,
        (sum, cost) =>
            sum + (cost.ownerMoney ? cost.paid : (throughOwner[cost.id] ?? 0)),
      );

  /// R8: family money he recorded as received and a payment someone else
  /// made for him, of one amount within three days, until answered.
  List<Map<String, dynamic>> _duplicateSuspects() {
    final sources = this.sources;
    if (sources == null) return const [];
    final byId = {for (final cost in costs) cost.id: cost};
    final answered = {
      for (final payment in payments)
        if (payment.viaOwnerSourceId != null) payment.viaOwnerSourceId,
    };
    final family = [
      for (final source in sources)
        if (source.received &&
            (source.kind == 'FAMILY_SUPPORT' || source.kind == 'GIFT') &&
            source.receivedAt != null &&
            !answered.contains(source.id))
          source,
    ];
    int dayNumber(String day) =>
        DateTime.parse('${day}T00:00:00Z').millisecondsSinceEpoch ~/ 86400000;
    final out = <Map<String, dynamic>>[];
    for (final payment in payments) {
      if (payment.checkedAt != null || payment.viaOwnerSourceId != null) {
        continue;
      }
      if (byId[payment.costId]?.ownerMoney != false) continue;
      final paidAt = payment.paidAt;
      if (paidAt == null) continue;
      for (final source in family) {
        if (source.amount != payment.amount) continue;
        final apart = (dayNumber(paidAt) - dayNumber(source.receivedAt!)).abs();
        if (apart > 3) continue;
        out.add({
          'sourceId': source.id,
          'paymentId': payment.id,
          'amount': _money(payment.amount),
        });
      }
    }
    return out;
  }

  // -------------------------------------------------------------- the whole

  Map<String, dynamic> answer() {
    final shown = {for (final item in items) item.id};
    final byItem = <String, List<_Cost>>{};
    for (final cost in costs) {
      byItem.putIfAbsent(cost.itemId, () => []).add(cost);
    }
    final itemRows = <String, Map<String, dynamic>>{
      for (final item in items)
        item.id: _expectedItem(item, byItem[item.id] ?? const []),
    };
    final outside = [
      for (final cost in costs)
        if (!shown.contains(cost.itemId)) _expectedItem(null, [cost]),
    ];
    final wedding = _sum([
      for (final item in items)
        if (!item.mahr) itemRows[item.id]!,
      ...outside,
    ]);
    final mahr = _sum([
      for (final item in items)
        if (item.mahr) itemRows[item.id]!,
    ]);
    final lines = _obligations();
    int owed(Iterable<_Cost> rows) => rows.fold<int>(0, (sum, cost) {
      final left = cost.total - cost.paid;
      return sum + (left > 0 ? left : 0);
    });
    final throughOwner = _throughOwner();
    // X: what is still only estimated on the wedding items (MODEL R3).
    final estimateLeft = wedding['estimateLeft'] as int;
    // C1, D114: the budget holds the wedding items; the mahr with them only
    // where the owner pays it and chose so.
    final includesMahr = mahrPays && budgetIncludesMahr;
    final inBudget = [
      for (final cost in costs)
        if (includesMahr || !cost.mahr) cost,
    ];
    final budgetCost = inBudget.fold<int>(0, (sum, cost) => sum + cost.total);
    final budgetPaid = inBudget.fold<int>(0, (sum, cost) => sum + cost.paid);
    final budgetPaidByOwner = _paidByOwner(inBudget, throughOwner);
    final allocated = items.fold<int>(
      0,
      (sum, item) => sum + (item.allocated ?? 0),
    );
    final mahrTaken = includesMahr ? mahr['expected'] as int : 0;
    // D170 (MODEL R4): the prep budget never holds the mahr; while the mahr
    // is inside the entered budget and not agreed yet, it is not known.
    final mahrAgreements = [
      for (final cost in costs)
        if (cost.mahr) cost,
    ];
    final mahrTotal = mahrAgreements.isEmpty
        ? null
        : mahrAgreements.fold<int>(0, (sum, cost) => sum + cost.total);
    final entered = budget;
    final int? prepBudget = entered == null
        ? null
        : !includesMahr
        ? entered
        : mahrTotal != null
        ? entered - mahrTotal
        : null;
    final int? marriageBudget = entered == null
        ? null
        : !mahrPays || includesMahr
        ? entered
        : mahrTotal != null
        ? entered + mahrTotal
        : null;

    // R1: «معك» and what was recorded beyond it; R2, R7: the loans to repay.
    final sources = this.sources;
    final received = [
      for (final source in sources ?? const <_Source>[])
        if (source.received) source,
    ];
    final loanRepaid = [
      for (final source in received)
        if (source.kind == 'LOAN')
          for (final repayment in source.repayments)
            if (repayment.status == 'PAID') repayment.amount,
    ].fold<int>(0, (sum, amount) => sum + amount);
    final paidByOwner = _paidByOwner(costs, throughOwner);
    final paidOnCancelled = cancelledCosts
        .where((cost) => cost.ownerMoney)
        .fold<int>(0, (sum, cost) => sum + cost.paid);
    final inHand =
        received.fold<int>(0, (sum, source) => sum + source.amount) -
        paidByOwner -
        paidOnCancelled -
        loanRepaid;
    final loanLines = [
      for (final line in lines)
        if (line.sourceId != null) line,
    ];
    final cash = inHand > 0 ? inHand : 0;
    final coverage =
        sources != null &&
            (sources.isNotEmpty ||
                (costs.isNotEmpty && !lines.any((line) => line.ownerMoney)))
        ? _coverage(lines, cash, estimateLeft)
        : null;

    final ownerAgreementLines = [
      for (final line in lines)
        if (line.ownerMoney && line.sourceId == null) line,
    ];
    final ownerByWedding = ownerAgreementLines
        .where((line) => line.horizon == 'BY_WEDDING')
        .fold<int>(0, (sum, line) => sum + line.amount);
    final owner = owed(costs.where((cost) => cost.ownerMoney));
    final allPaid = costs.fold<int>(0, (sum, cost) => sum + cost.paid);
    return {
      'budget': {
        'total': budget == null ? null : _money(budget!),
        'includesMahr': includesMahr,
        'prepBudget': prepBudget == null ? null : _money(prepBudget),
        'marriageBudget': marriageBudget == null
            ? null
            : _money(marriageBudget),
        'allocated': _money(allocated),
        'unallocated': prepBudget == null
            ? null
            : _money(prepBudget - allocated),
        'confirmedCost': _money(budgetCost),
        'paid': _money(budgetPaid),
        'paidByOwner': _money(budgetPaidByOwner),
        'paidByOthers': _money(budgetPaid - budgetPaidByOwner),
        'outstanding': _money(budgetCost - budgetPaid),
        // The wedding agreements, the mahr's never among them (RA-MO-147).
        'count': costs.where((cost) => !cost.mahr).length,
        'remaining': budget == null ? null : _money(budget! - budgetCost),
      },
      'items': [
        for (final item in items)
          {
            'id': item.id,
            'estimate': itemRows[item.id]!['estimate'] == null
                ? null
                : _money(itemRows[item.id]!['estimate'] as int),
            'estimateSource': itemRows[item.id]!['estimateSource'],
            'expectedCost': _money(itemRows[item.id]!['expected'] as int),
            'estimateLeft': _money(itemRows[item.id]!['estimateLeft'] as int),
            'costKnown': itemRows[item.id]!['costKnown'],
            'overBudget': item.allocated == null
                ? null
                : (itemRows[item.id]!['expected'] as int) > item.allocated!,
          },
      ],
      'expected': {
        'wedding': _totalsJson(wedding),
        'mahr': _totalsJson(mahr),
        'total': _money(
          (wedding['expected'] as int) + (mahr['expected'] as int),
        ),
        'budgetLeft': budget == null
            ? null
            : _money(budget! - (wedding['expected'] as int) - mahrTaken),
        'prepLeft': prepBudget == null
            ? null
            : _money(prepBudget - (wedding['expected'] as int)),
      },
      'outstanding': {
        'total': _money(owed(costs)),
        'owner': _money(owner),
        'ownerMahr': _money(
          owed(costs.where((cost) => cost.ownerMoney && cost.mahr)),
        ),
        'ownerByWedding': _money(ownerByWedding),
        'ownerAfterWedding': _money(owner - ownerByWedding),
        'others': _money(owed(costs.where((cost) => !cost.ownerMoney))),
      },
      'obligations': [for (final line in lines) line.toJson()],
      'duesByMonth': _duesByMonth(lines),
      'coverage': coverage,
      'family': _family(throughOwner),
      'costs': {
        'total': _money(costs.fold<int>(0, (sum, cost) => sum + cost.total)),
        'paid': _money(allPaid),
        'paidByOwner': _money(paidByOwner),
        'paidByOthers': _money(allPaid - paidByOwner),
        'paidOnCancelled': _money(paidOnCancelled),
        'outstanding': _money(owed(costs)),
        'count': costs.length,
      },
      'funding': sources == null
          ? null
          : {
              'availableCash': _money(cash),
              'unrecordedSpend': _money(inHand < 0 ? -inHand : 0),
              // MODEL R1 (V2-5), as the server's: a cancelled agreement's
              // payments are his money paid too.
              'spent': _money(paidByOwner + paidOnCancelled),
              'loanDebt': _money(
                loanLines.fold<int>(0, (sum, line) => sum + line.amount),
              ),
              'loanUnplanned': [
                for (final line in loanLines)
                  if (line.kind == 'LOAN_UNPLANNED')
                    {'sourceId': line.sourceId, 'amount': _money(line.amount)},
              ],
              'shortfall': coverage?['shortfall'],
            },
      'duplicateSuspects': _duplicateSuspects(),
    };
  }
}
