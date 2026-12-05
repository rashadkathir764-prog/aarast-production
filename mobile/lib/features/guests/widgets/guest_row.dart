import 'package:flutter/material.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/phone/phone_number_utils.dart';
import '../../../core/widgets/aarast_ui.dart';
import '../../../core/utils/facts_line.dart';
import '../../../core/utils/name_letter.dart';
import '../models/guest.dart';
import '../utils/guest_display.dart';

/// One guest: their letter, name, group and number, and answer (D177). A
/// guest the reader does not keep (D80: another's guest on a helper's list)
/// is a plain row: no number, no «بدون رقم» and no way into details the
/// server would refuse.
class GuestRow extends StatelessWidget {
  const GuestRow({
    required this.guest,
    required this.groupLabel,
    required this.onOpen,
    this.isDuplicate = false,
    this.reply,
    super.key,
  });

  final Guest guest;

  /// «المجموعة: الأصدقاء» or «بدون مجموعة» ([guestGroupLine]).
  final String groupLabel;

  /// Opens the guest; ignored when the reader cannot edit the guest.
  final VoidCallback? onOpen;

  /// Another guest has the same number.
  final bool isDuplicate;

  /// The answer to say instead of the wedding's (D116: the list follows
  /// another occasion): its words and colours ([guestStandingReply]).
  final (String, Color, Color)? reply;

  @override
  Widget build(BuildContext context) {
    final (reply, color, soft) =
        this.reply ??
        () {
          final (color, soft) = guestReplyColors(guest);
          return (guestReplyLabel(guest, context.journeyProfile), color, soft);
        }();
    final name = guest.name.trim();
    final shown = name.isEmpty ? 'بدون اسم' : name;
    final flagged = guest.editable && (isDuplicate || !guest.hasPhone);
    final phone = guest.editable && guest.hasPhone
        ? PhoneNumberUtils.directionalDisplay(guest.phone!) ?? guest.phone!
        : null;
    final line = factsLine([
      groupLabel,
      ?phone,
      if (guest.missesPhone) 'بدون رقم',
      if (guest.editable && isDuplicate)
        context.planWord('رقمه مكرر', 'رقمها مكرر'),
    ]);
    final nameStyle = JourneyType.of(
      JourneyType.body,
      weight: JourneyType.bold,
    );
    final lineStyle = JourneyType.of(
      JourneyType.small,
      color: flagged
          ? AarastV3Color.brandAccentStrong
          : AarastV3Color.textMuted,
    );
    final tag = JourneyTag(label: reply, color: color, soft: soft);
    final open = guest.editable ? onOpen : null;
    final row = Padding(
      padding: AarastV3Density.chipInsets,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // D177 (G10): the answer sits beside the name while the name, its
          // line and the answer fit the row as written at this text size;
          // otherwise it goes under the line, so nothing is cut. Measured,
          // not guessed from the width and the text scale (D164).
          final scaler = MediaQuery.textScalerOf(context);
          final direction = Directionality.of(context);
          double widthOf(String text, TextStyle style) {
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

          final words =
              constraints.maxWidth - AarastV3Size.mark - AarastV3Space.x3;
          final tagWidth =
              widthOf(
                reply,
                JourneyType.of(JourneyType.caption, weight: JourneyType.bold),
              ) +
              AarastV3Space.x2 * 2;
          final longest = [
            widthOf(shown, nameStyle),
            widthOf(line, lineStyle),
          ].reduce((a, b) => a > b ? a : b);
          final beside = longest + AarastV3Space.x2 + tagWidth <= words;
          return Row(
            children: [
              JourneyAvatar(
                letter: nameLetter(name),
                color: context.accent.primary,
                size: AarastV3Size.mark,
              ),
              const SizedBox(width: AarastV3Space.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shown,
                      maxLines: AarastV3Size.titleLines,
                      overflow: TextOverflow.ellipsis,
                      style: nameStyle,
                    ),
                    // The number is never cut: past the row's width the
                    // line breaks after its dot, the number whole on the
                    // next line.
                    Text(
                      line,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: lineStyle,
                    ),
                    if (!beside) ...[
                      const SizedBox(height: AarastV3Space.x1),
                      tag,
                    ],
                  ],
                ),
              ),
              if (beside) ...[const SizedBox(width: AarastV3Space.x2), tag],
            ],
          );
        },
      ),
    );
    if (open == null) {
      return Semantics(
        key: ValueKey('guest-row-${guest.id}'),
        label: '$name، $line، $reply',
        excludeSemantics: true,
        child: row,
      );
    }
    return Semantics(
      button: true,
      label: '$name، $line، $reply',
      onTap: open,
      excludeSemantics: true,
      child: AarastPressable(
        key: ValueKey('guest-row-${guest.id}'),
        onTap: open,
        child: row,
      ),
    );
  }
}
