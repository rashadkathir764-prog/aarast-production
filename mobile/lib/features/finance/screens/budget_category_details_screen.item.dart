part of 'budget_category_details_screen.dart';

// c07's pieces (D102, D105, D109): the item at a glance and its actions, a
// row per agreement, date still to pay and payment, where its offers are,
// and the estimate sheet.

typedef _Money = String Function(Object? value);

/// The item at a glance: its estimate, what was agreed, paid and left on it,
/// how the agreement stands against the estimate; then what to do next.
class _ItemGlance extends StatelessWidget {
  const _ItemGlance({
    required this.category,
    required this.item,
    required this.agreements,
    required this.money,
    required this.onPay,
    required this.onAgreement,
    required this.onOffers,
    required this.onExpense,
    required this.onEstimate,
  });

  final BudgetCategory category;
  final MoneyCategorySummary? item;
  final int agreements;
  final _Money money;
  final VoidCallback? onPay;
  final VoidCallback? onAgreement;

  /// Offers wait for an answer, and nothing is agreed yet.
  final VoidCallback? onOffers;
  final VoidCallback? onExpense;
  final VoidCallback? onEstimate;

  @override
  Widget build(BuildContext context) {
    final mahr = category.isMahr;
    // D127 (Q-72): an item with a share of the budget says the share alone,
    // and «حط تقدير» is not offered over it: «تقديرك» beside «المخصص له»
    // were two figures for one question. An estimate he typed himself is
    // still his figure: it is what the item's expected cost and the «أكثر من
    // تقديرك» line are counted from (D109), so it is said, never hidden
    // under a share that the screen's own sums do not use.
    final ownTyped =
        item?.estimate != null && !(item?.estimateFromAllocation ?? false);
    final shared = !mahr && category.allocatedAmount != null && !ownTyped;
    final estimate = shared ? category.allocatedAmount : item?.estimate;
    final fromShare = shared || (item?.estimateFromAllocation ?? false);
    final own = estimate != null && !fromShare;
    final agreed = moneyValue(item?.confirmedCost ?? category.confirmedCost);
    final paid = item?.paid ?? category.paid;
    final left = item?.outstanding ?? category.outstanding;
    final estimateWord = fromShare
        ? 'المخصص له'
        : context.ownerDid(
            'تقديرك',
            'تقديرك',
            groom: 'التقدير',
            bride: 'التقدير',
          );
    Widget stat(String label, String value, {Key? key, bool strong = false}) =>
        Column(
          key: key,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: JourneyType.of(
                JourneyType.small,
                color: AarastV3Color.textMuted,
              ),
            ),
            Text(
              value,
              style: JourneyType.of(
                strong ? JourneyType.lead : JourneyType.body,
                weight: JourneyType.bold,
              ),
            ),
          ],
        );
    Widget pair(Widget a, Widget b) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: a),
        const SizedBox(width: AarastV3Space.x3),
        Expanded(child: b),
      ],
    );
    // D105: how the agreements stand against his own estimate, and whether
    // what is left of it still counts.
    String? against;
    Color? againstColour;
    if (own && !mahr && agreements > 0) {
      final gap = agreed - moneyValue(estimate);
      final word = context.ownerDid(
        'تقديرك',
        'تقديرك',
        groom: 'التقدير',
        bride: 'التقدير',
      );
      final rest = moneyValue(item?.estimateLeft);
      if (gap == 0) {
        against = 'يطابق $word';
      } else if (gap > 0) {
        against = 'أكثر من $word بـ${money(gap)}';
        againstColour = AarastV3Color.danger;
      } else {
        against = [
          'أقل من $word بـ${money(-gap)}.',
          if (rest > 0)
            'باقي التقدير (${money(rest)}) محسوب في تكلفة العرس، ${context.ownerDid('وإن اكتمل البند فعدّل التقدير.', 'وإن اكتمل البند فعدّلي التقدير.', groom: 'حتى يكتمل البند.', bride: 'حتى يكتمل البند.')}',
        ].join(' ');
      }
    }
    final primary = onPay != null
        ? JourneyButton(
            key: const ValueKey('item-pay'),
            label: mahr
                ? context.say('سلّم من المتبقي', 'سلّمي من المتبقي')
                : context.say('سجّل دفعة', 'سجّلي دفعة'),
            onPressed: onPay,
          )
        : agreements == 0 && onOffers != null
        ? JourneyButton(
            key: const ValueKey('item-offers'),
            label: context.say('قارن العروض', 'قارني العروض'),
            onPressed: onOffers,
          )
        : agreements == 0 && onAgreement != null
        ? JourneyButton(
            key: const ValueKey('item-agreement'),
            label: context.say('سجّل اتفاقًا', 'سجّلي اتفاقًا'),
            onPressed: onAgreement,
          )
        : null;
    final more = <Widget>[
      if (agreements == 0 && onOffers != null && onAgreement != null)
        JourneyTextAction(
          key: const ValueKey('item-agreement'),
          label: context.say('سجّل اتفاقًا', 'سجّلي اتفاقًا'),
          icon: LucideIcons.plus,
          color: context.accent.primary,
          onPressed: onAgreement,
        ),
      if (onExpense != null)
        JourneyTextAction(
          key: const ValueKey('item-expense'),
          label: context.say('مصروف دفعته', 'مصروف دفعتِه'),
          icon: LucideIcons.plus,
          color: context.accent.primary,
          onPressed: onExpense,
        ),
      if (onEstimate != null && !shared)
        JourneyTextAction(
          key: const ValueKey('item-estimate'),
          label: own
              ? context.say('عدّل التقدير', 'عدّلي التقدير')
              : context.say('ضع تقديرًا', 'ضعي تقديرًا'),
          icon: LucideIcons.pencil,
          color: context.accent.primary,
          onPressed: onEstimate,
        ),
    ];
    return JourneyBox(
      key: const ValueKey('item-glance'),
      padding: const EdgeInsets.all(AarastV3Space.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (agreements > 0 || agreed > 0) ...[
            pair(
              mahr
                  ? stat('المهر', money(agreed), strong: true)
                  : stat(
                      estimateWord,
                      estimate == null ? '—' : money(estimate),
                      key: const ValueKey('item-estimate-figure'),
                    ),
              mahr
                  ? stat(
                      context.ownerDid(
                        'سلّمت',
                        'سلّمتِ',
                        groom: 'سُلّم',
                        bride: 'سُلّم',
                      ),
                      money(paid),
                    )
                  : stat(
                      context.ownerDid(
                        'اتفقت',
                        'اتفقتِ',
                        groom: 'الاتفاق',
                        bride: 'الاتفاق',
                      ),
                      money(agreed),
                    ),
            ),
            const SizedBox(height: AarastV3Space.x3),
            pair(
              mahr
                  ? stat('المتبقي', money(left), strong: true)
                  : stat('المدفوع', money(paid)),
              mahr
                  ? const SizedBox.shrink()
                  : stat(
                      'المتبقي',
                      money(left),
                      key: const ValueKey('item-left'),
                      strong: true,
                    ),
            ),
            if (against != null) ...[
              const SizedBox(height: AarastV3Space.x3),
              Text(
                against,
                key: const ValueKey('item-against-estimate'),
                style: JourneyType.of(
                  JourneyType.small,
                  weight: againstColour == null
                      ? FontWeight.w400
                      : JourneyType.bold,
                  color: againstColour ?? AarastV3Color.textMuted,
                ),
              ),
            ],
          ] else ...[
            Text(
              estimateWord,
              style: JourneyType.of(
                JourneyType.small,
                color: AarastV3Color.textMuted,
              ),
            ),
            Text(
              estimate == null ? '—' : money(estimate),
              key: const ValueKey('item-estimate-figure'),
              style: JourneyType.of(
                JourneyType.pageTitle,
                weight: JourneyType.bold,
              ),
            ),
            const SizedBox(height: AarastV3Space.x1),
            Text(
              estimate == null
                  ? context.ownerDid(
                      'لم تتفق مع أحد بعد، ولا تقدير له، فلم يدخل في تكلفة العرس.',
                      'لم تتفقي مع أحد بعد، ولا تقدير له، فلم يدخل في تكلفة العرس.',
                      groom:
                          'لا اتفاق بعد، ولا تقدير له، فلم يدخل في تكلفة العرس.',
                      bride:
                          'لا اتفاق بعد، ولا تقدير له، فلم يدخل في تكلفة العرس.',
                    )
                  : context.ownerDid(
                      'لم تتفق مع أحد بعد. التقدير يدخل في تكلفة العرس ويُقارن بالميزانية، ولا يُحسب عليك.',
                      'لم تتفقي مع أحد بعد. التقدير يدخل في تكلفة العرس ويُقارن بالميزانية، ولا يُحسب عليكِ.',
                      groom:
                          'لا اتفاق بعد. التقدير يدخل في تكلفة العرس ويُقارن بالميزانية.',
                      bride:
                          'لا اتفاق بعد. التقدير يدخل في تكلفة العرس ويُقارن بالميزانية.',
                    ),
              style: JourneyType.of(
                JourneyType.small,
                color: AarastV3Color.textMuted,
              ),
            ),
          ],
          if (primary != null) ...[
            const SizedBox(height: AarastV3Space.x4),
            primary,
          ],
          if (more.isNotEmpty) ...[
            const SizedBox(height: AarastV3Space.x2),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AarastV3Space.x2,
              children: more,
            ),
          ],
        ],
      ),
    );
  }
}

