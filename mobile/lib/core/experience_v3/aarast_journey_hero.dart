import 'package:flutter/material.dart';

import '../widgets/aarast_pressable.dart';
import 'aarast_journey.dart';
import 'aarast_journey_moment.dart' show JourneyQamariyaPainter;
import 'aarast_journey_profile.dart';
import 'aarast_v3_foundations.dart';

/// Where a [JourneyPlanHero] puts its tag.
enum JourneyHeroTagPlacement {
  /// On the figure's row, and on a line of its own above the footer on a
  /// narrow phone or a large text (the row under 300 at the text's size).
  /// The heroes no decision moved: the tasks, the money, the provider's.
  auto,

  /// D164 (the home): in the footer's row at its far end, the footer taking
  /// the rest, at every width and text size.
  footer,

  /// D177 (the guests): on the figure's row at its far side, in the middle
  /// of the figure's height, at every width and text size; a long tag wraps
  /// inside its pill.
  beside,
}

/// The plan's hero, the home's own (b01, b02): on the plan's colour, deep at
/// the far top corner (D45, the one gradient D3 allows), the qamariya window
/// and the gypsum frieze; the big figure beside its line and a smaller line
/// under it, an optional saffron [tag] on the row, and a [footer] under them
/// (the home's five moments, a tab's bar). Rashad 2026-11-17: the tasks, the
/// guests and the money's summary wear it exactly as the home does, the same
/// look and the same size; so do the provider's home, requests and calendar.
class JourneyPlanHero extends StatelessWidget {
  const JourneyPlanHero({
    required this.figure,
    required this.title,
    this.footer,
    this.subtitle,
    this.tag,
    this.onTap,
    this.semanticLabel,
    this.figureKey,
    this.tagPlacement = JourneyHeroTagPlacement.auto,
    super.key,
  });

  /// Where [tag] sits: each placement is one a screen's approval names.
  final JourneyHeroTagPlacement tagPlacement;

  /// The figure's own key, for a screen that reads it.
  final Key? figureKey;

  /// The big figure in the home's 52 point («13»، «2,890,000»، «86»); null
  /// where Arabic says the count in its word («مهمتين»، «يومين»), as the home
  /// does for one and two days.
  final String? figure;

  /// Its line beside it, bold («يوم على عرسك»، «ر.ي»).
  final String title;

  /// A quieter line under the title.
  final String? subtitle;

  /// The saffron tag on the figure's row, as the home's moment.
  final Widget? tag;

  /// Under the row: the home's moments, a tab's bar; none where nothing
  /// true fills it (the provider's waiting requests).
  final Widget? footer;
  final VoidCallback? onTap;

  /// What a screen reader hears for the whole hero.
  final String? semanticLabel;

