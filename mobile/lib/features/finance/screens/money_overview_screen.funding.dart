part of 'money_overview_screen.dart';

// c05 «من وين» (the owner's, D102 D103 D104 D108): what he holds now and
// how («وصلك − صرفت منها»), against what is on him and the loans he owes,
// with the one cover sentence; what reached him, what is promised (and
// whether it arrived), the family person by person, and the loans with
// their way back. Every figure is the server's (C2), or the phone's twin
// for a plan kept on the phone.

class _MoneyFundingTab extends StatefulWidget {
  const _MoneyFundingTab({
    required this.planId,
    required this.summary,
    required this.onHowCounted,
    required this.onChanged,
  });

  final String planId;
  final MoneySummary summary;
  final VoidCallback onHowCounted;

  /// Reads the money again after a source changed (the cover follows it).
  final Future<void> Function() onChanged;

  @override
  State<_MoneyFundingTab> createState() => _MoneyFundingTabState();
}

class _MoneyFundingTabState extends State<_MoneyFundingTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final sources = context.read<FundingProvider?>();
      if (sources != null && sources.loadedPlanId != widget.planId) {
        sources.load(widget.planId);
      }
    });
  }

  void _openSources([String? sourceId]) =>
      context.push(AppRouter.moneyFunding(widget.planId, sourceId: sourceId));

  /// «وصلت؟»: said once, then the money is read again.
  Future<void> _arrived(FundingSource source) async {
    final currency = widget.summary.currency;
    final yes = await showJourneySheet<bool>(
      context: context,
      builder: (sheet) => JourneySheetBody(
        title: 'وصل موعود ${source.sourceName}؟',
        subtitle:
            '${_figure(sheet, source.amount, currency)} تُحسب في «معك» من اليوم.',
        children: [
          JourneyButton(
            key: const ValueKey('money-pledge-arrived-yes'),
            label: 'نعم، وصل',
            onPressed: () => Navigator.of(sheet).pop(true),
          ),
          const SizedBox(height: AarastV3Space.x2),
          Center(
            child: JourneyTextAction(
              label: 'لا، ليس بعد',
              color: AarastV3Color.textMuted,
              onPressed: () => Navigator.of(sheet).pop(false),
            ),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    final funding = context.read<FundingProvider>();
    final ok = await funding.markReceived(source);
    if (!mounted) return;
    if (!ok) {
      AarastToast.showError(
        context,
        funding.errorMessage ??
            context.say(
              'لم يُحفظ التغيير. أعد المحاولة.',
              'لم يُحفظ التغيير. أعيدي المحاولة.',
            ),
      );
      return;
    }
    await widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final summary = widget.summary;
    final currency = summary.currency;
    String money(Object? value) => _figure(context, value, currency);
    final funding = summary.funding ?? const MoneyFundingSummary();
    final provider = context.watch<FundingProvider?>();
    final loaded = provider?.loadedPlanId == widget.planId
        ? provider!.sources
        : const <FundingSource>[];
    final received = [
      for (final source in loaded)
        if (!source.isPledged && source.isMahr) source,
      for (final source in loaded)
        if (!source.isPledged && !source.isMahr) source,
    ];
    final pledged = [
      for (final source in loaded)
        if (source.isPledged) source,
    ];
    final loans = [
      for (final source in loaded)
        if (source.isLoan && !source.isPledged) source,
    ];
    final family = summary.family ?? const <MoneyContributor>[];
    final nothing = funding.sourcesCount == 0 && loaded.isEmpty;
    num sum(Iterable<FundingSource> sources) => sources.fold<num>(
      0,
      (total, source) => total + moneyValue(source.amount),
    );

    if (nothing) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (provider != null && provider.isLoading)
            const JourneyListState(
              phase: JourneyListPhase.loading,
              section: JourneySection.money,
            )
          else
            JourneyListState(
              key: const ValueKey('money-sources-empty'),
              phase: provider?.loadErrorMessage == null
                  ? JourneyListPhase.empty
                  : JourneyListPhase.error,
              section: JourneySection.money,
              emptyIcon: LucideIcons.piggyBank,
              emptyTitle: context.say(
                'من أين ستأتي بمال العرس؟',
                'من أين ستأتين بمال العرس؟',
              ),
              // Why record it, said before asking (Rashad 2026-11-17).
              emptyMessage:
                  'مدخرات، دعم الأهل، سُلفة أو مال موعود. منها نخبرك إن كانت تكفي دفعاتك في مواعيدها.',
              emptyAction: context.say('سجّل أول مصدر', 'سجّلي أول مصدر'),
              onEmptyAction: _openSources,
              onRetry: () => provider?.load(widget.planId),
            ),
          ..._family(context, family, currency),
        ],
      );
    }

    final coverage = summary.coverage;
    final estimates = moneyValue(coverage?.estimatesLeft);
    final afterEstimates = moneyValue(coverage?.endAfterEstimates);
    // EXPERIENCE §3.4, B9: «معك الآن» is the server's figure alone (C2), the
    // cancelled agreements' payments and «نفس المال» in it; the phone's own
    // sum of its list (`headOn`) is gone. Offline it is the last read, with
    // «تغييرات بانتظار الاتصال» above (D86).
    final receivedTotal = moneyValue(funding.received);
    final cash = moneyValue(funding.availableCash);
    final spent = moneyValue(funding.spent);
    final paidOnCancelled = moneyValue(summary.costs.paidOnCancelled);
    final repaid = moneyValue(funding.loanRepaid);
    final unrecorded = moneyValue(funding.unrecordedSpend);
    final suspects = context.journeyProfile.readerIsOwner
        ? context.read<FinanceProvider>().suspectsToAsk(summary)
        : const <MoneyDuplicateSuspect>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // «معك الآن» and how it came to be (D104).
        JourneyBox(
          key: const ValueKey('money-cash-hero'),
          // As the other money heroes (Rashad 2026-12-08: «حجم كرت الهيرو
          // حق من وين كبير»): their inset and figure, no rule inside.
          padding: const EdgeInsetsDirectional.fromSTEB(
            AarastV3Space.x4,
            AarastV3Space.x2,
            AarastV3Space.x4,
            AarastV3Space.x3,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.text.moneyCashNow(context.gender),
                style: JourneyType.of(
                  JourneyType.small,
                  weight: JourneyType.bold,
                  color: AarastV3Color.textMuted,
                  height: AarastV3Line.tight,
                ),
              ),
              // D173: whole; it shrinks rather than be cut on a narrow
              // phone (a ten-digit amount at 320 / 1.3).
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  money(cash),
                  key: const ValueKey('money-cash-figure'),
                  maxLines: 1,
                  style: JourneyType.of(
                    JourneyType.pageTitle,
                    weight: JourneyType.bold,
                    color: AarastV3Color.ink,
                  ),
                ),
              ),
              // MODEL R1: «وصلك − دفعت أنت − سددت».
              Text(
                [
                  '${context.say('وصلك', 'وصلكِ')} ${money(receivedTotal)}',
                  '${context.say('دفعت أنت', 'دفعتِ أنتِ')} ${money(spent)}',
                  if (repaid > 0)
                    '${context.say('سددت', 'سددتِ')} ${money(repaid)}',
                ].join(' − '),
                key: const ValueKey('money-cash-how'),
                style: JourneyType.of(
                  JourneyType.small,
                  color: AarastV3Color.textMuted,
                ),
              ),
              // MODEL R1 (V2-5): of «دفعت أنت», what was paid on an
              // agreement cancelled since and not taken back.
              if (paidOnCancelled > 0)
                Text(
                  context.text.moneyPaidOnCancelled(money(paidOnCancelled)),
                  key: const ValueKey('money-cash-on-cancelled'),
                  style: JourneyType.of(
                    JourneyType.small,
                    color: AarastV3Color.textMuted,
                  ),
                ),
              if (unrecorded > 0)
                Text(
                  context.text.moneyUnrecordedSpend(
                    context.gender,
                    money(unrecorded),
                  ),
                  key: const ValueKey('money-cash-unrecorded'),
                  style: JourneyType.of(
                    JourneyType.small,
                    weight: JourneyType.bold,
                    color: AarastV3Color.danger,
                  ),
                ),
              const SizedBox(height: AarastV3Space.x2),
              Wrap(
                spacing: AarastV3Space.x3,
                runSpacing: AarastV3Space.x1,
                children: [
                  Text(
                    '${context.say('عليك', 'عليكِ')} من العرس ${money(summary.outstanding?.owner ?? summary.costs.outstanding)}',
                    style: JourneyType.of(
                      JourneyType.small,
                      weight: JourneyType.bold,
                    ),
                  ),
                  if (moneyValue(funding.loanOutstanding) > 0)
                    Text(
                      '${context.ownerDid('سُلف تردّها', 'سُلف تردّينها', groom: 'سُلف يردّها العريس', bride: 'سُلف تردّها العروس')} ${money(funding.loanOutstanding)}',
                      style: JourneyType.of(
                        JourneyType.small,
                        weight: JourneyType.bold,
                      ),
                    ),
                ],
              ),
              // The verdict as the summary says it (D113), its sentences in
              // «كيف حسبناها؟» (Rashad 2026-11-17: a paragraph filled the
              // card). Only the estimates' «if» stays when it is a shortfall
              // (D105): a warning, not an explanation.
              if (coverage != null) ...[
                const SizedBox(height: AarastV3Space.x2),
                _CoverTag(
                  key: const ValueKey('money-sources-cover'),
                  tag: moneyCoverTag(
                    coverage,
                    (value) => _coverFigure(context, value, currency),
                  ),
                  howCounted: widget.onHowCounted,
                  onPaper: true,
                  linkKey: const ValueKey('money-sources-how-counted'),
                ),
                if (estimates > 0 && afterEstimates < 0)
                  Text(
                    moneyIfEstimatesWords(context, coverage, money),
                    key: const ValueKey('money-sources-if'),
                    style: JourneyType.of(
                      JourneyType.small,
                      weight: JourneyType.bold,
                      color: AarastV3Color.danger,
                    ),
                  ),
              ],
            ],
          ),
        ),
        // MODEL R8, Q11: each money that may be counted twice, asked once.
        for (final suspect in suspects) ...[
          const SizedBox(height: AarastV3Space.x3),
          _SameMoneyQuestion(
            key: ValueKey('money-same-money-${suspect.paymentId}'),
            planId: widget.planId,
            suspect: suspect,
            source: loaded
                .where((source) => source.id == suspect.sourceId)
                .firstOrNull,
            cash: cash,
            currency: currency,
            onAnswered: widget.onChanged,
          ),
        ],
        if (received.isNotEmpty) ...[
          JourneySectionTitle(
            'وصلك',
            action: money(sum(received)),
            actionColor: AarastV3Color.textMuted,
          ),
          JourneyBox(
            key: const ValueKey('money-sources-received'),
            padding: EdgeInsets.zero,
            child: JourneyList(
              children: [
                for (final source in received)
                  JourneyListRow(
                    key: ValueKey('money-source-${source.id}'),
                    icon: fundingKindIcon(source.kind),
                    color: context.accent.primary,
                    soft: context.accent.primarySoft,
                    title: source.sourceName,
                    subtitle: factsLine([
                      // Its kind, unless its name already says it.
                      if (fundingKindChoice(
                            source.kind,
                            context.journeyProfile,
                          ) !=
                          source.sourceName.trim())
                        fundingKindChoice(source.kind, context.journeyProfile),
                      if (source.isLoan)
                        context.say('تردّها', 'تردّينها')
                      else if (source.note?.trim().isNotEmpty == true)
                        source.note!.trim(),
                    ]),
                    // A figure shrinks a little, never breaks (D118).
                    trailing: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        money(source.amount),
                        maxLines: 1,
                        style: JourneyType.of(
                          JourneyType.body,
                          weight: JourneyType.bold,
                        ),
                      ),
                    ),
                    onTap: () => _openSources(source.id),
                  ),
              ],
            ),
          ),
        ],
        if (pledged.isNotEmpty) ...[
          JourneySectionTitle(
            'موعود لك',
            action: money(sum(pledged)),
            actionColor: AarastV3Color.textMuted,
          ),
          JourneyBox(
            key: const ValueKey('money-sources-pledged'),
            padding: EdgeInsets.zero,
            child: JourneyList(
              children: [
                for (final source in pledged)
                  _PledgeRow(
                    key: ValueKey('money-source-${source.id}'),
                    source: source,
                    amount: money(source.amount),
                    currency: currency,
                    onOpen: () => _openSources(source.id),
                    onArrived: () => _arrived(source),
                  ),
              ],
            ),
          ),
        ],
        ..._family(context, family, currency),
        if (loans.isNotEmpty) ...[
          JourneySectionTitle(
            'المتبقي من السُّلف',
            action: money(funding.loanOutstanding),
            actionColor: AarastV3Color.textMuted,
          ),
          for (final loan in loans) ...[
            _LoanTrack(
              key: ValueKey('money-loan-track-${loan.id}'),
              loan: loan,
              currency: currency,
              onTap: () => _openSources(loan.id),
            ),
            const SizedBox(height: AarastV3Space.x2),
          ],
        ],
        const SizedBox(height: AarastV3Space.x2),
        Center(
          child: JourneyTextAction(
            key: const ValueKey('money-sources-add'),
            label: context.say('أضف مصدرًا', 'أضيفي مصدرًا'),
            icon: LucideIcons.plus,
            color: context.accent.primary,
            onPressed: _openSources,
          ),
        ),
      ],
    );
  }

  /// One person: what reached him from them and what they paid to the
  /// shops for him (to date); before any of it, what they promised.
  Widget _personRow(
    BuildContext context,
    int index,
    MoneyContributor person,
    String Function(Object? value) money,
    JourneyProfile profile,
  ) {
    final done = moneyValue(person.gave) + moneyValue(person.paid);
    final promised = moneyValue(person.promised);
    final facts = [
      if (moneyValue(person.gave) > 0) 'وصلك ${money(person.gave)}',
      if (moneyValue(person.paid) > 0) 'مدفوع للمحلات ${money(person.paid)}',
      if (moneyValue(person.left) > 0) 'المتبقي ${money(person.left)}',
      if (promised > 0 && done > 0) 'موعود ${money(promised)}',
    ];
    return JourneyListRow(
      key: ValueKey('money-family-$index'),
      icon: LucideIcons.users,
      color: AarastV3Color.lilac,
      soft: AarastV3Color.lilacSoft,
      title:
          person.name ??
          payerLabel(
            person.payer,
            null,
            bridePlan: profile.isBride,
            owner: profile.readerIsOwner,
          ),
      subtitle: facts.isEmpty ? 'لم يصل شيء بعد' : factsLine(facts),
      subtitleMaxLines: 2,
      trailing: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            money(done > 0 ? done : promised),
            style: JourneyType.of(JourneyType.body, weight: JourneyType.bold),
          ),
          Text(
            done > 0 ? 'حتى الآن' : 'موعود',
            style: JourneyType.of(
              JourneyType.caption,
              color: AarastV3Color.textMuted,
            ),
          ),
        ],
      ),
      onTap: () => context.push(AppRouter.moneyPayers(widget.planId)),
    );
  }

  /// D108: the family, person by person.
  List<Widget> _family(
    BuildContext context,
    List<MoneyContributor> family,
    String currency,
  ) {
    if (family.isEmpty) return const [];
    String money(Object? value) => _figure(context, value, currency);
    final profile = context.journeyProfile;
    return [
      const JourneySectionTitle('مساهمات الأهل'),
      JourneyBox(
        key: const ValueKey('money-family'),
        padding: EdgeInsets.zero,
        child: JourneyList(
          children: [
            for (final (index, person) in family.indexed)
              _personRow(context, index, person, money, profile),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(top: AarastV3Space.x2),
        child: Text(
          'ما وصلك منهم داخل في «وصلك». وما دفعوه للمحلات مباشرة لم يمرّ بيدك، فلا يُحسب فيه.',
          style: JourneyType.of(
            JourneyType.small,
            color: AarastV3Color.textMuted,
          ),
        ),
      ),
    ];
  }
}

/// Promised money: when it is due (or that its day passed), and «وصلت؟».
class _PledgeRow extends StatelessWidget {
  const _PledgeRow({
    required this.source,
    required this.amount,
    required this.onOpen,
    required this.onArrived,
    required this.currency,
    super.key,
  });

  final FundingSource source;
  final String amount;
  final String currency;
  final VoidCallback onOpen;
  final VoidCallback onArrived;

  @override
  Widget build(BuildContext context) {
    final day = source.expectedAt;
    // The server says it is late (C2); a day already past says so too.
    final late = source.isOverdue || (day != null && daysUntilPlanDay(day) < 0);
    return JourneyListRow(
      icon: fundingKindIcon(source.kind),
      color: late ? AarastV3Color.danger : AarastV3Color.lilac,
      soft: late ? AarastV3Color.dangerSoft : AarastV3Color.lilacSoft,
      title: source.sourceName,
      subtitle: late
          ? (day == null
                ? 'تأخر عن موعده'
                : 'كان موعده ${formatArabicDayMonth(day)}')
          : day == null
          ? 'لم يُحدد موعده'
          : 'موعده ${formatArabicDayMonth(day)}',
      subtitleMaxLines: 2,
      // RA-MO-361: «وصلت؟» is its own button beside the row's, and the
      // amount is heard with it.
      trailingIsAction: true,
      trailing: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            amount,
            semanticsLabel: _spokenMoney(amount, currency),
            style: JourneyType.of(JourneyType.body, weight: JourneyType.bold),
          ),
          JourneyTextAction(
            key: ValueKey('money-pledge-arrived-${source.id}'),
            label: 'وصل؟',
            color: context.accent.primary,
            onPressed: onArrived,
          ),
        ],
      ),
      onTap: onOpen,
    );
  }
}

