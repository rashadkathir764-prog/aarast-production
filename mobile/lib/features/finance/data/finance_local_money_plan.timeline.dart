part of 'finance_local_money_plan.dart';

const _endOfWalk = '9999-12-31';

/// D102, D106: what is still to pay and when; D103, D174 (MODEL R2, R3):
/// whether the owner's money covers what is on him by the wedding, in time
/// (backend money-timeline-policy).
extension _Timeline on _Plan {
  // ------------------------------------------------------------ D102, D106

  /// D185 (F7): the day the walk «حتى العرس» stops at; none with no wedding
  /// day or one that passed (one horizon, every dated line counted).
  String? get _cutoff {
    final wedding = weddingDate;
    if (wedding == null) return null;
    return wedding.compareTo(today) < 0 ? null : wedding;
  }

  /// RA-BE-53, D174 (MODEL R2, L5): the open part of each pending date of
  /// one agreement; an excess over what it still owes comes off the
  /// earliest dates first.
  Map<String, int> _openSchedules(int total, int paid, List<_Schedule> list) {
    final pending = list.where((s) => s.status == 'PENDING').toList()
      ..sort((a, b) {
        final byDue = a.due.compareTo(b.due);
        if (byDue != 0) return byDue;
        final byCreated = a.createdAt.compareTo(b.createdAt);
        if (byCreated != 0) return byCreated;
        return a.id.compareTo(b.id);
      });
    final owed = total - paid;
    final scheduled = pending.fold<int>(0, (sum, s) => sum + s.amount);
    var excess = scheduled - (owed > 0 ? owed : 0);
    final open = <String, int>{};
    for (final schedule in pending) {
      final cut = excess > 0 ? _min(excess, schedule.amount) : 0;
      excess -= cut;
      open[schedule.id] = schedule.amount - cut;
    }
    return open;
  }

  /// D174-1: the side of the wedding a line falls on.
  String _horizonOf(String kind, String? due) {
    if (kind == 'UNDATED') return 'BY_WEDDING';
    if (kind == 'LOAN_UNPLANNED' || due == null) return 'UNDATED_AFTER_WEDDING';
    final cutoff = _cutoff;
    if (cutoff == null) return 'BY_WEDDING';
    final counted = due.compareTo(today) < 0 ? today : due;
    return counted.compareTo(cutoff) <= 0 ? 'BY_WEDDING' : 'AFTER_WEDDING';
  }

  List<_Line> _obligations() {
    final out = <_Line>[];
    final byCost = <String, List<_Schedule>>{};
    for (final schedule in schedules) {
      byCost.putIfAbsent(schedule.costId, () => []).add(schedule);
    }
    for (final cost in costs) {
      final list = byCost[cost.id] ?? const <_Schedule>[];
      // D171 (MODEL R6): the deferred part is apart; payments settle the
      // advance first, and the dates are the advance's.
      final deferredAgreed =
          cost.mahr && cost.deferred != null && cost.deferred! > 0
          ? _min(cost.deferred!, cost.total)
          : 0;
      final advance = cost.total - deferredAgreed;
      final paidBeyondAdvance = _max(cost.paid - advance, 0);
      final deferredLeft = _max(deferredAgreed - paidBeyondAdvance, 0);
      final open = _openSchedules(advance, cost.paid, list);
      var dated = 0;
      for (final schedule in list) {
        final amount = open[schedule.id];
        if (amount == null || amount <= 0) continue;
        dated += amount;
        out.add(
          _Line(
            kind: 'DUE',
            id: schedule.id,
            costId: cost.id,
            itemId: cost.itemId,
            title: cost.title,
            note: schedule.note,
            amount: amount,
            scheduled: schedule.amount + schedule.partlyPaid,
            paidTowards: schedule.partlyPaid,
            due: schedule.due,
            today: today,
            remindAt: schedule.remindAt,
            rescheduledFrom: schedule.rescheduledFrom,
            payer: cost.payer,
            payerName: cost.payerName,
            ownerMoney: cost.ownerMoney,
            mahr: cost.mahr,
          ),
        );
      }
      final rest = advance - cost.paid - dated;
      if (rest > 0) {
        out.add(
          _Line(
            kind: 'UNDATED',
            id: cost.id,
            costId: cost.id,
            itemId: cost.itemId,
            title: cost.title,
            amount: rest,
            today: today,
            payer: cost.payer,
            payerName: cost.payerName,
            ownerMoney: cost.ownerMoney,
            mahr: cost.mahr,
          ),
        );
      }
      if (deferredLeft > 0) {
        out.add(
          _Line(
            kind: 'MAHR_DEFERRED',
            id: '${cost.id}-deferred',
            costId: cost.id,
            itemId: cost.itemId,
            title: cost.title,
            amount: deferredLeft,
            scheduled: deferredAgreed,
            paidTowards: deferredAgreed - deferredLeft,
            due: cost.deferredDue,
            today: today,
            payer: cost.payer,
            payerName: cost.payerName,
            ownerMoney: cost.ownerMoney,
            mahr: cost.mahr,
          ),
        );
      }
    }
    for (final source in sources ?? const <_Source>[]) {
      if (source.kind != 'LOAN' || !source.received) continue;
      out.addAll(_loanLines(source));
    }
    for (final line in out) {
      line.horizon = _horizonOf(line.kind, line.due);
    }
    return _byDay(out, (line) => line.due);
  }

