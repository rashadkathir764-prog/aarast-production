part of 'money_overview_screen.dart';

// «الملخص» (EXPERIENCE §3.1, D176, D184): the hero (what is on the owner up
// to the wedding, the verdict, the prep budget), the next three dates to
// pay, the overdue first and as a row's state, then one line for each thing
// that is true: in hand now, the condition, on others, after the wedding,
// the loans, a duplicate to answer. Every figure is the server's (C2), and
// each opens where it is settled.

String _figure(BuildContext context, Object? value, String currency) =>
    keepCurrencyOnLine(_amount(context, value, currency));

/// RA-MO-181: [text] as the screen reader should say it, the currency by
/// its name («ريال يمني») where the screen writes «ر.ي».
String _spokenMoney(String text, String currency) =>
    text.replaceAll(currencyLabelAr(currency), currencySpokenLabelAr(currency));

String _dayWords(DateTime day) => formatArabicDayMonth(day);

/// «بعد 5 أيام», «غدًا», «اليوم», «متأخرة منذ 3 أيام».
String _whenWords(DateTime day) {
  final days = daysUntilPlanDay(day);
  if (days < 0) return overdueSince(-days);
  if (days == 0) return 'اليوم';
  if (days == 1) return 'غدًا';
  return 'بعد ${arabicDays(days)}';
}

String _payerOf(BuildContext context, MoneyObligation line) {
  final profile = context.journeyProfile;
  if (line.ownerMoney) {
    return profile.readerIsOwner
        ? context.say('عليك', 'عليكِ')
        : 'على ${context.planWord('العريس', 'العروس')}';
  }
  final label = payerLabel(
    line.payer,
    line.payerName,
    bridePlan: profile.isBride,
    owner: profile.readerIsOwner,
  );
  return 'على $label';
}

/// The wedding's dues (loans apart, D102), in date order.
List<MoneyObligation> _weddingDues(MoneySummary summary) => [
  for (final line in summary.obligations)
    if (line.kind == MoneyObligationKind.due) line,
];

/// «ادفع قريبًا»: the owner's next three dates (D168: his own, the mahr
/// with them, never what is on others), the overdue first; a member who
/// reads someone else's plan reads every date.
List<MoneyObligation> _paySoon(MoneySummary summary, {required bool owner}) {
  final dues = [
    for (final line in _weddingDues(summary))
      if (line.dueDate != null && (!owner || line.ownerMoney)) line,
  ];
  final late = [
    for (final line in dues)
      if (line.isOverdue) line,
  ]..sort((a, b) => a.dueDate!.compareTo(b.dueDate!));
  final coming = [
    for (final line in dues)
      if (!line.isOverdue) line,
  ]..sort((a, b) => a.dueDate!.compareTo(b.dueDate!));
  return [...late, ...coming].take(3).toList();
}

/// The summary's lines under the next dates (EXPERIENCE §3.1 item 4): each
/// only when it has something to say, each opening where it is settled.
class _SummaryLines extends StatelessWidget {
  const _SummaryLines({
    required this.summary,
    required this.canManage,
    required this.onSources,
    required this.onPayments,
    required this.onItems,
    required this.onBudget,
    required this.onHowCounted,
    required this.onDue,
    required this.onCost,
  });

  final MoneySummary summary;
  final bool canManage;
  final VoidCallback? onSources;
  final VoidCallback onPayments;
  final VoidCallback onItems;
  final VoidCallback onBudget;
  final VoidCallback onHowCounted;
  final void Function(MoneyObligation line) onDue;
  final void Function(String costId) onCost;

  @override
  Widget build(BuildContext context) {
    final rows = _rows(context);
    if (rows.isEmpty) return const SizedBox.shrink();
    return _MoneyLines(
      key: const ValueKey('money-summary-lines'),
      children: rows,
    );
  }