/// One agreement of the item: with whom, its kind, who pays, what is left.
class _AgreementRow extends StatelessWidget {
  const _AgreementRow({
    required this.cost,
    required this.summary,
    required this.money,
    required this.onTap,
    super.key,
  });

  final WeddingCost cost;
  final MoneySummary summary;
  final _Money money;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final profile = context.journeyProfile;
    final group = summary.payers
        .where(
          (group) =>
              payerKey(group.payer, group.payerName) ==
              payerKey(cost.payer, cost.payerName),
        )
        .firstOrNull;
    final left = moneyValue(cost.remainingAmount);
    return JourneyListRow(
      icon: cost.isExpense ? LucideIcons.banknote : LucideIcons.fileSignature,
      color: context.accent.primary,
      soft: context.accent.primarySoft,
      title: cost.partyLabel ?? cost.title,
      subtitle: factsLine([
        // The figure first: last, a longer line cut it «المتبقي 1,500,00…»
        // at 320 and text 1.3 even on three lines (2026-12-09 walk), and a
        // cut amount says a wrong one (D173). What a cut may take now is
        // the day or the payer, both named again on the agreement itself.
        left <= 0 ? 'خالص' : 'المتبقي ${money(left)}',
        // V1 checklist 4.10: only the reader sees it.
        if (cost.isPrivate) 'خاص بك',
        if (cost.isExpense) 'مصروف',
        // Who owes it before its day: a cut took «على الوالد», named nowhere
        // else on this page, while the day is on the agreement (walk groom
        // c07, 2026-12-10).
        if (group != null && !group.ownerMoney)
          'على ${payerLabel(group.payer, group.payerName, bridePlan: profile.isBride, owner: profile.readerIsOwner)}',
        if (cost.agreementDate case final day?)
          '${cost.isExpense ? 'دُفع' : 'من'} ${formatArabicDayMonth(day)}',
      ]),
      subtitleMaxLines: 3,
      // A figure shrinks a little, never breaks (D118).
      trailing: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          money(cost.totalAmount),
          maxLines: 1,
          textAlign: TextAlign.end,
          style: JourneyType.of(JourneyType.body, weight: JourneyType.bold),
        ),
      ),
      onTap: onTap,
    );
  }
}

