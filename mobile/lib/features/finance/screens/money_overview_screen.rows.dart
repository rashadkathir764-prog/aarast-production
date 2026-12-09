part of 'money_overview_screen.dart';

// The money tab's one list row (EXPERIENCE §3.1, §3.2; the approved pictures
// in docs/closure/evidence/D174/screens/final-d184/): what it is over its
// lines, the amount whole at the end, and the chevron of a row that opens
// something in the same slot, so every amount on the screen stands on one
// edge (critique U7, V1, V2). A date's row leads with its day.

/// One line under a row's title: its words, and a colour and an icon when
/// it is a state (V6: a state is a colour, an icon and a word together).
typedef _Sub = ({String text, Color? color, IconData? icon, bool bold});

_Sub _sub(String text, {Color? color, IconData? icon, bool bold = false}) =>
    (text: text, color: color, icon: icon, bold: bold);

/// A row of the money tab.
class _MoneyLine extends StatelessWidget {
  const _MoneyLine({
    required this.title,
    this.amount,
    this.amountColor,
    this.subs = const [],
    this.lead,
    this.onTap,
    this.strikeAmount = false,
    this.currency,
    super.key,
  });

  final String title;

  /// The plan's currency, for the screen reader to name it.
  final String? currency;

  /// The whole amount, as `_figure` writes it; null: none.
  final String? amount;
  final Color? amountColor;
  final List<_Sub> subs;

  /// A date's day before the title.
  final Widget? lead;
  final VoidCallback? onTap;

  /// A reversed payment: its amount struck through.
  final bool strikeAmount;

  @override
  Widget build(BuildContext context) {
    final amountStyle = JourneyType.of(
      JourneyType.body,
      weight: JourneyType.bold,
      color: amountColor ?? AarastV3Color.ink,
    ).copyWith(decoration: strikeAmount ? TextDecoration.lineThrough : null);
    final content = Padding(
      padding: AarastV3Density.rowInsets,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (lead case final lead?) ...[
            lead,
            const SizedBox(width: AarastV3Space.x3),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // D173: on a narrow phone at a large text the amount drops
                // under the title, whole, rather than be cut.
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AarastV3Space.x2,
                  children: [
                    Text(
                      title,
                      style: JourneyType.of(
                        JourneyType.body,
                        weight: JourneyType.bold,
                      ),
                    ),
                    if (amount case final amount?)
                      Text(amount, style: amountStyle),
                  ],
                ),
                for (final sub in subs)
                  Padding(
                    padding: const EdgeInsets.only(top: AarastV3Space.half),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (sub.icon case final icon?) ...[
                          Icon(
                            icon,
                            size: AarastV3Icon.sm,
                            color: sub.color ?? AarastV3Color.textMuted,
                          ),
                          const SizedBox(width: AarastV3Space.x1),
                        ],
                        Flexible(
                          child: Text(
                            sub.text,
                            style: JourneyType.of(
                              JourneyType.small,
                              weight: sub.bold
                                  ? JourneyType.bold
                                  : FontWeight.w400,
                              color: sub.color ?? AarastV3Color.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          // The chevron's slot, empty on a row that opens nothing.
          SizedBox(
            width: AarastV3Icon.lg,
            child: onTap == null
                ? null
                : const Padding(
                    padding: EdgeInsets.only(top: AarastV3Space.half),
                    child: Icon(
                      LucideIcons.chevronLeft,
                      size: AarastV3Icon.md,
                      color: AarastV3Color.textFaint,
                    ),
                  ),
          ),
        ],
      ),
    );
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AarastV3Size.touch),
      child: content,
    );
    if (onTap == null) return MergeSemantics(child: row);
    // RA-MO-361: one node that reads the row and holds its tap; the
    // currency by its name (RA-MO-181).
    final words = [title, ?amount, for (final sub in subs) sub.text].join('، ');
    return AarastPressable(
      onTap: onTap,
      semanticLabel: currency == null ? words : _spokenMoney(words, currency!),
      child: row,
    );
  }
}

/// Rows on one white card, a hairline between them.
class _MoneyLines extends StatelessWidget {
  const _MoneyLines({required this.children, this.footer, super.key});