  List<Widget> _rows(BuildContext context) {
    final text = context.text;
    final gender = context.gender;
    final currency = summary.currency;
    String money(Object? value) => _figure(context, value, currency);
    final profile = context.journeyProfile;
    final owner = profile.readerIsOwner;
    final funding = summary.funding;
    final coverage = owner ? summary.coverage : null;
    final verdict = coverage?.verdict;
    final outstanding = summary.outstanding;
    final named = [
      for (final pledge in coverage?.pledgesCounted ?? const [])
        '${pledge.sourceName}${pledge.expectedAt == null ? '' : ' (${_dayWords(pledge.expectedAt!)})'}',
    ].join(' و');
    final firstOtherDue =
        [
          for (final line in summary.obligations)
            if (!line.ownerMoney && !line.isLoan) line,
        ]..sort(
          (a, b) => (a.dueDate ?? DateTime(9999)).compareTo(
            b.dueDate ?? DateTime(9999),
          ),
        );
    final unplanned = funding == null
        ? 0
        : funding.loanUnplanned.fold<num>(
            0,
            (sum, line) => sum + moneyValue(line.amount),
          );
    // Review 2026-12-06 (MODEL R2, R6): the deferred mahr under «عليك بعد
    // العرس» is the server's line of it, only when what is left of it falls
    // after the wedding; dated by the wedding it is in «عليك حتى العرس», and
    // paid it has no line.
    final deferredAfter = [
      for (final line in summary.obligations)
        if (line.kind == MoneyObligationKind.mahrDeferred &&
            line.horizon != MoneyHorizon.byWedding &&
            moneyValue(line.amount) > 0)
          line,
    ].firstOrNull;
    final after = moneyValue(outstanding?.ownerAfterWedding);
    final afterShort = coverage?.afterWeddingShortfall;
    final suspects = context
        .read<FinanceProvider>()
        .suspectsToAsk(summary)
        .fold<num>(0, (sum, suspect) => sum + moneyValue(suspect.amount));
    return [
      // معك الآن: the server's figure only (C2), with the first shortfall's
      // day and amount, or what is left after the last date.
      // «معك» is the owner's alone (MP:191).
      if (funding != null && owner)
        _MoneyLine(
          key: const ValueKey('money-line-cash'),
          title: text.moneyCashNow(gender),
          amount: money(funding.availableCash),
          subs: [
            if (moneyValue(funding.unrecordedSpend) > 0)
              _sub(
                text.moneyUnrecordedSpend(
                  gender,
                  money(funding.unrecordedSpend),
                ),
                color: AarastV3Color.danger,
              ),
            if ((verdict == MoneyCoverageVerdict.short ||
                    verdict == MoneyCoverageVerdict.coveredIfPledges) &&
                coverage!.withoutPledges.firstShort != null)
              _sub(
                coverage.withoutPledges.firstShort!.date == null
                    ? text.moneyFirstShortBeforeWedding(
                        money(coverage.withoutPledges.firstShort!.amount),
                        coverage.withoutPledges.firstShort!.title,
                      )
                    : text.moneyFirstShort(
                        money(coverage.withoutPledges.firstShort!.amount),
                        _dayWords(coverage.withoutPledges.firstShort!.date!),
                        coverage.withoutPledges.firstShort!.title,
                      ),
                color: AarastV3Color.danger,
              )
            else if (verdict == MoneyCoverageVerdict.covered &&
                coverage!.endBeforeWedding != null)
              _sub(
                text.moneyLeftAfterLast(
                  gender,
                  money(coverage.endBeforeWedding),
                ),
                color: AarastV3Color.mint,
              ),
          ],
          onTap: onSources,
        ),
      // The condition (MODEL R3): with the promised money, or the estimates.
      if (verdict == MoneyCoverageVerdict.short &&
          coverage!.shortfallIfPledges != null &&
          coverage.pledgesCounted.isNotEmpty)
        _MoneyLine(
          key: const ValueKey('money-line-pledges'),
          title: text.moneyShortWithPledges(gender),
          amount: money(coverage.shortfallIfPledges),
          subs: [
            _sub(text.moneyIfPledgeArrives(named), icon: LucideIcons.gift),
          ],
          onTap: onHowCounted,
        )
      else if (verdict == MoneyCoverageVerdict.coveredIfPledges &&
          coverage!.pledgesCounted.isNotEmpty)
        _MoneyLine(
          key: const ValueKey('money-line-pledges'),
          title: text.moneyEnoughWithPledges,
          amount: money(
            coverage.pledgesCounted.fold<num>(
              0,
              (sum, pledge) => sum + moneyValue(pledge.amount),
            ),
          ),
          subs: [
            _sub(text.moneyIfPledgeArrives(named), icon: LucideIcons.gift),
          ],
          onTap: onSources,
        ),
      if ((verdict == MoneyCoverageVerdict.nothingDue ||
              verdict == MoneyCoverageVerdict.covered) &&
          moneyValue(coverage!.shortfallIfEstimates) > 0)
        _MoneyLine(
          key: const ValueKey('money-line-estimates'),
          title: text.moneyShortWithEstimates(gender),
          amount: money(coverage.shortfallIfEstimates),
          subs: [
            _sub(
              text.moneyIfEstimatesAgreed(
                gender,
                money(coverage.estimatesLeft),
              ),
              icon: LucideIcons.calculator,
            ),
          ],
          onTap: onItems,
        )
      else if (verdict == MoneyCoverageVerdict.nothingDue &&
          moneyValue(coverage!.estimatesLeft) > 0)
        _MoneyLine(
          key: const ValueKey('money-line-estimates'),
          title: text.moneyEstimatesLeft(gender),
          amount: money(coverage.estimatesLeft),
          subs: [_sub(text.moneyNotAgreedYet(gender))],
          onTap: onItems,
        ),
      // On others: never added to what is on him (MODEL §4).
      if (owner && moneyValue(outstanding?.others) > 0)
        _MoneyLine(
          key: const ValueKey('money-line-others'),
          title: text.moneyColumnOnOthers(gender),
          amount: money(outstanding!.others),
          // Who: every payer with something left; then the next of theirs
          // on its own line (NEW-983: «الوالد · قاعة سبأ · 14 ديسمبر» read
          // three facts on one line, two dots).
          subs: [
            _sub(
              [
                for (final group in summary.payers)
                  if (!group.ownerMoney && moneyValue(group.outstanding) > 0)
                    payerLabel(
                      group.payer,
                      group.payerName,
                      bridePlan: profile.isBride,
                      owner: true,
                    ),
              ].join('، '),
            ),
            if (firstOtherDue.firstOrNull case final line?)
              _sub(
                factsLine([
                  line.title,
                  if (line.dueDate != null) _dayWords(line.dueDate!),
                ]),
              ),
          ],
          onTap: onPayments,
        )
      else if (!owner)
        for (final group in summary.payers)
          if (!group.ownerMoney && moneyValue(group.outstanding) > 0)
            _MoneyLine(
              key: ValueKey('money-line-payer-${group.payer}'),
              title:
                  'على ${payerLabel(group.payer, group.payerName, bridePlan: profile.isBride, owner: false)}',
              amount: money(group.outstanding),
              onTap: onPayments,
            ),
      // After the wedding (MODEL R2, R6): the deferred mahr, the dates after
      // it, and how deep the money falls then.
      if (owner && (after > 0 || afterShort != null))
        _MoneyLine(
          key: const ValueKey('money-line-after'),
          title: text.moneyOwedAfterWedding(gender),
          amount: money(after),
          subs: [
            if (deferredAfter != null)
              _sub(
                deferredAfter.dueDate == null
                    ? text.moneyDeferredMahrUndated(gender)
                    : text.moneyDeferredMahrOn(
                        formatArabicDayMonth(deferredAfter.dueDate!),
                      ),
              ),
            if (afterShort != null)
              _sub(
                text.moneyAfterWeddingShort(
                  money(afterShort.amount),
                  afterShort.date == null ? '' : _dayWords(afterShort.date!),
                ),
                color: AarastV3Color.danger,
              ),
          ],
          onTap: onPayments,
        ),
      // The loans, a debt of his apart (D102, MODEL R7).
      if (funding != null && moneyValue(funding.loanDebt) > 0)
        _MoneyLine(
          key: const ValueKey('money-line-loans'),
          // RA-MO-71: the owner's debt, in the reader's words.
          title: context.ownerDid(
            'سُلف تردّها',
            'سُلف تردّينها',
            groom: 'سُلف يردّها العريس',
            bride: 'سُلف تردّها العروس',
          ),
          amount: money(funding.loanDebt),
          subs: [
            if (unplanned > 0)
              _sub(
                text.moneyLoansUnplanned(money(unplanned)),
                color: AarastV3Color.amber,
                icon: LucideIcons.calendarClock,
              ),
          ],
          onTap: onSources,
        ),
      // MODEL R8: until «نفس المال أم مال آخر؟» is answered.
      if (owner && suspects > 0)
        _MoneyLine(
          key: const ValueKey('money-line-duplicate'),
          title: text.moneyDuplicateSuspect,
          amount: money(suspects),
          subs: [
            _sub(
              text.moneyDuplicateWhere(gender),
              color: AarastV3Color.amber,
              icon: LucideIcons.alertTriangle,
              bold: true,
            ),
          ],
          onTap: onSources,
        ),
      for (final pledge in coverage?.pledgesIgnored ?? const [])
        if (pledge.leftOut == MoneyPledgeLeftOut.late)
          _MoneyLine(
            key: ValueKey('money-line-pledge-${pledge.id}'),
            title: text.moneyPledgeLate(pledge.sourceName),
            amount: money(pledge.amount),
            subs: [
              if (pledge.expectedAt case final day?)
                _sub(text.moneyPledgeLateSub(_dayWords(day))),
            ],
            onTap: onSources,
          ),
      if (canManage)
        for (final line in summary.obligations)
          if (line.kind == MoneyObligationKind.undated && line.ownerMoney)
            _MoneyLine(
              key: ValueKey('money-line-undated-${line.id}'),
              title: text.moneyUndatedDue(line.title),
              amount: money(line.amount),
              subs: [
                _sub(
                  context.say('حدد له موعدًا', 'حددي له موعدًا'),
                  color: AarastV3Color.amber,
                  icon: LucideIcons.calendarX,
                ),
              ],
              onTap: () => onDue(line),
            ),
      // RA-BE-138 (Q-34 (ب)): the provider declined or cancelled; the
      // agreement stays and its page deletes or cancels it.
      if (canManage)
        for (final item in summary.bookingFellThrough)
          _MoneyLine(
            key: ValueKey('money-line-fell-through-${item.weddingCostId}'),
            title: 'أُلغي حجز «${item.title}» وبنده باقٍ',
            amount: money(item.amount),
            subs: [
              _sub(
                context.say('احذف البند؟', 'احذفي البند؟'),
                color: AarastV3Color.danger,
                icon: LucideIcons.calendarOff,
              ),
            ],
            onTap: () => onCost(item.weddingCostId),
          ),
      if (canManage && summary.budget.total == null)
        _MoneyLine(
          key: const ValueKey('money-line-no-budget'),
          title: text.moneyNoBudgetRow(gender),
          subs: [_sub(text.moneyNoBudgetRowSub)],
          onTap: onBudget,
        ),
    ];
  }
}

