part of 'money_overview_screen.dart';

// «الدفعات» (EXPERIENCE §3.2, D168, D176): «متى أدفع، ولمن؟». The hero says
// what is on the owner up to the wedding and what is overdue; the payer's
// chips («الكل / عليك / على الوالد») pick whose dates; then the groups:
// overdue (a row state, never a card), month by month, after the wedding,
// with no date, the loans' repayments apart (D102), and what was paid, from
// him and from others. A row's tap opens its payment filled with what it
// asks (D106); a paid row opens the payment, where it is taken back.
// The figures are the server's (C2), or the phone's twin for a plan kept on
// the phone.

class _MoneyPaymentsTab extends StatefulWidget {
  const _MoneyPaymentsTab({
    required this.planId,
    required this.provider,
    required this.onOpen,
    required this.onPay,
    required this.onAgreement,
    required this.weddingDate,
  });

  final String planId;
  final FinanceProvider provider;
  final void Function(MoneyObligation line) onOpen;

  /// Null when the reader may not pay: a row then opens its agreement to
  /// read (P2).
  final void Function(MoneyObligation line)? onPay;
  final VoidCallback? onAgreement;

  /// The wedding's day when the plan has one: its month is named.
  final DateTime? weddingDate;

  @override
  State<_MoneyPaymentsTab> createState() => _MoneyPaymentsTabState();
}

/// How many paid rows show before «كل المدفوع».
const _paidShown = 3;

class _MoneyPaymentsTabState extends State<_MoneyPaymentsTab> {
  /// Whose dues are shown: null all, '' the owner's, else a payer's key.
  String? _who;

  /// «كل المدفوع» opened.
  bool _allPaid = false;

