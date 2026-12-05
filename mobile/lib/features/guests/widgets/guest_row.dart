import 'package:flutter/material.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/phone/phone_number_utils.dart';
import '../../../core/widgets/aarast_ui.dart';
import '../../../core/utils/facts_line.dart';
import '../../../core/utils/name_letter.dart';
import '../models/guest.dart';
import '../utils/guest_display.dart';

/// One guest: their two letters, name, group and number, and state (D177).
/// A guest the reader does not keep (D80: another's guest on a helper's
/// list) is a plain row: no number, no «بدون رقم» and no way into details
/// the server would refuse.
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

  /// The state to say instead of the wedding's (D116: the list follows
  /// another occasion) ([guestStandingReply]).
  final GuestStateLook? reply;

  /// Between the words and the number when they share a line: no-break on
  /// both sides, so it never ends or starts a line.
  static const _dot = '\u{a0}·\u{a0}';

  @override
  Widget build(BuildContext context) {
    final look = reply ?? guestStateLook(guest, context.journeyProfile);
    final name = guest.name.trim();
    final shown = name.isEmpty ? 'بدون اسم' : name;
    final flagged = guest.editable && (isDuplicate || !guest.hasPhone);
    // The number as the app writes one: its groups joined by no-break
    // spaces, drawn left to right in a text of its own.
    final phone = guest.editable && guest.hasPhone
        ? PhoneNumberUtils.display(guest.phone!) ?? guest.phone!.trim()
        : null;
    final facts = factsLine([
      groupLabel,
      if (guest.missesPhone) 'بدون رقم',
      if (guest.editable && isDuplicate)
        context.planWord('رقمه مكرر', 'رقمها مكرر'),
    ]);
    // What a screen reader hears for the row: name, line, number, state.
    final heard = [name, facts, ?phone, look.label].join('، ');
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
    final tag = JourneyTag(
      label: look.label,
      color: look.color,
      soft: look.soft,
      icon: look.icon,
    );
    final open = guest.editable ? onOpen : null;
    final row = Padding(
      padding: AarastV3Density.chipInsets,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // D177 (G10): the state sits beside the name while the name, its
          // line and the state fit the row as written at this text size;
          // otherwise it goes under the line, so nothing is cut. Measured,
          // not guessed from the width and the text scale (D164).
          final scaler = MediaQuery.textScalerOf(context);
          double widthOf(String text, TextStyle style, TextDirection way) {
            final painter = TextPainter(
              text: TextSpan(text: text, style: style),
              textDirection: way,
              textScaler: scaler,
              maxLines: 1,
            )..layout();
            final width = painter.width;
            painter.dispose();
            return width;
          }

          final rtl = Directionality.of(context);
          final words =
              constraints.maxWidth - AarastV3Size.mark - AarastV3Space.x3;
          final tagWidth =
              widthOf(
                look.label,
                JourneyType.of(JourneyType.caption, weight: JourneyType.bold),
                rtl,
              ) +
              AarastV3Space.x2 * 2 +
              AarastV3Icon.sm +
              AarastV3Space.x1;
          final oneLine = phone == null
              ? widthOf(facts, lineStyle, rtl)
              : widthOf('$facts$_dot', lineStyle, rtl) +
                    widthOf(phone, lineStyle, TextDirection.ltr);
          final longest = [
            widthOf(shown, nameStyle, rtl),
            oneLine,
          ].reduce((a, b) => a > b ? a : b);
          final beside = longest + AarastV3Space.x2 + tagWidth <= words;
          final room = beside ? words - AarastV3Space.x2 - tagWidth : words;
          // The coordinator's review (2026-12-05): the number is one piece,
          // never split nor reordered. With the words on its line while both
          // fit; otherwise whole on the next line, and no dot is left.
          final inline = phone != null && oneLine <= room - 1;
          final number = phone == null
              ? null
              : Text(
                  phone,
                  key: ValueKey('guest-row-phone-${guest.id}'),
                  textDirection: TextDirection.ltr,
                  maxLines: 1,
                  softWrap: false,
                  style: lineStyle,
                );
          final said = KeyedSubtree(
            key: ValueKey('guest-row-facts-${guest.id}'),
            child: Text(inline ? '$facts$_dot' : facts, style: lineStyle),
          );
          return Row(
            children: [
              JourneyAvatar(
                letter: nameInitials(name),
                color: AarastV3Color.line,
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
                    if (inline)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(child: said),
                          number!,
                        ],
                      )
                    else ...[
                      said,
                      ?number,
                    ],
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
        label: heard,
        excludeSemantics: true,
        child: row,
      );
    }
    return Semantics(
      button: true,
      label: heard,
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