/// «تكفي», «تكفي بشرط الموعود» or «ينقصك X», and «كيف حسبناها؟» beside it.
class _CoverTag extends StatelessWidget {
  const _CoverTag({
    required this.tag,
    required this.howCounted,
    this.onPaper = false,
    this.linkKey = const ValueKey('money-how-counted'),
    super.key,
  });

  final MoneyCoverTag tag;
  final VoidCallback howCounted;

  /// On a paper card («من وين») rather than the summary's coloured one.
  final bool onPaper;
  final Key linkKey;

  @override
  Widget build(BuildContext context) {
    final onColour = !onPaper
        ? AarastV3Color.onPrimary
        : tag.ok && !tag.conditional
        ? AarastV3Color.mint
        : tag.ok
        ? AarastV3Color.ink
        : AarastV3Color.danger;
    // One line on a phone; at the largest text the link wraps under the tag
    // instead of running off the card.
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AarastV3Space.x2,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              tag.conditional
                  ? LucideIcons.clock
                  : tag.ok
                  ? LucideIcons.checkCircle2
                  : LucideIcons.alertCircle,
              size: AarastV3Icon.md,
              color: onColour,
            ),
            const SizedBox(width: AarastV3Space.x2),
            Flexible(
              child: Text(
                tag.words,
                style: JourneyType.of(
                  JourneyType.body,
                  weight: JourneyType.bold,
                  color: onColour,
                ),
              ),
            ),
          ],
        ),
        JourneyTextAction(
          key: linkKey,
          label: 'كيف حسبناها؟',
          onPressed: howCounted,
          color: onPaper ? context.accent.primary : onColour,
        ),
      ],
    );
  }
}

