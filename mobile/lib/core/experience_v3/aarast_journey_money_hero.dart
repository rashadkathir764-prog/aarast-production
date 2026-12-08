import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../l10n/aarast_text.dart';
import '../utils/money_formatters.dart';
import '../widgets/aarast_pressable.dart';
import 'aarast_journey.dart';
import 'aarast_journey_profile.dart';
import 'aarast_v3_foundations.dart';

// D163, D176, D184 (5), and Rashad on 2026-12-06 («كروت الهيروهات كلها
// كبيرة»): the one money hero of the home and of the money tab's summary,
// payments and items (docs/project/money/EXPERIENCE.md §3.0), in its compact
// form. The same content as the approved card, in less height:
//
// 1. the title, small and muted, at the start; the card's corner at the end
//    («أخفِ» on the home, «عدّلها» on the items);
// 2. the whole figure (D173: never shortened), with the verdict (icon, word,
//    amount) beside it, under it only when it does not fit;
// 3. the bar, 6 high, its parts 2 apart (MODEL §5);
// 4. the columns side by side, «دُفع» «متاح منها» «الميزانية», each label
//    over its value bold with its dot (2026-12-08); an optional one at zero
//    is left out.
//
// It knows nothing of money's meaning: the caller says every figure, tone and
// word. With [JourneyMoneyHero.hidden] every amount is the mark, the bar is a
// grey track and the verdict keeps its word (Q10).

/// A bar part's or a column dot's colour role (MODEL §5).
enum JourneyMoneyTone {
  /// Paid: the plan's own colour.
  paid,

  /// Still to pay: saffron.
  owed,

  /// Free of the budget, after the wedding, an estimate: the plan's soft
  /// shade.
  free,

  /// Over the budget: red.
  over,

  /// What is left of the budget past the expected cost on the items.
  track,
}

/// How the verdict reads: good news, good news on a condition, or bad.
enum JourneyMoneyVerdictTone { good, conditional, danger, quiet }

/// The verdict beside the figure: «يكفي», «ينقصك 3,120,000 ر.ي», «متأخر …»,
/// «فوقها بـ170,000 ر.ي». [amount] is written after [words] (straight after
/// them when [joined]); hidden, it is the mark and the word stays (Q10).
@immutable
class JourneyMoneyVerdict {
  const JourneyMoneyVerdict({
    required this.words,
    required this.tone,
    required this.icon,
    this.amount,
    this.joined = false,
  });

  final String words;
  final JourneyMoneyVerdictTone tone;
  final IconData icon;
  final num? amount;
  final bool joined;
}

@immutable
class JourneyMoneyPart {
  const JourneyMoneyPart(this.value, this.tone);

  final num value;
  final JourneyMoneyTone tone;
}

/// One column under the bar. [value] null: not known yet, written «—».
@immutable
class JourneyMoneyColumn {
  const JourneyMoneyColumn({
    required this.label,
    required this.value,
    this.dot,
    this.danger = false,
    this.optional = false,
  });

  final String label;
  final num? value;
  final JourneyMoneyTone? dot;
  final bool danger;

  /// Left out at zero: a figure that only says nothing happened yet.
  final bool optional;
}

/// The mark every hidden amount is written with (EXPERIENCE §4).
const journeyHiddenAmount = '•••••••';

/// The smallest a hero's words shrink to fit: the caption's size, never
/// below the month's name of a date (ACCEPTANCE V12). Past it, the verdict
/// takes two lines, then its own line under the figure.
const double _verdictMinScale = JourneyType.caption / JourneyType.small;

class JourneyMoneyHero extends StatelessWidget {
  const JourneyMoneyHero({
    required this.title,
    required this.currency,
    required this.parts,
    required this.columns,
    this.figure,
    this.words,
    this.wordsColor = AarastV3Color.mint,
    this.titleDot,
    this.verdict,
    this.corner,
    this.onTap,
    this.hidden = false,
    this.tapHint,
    super.key,
  });

  final String title;

  /// The title's dot, only where its figure IS a part of the bar (D184 (5)).
  final JourneyMoneyTone? titleDot;

  /// The figure, whole; null with [words] in its place («لا شيء عليك»).
  final num? figure;
  final String? words;

  /// [words]' colour: good news by default («لا شيء عليك»).
  final Color wordsColor;
  final String currency;
  final JourneyMoneyVerdict? verdict;
  final List<JourneyMoneyPart> parts;
  final List<JourneyMoneyColumn> columns;

  /// The card's corner: «أخفِ» on the home, «عدّلها» on the items.
  final Widget? corner;
  final VoidCallback? onTap;
  final bool hidden;

