import 'aarast_journey_profile.dart' show ReaderVoice;

/// The product voice for high-frequency planning states.
///
/// Copy here describes what the user can do or what the plan means. It avoids
/// database language such as "0 items" and never claims a state the product
/// cannot derive from real data.
abstract final class AarastV3Copy {
  static String get retry => ReaderVoice.say('أعد المحاولة', 'أعيدي المحاولة');
  static const refresh = 'تحديث';
  static const showAll = 'عرض الكل';
  static const addFirst = 'إضافة أول عنصر';

  static const loadingTitle = 'نرتّب التفاصيل';
  static const loadingMessage = 'ستظهر البيانات هنا فور اكتمال التحميل.';
  static String get offlineTitle =>
      ReaderVoice.say('أنت بلا اتصال الآن', 'أنتِ بلا اتصال الآن');
  static const offlineMessage =
      'نعرض آخر نسخة محفوظة، ونحدّثها حين يعود الاتصال.';
  static const lockedTitle = 'هذه البيانات خاصة';
  static String get lockedMessage => ReaderVoice.say(
    'ليست عندك صلاحية رؤية هذا الجزء من الخطة.',
    'ليست عندكِ صلاحية رؤية هذا الجزء من الخطة.',
  );
  static const readOnlyTitle = 'يمكنك الاطلاع فقط';
  static const readOnlyMessage =
      'تستطيع مراجعة البيانات، بينما التعديل يحتاج صلاحية إضافية.';
  static const pendingTitle = 'بانتظار المزامنة';
  static const pendingMessage =
      'حُفظ التغيير على هذا الجوال، ونرسله حين يعود الاتصال.';

  static const calmEyebrow = 'اليوم هادئ';
  // «خطتك تحت السيطرة» was removed: the home's calm step says only what it
  // can know («ما فيه شي مستعجل»), and no screen may claim a state the
  // server never worked out.

  static const quietNotificationsTitle = 'لا إشعارات';
  // The app's own words, not formal Arabic (2026-11-17); no verb addressed
  // to the reader, so it serves a man and a woman.
  static const quietNotificationsMessage =
      'لا شيء يحتاجك الآن. حين يصل عرض سعر أو تقترب مهمة، يظهر هنا.';

  static const firstTaskTitle = 'حوّل قرارك إلى خطوة';
  static const firstTaskMessage =
      'ابدأ بالقرار الأقرب لك الآن؛ يكفي عنوان واضح ويمكنك إضافة التفاصيل لاحقًا.';

  static const firstGuestTitle = 'من ستدعو؟';
  static String get firstGuestMessage => ReaderVoice.say(
    'أضف الاسم أولًا، ثم رقم الجوال والرد حين يصيران عندك.',
    'أضيفي الاسم أولًا، ثم رقم الجوال والرد حين يصيران عندك.',
  );
}