/// The first days: the steps, until they are done.
class _FirstSteps extends StatelessWidget {
  const _FirstSteps({
    required this.estimated,
    required this.sourced,
    required this.agreed,
    required this.onItems,
    required this.onSources,
    required this.onAgreement,
  });

  final bool estimated;
  final bool sourced;
  final bool agreed;
  final VoidCallback onItems;
  final VoidCallback onSources;
  final VoidCallback onAgreement;

  @override
  Widget build(BuildContext context) {
    final steps = [
      (
        done: estimated,
        title: context.say('قدّر تكلفة البنود', 'قدّري تكلفة البنود'),
        sub: 'رقم تقريبي يكفي، ونقارنه بميزانيتك',
        action: context.say('افتح البنود', 'افتحي البنود'),
        onTap: onItems,
      ),
      // «من وين فلوسك» is the green card's own line above, so it is not a
      // step here too (Rashad 2026-11-17).
      (
        done: agreed,
        title: context.say('سجّل أول اتفاق', 'سجّلي أول اتفاق'),
        sub: 'القاعة غالبًا أول ما يُتفق عليه',
        action: context.say('سجّل اتفاقًا', 'سجّلي اتفاقًا'),
        onTap: onAgreement,
      ),
    ];
    return Column(
      key: const ValueKey('money-first-steps'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const JourneySectionTitle('خطوتان ويترتب مال عرسك'),
        JourneyList(
          children: [
            for (final (index, step) in steps.indexed)
              JourneyListRow(
                // The agreement keeps its key «-2» from the three steps.
                key: ValueKey('money-first-step-${index == 0 ? 0 : 2}'),
                icon: step.done ? LucideIcons.check : LucideIcons.circle,
                color: step.done ? AarastV3Color.mint : context.accent.primary,
                soft: step.done
                    ? AarastV3Color.mintSoft
                    : context.accent.primarySoft,
                title: step.title,
                subtitle: step.done ? 'تم' : step.sub,
                trailing: step.done
                    ? null
                    : Text(
                        step.action,
                        style: JourneyType.of(
                          JourneyType.small,
                          weight: JourneyType.bold,
                          color: context.accent.primary,
                        ),
                      ),
                onTap: step.done ? null : step.onTap,
              ),
          ],
        ),
      ],
    );
  }
}

