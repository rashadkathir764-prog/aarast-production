part of 'aarast_dashboard_view.dart';

/// «الخطوة الجاية»: one honest next step. A due payment is named with its
/// amount and day, and opens recording that payment.
class _JourneyNextStep extends StatelessWidget {
  const _JourneyNextStep({
    required this.focus,
    required this.payment,
    required this.currency,
    required this.now,
    required this.amountsHidden,
    required this.onOpen,
  });

  final AarastDashboardFocus focus;
  final DashboardNextPaymentSchedule? payment;
  final String currency;
  final DateTime now;

  /// G17: «أخفِ المبالغ» reaches the next step's amount too.
  final bool amountsHidden;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final due = payment;
    final String eyebrow;
    final String title;
    final String reason;
    final String action;
    final IconData icon;
    // The days left to a due payment, drawn in the tile («5 أيام») so the
    // date is seen before it is read; null keeps the icon.
    int? daysLeft;
    String? dueAmount;
    if (due != null) {
      // D11, RA-MO-25: from today in Sana'a, as the server counts.
      final days = daysUntilPlanDay(due.dueDate, now: now);
      final when = days > 2
          ? null
          : days == 2
          ? 'بعد يومين'
          : days == 1
          ? 'غدًا'
          : days == 0
          ? 'اليوم'
          : 'متأخرة ${arabicDays(-days)}';
      if (days > 2) daysLeft = days;
      eyebrow = when == null ? 'الخطوة التالية' : 'الخطوة التالية · $when';
      title = due.title;
      final value = dashboardAmount(due.amount);
      dueAmount = amountsHidden || value == null
          ? null
          // Never rounded (critique م1, ب2): whole, the money tab's rule
          // (D173).
          : fullMoneyParts(value, currencyCode: currency).plainText;
      reason = formatArabicWeekdayDayMonth(due.dueDate);
      action = context.say('سجّل الدفعة', 'سجّلي الدفعة');
      icon = LucideIcons.calendarClock;
    } else {
      eyebrow = 'الخطوة التالية';
      title = focus.title;
      final value = dashboardAmount(focus.item?.amount);
      dueAmount = amountsHidden || value == null
          ? null
          // Never rounded (critique م1, ب2): whole, the money tab's rule
          // (D173).
          : fullMoneyParts(value, currencyCode: currency).plainText;
      reason = focus.reason;
      action = focus.actionLabel;
      icon = focus.icon;
    }
    // UX-004: an overdue step says so in the colour the money and the tasks
    // give an overdue line, not the grey of a plain reason.
    final overdue = due != null
        ? daysUntilPlanDay(due.dueDate, now: now) < 0
        : _dashboardItemOverdue(focus.item, now: now);
    final urgent = focus.tone == AarastDashboardFocusTone.urgent;
    final accent = urgent || due != null
        ? AarastV3Color.brandAccentStrong
        : context.accent.primary;
    final soft = urgent || due != null
        ? AarastV3Color.brandAccentSoft
        : context.accent.primarySoft;
    final days = daysLeft;
    final tile = days == null
        ? JourneyIconTile(
            icon: icon,
            color: accent,
            soft: soft,
            size: AarastV3Space.x10,
            radius: AarastV3Radius.surface,
          )
        : _DaysTile(days: days, color: accent, soft: soft);
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow,
          // The days are drawn in the tile, which a screen reader skips; it
          // hears them in the card's label.
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: JourneyType.of(
            JourneyType.small,
            weight: JourneyType.bold,
            color: accent,
          ),
        ),
        // Rashad 2026-12-06: the amount is read with the title, at its end
        // and as bold as it, not as the first words of the small line.
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text(
                title,
                style: JourneyType.of(
                  JourneyType.lead,
                  weight: JourneyType.bold,
                ),
              ),
            ),
            if (dueAmount != null) ...[
              const SizedBox(width: AarastV3Space.x2),
              Text(
                keepCurrencyOnLine(dueAmount),
                style: JourneyType.of(
                  JourneyType.lead,
                  weight: JourneyType.bold,
                ),
              ),
            ],
          ],
        ),
        Text(
          reason,
          // RA-MO-328: it wraps; at 320 and 1.3 two lines cut the reason.
          style: JourneyType.of(
            JourneyType.small,
            color: overdue ? AarastV3Color.danger : AarastV3Color.textMuted,
          ),
        ),
      ],
    );
    // Rashad 2026-11-17: at his phone's text size the button fell to its own
    // line and the card took a fifth of the screen. One row now: the whole
    // card opens the step. Rashad's phone, the same day: a pill at the row's
    // end squeezed the words into two lines each, and the action beside
    // «الخطوة الجاية» read as two tabs («سيء»). The row is the app's own
    // list row now: the tile, three lines with the whole width, an arrow.
    return Semantics(
      button: true,
      // The days drawn in the tile are heard here (the tile is skipped).
      label: [
        days == null ? eyebrow : '$eyebrow · بعد ${arabicDays(days)}',
        title,
        ?dueAmount,
        reason,
        action,
      ].join('، '),
      excludeSemantics: true,
      onTap: onOpen,
      child: AarastPressable(
        key: ValueKey('aarast-dashboard-next-step-${focus.target.name}'),
        onTap: onOpen,
        borderRadius: BorderRadius.circular(AarastV3Radius.card),
        child: JourneyBox(
          borderColor: AarastV3Color.line,
          borderWidth: AarastV3Space.hair,
          padding: const EdgeInsets.all(AarastV3Space.x3),
          child: Row(
            children: [
              tile,
              const SizedBox(width: AarastV3Space.x3),
              Expanded(child: words),
              const SizedBox(width: AarastV3Space.x2),
              // The app's row arrow, as «فريق الخطة»: the whole card opens
              // the step, and its action is heard in the card's label.
              Icon(
                Directionality.of(context) == TextDirection.rtl
                    ? LucideIcons.chevronLeft
                    : LucideIcons.chevronRight,
                key: const ValueKey('aarast-next-step-action'),
                size: AarastV3Icon.md,
                color: AarastV3Color.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// «5 أيام»: the days left to the due payment, where the icon would be.
class _DaysTile extends StatelessWidget {
  const _DaysTile({
    required this.days,
    required this.color,
    required this.soft,
  });

  final int days;
  final Color color;
  final Color soft;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: AarastV3Space.x12,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: soft,
            borderRadius: BorderRadius.circular(AarastV3Radius.surface),
          ),
          // The tile keeps its size when the phone's text is enlarged.
          child: MediaQuery.withNoTextScaling(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$days',
                  style: JourneyType.of(
                    JourneyType.pageTitle,
                    weight: JourneyType.bold,
                    color: color,
                    height: AarastV3Line.numeral,
                  ),
                ),
                Text(
                  arabicDayWord(days),
                  style: JourneyType.of(
                    JourneyType.caption,
                    weight: JourneyType.bold,
                    color: color,
                    height: AarastV3Line.tight,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