  @override
  Widget build(BuildContext context) {
    final provider = widget.provider;
    final summary = provider.summary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        moneyPaymentsHero(context, summary, hidden: provider.amountsHidden),
        ..._upcoming(context, summary),
        ..._paid(context, provider),
      ],
    );
  }

  Widget _group(
    BuildContext context,
    String title,
    num amount, {
    required List<Widget> rows,
    required Key key,
    Color? colour,
    Widget? footer,
  }) {
    final currency = widget.provider.summary.currency;
    return Column(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AarastV3Space.x2),
        JourneySectionTitle(
          title,
          // The group's total, whole, on the amounts' edge (V11).
          action: _figure(context, amount, currency),
          actionColor: colour ?? AarastV3Color.textMuted,
        ),
        _MoneyLines(footer: footer, children: rows),
      ],
    );
  }

  List<Widget> _upcoming(BuildContext context, MoneySummary summary) {
    final currency = summary.currency;
    final profile = context.journeyProfile;
    final wedding = [
      for (final line in summary.obligations)
        if (!line.isLoan) line,
    ];
    final loans = [
      for (final line in summary.obligations)
        if (line.isLoan) line,
    ];
    if (wedding.isEmpty && loans.isEmpty) {
      return [
        const SizedBox(height: AarastV3Space.x3),
        JourneyListState(
          phase: JourneyListPhase.empty,
          section: JourneySection.money,
          emptyIcon: LucideIcons.calendarCheck,
          emptyTitle: context.ownerDid(
            'لا دفعات عليك',
            'لا دفعات عليكِ',
            groom: 'لا دفعات',
            bride: 'لا دفعات',
          ),
          emptyAction: widget.onAgreement == null
              ? null
              : context.say('سجّل اتفاقًا', 'سجّلي اتفاقًا'),
          onEmptyAction: widget.onAgreement,
        ),
      ];
    }
    // Whose: the owner's own, and each other payer (D59).
    final others = <String, String>{};
    for (final line in wedding) {
      if (line.ownerMoney) continue;
      others[payerKey(line.payer, line.payerName)] = payerLabel(
        line.payer,
        line.payerName,
        bridePlan: profile.isBride,
        owner: profile.readerIsOwner,
      );
    }
    // The filter holds while its chip is on screen: a payer whose dates are
    // all gone leaves the row, and his filter with him (RA-MO-64).
    final chipsShown = others.isNotEmpty && wedding.isNotEmpty;
    if (_who != null &&
        (!chipsShown || (_who!.isNotEmpty && !others.containsKey(_who)))) {
      _who = null;
    }
    final who = _who;
    final shown = [
      for (final line in wedding)
        if (who == null ||
            (who.isEmpty
                ? line.ownerMoney
                : !line.ownerMoney &&
                      payerKey(line.payer, line.payerName) == who))
          line,
    ];
    num sum(Iterable<MoneyObligation> lines) =>
        lines.fold<num>(0, (total, line) => total + moneyValue(line.amount));
    // MODEL R2: after the wedding is the server's horizon (the deferred mahr
    // with or without its day, the dates after the wedding). RA-MO-355: and
    // from the day after the wedding, not the month after its month; once
    // the day has passed everything left goes by its own month.
    final weddingDay = widget.weddingDate;
    final runsToWedding =
        weddingDay != null && daysUntilPlanDay(weddingDay) >= 0;
    // Review 2026-12-06 (MODEL R2, R6): the deferred mahr goes by the
    // server's horizon as any line; dated by the wedding it is in «عليك حتى
    // العرس» (the hero's figure) and was listed after it.
    bool after(MoneyObligation line) =>
        line.horizon != MoneyHorizon.byWedding ||
        (runsToWedding &&
            line.dueDate != null &&
            DateUtils.dateOnly(
              line.dueDate!,
            ).isAfter(DateUtils.dateOnly(weddingDay)));
    final late = [
      for (final line in shown)
        if (line.dueDate != null && line.isOverdue && !after(line)) line,
    ];
    final dated = [
      for (final line in shown)
        if (line.dueDate != null && !line.isOverdue && !after(line)) line,
    ]..sort((a, b) => a.dueDate!.compareTo(b.dueDate!));
    final afterWedding = [
      for (final line in shown)
        if (after(line)) line,
    ]..sort(
        (a, b) => (a.dueDate ?? DateTime(9999)).compareTo(
          b.dueDate ?? DateTime(9999),
        ),
      );
    final undated = [
      for (final line in shown)
        if (line.dueDate == null && !after(line)) line,
    ];
    final weddingMonth = weddingDay == null
        ? null
        : DateTime(weddingDay.year, weddingDay.month);
    DateTime monthOf(DateTime day) => DateTime(day.year, day.month);
    final months = <DateTime, List<MoneyObligation>>{};
    for (final line in dated) {
      months.putIfAbsent(monthOf(line.dueDate!), () => []).add(line);
    }
    // [stamp]: false under «بلا موعد», whose rows have no day to show.
    List<Widget> rows(List<MoneyObligation> lines, {bool stamp = true}) => [
      for (final line in lines)
        line.kind == MoneyObligationKind.mahrDeferred
            ? _MoneyLine(
                key: ValueKey('money-due-${line.id}'),
                lead: stamp ? _DateStamp(line.dueDate) : null,
                title: line.title,
                amount: _figure(context, line.amount, currency),
                subs: [
                  if (line.dueDate == null)
                    _sub(
                      profile.readerIsOwner
                          ? context.text.moneyDeferredMahrUndated(
                              context.gender,
                            )
                          : factsLine([_payerOf(context, line), 'بلا موعد']),
                    ),
                ],
                onTap: () => widget.onOpen(line),
              )
            : _DueRow(
                line: line,
                currency: currency,
                stamp: stamp,
                // A date opens its payment; anything else its agreement.
                onTap:
                    widget.onPay != null &&
                        line.kind == MoneyObligationKind.due
                    ? () => widget.onPay!(line)
                    : () => widget.onOpen(line),
              ),
    ];
    return [
      if (chipsShown) ...[
        const SizedBox(height: AarastV3Space.x3),
        Wrap(
          spacing: AarastV3Space.x2,
          runSpacing: AarastV3Space.x2,
          children: [
            JourneyChip(
              key: const ValueKey('money-pay-who-all'),
              label: 'الكل',
              selected: who == null,
              onTap: () => setState(() => _who = null),
            ),
            JourneyChip(
              key: const ValueKey('money-pay-who-owner'),
              label: context.ownerDid(
                'عليك',
                'عليكِ',
                groom: 'على العريس',
                bride: 'على العروس',
              ),
              selected: who == '',
              onTap: () => setState(() => _who = ''),
            ),
            for (final entry in others.entries)
              JourneyChip(
                key: ValueKey('money-pay-who-${entry.key}'),
                label: 'على ${entry.value}',
                selected: who == entry.key,
                onTap: () => setState(() => _who = entry.key),
              ),
          ],
        ),
      ],
      if (shown.isEmpty && wedding.isNotEmpty) ...[
        const SizedBox(height: AarastV3Space.x3),
        JourneyNote(
          text:
              'لا دفعات عرس ${who == '' ? context.ownerDid('عليك', 'عليكِ', groom: 'على العريس', bride: 'على العروس') : 'على ${others[who] ?? ''}'}.',
        ),
      ],
      if (late.isNotEmpty)
        _group(
          context,
          'متأخرة',
          sum(late),
          colour: AarastV3Color.danger,
          key: const ValueKey('money-due-late'),
          rows: rows(late),
        ),
      for (final entry in months.entries)
        _group(
          context,
          '${arabicMonthInYear(entry.key, thisYear: sanaaToday().year)}${entry.key == weddingMonth ? ' · شهر العرس' : ''}',
          sum(entry.value),
          key: ValueKey('money-due-month-${entry.key.year}-${entry.key.month}'),
          rows: rows(entry.value),
        ),
      if (undated.isNotEmpty)
        _group(
          context,
          'بلا موعد',
          sum(undated),
          colour: AarastV3Color.amber,
          key: const ValueKey('money-due-undated'),
          rows: rows(undated, stamp: false),
        ),
      if (afterWedding.isNotEmpty)
        _group(
          context,
          'بعد العرس',
          sum(afterWedding),
          key: const ValueKey('money-due-after'),
          rows: rows(afterWedding),
        ),
      // Loans: a debt of his, not a cost of the wedding (D102).
      if (loans.isNotEmpty && (who == null || who.isEmpty))
        ..._loans(context, loans, currency),
    ];
  }

  List<Widget> _loans(
    BuildContext context,
    List<MoneyObligation> loans,
    String currency,
  ) {
    String money(Object? value) => _figure(context, value, currency);
    return [
      _group(
        context,
        'سداد السلف',
        loans.fold<num>(0, (sum, line) => sum + moneyValue(line.amount)),
        key: const ValueKey('money-loans'),
        rows: [
          for (final line in loans)
            _MoneyLine(
              key: ValueKey('money-loan-line-${line.id}'),
              lead: _DateStamp(line.dueDate, late: line.isOverdue),
              title: line.title,
              amount: money(line.amount),
              amountColor: line.isOverdue ? AarastV3Color.danger : null,
              subs: [
                if (line.kind == MoneyObligationKind.loanUnplanned)
                  _sub(
                    'بلا مواعيد سداد، ${context.say('حدد', 'حددي')} متى ${context.ownerDid('تردّه', 'تردّينه', groom: 'يردّه العريس', bride: 'تردّه العروس')}',
                    color: AarastV3Color.amber,
                    icon: LucideIcons.calendarClock,
                    bold: true,
                  )
                else if (line.dueDate != null)
                  _sub(
                    factsLine([
                      if (line.note?.trim().isNotEmpty == true)
                        line.note!.trim(),
                      _whenWords(line.dueDate!),
                    ]),
                    color: line.isOverdue ? AarastV3Color.danger : null,
                  ),
              ],
              onTap: line.fundingSourceId == null
                  ? null
                  : () => context.push(
                      AppRouter.moneyFunding(
                        widget.planId,
                        sourceId: line.fundingSourceId,
                      ),
                    ),
            ),
        ],
      ),
      Padding(
        padding: const EdgeInsets.only(top: AarastV3Space.x2),
        child: Text(
          context.ownerDid(
            'دين عليك، وليس من تكاليف العرس: لا يدخل في «دفعات العرس» ولا في تكلفته.',
            'دين عليكِ، وليس من تكاليف العرس: لا يدخل في «دفعات العرس» ولا في تكلفته.',
            groom: 'دين على العريس، وليس من تكاليف العرس.',
            bride: 'دين على العروس، وليس من تكاليف العرس.',
          ),
          style: JourneyType.of(
            JourneyType.small,
            color: AarastV3Color.textMuted,
          ),
        ),
      ),
    ];
  }

  /// «المدفوع، منك ومن غيرك»: the last three, then «كل المدفوع». Each row
  /// opens its payment (J8: no dead end), where it is taken back.
  List<Widget> _paid(BuildContext context, FinanceProvider provider) {
    final currency = provider.summary.currency;
    String money(Object? value) => _figure(context, value, currency);
    final payments = [
      for (final payment in provider.payments)
        if (!payment.isReversal) payment,
    ]..sort((a, b) => b.paidAt.compareTo(a.paidAt));
    if (payments.isEmpty) return const [];
    final shown = _allPaid ? payments : payments.take(_paidShown).toList();
    final more = payments.length > _paidShown || provider.hasMorePayments;
    final Widget? footer = !more
        ? null
        : _allPaid
        ? (provider.hasMorePayments
              ? Center(
                  child: JourneyTextAction(
                    key: const ValueKey('money-paid-more'),
                    label: provider.isLoadingMorePayments
                        ? 'يحمّل…'
                        : 'دفعات أقدم',
                    color: context.accent.primary,
                    onPressed: provider.isLoadingMorePayments
                        ? null
                        : provider.loadMorePayments,
                  ),
                )
              : null)
        : _MoneyLine(
            key: const ValueKey('money-paid-all'),
            title: 'كل المدفوع',
            subs: [
              _sub(
                arabicCount(
                  provider.summary.paymentSchedules.paidCount >
                          payments.length
                      ? provider.summary.paymentSchedules.paidCount
                      : payments.length,
                  one: 'دفعة واحدة',
                  two: 'دفعتان',
                  few: 'دفعات',
                  many: 'دفعة',
                ),
              ),
            ],
            onTap: () => setState(() => _allPaid = true),
          );
    return [
      _group(
        context,
        context.journeyProfile.readerIsOwner
            ? context.say('المدفوع، منك ومن غيرك', 'المدفوع، منكِ ومن غيركِ')
            : 'المدفوع',
        // The plan's total from the summary (C2), not the payments read so
        // far: they come a page at a time (RA-MO-70).
        moneyValue(provider.summary.costs.paid),
        key: const ValueKey('money-paid-list'),
        footer: footer,
        rows: [
          for (final payment in shown)
            _MoneyLine(
              key: ValueKey('money-paid-${payment.id}'),
              lead: _DateStamp(payment.paidAt),
              title:
                  payment.costTitle ??
                  provider.costById(payment.costId)?.title ??
                  'دفعة',
              amount: money(payment.amount),
              amountColor: payment.isReversed ? AarastV3Color.textFaint : null,
              strikeAmount: payment.isReversed,
              subs: [
                if (factsLine([
                      if (payment.method?.trim().isNotEmpty == true)
                        payment.method!.trim(),
                      if (payment.lowersScheduleId != null) 'من موعد',
                      if (payment.isReversed) 'عُكست',
                    ])
                    case final facts when facts.isNotEmpty)
                  _sub(facts),
              ],
              onTap: () => context.push(
                AppRouter.moneyPaymentDetails(
                  widget.planId,
                  payment.id,
                  costId: payment.costId,
                ),
              ),
            ),
        ],
      ),
    ];
  }
}