/// A date still to pay on the item, or what has no date yet.
class _DueRow extends StatelessWidget {
  const _DueRow({
    required this.line,
    required this.money,
    required this.onTap,
    super.key,
  });

  final MoneyObligation line;
  final _Money money;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final day = line.dueDate;
    final days = day == null ? null : daysUntilPlanDay(day);
    // A day already gone is late even before the server says so (a kept
    // copy, a line read before its day turned): it never reads
    // «بعد -138 يومًا».
    final late = line.isOverdue || (days != null && days < 0);
    final when = day == null
        ? 'بلا موعد'
        : late
        ? 'متأخرة ${arabicDays(-days!)}'
        : days == 0
        ? 'اليوم'
        : days == 1
        ? 'غدًا'
        : '${formatArabicDayMonth(day)} · بعد ${arabicDays(days!)}';
    return JourneyListRow(
      icon: day == null ? LucideIcons.calendarX : LucideIcons.calendarClock,
      color: late
          ? AarastV3Color.danger
          : day == null
          ? AarastV3Color.amber
          : context.accent.primary,
      soft: late
          ? AarastV3Color.dangerSoft
          : day == null
          ? AarastV3Color.amberSoft
          : context.accent.primarySoft,
      title: line.title,
      subtitle: factsLine([
        when,
        if (line.isPartlyPaid)
          'دُفع ${money(line.paidTowards)} من ${money(line.scheduledAmount)}',
      ]),
      subtitleMaxLines: 2,
      trailing: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          money(line.amount),
          maxLines: 1,
          textAlign: TextAlign.end,
          style: JourneyType.of(
            JourneyType.body,
            weight: JourneyType.bold,
            color: late ? AarastV3Color.danger : AarastV3Color.ink,
          ),
        ),
      ),
      onTap: onTap,
    );
  }
}

