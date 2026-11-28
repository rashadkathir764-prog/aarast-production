import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../models/invite_share_content.dart';
import '../models/shared_member.dart';

/// What the owner sends after a reissue: the link is new and the old one
/// stops working (C31).
String newInviteLinkMessage(PlanInvite invite) =>
    'هذا رابطك الجديد، والقديم لم يعد يعمل:\n'
    '${InviteShareContent.fromInvite(invite).inviteLink}';

/// Aarast delivered a reissued link (C31): said of anyone, and the new link
/// keeps the invite's 7 days (J2-13, J2-20).
const newLinkDeliveredMessage =
    'وصل رابط جديد على واتساب، والقديم لم يعد يعمل. الرابط الجديد صالح 7 أيام.';

/// Copies [text] and returns true. When the clipboard fails, the text is
/// shown to copy by hand, since the link is not shown again.
Future<bool> copyInviteText(BuildContext context, String text) async {
  try {
    await Clipboard.setData(ClipboardData(text: text));
    return true;
  } on Object {
    if (context.mounted) await _showManualCopy(context, text);
    return false;
  }
}

Future<void> _showManualCopy(BuildContext context, String text) {
  return showJourneySheet<void>(
    context: context,
    isDismissible: false,
    builder: (sheetContext) => JourneySheetBody(
      title: context.say('انسخ الرابط بنفسك', 'انسخي الرابط بنفسك'),
      subtitle: context.say(
        'لم نتمكن من نسخه. اضغط عليه مطوّلًا وانسخه قبل أن تغلق، لأنه لا '
            'يظهر مجددًا.',
        'لم نتمكن من نسخه. اضغطي عليه مطوّلًا وانسخيه قبل أن تغلقي، لأنه لا '
            'يظهر مجددًا.',
      ),
      children: [
        JourneyBox(
          child: SelectableText(
            text,
            key: const Key('invite-link-manual-copy-fallback'),
            style: JourneyType.of(JourneyType.body),
          ),
        ),
        const SizedBox(height: AarastV3Space.x4),
        JourneyButton(
          key: const Key('invite-link-fallback-done'),
          label: 'تم',
          large: true,
          expand: true,
          onPressed: () => Navigator.of(sheetContext).pop(),
        ),
      ],
    ),
  );
}
