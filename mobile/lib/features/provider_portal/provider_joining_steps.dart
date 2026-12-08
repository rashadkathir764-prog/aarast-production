import 'package:flutter/widgets.dart';

import '../../core/l10n/aarast_text.dart';

/// «5 خطوات»: how many steps the application asks, for the lines that
/// promise it before the code.
String providerJoiningStepsCount(BuildContext context) =>
    context.text.providerJoiningStepsCount(providerJoiningSteps.length);

/// The joining application's steps, in order (p03 to p06): the short word
/// its progress shows, and the line the sign-up lists before the code.
/// Every count of the steps is read from here (NEW-965: the sign-up
/// promised four while the application asked five).
const List<({String label, String line})> providerJoiningSteps = [
  (label: 'نشاطك', line: 'النشاط ونوعه'),
  (label: 'مكانك', line: 'مكان العمل'),
  (label: 'صورك', line: 'صور من شغلك'),
  (label: 'خدمتك', line: 'الخدمة وسعرها'),
  (label: 'أرسل', line: 'معاينة الإعلان وإرساله، ثم المراجعة'),
];