  final List<Widget> children;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return JourneyBox(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = 0; index < children.length; index++) ...[
            if (index > 0)
              const Divider(
                height: AarastV3Space.hair,
                indent: AarastV3Space.x4,
                endIndent: AarastV3Space.x4,
                color: AarastV3Color.line,
              ),
            children[index],
          ],
          if (footer case final footer?) ...[
            const Divider(
              height: AarastV3Space.hair,
              indent: AarastV3Space.x4,
              endIndent: AarastV3Space.x4,
              color: AarastV3Color.line,
            ),
            footer,
          ],
        ],
      ),
    );
  }
}

/// A date's day over its month («8 / يناير»), or «بلا موعد».
class _DateStamp extends StatelessWidget {
  const _DateStamp(this.day, {this.late = false});

  final DateTime? day;
  final bool late;

  @override
  Widget build(BuildContext context) {
    final colour = late ? AarastV3Color.danger : AarastV3Color.ink;
    final day = this.day;
    return SizedBox(
      width: AarastV3Size.mark,
      child: day == null
          ? Text(
              'بلا\nموعد',
              textAlign: TextAlign.center,
              style: JourneyType.of(
                JourneyType.caption,
                color: AarastV3Color.textMuted,
              ),
            )
          : Column(
              children: [
                Text(
                  '${day.day}',
                  style: JourneyType.of(
                    JourneyType.lead,
                    weight: JourneyType.bold,
                    color: colour,
                    height: AarastV3Line.tight,
                  ),
                ),
                Text(
                  arabicMonthName(day.month),
                  maxLines: 1,
                  overflow: TextOverflow.visible,
                  softWrap: false,
                  style: JourneyType.of(
                    JourneyType.small,
                    color: late
                        ? AarastV3Color.danger
                        : AarastV3Color.textMuted,
                  ),
                ),
              ],
            ),
    );
  }
}

/// A wedding date to pay (EXPERIENCE §3.1, §3.2): its day, its name, when
/// (overdue as the row's state), whose when not the owner's, how much of it
/// was paid. A tap opens its payment, filled with what it asks (or its
/// agreement for a reader who may not pay).
class _DueRow extends StatelessWidget {
  const _DueRow({
    required this.line,
    required this.currency,
    required this.onTap,
    this.stamp = true,
  });

  final MoneyObligation line;
  final String currency;
  final VoidCallback? onTap;

  /// The day at the row's start. Under «بلا موعد» it is left out: each
  /// row repeated the group's title on two lines (seen on a phone,
  /// 2026-12-06).
  final bool stamp;

  @override
  Widget build(BuildContext context) {
    final day = line.dueDate;
    final late = day != null && line.isOverdue;
    final profile = context.journeyProfile;
    String money(Object? value) => _figure(context, value, currency);
    return _MoneyLine(
      key: ValueKey('money-due-${line.id}'),
      lead: stamp ? _DateStamp(day, late: late) : null,
      title: line.title,
      amount: money(line.amount),
      currency: currency,
      amountColor: late ? AarastV3Color.danger : null,
      subs: [
        if (late)
          _sub(
            context.text.moneyLateSince(formatArabicDayMonth(day)),
            color: AarastV3Color.danger,
            icon: LucideIcons.alertCircle,
            bold: true,
          )
        else if (factsLine([
              if (day != null) _whenWords(day),
              if (!line.ownerMoney || !profile.readerIsOwner)
                _payerOf(context, line),
              if (line.note case final note? when note.trim().isNotEmpty)
                note.trim(),
            ])
            case final facts when facts.isNotEmpty)
          _sub(facts),
        if (factsLine([
              if (line.isPartlyPaid)
                'دُفع ${money(line.paidTowards)} من ${money(line.scheduledAmount)}',
              if (line.rescheduledFrom case final first?)
                'كانت ${formatArabicDayMonth(first)}',
              if (reminderDayToCome(line.remindAt) case final remind?)
                'نذكّرك ${formatArabicDayMonth(remind)}',
            ])
            case final notes when notes.isNotEmpty)
          _sub(notes),
      ],
      onTap: onTap,
    );
  }
}