  /// What a tap opens, for the screen reader («كيف حسبناها؟»).
  final String? tapHint;

  String _money(num value) => hidden
      ? journeyHiddenAmount
      : fullMoneyParts(value, currencyCode: currency).plainText;

  String _spoken(num value) => hidden
      ? aarastText.moneyHiddenSpoken
      : fullMoneyParts(value, currencyCode: currency).semanticText;

  String _verdictText(JourneyMoneyVerdict v, String Function(num) write) {
    final amount = v.amount;
    if (amount == null) return v.words;
    return v.joined
        ? '${v.words}${write(amount)}'
        : '${v.words} ${write(amount)}';
  }

  @override
  Widget build(BuildContext context) {
    final accent = context.accent;
    Color tone(JourneyMoneyTone tone) => switch (tone) {
      JourneyMoneyTone.paid => accent.primary,
      JourneyMoneyTone.owed => AarastV3Color.saffron,
      JourneyMoneyTone.free => accent.primarySoft,
      JourneyMoneyTone.over => AarastV3Color.danger,
      JourneyMoneyTone.track => AarastV3Color.line,
    };
    final shownFigure = words ?? _money(figure ?? 0);
    // «دُفع 0 ر.ي» says nothing the bar does not: an optional column at
    // zero is left out (Rashad 2026-12-08).
    final shownColumns = [
      for (final column in columns)
        if (!(column.optional && column.value == 0)) column,
    ];
    final semantic = [
      title,
      words ?? _spoken(figure ?? 0),
      if (verdict case final v?) _verdictText(v, _spoken),
      for (final column in shownColumns)
        '${column.label} ${column.value == null ? context.text.moneyUnknownSpoken : _spoken(column.value!)}',
      ?tapHint,
    ].join('، ');

    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          // The corner's room: its target is drawn over the card's corner.
          padding: EdgeInsetsDirectional.only(
            end: corner == null ? 0 : AarastV3Space.x16,
          ),
          child: Row(
            children: [
              if (titleDot case final dot?) ...[
                _Dot(tone(dot)),
                const SizedBox(width: AarastV3Space.x1),
              ],
              Flexible(
                child: Text(
                  title,
                  key: const ValueKey('money-hero-title'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: JourneyType.of(
                    JourneyType.small,
                    weight: JourneyType.bold,
                    color: AarastV3Color.textMuted,
                    height: AarastV3Line.tight,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AarastV3Space.half),
        _FigureLine(
          figure: shownFigure,
          figureColor: words == null ? AarastV3Color.ink : wordsColor,
          verdict: verdict == null
              ? null
              : (
                  text: _verdictText(verdict!, _money),
                  icon: verdict!.icon,
                  color: switch (verdict!.tone) {
                    JourneyMoneyVerdictTone.good => AarastV3Color.mint,
                    JourneyMoneyVerdictTone.conditional =>
                      AarastV3Color.brandAccentStrong,
                    JourneyMoneyVerdictTone.danger => AarastV3Color.danger,
                    JourneyMoneyVerdictTone.quiet => AarastV3Color.textMuted,
                  },
                ),
        ),
        if (parts.any((part) => part.value > 0)) ...[
          const SizedBox(height: AarastV3Space.x1),
          _Bar(
            parts: [
              for (final part in parts)
                if (part.value > 0) (part.value, tone(part.tone)),
            ],
            hidden: hidden,
          ),
        ],
        if (shownColumns.isNotEmpty) ...[
          const SizedBox(height: AarastV3Space.x1),
          _Columns(
            key: const ValueKey('money-hero-columns'),
            columns: [
              for (final column in shownColumns)
                _Column(
                  column: column,
                  figure: column.value == null ? '—' : _money(column.value!),
                  dot: column.dot == null ? null : tone(column.dot!),
                ),
            ],
          ),
        ],
      ],
    );

    // The corner's words sit on the title's line, as the approved anatomy
    // draws «عدّلها» and «أخفِ»: its 48 target is centred on that line, so a
    // verdict on two lines under it is never written over (360 / 1.3).
    final titleLine =
        MediaQuery.textScalerOf(context).scale(JourneyType.small) *
        AarastV3Line.tight;
    final cornerTop = AarastV3Space.x2 + titleLine / 2 - AarastV3Size.touch / 2;
    final card = DecoratedBox(
      decoration: JourneyBox.decorationOf(
        borderColor: AarastV3Color.line,
        borderWidth: AarastV3Space.hair,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AarastV3Space.x4,
              AarastV3Space.x2,
              AarastV3Space.x4,
              AarastV3Space.x2,
            ),
            child: ExcludeSemantics(child: body),
          ),
          if (corner case final corner?)
            PositionedDirectional(top: cornerTop, end: 0, child: corner),
        ],
      ),
    );
    return Semantics(
      container: true,
      label: semantic,
      button: onTap != null,
      child: onTap == null
          ? card
          : AarastPressable(
              onTap: onTap,
              borderRadius: BorderRadius.circular(AarastV3Radius.card),
              child: card,
            ),
    );
  }
}