  List<_Line> _loanLines(_Source source) {
    final out = <_Line>[];
    var repaid = 0, planned = 0;
    for (final repayment in source.repayments) {
      if (repayment.status == 'PAID') {
        repaid += repayment.amount;
        continue;
      }
      if (repayment.status != 'PLANNED') continue;
      planned += repayment.amount;
      out.add(
        _Line(
          kind: 'LOAN_REPAYMENT',
          id: repayment.id,
          sourceId: source.id,
          title: source.name,
          note: repayment.note,
          amount: repayment.amount,
          due: repayment.due,
          today: today,
        ),
      );
    }
    final unplanned = source.amount - repaid - planned;
    if (unplanned > 0) {
      out.add(
        _Line(
          kind: 'LOAN_UNPLANNED',
          id: source.id,
          sourceId: source.id,
          title: source.name,
          amount: unplanned,
          today: today,
        ),
      );
    }
    return out;
  }

  /// Stable: by day, undated last; the input order breaks ties.
  List<T> _byDay<T>(List<T> rows, String? Function(T) dayOf) {
    final indexed = [
      for (var i = 0; i < rows.length; i++) (row: rows[i], index: i),
    ];
    indexed.sort((a, b) {
      final ad = dayOf(a.row);
      final bd = dayOf(b.row);
      if (ad == null || bd == null) {
        final byNull = (ad == null ? 1 : 0) - (bd == null ? 1 : 0);
        return byNull != 0 ? byNull : a.index - b.index;
      }
      final byDay = ad.compareTo(bd);
      return byDay != 0 ? byDay : a.index - b.index;
    });
    return [for (final entry in indexed) entry.row];
  }

  Map<String, dynamic> _duesByMonth(List<_Line> lines) {
    final months = <String, List<int>>{};
    final overdue = [0, 0, 0];
    final undated = [0, 0, 0];
    void add(List<int> bucket, _Line line) {
      bucket[0] += line.amount;
      if (line.ownerMoney) bucket[1] += line.amount;
      bucket[2] += 1;
    }

    for (final line in lines) {
      // Loans are not wedding dues (D102); the undated deferred mahr is its
      // own line, after the wedding with no day (D171).
      if (line.kind == 'LOAN_REPAYMENT' || line.kind == 'LOAN_UNPLANNED') {
        continue;
      }
      if (line.horizon == 'UNDATED_AFTER_WEDDING') continue;
      if (line.due == null) {
        add(undated, line);
      } else if (line.overdue) {
        add(overdue, line);
      } else {
        add(
          months.putIfAbsent(line.due!.substring(0, 7), () => [0, 0, 0]),
          line,
        );
      }
    }
    Map<String, dynamic> bucket(List<int> value) => {
      'amount': _money(value[0]),
      'ownerAmount': _money(value[1]),
      'count': value[2],
    };
    final keys = months.keys.toList()..sort();
    return {
      'months': [
        for (final key in keys) {'month': key, ...bucket(months[key]!)},
      ],
      'overdue': bucket(overdue),
      'undated': bucket(undated),
    };
  }

