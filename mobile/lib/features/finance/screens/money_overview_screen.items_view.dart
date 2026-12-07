part of 'money_overview_screen.dart';

// c02 «البنود»'s pieces (D102, D105, D109): the budget against the wedding's
// items, the recorded cost and how complete it is, one row per item, and
// what the four words mean.

typedef _Fact = (String, Color?);

/// One item: its name, what is known about it, and its figure (what was
/// agreed, or the estimate before any agreement).
class _ItemLine extends StatelessWidget {
  const _ItemLine({
    required this.icon,
    required this.title,
    required this.figure,
    required this.onTap,
    this.facts = const [],
    this.state = const [],
    this.under,
    this.figureNote,
    this.private = false,
    this.quiet = false,
    this.figureAccent = false,
    super.key,
  });

  /// The figure is a word to act on («قدّره»), in the plan's colour.
  final bool figureAccent;

  final IconData icon;
  final String title;
  final List<_Fact> facts;
  final List<_Fact> state;
  final _Fact? under;
  final String figure;
  final String? figureNote;

  /// V1 checklist 4.10: every agreement of the item is the reader's alone.
  final bool private;

  /// Not agreed yet: its figure is an estimate.
  final bool quiet;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted = JourneyType.of(
      JourneyType.small,
      color: AarastV3Color.textMuted,
    );
    Widget line(List<_Fact> parts) => Text.rich(
      TextSpan(
        children: [
          for (final (index, part) in parts.indexed) ...[
            if (index > 0) const TextSpan(text: ' · '),
            TextSpan(
              text: part.$1,
              style: part.$2 == null
                  ? null
                  : TextStyle(color: part.$2, fontWeight: JourneyType.bold),
            ),
          ],
        ],
      ),
      style: muted,
    );
    return AarastPressable(
      onTap: onTap,
      semanticLabel: [
        title,
        if (private) 'خاص بك',
        for (final fact in [...facts, ...state]) fact.$1,
        ?under?.$1,
        figure,
        ?figureNote,
      ].join('، '),
      child: Padding(
        padding: const EdgeInsets.all(AarastV3Space.x3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            JourneyIconTile(
              icon: icon,
              color: quiet ? AarastV3Color.textMuted : context.accent.primary,
              soft: quiet
                  ? AarastV3Color.paperQuiet
                  : context.accent.primarySoft,
            ),
            const SizedBox(width: AarastV3Space.x3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // The figure sits on the name's line only: what is known
                  // about the item gets the row's whole width under it.
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (private) ...[
                        const Padding(
                          padding: EdgeInsets.only(top: AarastV3Space.x1),
                          child: Icon(
                            LucideIcons.lock,
                            key: ValueKey('cost-private-lock'),
                            size: AarastV3Icon.sm,
                            color: AarastV3Color.textMuted,
                          ),
                        ),
                        const SizedBox(width: AarastV3Space.x1),
                      ],
                      Expanded(
                        child: Text(
                          title,
                          style: JourneyType.of(
                            JourneyType.body,
                            weight: JourneyType.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: AarastV3Space.x2),
                      // At most 40%: a long figure wraps, the name stays.
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width * .4,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              figure,
                              textAlign: TextAlign.end,
                              style: JourneyType.of(
                                JourneyType.body,
                                weight: JourneyType.bold,
                                color: figureAccent
                                    ? context.accent.primary
                                    : quiet
                                    ? AarastV3Color.textMuted
                                    : AarastV3Color.ink,
                              ),
                            ),
                            if (figureNote case final note?)
                              Text(
                                note,
                                style: JourneyType.of(
                                  JourneyType.caption,
                                  color: AarastV3Color.textMuted,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (facts.isNotEmpty) line(facts),
                  if (state.isNotEmpty) line(state),
                  if (under case final under?) line([under]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The items hero (EXPERIENCE §3.3, D176): the prep budget, how the expected
/// cost stands against it, «عدّلها» in its corner; then, under it and not in
/// it, what of the cost others pay (Q5 (أ), D184 (1)).
class _ItemsBudgetBox extends StatelessWidget {
  const _ItemsBudgetBox({required this.summary, required this.onBudget});

  final MoneySummary summary;

  /// Null: the reader may not change the budget.
  final VoidCallback? onBudget;

  @override
  Widget build(BuildContext context) {
    final hidden = context.select<FinanceProvider?, bool>(
      (provider) => provider?.amountsHidden ?? false,
    );
    final onOthers = moneyPrepOnOthers(summary);
    final onBudget = this.onBudget;
    return Column(
      key: const ValueKey('money-items-budget'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        moneyItemsHero(
          context,
          summary,
          hidden: hidden,
          corner: onBudget == null
              ? null
              : Padding(
                  padding: const EdgeInsetsDirectional.only(
                    end: AarastV3Space.x2,
                  ),
                  child: JourneyTextAction(
                    key: const ValueKey('money-items-edit-budget'),
                    label: context.text.moneyPrepBudgetEdit(context.gender),
                    color: context.accent.primary,
                    onPressed: onBudget,
                  ),
                ),
        ),
        if (onOthers != null) ...[
          const SizedBox(height: AarastV3Space.x2),
          _MoneyLines(
            key: const ValueKey('money-items-on-others'),
            children: [
              _MoneyLine(
                title: context.journeyProfile.readerIsOwner
                    ? context.text.moneyPrepOnOthers(context.gender)
                    : context.text.moneyColumnOnOthersOf(
                        context.planWord('العريس', 'العروس'),
                      ),
                amount: _figure(context, onOthers, summary.currency),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// «ايش الفرق؟»: the four words of money, one meaning each.
class _ItemsExplainSheet extends StatelessWidget {
  const _ItemsExplainSheet();

  @override
  Widget build(BuildContext context) {
    JourneyListRow word(IconData icon, String title, String meaning) =>
        JourneyListRow(
          icon: icon,
          color: context.accent.primary,
          soft: context.accent.primarySoft,
          title: title,
          subtitle: meaning,
          subtitleMaxLines: 4,
        );
    return JourneySheetBody(
      title: 'ما الفرق؟',
      subtitle: 'أربع كلمات في المال، ولكل واحدة معنى واحد.',
      children: [
        JourneyList(
          children: [
            word(
              LucideIcons.tag,
              'البند',
              'تكلفة من تكاليف العرس: القاعة، الضيافة، التصوير.',
            ),
            word(
              LucideIcons.pencil,
              'التقدير',
              context.say(
                'ما تتوقع أن يكلّفه البند قبل أن تتفق. رقم تقريبي، ولا يُحسب عليك.',
                'ما تتوقعين أن يكلّفه البند قبل أن تتفقي. رقم تقريبي، ولا يُحسب عليكِ.',
              ),
            ),
            word(
              LucideIcons.fileSignature,
              'الاتفاق',
              context.say(
                'مبلغ اتفقت عليه مع أحد. يُحسب عليك، وتدفعه على دفعات أو مرة واحدة.',
                'مبلغ اتفقتِ عليه مع أحد. يُحسب عليكِ، وتدفعينه على دفعات أو مرة واحدة.',
              ),
            ),
            word(
              LucideIcons.banknote,
              'المصروف',
              // D55: the example is the plan's own (her hospitality, not his qat).
              context.say(
                'شيء دفعته كاملًا مرة واحدة، مثل ${context.planWord('قات المقيل', 'حلويات الضيافة')}. يُسجَّل اتفاقًا خالصًا.',
                'شيء دفعتِه كاملًا مرة واحدة، مثل ${context.planWord('قات المقيل', 'حلويات الضيافة')}. يُسجَّل اتفاقًا خالصًا.',
              ),
            ),
          ],
        ),
        const SizedBox(height: AarastV3Space.x3),
        const JourneyNote(
          icon: LucideIcons.scale,
          color: AarastV3Color.textMuted,
          soft: AarastV3Color.paperQuiet,
          // D114: whether the budget holds the mahr is the groom's choice.
          text:
              'الميزانية حدّ لبنود العرس، ويدخل فيها المهر إن اخترت ذلك. والتكلفة المسجّلة هي بنود العرس ومعها المهر.',
        ),
        const SizedBox(height: AarastV3Space.x4),
        JourneyButton(
          key: const ValueKey('money-items-explain-done'),
          label: 'فهمت',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
