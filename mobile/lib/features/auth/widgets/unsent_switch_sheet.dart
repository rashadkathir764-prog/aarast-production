import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/l10n/aarast_text.dart';

/// D139 (6): a sign-in reached another account while this phone holds
/// [unsent] changes of the previous one, which the sign-in would wipe. Asked
/// after the server answered and before anything is saved: true signs in and
/// wipes them; false (the default, and closing the sheet) keeps the phone as
/// it was, so signing in to the previous account sends them.
Future<bool> askBeforeDroppingUnsent(BuildContext context, int unsent) async {
  final answer = await showJourneySheet<bool>(
    context: context,
    builder: (sheetContext) {
      final text = sheetContext.text;
      final gender = sheetContext.gender;
      return JourneySheetBody(
        title: text.unsentSwitchTitle(gender),
        children: [
          JourneyNote(
            key: const ValueKey('unsent-switch-note'),
            text:
                '${text.unsentSwitchCount(unsent)} '
                '${text.unsentSwitchEffect(gender)}',
            icon: LucideIcons.cloudOff,
            tone: JourneyNoteTone.warn,
          ),
          const SizedBox(height: AarastV3Space.x4),
          JourneyButton(
            key: const ValueKey('unsent-switch-back'),
            label: text.unsentSwitchBack(gender),
            expand: true,
            large: true,
            onPressed: () => Navigator.of(sheetContext).pop(false),
          ),
          const SizedBox(height: AarastV3Space.x2),
          JourneyButton(
            key: const ValueKey('unsent-switch-confirm'),
            label: text.unsentSwitchConfirm(gender),
            background: AarastV3Color.danger,
            expand: true,
            onPressed: () => Navigator.of(sheetContext).pop(true),
          ),
        ],
      );
    },
  );
  return answer == true;
}
