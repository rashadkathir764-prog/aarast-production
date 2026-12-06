part of 'aarast_dashboard_view.dart';

// The pieces of b02's money card ([_DashboardMoneyCard]): its lead, the
// verdict chip, the far column, the bar, and the one row of two figures
// under it (D113, D114).

/// One figure of the budget's lines: «الميزانية 7,000,000 ر.ي», «متاح منها
/// 5,000,000 ر.ي», with a note under it («منها المهر 2,000,000 ر.ي»).
/// [joined] puts the figure straight after its words («فوق الميزانية
/// بـ300,000 ر.ي»).
class _MoneyCellData {
  const _MoneyCellData(
    this.label,
    this.value, {
    this.note,
    this.danger = false,
    this.joined = false,
  });

  final String label;

  /// Null: the words say it all («فوق الميزانية» without its amount).
  final double? value;
  final String? note;
  final bool danger;
  final bool joined;

  String words(String Function(double) figure) {
    final value = this.value;
    if (value == null) return label;
    return joined ? '$label${figure(value)}' : '$label ${figure(value)}';
  }
}

/// How far a figure of [_MoneyFigures] may shrink to stay on one line
/// (D173): further, and the pair takes a row each, or alone on its row the
/// amount drops under its words.
const double _pairedMinScale = 0.85;

/// The card's one row of two figures (D113: the card is one height): the
/// budget and what is free of it or how far over it the expected cost is
/// (D114), or with no budget what was agreed and paid. Side by side; each on
/// its own line only where a narrow phone at a large text would cut them.
class _MoneyFigures extends StatelessWidget {
  const _MoneyFigures({required this.cells, required this.figure});

  final List<_MoneyCellData> cells;
  final String Function(double) figure;

  @override
  Widget build(BuildContext context) {
    final muted = JourneyType.of(
      JourneyType.small,
      color: AarastV3Color.textMuted,
    );
    // A line a little too wide for its room shrinks to fit rather than wrap,
    // in the height of a line at its full size (D173: the whole amount is
    // longer than the short one was, and the card keeps one height, D113).
    // [lineHeight] null: the line is drawn as it is, and wraps.
    Widget oneLineFitted(Widget line, double? lineHeight) => lineHeight == null
        ? line
        : SizedBox(
            height: lineHeight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: line,
            ),
          );

    Widget cell(_MoneyCellData data, {required double? lineHeight}) {
      final value = data.value;
      final strong = JourneyType.of(
        JourneyType.small,
        weight: JourneyType.bold,
        color: data.danger ? AarastV3Color.danger : AarastV3Color.ink,
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          oneLineFitted(
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: value == null || data.joined
                        ? data.label
                        : '${data.label} ',
                    style: data.danger
                        ? strong
                        : JourneyType.of(
                            JourneyType.small,
                            color: AarastV3Color.textMuted,
                          ),
                  ),
                  if (value != null)
                    TextSpan(text: figure(value), style: strong),
                ],
              ),
            ),
            lineHeight,
          ),
          if (data.note case final note?)
            oneLineFitted(Text(note, style: muted), lineHeight),
        ],
      );
    }

    // Two to a row while every figure keeps its words and amount on one
    // line in half the width, shrunk by no more than [_pairedMinScale];
    // once one would need more (a 320 phone at text scale 1.3 gave four
    // lines), each takes a row of its own (RA-MO-328), and there a figure
    // too long for the row drops under its words, whole (D173).
    return LayoutBuilder(
      builder: (context, constraints) {
        final scaler = MediaQuery.textScalerOf(context);
        final half = (constraints.maxWidth - AarastV3Space.x3) / 2;
        TextPainter painted(String text, TextStyle style) => TextPainter(
          text: TextSpan(text: text, style: style),
          textDirection: Directionality.of(context),
          textScaler: scaler,
          maxLines: 1,
        )..layout();
        bool oneLine(String text, TextStyle style, double room) {
          final painter = painted(text, style);
          final fits = painter.width * _pairedMinScale <= room;
          painter.dispose();
          return fits;
        }

        final boldStyle = JourneyType.of(
          JourneyType.small,
          weight: JourneyType.bold,
        );
        final linePainter = painted('الميزانية', boldStyle);
        final lineHeight = linePainter.height;
        linePainter.dispose();
        bool fitsIn(_MoneyCellData data, double room) {
          return oneLine(data.words(figure), boldStyle, room) &&
              (data.note == null || oneLine(data.note!, muted, room));
        }

        final paired = cells.every((data) => fitsIn(data, half));
        final perRow = paired ? 2 : 1;
        final rows = <Widget>[];
        for (var index = 0; index < cells.length; index += perRow) {
          if (index > 0) rows.add(const SizedBox(height: AarastV3Space.x1));
          rows.add(
            perRow == 1
                ? cell(
                    cells[index],
                    lineHeight: fitsIn(cells[index], constraints.maxWidth)
                        ? lineHeight
                        : null,
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: cell(cells[index], lineHeight: lineHeight),
                      ),
                      const SizedBox(width: AarastV3Space.x3),
                      Expanded(
                        child: index + 1 < cells.length
                            ? cell(cells[index + 1], lineHeight: lineHeight)
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
          );
        }
        return Column(
          key: const ValueKey('dashboard-money-figures'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: rows,
        );
      },
    );
  }
}