  static final _figureStyle = JourneyType.of(
    JourneyType.homeCount,
    weight: JourneyType.bold,
    color: AarastV3Color.onPrimary,
    height: AarastV3Line.numeral,
  );
  static final _titleStyle = JourneyType.of(
    JourneyType.lead,
    weight: JourneyType.bold,
    color: AarastV3Color.onPrimary,
  );
  static final _subtitleStyle = JourneyType.of(
    JourneyType.small,
    color: AarastV3Color.onPrimary.withValues(alpha: 0.78),
  );

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // With a label of its own the hero is read once, as that label: its
    // figure and words are kept from the screen reader, or it read them
    // twice. The tag is never kept: it is its own button (the guests' «أرسل
    // الدعوة» sends, it does not open the hero's page).
    Widget quiet(Widget child) =>
        semanticLabel == null ? child : ExcludeSemantics(child: child);
    final card = JourneyBox(
      color: context.accent.primary,
      radius: AarastV3Radius.feature,
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AarastV3Radius.feature),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: AlignmentDirectional.topEnd,
              end: AlignmentDirectional.bottomStart,
              colors: [context.accent.primaryDark, context.accent.primary],
            ),
          ),
          child: CustomPaint(
            painter: JourneyQamariyaPainter(
              alpha: 0.10,
              centreX: rtl ? 0.12 : 0.88,
              frieze: true,
            ),
            child: Padding(
              // Rashad 2026-12-06: a little lower; the bottom keeps its x4
              // for the frieze.
              padding: const EdgeInsets.fromLTRB(
                AarastV3Space.x4,
                AarastV3Space.x3,
                AarastV3Space.x4,
                AarastV3Space.x4,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final placement = tagPlacement;
                  // The heroes no decision moved: the tag sits on the
                  // figure's row, and moves above the footer on a narrow
                  // phone or a large text. D164 and D177 dropped that rule
                  // for the home and the guests.
                  final scale = MediaQuery.textScalerOf(context).scale(1);
                  final onRow = switch (placement) {
                    JourneyHeroTagPlacement.auto =>
                      constraints.maxWidth / scale >= 300,
                    JourneyHeroTagPlacement.beside => true,
                    JourneyHeroTagPlacement.footer => false,
                  };
                  final ownLine =
                      placement == JourneyHeroTagPlacement.auto && !onRow;
                  final inFooter =
                      placement == JourneyHeroTagPlacement.footer &&
                      tag != null;
                  // A long tag («أرسل الدعوة لـ124 ضيف») wraps in its share
                  // of the row, never off the card. Beside the figure
                  // (D177) the share is what the figure and its words
                  // leave, measured at the text's size, and never less.
                  var tagShare = constraints.maxWidth * 0.42;
                  if (placement == JourneyHeroTagPlacement.beside) {
                    final scaler = MediaQuery.textScalerOf(context);
                    final direction = Directionality.of(context);
                    double widthOf(String? text, TextStyle style) {
                      if (text == null) return 0;
                      final painter = TextPainter(
                        text: TextSpan(text: text, style: style),
                        textDirection: direction,
                        textScaler: scaler,
                        maxLines: 1,
                      )..layout();
                      final width = painter.width;
                      painter.dispose();
                      return width;
                    }

                    final big = widthOf(figure, _figureStyle);
                    final figureWidth = figure == null
                        ? 0
                        : (big < constraints.maxWidth * 0.5
                                  ? big
                                  : constraints.maxWidth * 0.5) +
                              AarastV3Space.x2;
                    final titleWidth = widthOf(title, _titleStyle);
                    final lineWidth = widthOf(subtitle, _subtitleStyle);
                    final room =
                        constraints.maxWidth -
                        figureWidth -
                        (titleWidth > lineWidth ? titleWidth : lineWidth) -
                        AarastV3Space.x2;
                    if (room > tagShare) tagShare = room;
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        // D177: beside the figure, the tag is in the middle
                        // of its height.
                        crossAxisAlignment:
                            placement == JourneyHeroTagPlacement.beside
                            ? CrossAxisAlignment.center
                            : CrossAxisAlignment.end,
                        children: [
                          if (figure case final big?) ...[
                            // Half the row at most: a long figure
                            // («550,000») shrinks rather than push the
                            // words off the card; the home's days fit.
                            quiet(
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: constraints.maxWidth * 0.5,
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: AlignmentDirectional.centerStart,
                                  child: Text(
                                    big,
                                    key:
                                        figureKey ??
                                        const ValueKey('plan-hero-figure'),
                                    style: _figureStyle,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: AarastV3Space.x2),
                          ],
                          Expanded(
                            child: quiet(
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AarastV3Space.x1,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(title, style: _titleStyle),
                                    // The date is one line: it shrinks a
                                    // little beside the tag before it wraps a
                                    // word onto a line of its own.
                                    if (subtitle case final line?)
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment:
                                            AlignmentDirectional.centerStart,
                                        child: Text(
                                          line,
                                          maxLines: 1,
                                          style: _subtitleStyle,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (onRow && tag != null) ...[
                            const SizedBox(width: AarastV3Space.x2),
                            ConstrainedBox(
                              constraints: BoxConstraints(maxWidth: tagShare),
                              child: placement == JourneyHeroTagPlacement.beside
                                  ? tag
                                  : Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: AarastV3Space.x1,
                                      ),
                                      child: tag,
                                    ),
                            ),
                          ],
                        ],
                      ),
                      if (ownLine && tag != null) ...[
                        const SizedBox(height: AarastV3Space.x3),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: tag,
                        ),
                      ],
                      if (inFooter) ...[
                        const SizedBox(height: AarastV3Space.x2),
                        // D164: the footer takes what the tag leaves of the
                        // row, and keeps three tenths of it at least; a tag
                        // longer than the rest wraps in its pill.
                        Row(
                          children: [
                            if (footer case final under?)
                              Expanded(child: quiet(under))
                            else
                              const Spacer(),
                            const SizedBox(width: AarastV3Space.x3),
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth:
                                    constraints.maxWidth * 0.7 -
                                    AarastV3Space.x3,
                              ),
                              child: tag,
                            ),
                          ],
                        ),
                      ] else if (footer case final under?) ...[
                        const SizedBox(height: AarastV3Space.x3),
                        quiet(under),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
    final tap = onTap;
    if (tap == null) {
      return Semantics(container: true, label: semanticLabel, child: card);
    }
    // Pressed as the home's moment is (RA-MO-361): the kit's pressable, its
    // label on the pressable's own node, the one that holds the tap. A label
    // given to the pressable itself would hide the tag inside the hero.
    return AarastPressable(
      onTap: tap,
      borderRadius: BorderRadius.circular(AarastV3Radius.feature),
      child: Semantics(label: semanticLabel, child: card),
    );
  }
}

/// The home's saffron tag, for a hero's row: a word, and a small icon when
/// it opens something.
class JourneyHeroTag extends StatelessWidget {
  const JourneyHeroTag({
    required this.label,
    this.icon,
    this.onTap,
    this.semanticLabel,
    this.snug = false,
    super.key,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final String? semanticLabel;

  /// Its sides half as wide: beside a figure the words have the room the
  /// figure leaves, and the guests' send reads in two lines, not four, at
  /// 320 with the text at 1.3 (D177).
  final bool snug;

  @override
  Widget build(BuildContext context) {
    final pill = Container(
      padding: snug
          ? AarastV3Density.tagInsets.copyWith(
              left: AarastV3Space.x2,
              right: AarastV3Space.x2,
            )
          : AarastV3Density.tagInsets,
      decoration: BoxDecoration(
        color: AarastV3Color.saffron,
        borderRadius: BorderRadius.circular(AarastV3Radius.card),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label,
              style: JourneyType.of(
                JourneyType.small,
                weight: JourneyType.bold,
              ),
            ),
          ),
          if (icon case final glyph?) ...[
            const SizedBox(width: AarastV3Space.x1),
            Icon(glyph, size: AarastV3Icon.sm),
          ],
        ],
      ),
    );
    final tap = onTap;
    if (tap == null) return pill;
    // Its own node: inside a hero that is itself a button, a merged tag
    // would hand its tap to the hero's.
    return Semantics(
      container: true,
      button: true,
      label: semanticLabel ?? label,
      // The gesture under it is excluded with its words: the tap is said
      // here, or the button had none a screen reader could press.
      onTap: tap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap,
        // NEW-875 (D74): pressed in a 48 band, as a chip is; the pill keeps
        // its drawn size in the middle of it.
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AarastV3Size.touch,
            minWidth: AarastV3Size.touch,
          ),
          // A snug tag's band is above and below only: the pill is wider
          // than 48 already, and beside a figure its width is the words'
          // room (D177).
          child: Padding(
            padding: snug
                ? const EdgeInsets.symmetric(vertical: AarastV3Space.x1)
                : const EdgeInsets.all(AarastV3Space.x1),
            child: Align(widthFactor: 1, heightFactor: 1, child: pill),
          ),
        ),
      ),
    );
  }
}

/// A hero's footer bar in the home's moments' look: 6 high, the share done
/// in white over a faint white track.
class JourneyHeroBar extends StatelessWidget {
  const JourneyHeroBar({required this.value, super.key});

  final double value;

  @override
  Widget build(BuildContext context) {
    return JourneyBar(
      value: value,
      color: AarastV3Color.onPrimary,
      track: AarastV3Color.onPrimary.withValues(alpha: 0.22),
    );
  }
}