/// A payment made on the item; a reversed one is struck through.
class _PaidRow extends StatelessWidget {
  const _PaidRow({
    required this.payment,
    required this.money,
    required this.onTap,
    super.key,
  });

  final CostPayment payment;
  final _Money money;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reversed = payment.isReversed;
    return JourneyListRow(
      icon: LucideIcons.checkCircle2,
      color: reversed ? AarastV3Color.textFaint : AarastV3Color.mint,
      soft: reversed ? AarastV3Color.line : AarastV3Color.mintSoft,
      title: payment.note?.trim().isNotEmpty == true
          ? payment.note!.trim()
          : 'دفعة',
      subtitle: factsLine([
        formatArabicDayMonth(payment.paidAt),
        ?payment.costTitle,
        if (reversed) 'عُكست',
      ]),
      // The agreement it paid and «عُكست» were cut by «…» on a narrow phone.
      subtitleMaxLines: 2,
      trailing: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          money(payment.amount),
          maxLines: 1,
          textAlign: TextAlign.end,
          style: JourneyType.of(
            JourneyType.body,
            weight: JourneyType.bold,
            color: reversed ? AarastV3Color.textFaint : AarastV3Color.ink,
          ).copyWith(decoration: reversed ? TextDecoration.lineThrough : null),
        ),
      ),
      onTap: onTap,
    );
  }
}

/// Where the item's service is on the providers tab (f01), in that tab's
/// words; before any request, where to look for one.
class _ItemMarketRow extends StatelessWidget {
  const _ItemMarketRow({
    required this.row,
    required this.itemName,
    required this.onTap,
  });

  final ProviderBoardRow row;
  final String itemName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final started = row.stage > 0;
    return JourneyBox(
      key: const ValueKey('item-market'),
      padding: EdgeInsets.zero,
      child: JourneyListRow(
        icon: started ? LucideIcons.store : LucideIcons.search,
        color: started
            ? AarastV3Color.brandAccentStrong
            : context.accent.primary,
        soft: started
            ? AarastV3Color.brandAccentSoft
            : context.accent.primarySoft,
        title: started
            ? row.detail
            : context.say('ابحث عن مزوّد', 'ابحثي عن مزوّد'),
        subtitle: started
            ? context.say('افتح الطلبات والعروض', 'افتحي الطلبات والعروض')
            : context.say(
                // «للبخور», not «لالبخور» (route sweep 2026-12-09).
                'اطلب عروض أسعار ${arabicFor(itemName)} وقارن',
                'اطلبي عروض أسعار ${arabicFor(itemName)} وقارني',
              ),
        subtitleMaxLines: 2,
        trailing: const Icon(
          LucideIcons.chevronLeft,
          size: AarastV3Icon.md,
          color: AarastV3Color.textMuted,
        ),
        onTap: onTap,
      ),
    );
  }
}

/// Which agreement a payment is for, when the item has more than one with
/// something left.
class _PickAgreementSheet extends StatelessWidget {
  const _PickAgreementSheet({required this.costs, required this.money});

  final List<WeddingCost> costs;
  final _Money money;