  // ------------------------------------------------- D103, D174 (MODEL R3)

  _Step _outflow(_Line line, int order) {
    final late = line.due != null && line.due!.compareTo(today) < 0;
    final date = line.due == null ? null : (late ? today : line.due);
    return _Step(
      kind: line.kind == 'DUE' ? (line.mahr ? 'MAHR' : 'DUE') : line.kind,
      id: line.id,
      date: date,
      // An undated rest at the end of the wedding day (T4); with one
      // horizon, after every dated line.
      at: date ?? _cutoff ?? _endOfWalk,
      stage: date == null ? 2 : 0,
      late: late,
      title: line.title,
      note: line.note,
      amount: line.amount,
      inflow: false,
      order: order,
    );
  }

  _Run _run(int start, List<_Step> lines) {
    final ordered = [...lines]
      ..sort((a, b) {
        final byDay = a.at.compareTo(b.at);
        if (byDay != 0) return byDay;
        final byStage = a.stage - b.stage;
        return byStage != 0 ? byStage : a.order - b.order;
      });
    var balance = start;
    _Short? first;
    var firstGroup = '';
    _Short? deepest;
    final groupEnd = <String, int>{};
    final steps = <_Step>[];
    for (final line in ordered) {
      balance += line.inflow ? line.amount : -line.amount;
      final group = '${line.at}|${line.stage}';
      groupEnd[group] = balance;
      final step = _Step(
        kind: line.kind,
        id: line.id,
        date: line.date,
        at: line.at,
        stage: line.stage,
        late: line.late,
        title: line.title,
        note: line.note,
        amount: line.amount,
        inflow: line.inflow,
        order: line.order,
      )..balance = balance;
      steps.add(step);
      if (balance < 0) {
        final short = _Short(
          line.date,
          -balance,
          line.title,
          line.id,
          line.kind,
        );
        if (first == null) {
          first = short;
          firstGroup = group;
        }
        if (deepest == null || short.amount > deepest.amount) deepest = short;
      }
    }
    // MODEL R3 (U1): the first shortfall is what the money lacks at the end
    // of that day's payments, not after its first line alone.
    final firstShort = first;
    return _Run(
      steps,
      firstShort == null
          ? null
          : _Short(
              firstShort.date,
              -(groupEnd[firstGroup] ?? balance),
              firstShort.title,
              firstShort.id,
              firstShort.kind,
            ),
      deepest,
      balance,
    );
  }