/// «كيف حسبناها؟»: from what he holds, line by line on its day (D103).
class _HowWeCountedSheet extends StatelessWidget {
  const _HowWeCountedSheet({required this.summary, required this.coverage});

  final MoneySummary summary;
  final MoneyCoverage coverage;

  @override
  Widget build(BuildContext context) {
    final currency = summary.currency;
    // RA-MO-320: what the sheet adds up (the cash, each balance, what is on
    // others, the verdict) is written as «الصورة كاملة» writes it, shortened
    // only when nothing is lost; one record (a line, a pledge) is written
    // whole. A rounded line beside a rounded balance did not add up.
    String money(Object? value) => _figure(context, value, currency);
    String record(Object? value) => _figure(context, value, currency);
    final words = moneyCoverWords(
      context,
      coverage,
      (value) => _figure(context, value, summary.currency),
    );
    final profile = context.journeyProfile;
    final others = [
      for (final group in summary.payers)
        if (!group.ownerMoney && moneyValue(group.outstanding) > 0)
          '${payerLabel(group.payer, group.payerName, bridePlan: profile.isBride, owner: profile.readerIsOwner)} (${money(group.outstanding)})',
    ];
    final estimates = moneyValue(coverage.estimatesLeft);
    String kindWord(MoneyCoverageStep step) => switch (step.kind) {
      MoneyCoverageStepKind.pledge => 'موعود يصل',
      MoneyCoverageStepKind.loanRepayment ||
      MoneyCoverageStepKind.loanUnplanned => 'سداد سُلفة',
      // D171: the deferred part is the mahr's too.
      MoneyCoverageStepKind.mahr ||
      MoneyCoverageStepKind.mahrDeferred => 'المهر',
      _ => 'دفعة اتفاق',
    };
    return JourneySheetBody(
      title: 'كيف حسبناها؟',
      subtitle: 'بدأنا مما معك الآن، ثم مررنا على ما عليك بمواعيده.',
      children: [
        JourneyBox(
          color: AarastV3Color.paperQuiet,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'معك الآن',
                  style: JourneyType.of(JourneyType.body),
                ),
              ),
              Flexible(
                child: Text(
                  money(coverage.cash),
                  textAlign: TextAlign.end,
                  style: JourneyType.of(
                    JourneyType.pageTitle,
                    weight: JourneyType.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AarastV3Space.x3),
        JourneyList(
          children: [
            for (final (index, step) in coverage.steps.indexed)
              JourneyListRow(
                key: ValueKey('money-counted-step-$index'),
                icon: step.inflow
                    ? LucideIcons.arrowDownLeft
                    : LucideIcons.arrowUpRight,
                color: moneyValue(step.balance) < 0
                    ? AarastV3Color.danger
                    : step.inflow
                    ? AarastV3Color.mint
                    : context.accent.primary,
                soft: moneyValue(step.balance) < 0
                    ? AarastV3Color.dangerSoft
                    : step.inflow
                    ? AarastV3Color.mintSoft
                    : context.accent.primarySoft,
                title: step.title,
                subtitle: factsLine([
                  step.date == null ? 'بلا موعد' : _dayWords(step.date!),
                  kindWord(step),
                  if (step.late) 'متأخرة، حسبناها اليوم',
                ]),
                trailing: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${step.inflow ? '+' : '−'}${record(step.amount)}',
                      style: JourneyType.of(
                        JourneyType.body,
                        weight: JourneyType.bold,
                        color: step.inflow
                            ? AarastV3Color.mint
                            : AarastV3Color.ink,
                      ),
                    ),
                    Text(
                      'يبقى ${money(step.balance)}',
                      style: JourneyType.of(
                        JourneyType.caption,
                        color: moneyValue(step.balance) < 0
                            ? AarastV3Color.danger
                            : AarastV3Color.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: AarastV3Space.x3),
        JourneyNote(
          icon: words.ok ? LucideIcons.checkCircle2 : LucideIcons.alertCircle,
          color: words.ok ? AarastV3Color.mint : AarastV3Color.danger,
          soft: words.ok ? AarastV3Color.mintSoft : AarastV3Color.dangerSoft,
          text: [words.main, if (words.sub.isNotEmpty) words.sub].join('\n'),
        ),
        const SizedBox(height: AarastV3Space.x3),
        Text(
          'ما لم نحسبه:',
          style: JourneyType.of(JourneyType.small, weight: JourneyType.bold),
        ),
        const SizedBox(height: AarastV3Space.x1),
        for (final line in [
          if (others.isNotEmpty) 'ما على ${others.join(' و')}، لأنه ليس عليك.',
          for (final pledge in coverage.pledgesIgnored)
            'موعود ${pledge.sourceName} (${record(pledge.amount)})، لأنه ${pledge.leftOut == MoneyPledgeLeftOut.late ? 'تأخر عن موعده' : 'بلا موعد'}.',
          if (estimates > 0)
            'التقديرات، لأنها ليست اتفاقات. ${moneyIfEstimatesWords(context, coverage, money)}',
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: AarastV3Space.x1),
            child: Text(
              '• $line',
              style: JourneyType.of(
                JourneyType.small,
                color: AarastV3Color.textMuted,
                height: AarastV3Line.reading,
              ),
            ),
          ),
      ],
    );
  }
}
