import '../../../core/experience_v3/aarast_v3.dart' show ReaderVoice;
import 'guest_onboarding_draft.dart';

class AarastPersonaCopy {
  const AarastPersonaCopy({
    required this.isKnown,
    required this.label,
    required this.identityLabel,
    required this.dashboardHeadline,
    required this.dashboardSupport,
    required this.locationTitle,
    required this.weddingDateTitle,
    required this.calendarSubtitle,
    required this.prioritiesTitle,
    required this.prioritiesDescription,
    required this.budgetDescription,
    required this.categoriesDescription,
    required this.nextBudgetAction,
    required this.nextDateAction,
    required this.nextCategoriesAction,
  });

  final bool isKnown;
  final String label;
  final String identityLabel;
  final String dashboardHeadline;
  final String dashboardSupport;
  final String locationTitle;
  final String weddingDateTitle;
  final String calendarSubtitle;
  final String prioritiesTitle;
  final String prioritiesDescription;
  final String budgetDescription;
  final String categoriesDescription;
  final String nextBudgetAction;
  final String nextDateAction;
  final String nextCategoriesAction;
}

// Batch 5 (Q-35 (أ)): Sana'ani, in the reader's form. The groom's copy is
// his and the bride's hers; who has not said, and a helper, are spoken to in
// the form the app knows for them (`ReaderVoice`).

AarastPersonaCopy get _neutralCopy => AarastPersonaCopy(
  isKnown: false,
  label: 'صاحب الخطة',
  identityLabel: 'الدور لم يُحدَّد',
  dashboardHeadline: 'لنرتّب الخطة خطوة خطوة',
  dashboardSupport: ReaderVoice.say(
    'ابدأ من الأوضح الآن، وأكمل التفاصيل على مهلك.',
    'ابدئي من الأوضح الآن، وأكملي التفاصيل على مهلك.',
  ),
  locationTitle: 'أين العرس؟',
  weddingDateTitle: 'متى العرس؟',
  calendarSubtitle: ReaderVoice.say(
    'اختر اليوم الذي يناسبك',
    'اختاري اليوم الذي يناسبك',
  ),
  prioritiesTitle: ReaderVoice.say(
    'ما أهم ما تريد ترتيبه؟',
    'ما أهم ما تريدين ترتيبه؟',
  ),
  prioritiesDescription: 'اختياراتك تساعدنا على ترتيب خطتك.',
  budgetDescription: ReaderVoice.say(
    'اكتب مبلغًا تقريبيًّا، أو تخطَّ هذه الخطوة الآن.',
    'اكتبي مبلغًا تقريبيًّا، أو تخطّي هذه الخطوة الآن.',
  ),
  categoriesDescription: ReaderVoice.say(
    'اختر بنود البداية حتى لا تفتح صفحة المال فارغة.',
    'اختاري بنود البداية حتى لا تفتحي صفحة المال فارغة.',
  ),
  nextBudgetAction: ReaderVoice.say(
    'أضف ميزانية تقريبية',
    'أضيفي ميزانية تقريبية',
  ),
  nextDateAction: ReaderVoice.say('حدد موعد العرس', 'حددي موعد العرس'),
  nextCategoriesAction: ReaderVoice.say(
    'راجع البنود المقترحة',
    'راجعي البنود المقترحة',
  ),
);

const _groomCopy = AarastPersonaCopy(
  isKnown: true,
  label: 'العريس',
  identityLabel: 'الدور: العريس',
  dashboardHeadline: 'جاهز لترتيب عرسك؟',
  dashboardSupport: 'لنجهّز خطتك خطوة خطوة.',
  locationTitle: 'أين عرسك؟',
  weddingDateTitle: 'متى عرسك؟',
  calendarSubtitle: 'اختر اليوم الذي يناسبك',
  prioritiesTitle: 'ما أهم ما تريد ترتيبه؟',
  prioritiesDescription: 'اختياراتك تساعدنا على ترتيب خطتك.',
  budgetDescription: 'أضف ميزانية تقريبية، أو أجّلها إلى صفحة المال.',
  categoriesDescription: 'اختر بنود البداية لتفتح صفحة المال وهي واضحة.',
  nextBudgetAction: 'أضف ميزانية تقريبية',
  nextDateAction: 'حدد موعد العرس',
  nextCategoriesAction: 'راجع بنود البداية',
);