  Map<String, dynamic> _coverage(List<_Line> lines, int cash, int estimates) {
    final sources = this.sources ?? const <_Source>[];
    final cutoff = _cutoff;
    var order = 0;
    final owner = [
      for (final line in lines)
        if (line.ownerMoney) line,
    ];
    final outflows = [
      for (final line in owner)
        if (line.horizon != 'UNDATED_AFTER_WEDDING') _outflow(line, order++),
    ];
    final counted = <_Source>[];
    final ignored = <Map<String, dynamic>>[];
    for (final source in sources) {
      if (source.received) continue;
      final pledge = {
        'id': source.id,
        'sourceName': source.name,
        'amount': _money(source.amount),
        'expectedAt': source.expected,
      };
      if (source.expected == null) {
        ignored.add({...pledge, 'reason': 'NO_DATE'});
      } else if (source.expected!.compareTo(today) < 0) {
        ignored.add({...pledge, 'reason': 'LATE'});
      } else {
        counted.add(source);
      }
    }
    final pledgeLines = <_Step>[];
    for (final source in counted) {
      pledgeLines.add(
        _Step(
          kind: 'PLEDGE',
          id: source.id,
          date: source.expected,
          at: source.expected!,
          stage: 1,
          late: false,
          title: source.name,
          note: null,
          amount: source.amount,
          inflow: true,
          order: order++,
        ),
      );
      if (source.kind == 'LOAN') {
        for (final line in _loanLines(source)) {
          // Its repayments with a day; one with no day is after the
          // wedding with no day, in no walk (L3).
          if (line.kind != 'LOAN_REPAYMENT' || line.due == null) continue;
          pledgeLines.add(_outflow(line, order++));
        }
      }
    }
    bool byWedding(_Step line) =>
        cutoff == null || line.at.compareTo(cutoff) <= 0;
    final linesA = outflows.where(byWedding).toList();
    final horizonA = _run(cash, linesA);
    final horizonB = _run(cash, outflows);
    final pledgeA = _run(cash, [...linesA, ...pledgeLines.where(byWedding)]);
    final withEstimates = _run(cash, [
      ...linesA,
      if (estimates > 0)
        _Step(
          kind: 'UNDATED',
          id: 'estimates',
          date: null,
          at: cutoff ?? _endOfWalk,
          stage: 2,
          late: false,
          title: '',
          note: null,
          amount: estimates,
          inflow: false,
          order: order++,
        ),
    ]);

    int sum(Iterable<_Line> rows) =>
        rows.fold<int>(0, (total, line) => total + line.amount);
    final agreements = [
      for (final line in owner)
        if (line.sourceId == null) line,
    ];
    final owedTotal = sum(agreements);
    final owedByWedding = sum(
      agreements.where((line) => line.horizon == 'BY_WEDDING'),
    );
    final loanDebt = sum(owner.where((line) => line.sourceId != null));
    final repaymentByWedding = owner.any(
      (line) => line.kind == 'LOAN_REPAYMENT' && line.horizon == 'BY_WEDDING',
    );
    // MODEL R3: the first condition that holds decides (critique L12).
    final verdict = owedTotal <= 0 && loanDebt <= 0
        ? 'NOTHING_DUE'
        : owedByWedding <= 0 && !repaymentByWedding
        ? 'NOTHING_DUE_BY_WEDDING'
        : horizonA.deepest == null
        ? 'COVERED'
        : pledgeA.deepest == null
        ? 'COVERED_IF_PLEDGES'
        : 'SHORT';
    final dated = [
      for (final line in outflows)
        if (line.date != null) line.date!,
    ]..sort();
    return {
      'verdict': verdict,
      'cash': _money(cash),
      'total': _money(sum(owner)),
      'undated': _money(sum(owner.where((line) => line.kind == 'UNDATED'))),
      'lastDate': dated.isEmpty ? null : dated.last,
      'hasLoan': owner.any(
        (line) =>
            line.kind == 'LOAN_REPAYMENT' || line.kind == 'LOAN_UNPLANNED',
      ),
      'withoutPledges': horizonA.toJson(),
      'withPledges': pledgeA.toJson(),
      'afterWedding': horizonB.toJson(),
      'shortfall': verdict == 'SHORT' || verdict == 'COVERED_IF_PLEDGES'
          ? _money(horizonA.deficit)
          : null,
      'shortfallIfPledges': verdict == 'SHORT' ? _money(pledgeA.deficit) : null,
      'afterWeddingShortfall': horizonB.deficit > horizonA.deficit
          ? horizonB.deepest?.toJson()
          : null,
      'endBeforeWedding': verdict == 'COVERED' ? _money(horizonA.end) : null,
      'steps': [
        for (final step in pledgeA.steps)
          {
            'kind': step.kind,
            'id': step.id,
            'date': step.date,
            'late': step.late,
            'title': step.title,
            'note': step.note,
            'amount': _money(step.amount),
            'inflow': step.inflow,
            'balance': _money(step.balance),
          },
      ],
      'pledgesCounted': [
        for (final source in counted)
          {
            'id': source.id,
            'sourceName': source.name,
            'amount': _money(source.amount),
            'expectedAt': source.expected,
          },
      ],
      'pledgesIgnored': ignored,
      'estimates': {
        'left': _money(estimates),
        'shortfall': _money(withEstimates.deficit),
        'endAfter': _money(horizonA.end - estimates),
      },
    };
  }
}