/// The figure, and the verdict beside it or under it.
class _FigureLine extends StatelessWidget {
  const _FigureLine({
    required this.figure,
    required this.figureColor,
    required this.verdict,
  });

  final String figure;
  final Color figureColor;
  final ({String text, IconData icon, Color color})? verdict;

  @override
  Widget build(BuildContext context) {
    final figureStyle = JourneyType.of(
      JourneyType.pageTitle,
      weight: JourneyType.bold,
      color: figureColor,
      height: AarastV3Line.tight,
    );
    final figureText = Text(
      figure,
      key: const ValueKey('money-hero-figure'),
      maxLines: 1,
      softWrap: false,
      style: figureStyle,
    );
    // D173: a figure wider than the card shrinks, it is never cut.
    final fittedFigure = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: figureText,
    );
    final verdict = this.verdict;
    if (verdict == null) return fittedFigure;
    final verdictStyle = JourneyType.of(
      JourneyType.small,
      weight: JourneyType.bold,
      color: verdict.color,
    );
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    final iconRoom = scaler.scale(AarastV3Icon.sm) + AarastV3Space.x1;
    return LayoutBuilder(
      builder: (context, constraints) {
        TextPainter painted(String text, TextStyle style, {double? width}) {
          final painter = TextPainter(
            text: TextSpan(text: text, style: style),
            textDirection: direction,
            textScaler: scaler,
            maxLines: width == null ? 1 : 2,
          );
          return width == null
              ? (painter..layout())
              : (painter..layout(maxWidth: width));
        }

        final figurePainter = painted(figure, figureStyle);
        final figureWidth = figurePainter.width;
        figurePainter.dispose();
        final beside = constraints.maxWidth - figureWidth - AarastV3Space.x3;
        final verdictPainter = painted(verdict.text, verdictStyle);
        final verdictWidth = verdictPainter.width + iconRoom;
        verdictPainter.dispose();
        Widget mark() =>
            Icon(verdict.icon, size: AarastV3Icon.sm, color: verdict.color);
        if (verdictWidth * _verdictMinScale <= beside) {
          return Row(
            children: [
              figureText,
              const SizedBox(width: AarastV3Space.x3),
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerEnd,
                    child: Row(
                      key: const ValueKey('money-hero-verdict'),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        mark(),
                        const SizedBox(width: AarastV3Space.x1),
                        Text(verdict.text, maxLines: 1, style: verdictStyle),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        }
        // Two lines beside the figure, the figure or the verdict a little
        // smaller if they must (D173: the font shrinks, the amount is never
        // cut; never below the caption, V12).
        // A verdict on two lines is set at the caption size, and it gives way
        // before the figure does: two full-size lines stand taller than the
        // figure and push the card past its height (V2, 150 at 320 / 1.3),
        // so a narrower phone never draws a taller card than a wider one.
        TextStyle? twoLineStyle;
        var figureScale = 1.0;
        for (final (scaleOfFigure, scale) in const [
          (1.0, _verdictMinScale),
          (_verdictMinScale, _verdictMinScale),
        ]) {
          final twoLines =
              constraints.maxWidth -
              figureWidth * scaleOfFigure -
              AarastV3Space.x3 -
              iconRoom;
          if (twoLines <= 0) continue;
          final style = verdictStyle.copyWith(
            fontSize: JourneyType.small * scale,
            height: AarastV3Line.tight,
          );
          final wrapped = painted(verdict.text, style, width: twoLines);
          final fits =
              !wrapped.didExceedMaxLines &&
              wrapped.computeLineMetrics().every(
                (line) => line.width <= twoLines,
              );
          wrapped.dispose();
          if (fits) {
            twoLineStyle = style;
            figureScale = scaleOfFigure;
            break;
          }
        }
        if (twoLineStyle case final style?) {
          {
            return Row(
              children: [
                if (figureScale == 1.0)
                  figureText
                else
                  Text(
                    figure,
                    key: const ValueKey('money-hero-figure'),
                    maxLines: 1,
                    softWrap: false,
                    style: figureStyle.copyWith(
                      fontSize: JourneyType.pageTitle * figureScale,
                    ),
                  ),
                const SizedBox(width: AarastV3Space.x3),
                Expanded(
                  child: Row(
                    key: const ValueKey('money-hero-verdict'),
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      mark(),
                      const SizedBox(width: AarastV3Space.x1),
                      Flexible(
                        child: Text(verdict.text, maxLines: 2, style: style),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            fittedFigure,
            const SizedBox(height: AarastV3Space.x1),
            Row(
              key: const ValueKey('money-hero-verdict'),
              children: [
                mark(),
                const SizedBox(width: AarastV3Space.x1),
                Flexible(
                  child: Text(
                    verdict.text,
                    style: verdictStyle.copyWith(height: AarastV3Line.tight),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    child: const SizedBox.square(dimension: AarastV3Size.dot),
  );
}

/// The bar, 6 high, its parts 2 apart; hidden, a grey track.
class _Bar extends StatelessWidget {
  const _Bar({required this.parts, required this.hidden});

  final List<(num, Color)> parts;
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final total = parts.fold<num>(0, (sum, part) => sum + part.$1);
    return ClipRRect(
      key: const ValueKey('money-hero-bar'),
      borderRadius: BorderRadius.circular(AarastV3Radius.xs),
      child: SizedBox(
        height: AarastV3Size.bar,
        child: hidden
            ? const ColoredBox(color: AarastV3Color.line)
            : Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var index = 0; index < parts.length; index++) ...[
                    if (index > 0) const SizedBox(width: AarastV3Space.half),
                    Expanded(
                      flex: (parts[index].$1 / total * 1000).round().clamp(
                        1,
                        1000,
                      ),
                      child: ColoredBox(color: parts[index].$2),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

/// The columns side by side, each its own equal share of the card: the label
/// over the value, so a long amount never pushes its neighbour to a new line
/// (Rashad 2026-12-08: «ازدحام… اذا ازداد المبالغ»). An amount too wide for
/// its share shrinks, whole (D173), never cut.
class _Columns extends StatelessWidget {
  const _Columns({required this.columns, super.key});

  final List<_Column> columns;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final (index, column) in columns.indexed) ...[
        if (index > 0) const SizedBox(width: AarastV3Space.x3),
        Expanded(child: column),
      ],
    ],
  );
}

/// One column: its dot and label, muted, then its value bold under them.
class _Column extends StatelessWidget {
  const _Column({
    required this.column,
    required this.figure,
    required this.dot,
  });

  final JourneyMoneyColumn column;
  final String figure;
  final Color? dot;

  @override
  Widget build(BuildContext context) {
    final danger = column.danger;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            if (dot case final dot?) ...[
              _Dot(dot),
              const SizedBox(width: AarastV3Space.x1),
            ],
            // Like its figure, the label shrinks where room is short and is
            // never cut: «لم يُد…» at 320 with large text said nothing.
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  column.label,
                  maxLines: 1,
                  softWrap: false,
                  style: JourneyType.of(
                    JourneyType.caption,
                    color: danger
                        ? AarastV3Color.danger
                        : AarastV3Color.textMuted,
                    height: AarastV3Line.tight,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AarastV3Space.half),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            figure,
            maxLines: 1,
            softWrap: false,
            style: JourneyType.of(
              JourneyType.small,
              weight: JourneyType.bold,
              color: danger ? AarastV3Color.danger : AarastV3Color.ink,
              height: AarastV3Line.tight,
            ),
          ),
        ),
      ],
    );
  }
}

/// «أخفِ» or «أظهر» with its eye, in the 48 target D74 asks for: the home
/// hero's corner.
class JourneyMoneyHideToggle extends StatelessWidget {
  const JourneyMoneyHideToggle({
    required this.hidden,
    required this.onToggle,
    super.key,
  });

  final bool hidden;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final color = context.accent.primary;
    return Semantics(
      container: true,
      button: true,
      label: hidden
          ? context.text.moneyShowAmountsSpoken
          : context.text.moneyHideAmountsSpoken,
      onTap: onToggle,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkResponse(
          key: const ValueKey('dashboard-money-privacy-toggle'),
          onTap: onToggle,
          radius: AarastV3Space.x5,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AarastV3Size.touch,
              minHeight: AarastV3Size.touch,
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: AarastV3Space.x3),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    hidden ? LucideIcons.eye : LucideIcons.eyeOff,
                    color: color,
                    size: AarastV3Icon.sm,
                  ),
                  const SizedBox(width: AarastV3Space.x1),
                  Text(
                    hidden
                        ? context.text.moneyShowAmounts(context.gender)
                        : context.text.moneyHideAmounts(context.gender),
                    style: JourneyType.of(
                      JourneyType.small,
                      weight: JourneyType.bold,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