/// «باقي عليك» over its 24 figure.
class _MoneyLead extends StatelessWidget {
  const _MoneyLead({
    super.key,
    required this.label,
    required this.value,
    required this.color,
    this.tag,
    this.note,
    this.showLabel = true,
  });

  final String label;
  final String value;
  final Color color;

  /// D127 (Q-53): what of the figure is the mahr («منها المهر 350 ألف»),
  /// right under it; null when none of it is.
  final String? note;

  /// False where the card's title row already says [label] (Rashad
  /// 2026-11-17: «المال» over «باقي عليك» was two rows for one name).
  final bool showLabel;

  /// D113: the verdict's short tag, on its own line right under the figure
  /// it judges: the same slot for «تكفي», «تكفي بشرط الموعود» and «ينقصك
  /// X», so the card keeps one height (beside the label it moved to a second
  /// line when the label and a longer tag did not fit together).
  final Widget? tag;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showLabel)
          Text(
            label,
            style: JourneyType.of(
              JourneyType.small,
              color: AarastV3Color.textMuted,
            ),
          ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            value,
            key: const ValueKey('dashboard-money-lead'),
            // Rashad's phone 2026-11-18 («زيد صغير»): the app's amount size,
            // not the 28 headline; the hero above holds the big figure.
            style: JourneyType.of(
              JourneyType.hero,
              weight: JourneyType.bold,
              color: color,
              height: AarastV3Line.tight,
            ),
          ),
        ),
        if (note case final note?)
          Text(
            note,
            key: const ValueKey('dashboard-money-lead-mahr'),
            style: JourneyType.of(
              JourneyType.small,
              color: AarastV3Color.textMuted,
            ),
          ),
        if (tag case final tag?) ...[
          const SizedBox(height: AarastV3Space.x1),
          tag,
        ],
      ],
    );
  }
}

/// D113: the money tab's verdict as a short tag: a tick on «تكفي», a mark
/// on «ينقصك», and the attention colour without a tick on «تكفي بشرط
/// الموعود» (good news that rests on a promise).
class _VerdictChip extends StatelessWidget {
  const _VerdictChip({
    required this.ok,
    required this.words,
    this.conditional = false,
  });

  final bool ok;
  final bool conditional;
  final String words;

  @override
  Widget build(BuildContext context) {
    final (color, soft, icon) = conditional
        ? (
            AarastV3Color.brandAccentStrong,
            AarastV3Color.brandAccentSoft,
            LucideIcons.clock,
          )
        : ok
        ? (AarastV3Color.mint, AarastV3Color.mintSoft, LucideIcons.check)
        : (AarastV3Color.danger, AarastV3Color.dangerSoft, LucideIcons.x);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: soft,
        borderRadius: BorderRadius.circular(AarastV3Radius.control),
      ),
      child: Padding(
        padding: AarastV3Density.tagInsets,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: AarastV3Icon.sm, color: color),
            const SizedBox(width: AarastV3Space.x1),
            // One line, as D113 keeps the card's height; on the narrowest
            // screen with large text it shrinks inside its column: its
            // amount («ينقصك 380,000 ر.ي») is never cut (D173).
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  words,
                  key: const ValueKey('dashboard-money-verdict'),
                  maxLines: 1,
                  softWrap: false,
                  style: JourneyType.of(
                    JourneyType.small,
                    weight: JourneyType.bold,
                    color: color,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One line of the far column: «معك 2,900,000 ر.ي», «موعود 250,000 ر.ي»
/// (V-01, D173: every line whole with its currency, see [_sumFigure]). On a
/// narrow phone the amount drops under its word, never cut.
class _SideFigure extends StatelessWidget {
  const _SideFigure(this.text, this.color);

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.end,
      style: JourneyType.of(
        JourneyType.small,
        weight: JourneyType.bold,
        color: color,
      ),
    );
  }
}

/// The 10-high bar split by amount; empty pieces are left out. Hidden
/// amounts draw a grey track, as the summary's hero (B12): the split told
/// what the hidden figures held.
class _MoneySplitBar extends StatelessWidget {
  const _MoneySplitBar({required this.pieces, this.hidden = false});

  final List<(double, Color)> pieces;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final shown = [
      for (final piece in pieces)
        if (piece.$1 > 0) piece,
    ];
    final total = shown.fold<double>(0, (sum, piece) => sum + piece.$1);
    return ExcludeSemantics(
      child: ClipRRect(
        key: const ValueKey('dashboard-money-bar'),
        borderRadius: BorderRadius.circular(AarastV3Radius.xs),
        child: SizedBox(
          height: AarastV3Space.x2,
          child: hidden
              ? const ColoredBox(color: AarastV3Color.line)
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var index = 0; index < shown.length; index++) ...[
                      if (index > 0) const SizedBox(width: AarastV3Space.x1),
                      Expanded(
                        flex: (shown[index].$1 / total * 1000).round().clamp(
                          1,
                          1000,
                        ),
                        child: ColoredBox(color: shown[index].$2),
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}

/// RA-MO-181: what the screen reader says: the currency by its name
/// («ريال يمني»), not «ر.ي» read out letter by letter.
String _spoken(double value, String currency) {
  return fullMoneyParts(value, currencyCode: currency).semanticText;
}

/// Every figure of b02's card (V-01, D173): the whole amount with its
/// currency, «2,500,000 ر.ي», kept on its line; the lead, the far column and
/// the row alike, so they add up (critique م2).
String _sumFigure(double value, String currency) {
  return fullMoneyParts(value, currencyCode: currency).plainText;
}