  @override
  Widget build(BuildContext context) {
    return JourneySheetBody(
      title: 'الدفعة لأي اتفاق؟',
      children: [
        JourneyList(
          children: [
            for (final cost in costs)
              JourneyListRow(
                key: ValueKey('item-pay-${cost.id}'),
                icon: LucideIcons.fileSignature,
                color: context.accent.primary,
                soft: context.accent.primarySoft,
                title: cost.partyLabel ?? cost.title,
                subtitle: 'المتبقي ${money(cost.remainingAmount)}',
                trailing: const Icon(
                  LucideIcons.chevronLeft,
                  size: AarastV3Icon.md,
                  color: AarastV3Color.textMuted,
                ),
                onTap: () => Navigator.of(context).pop(cost),
              ),
          ],
        ),
      ],
    );
  }
}

/// D109 «تقديرك»: one number, free. It may pass the budget: said under the
/// field, never refused. Zero is an answer («ما بيكلف شي»); clearing it goes
/// back to the item's share.
class _EstimateSheet extends StatefulWidget {
  const _EstimateSheet({
    required this.name,
    required this.current,
    required this.currency,
    required this.othersExpected,
    required this.budget,
    required this.onSave,
    required this.errorOf,
  });

  final String name;
  final String? current;
  final String currency;

  /// What the wedding's other items expect, when this one's expected cost
  /// is its estimate alone (nothing agreed on it); null otherwise.
  final num? othersExpected;
  final String? budget;
  final Future<bool> Function(String? value) onSave;
  final String? Function() errorOf;

  @override
  State<_EstimateSheet> createState() => _EstimateSheetState();
}

class _EstimateSheetState extends State<_EstimateSheet> {
  late final _controller = TextEditingController(
    text: widget.current == null
        ? ''
        : formatMoneyInputValue('${moneyValue(widget.current).round()}'),
  );
  bool _saving = false;
  String? _error;

  int? get _value {
    final text = _controller.text.replaceAll(',', '').trim();
    return text.isEmpty ? null : int.tryParse(text);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save(String? value) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final ok = await widget.onSave(value);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _saving = false;
      _error =
          widget.errorOf() ??
          context.say(
            'لم يُحفظ التقدير. أعد المحاولة.',
            'لم يُحفظ التقدير. أعيدي المحاولة.',
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final value = _value;
    final typed = _controller.text.trim().isNotEmpty;
    final currency = currencyLabelAr(widget.currency);
    // EXPERIENCE §4 (B12): the sheet's lines hide their amounts too.
    String plain(num amount) => shownMoney(
      context,
      keepCurrencyOnLine(
        fullMoneyParts(amount, currencyCode: widget.currency).plainText,
      ),
    );
    final budget = widget.budget == null ? null : moneyValue(widget.budget);
    final others = widget.othersExpected;
    final over = budget != null && others != null && value != null
        ? others + value - budget
        : 0;
    return JourneySheetBody(
      title: 'تقدير ${widget.name}',
      subtitle: context.say(
        'كم تتوقع أن يكلّف؟ يدخل في التكلفة المتوقعة حتى تتفق.',
        'كم تتوقعين أن يكلّف؟ يدخل في التكلفة المتوقعة حتى تتفقي.',
      ),
      children: [
        JourneyTextField(
          key: const ValueKey('item-estimate-field'),
          label: 'المبلغ',
          controller: _controller,
          large: true,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [MoneyInputFormatter()],
          suffix: currency,
          errorText: typed && value == null ? 'المبلغ غير صحيح' : _error,
          helper: over > 0
              ? 'بهذا التقدير تصير بنود العرس فوق الميزانية بـ${plain(over)}'
              : value != null && value > 0
              ? amountInWords(value, currency: currency)
              : null,
          helperColor: over > 0 ? AarastV3Color.danger : null,
          onChanged: (_) => setState(() => _error = null),
        ),
        const SizedBox(height: AarastV3Space.x4),
        JourneyButton(
          key: const ValueKey('item-estimate-save'),
          // Critique ع1: «حفظ + الاسم», the same for any reader.
          label: 'حفظ التقدير',
          loading: _saving,
          onPressed: _saving || value == null ? null : () => _save('$value'),
        ),
        if (widget.current != null) ...[
          const SizedBox(height: AarastV3Space.x2),
          Center(
            child: JourneyTextAction(
              key: const ValueKey('item-estimate-clear'),
              label: context.say('احذف التقدير', 'احذفي التقدير'),
              color: AarastV3Color.textMuted,
              onPressed: _saving ? null : () => _save(null),
            ),
          ),
        ],
      ],
    );
  }
}