const _brideCopy = AarastPersonaCopy(
  isKnown: true,
  label: 'العروس',
  identityLabel: 'الدور: العروس',
  dashboardHeadline: 'جاهزة لترتيب عرسك؟',
  dashboardSupport: 'لنجهّز خطتك خطوة خطوة.',
  locationTitle: 'أين عرسك؟',
  weddingDateTitle: 'متى عرسك؟',
  calendarSubtitle: 'اختاري اليوم الذي يناسبك',
  prioritiesTitle: 'ما أهم ما تريدين ترتيبه؟',
  prioritiesDescription: 'اختياراتك تساعدنا على ترتيب خطتك.',
  budgetDescription: 'أضيفي ميزانية تقريبية، أو أجّليها إلى صفحة المال.',
  categoriesDescription: 'اختاري بنود البداية لتفتحي صفحة المال وهي واضحة.',
  nextBudgetAction: 'أضيفي ميزانية تقريبية',
  nextDateAction: 'حددي موعد العرس',
  nextCategoriesAction: 'راجعي بنود البداية',
);

AarastPersonaCopy get _helperCopy => AarastPersonaCopy(
  isKnown: true,
  label: ReaderVoice.say('مساعد', 'مساعدة'),
  identityLabel: ReaderVoice.say('الدور: مساعد', 'الدور: مساعدة'),
  dashboardHeadline: ReaderVoice.say(
    'لنساعدك على ترتيب الخطة',
    'لنساعدكِ على ترتيب الخطة',
  ),
  dashboardSupport: ReaderVoice.say(
    'تابع المهام والمشاركين بسهولة.',
    'تابعي المهام والمشاركين بسهولة.',
  ),
  locationTitle: 'أين العرس؟',
  weddingDateTitle: 'متى العرس؟',
  calendarSubtitle: ReaderVoice.say(
    'ساعد في اختيار اليوم',
    'ساعدي في اختيار اليوم',
  ),
  prioritiesTitle: ReaderVoice.say(
    'فيمَ تريد أن تساعد؟',
    'فيمَ تريدين أن تساعدي؟',
  ),
  prioritiesDescription: ReaderVoice.say(
    'اختر ما تريد متابعته مع أصحاب الخطة.',
    'اختاري ما تريدين متابعته مع أصحاب الخطة.',
  ),
  budgetDescription: ReaderVoice.say(
    'اكتب ميزانية تقريبية إن كانت عندك، أو أجّلها.',
    'اكتبي ميزانية تقريبية إن كانت عندك، أو أجّليها.',
  ),
  categoriesDescription: ReaderVoice.say(
    'اختر بنود البداية التي تساعد أصحاب الخطة.',
    'اختاري بنود البداية التي تساعد أصحاب الخطة.',
  ),
  nextBudgetAction: ReaderVoice.say('ساعد في الميزانية', 'ساعدي في الميزانية'),
  nextDateAction: ReaderVoice.say('تابع موعد العرس', 'تابعي موعد العرس'),
  nextCategoriesAction: ReaderVoice.say(
    'راجع بنود البداية',
    'راجعي بنود البداية',
  ),
);

AarastPersonaCopy personaCopyForGuest(GuestPersona? persona) {
  return switch (persona) {
    GuestPersona.groom => _groomCopy,
    GuestPersona.bride => _brideCopy,
    GuestPersona.helper => _helperCopy,
    null => _neutralCopy,
  };
}

AarastPersonaCopy personaCopyForBackend(String? persona) {
  final normalized = persona?.trim().toUpperCase();
  return switch (normalized) {
    'GROOM' => _groomCopy,
    'BRIDE' => _brideCopy,
    'HELPER' => _helperCopy,
    _ => _neutralCopy,
  };
}

String appRoleLabel(GuestOnboardingPath? path) {
  return switch (path) {
    GuestOnboardingPath.provider => 'مسار: مزوّد خدمة',
    GuestOnboardingPath.weddingUser => 'مسار: أرتب عرسي',
    null => 'المسار لم يُحدَّد',
  };
}