/// A loan and its way back: what is left, the next payment, when it ends,
/// each payment ticked when paid.
class _LoanTrack extends StatelessWidget {
  const _LoanTrack({
    required this.loan,
    required this.currency,
    required this.onTap,
    super.key,
  });

  final FundingSource loan;
  final String currency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    String money(Object? value) => _figure(context, value, currency);
    final repayments =
        [
          for (final repayment in loan.repayments)
            if (!repayment.isCancelled) repayment,
        ]..sort(
          (a, b) => (a.dueDate ?? DateTime(9999)).compareTo(
            b.dueDate ?? DateTime(9999),
          ),
        );
    final open = [
      for (final repayment in repayments)
        if (!repayment.isPaid) repayment,
    ];
    final next = open.firstOrNull;
    final last = open.lastOrNull;
    final left = loan.loanLeft;
    return AarastPressable(
      onTap: onTap,
      semanticLabel: '${loan.sourceName}، المتبقي ${money(left)}',
      child: JourneyBox(
        padding: const EdgeInsets.all(AarastV3Space.x3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    loan.sourceName,
                    style: JourneyType.of(
                      JourneyType.body,
                      weight: JourneyType.bold,
                    ),
                  ),
                ),
                const SizedBox(width: AarastV3Space.x2),
                Flexible(
                  child: Text(
                    'المتبقي ${money(left)}',
                    textAlign: TextAlign.end,
                    style: JourneyType.of(
                      JourneyType.body,
                      weight: JourneyType.bold,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              repayments.isEmpty
                  ? context.say(
                      'لم تحدد لها مواعيد سداد',
                      'لم تحددي لها مواعيد سداد',
                    )
                  : next == null
                  ? context.say('سدّدتها', 'سدّدتِها')
                  : factsLine([
                      if (next.dueDate case final day?)
                        'القادمة ${formatArabicDayMonth(day)}',
                      if (last?.dueDate case final day?)
                        'تنتهي في ${arabicMonthName(day.month)}',
                    ]),
              style: JourneyType.of(
                JourneyType.small,
                color: AarastV3Color.textMuted,
              ),
            ),
            if (repayments.isNotEmpty) ...[
              const SizedBox(height: AarastV3Space.x2),
              Wrap(
                spacing: AarastV3Space.x2,
                runSpacing: AarastV3Space.x1,
                children: [
                  for (final repayment in repayments)
                    JourneyTag(
                      label: [
                        if (repayment.isPaid) '✓',
                        if (repayment.dueDate case final day?)
                          arabicMonthName(day.month),
                        money(repayment.amount),
                      ].join(' '),
                      color: repayment.isPaid
                          ? AarastV3Color.mint
                          : AarastV3Color.textMuted,
                      soft: repayment.isPaid
                          ? AarastV3Color.mintSoft
                          : AarastV3Color.paperQuiet,
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
