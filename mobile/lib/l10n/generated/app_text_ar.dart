// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_text.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppTextAr extends AppText {
  AppTextAr([String locale = 'ar']) : super(locale);

  @override
  String get accountEditPhoto => 'تعديل صورة الحساب';

  @override
  String accountMemberName(String role, String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'تشاهدين فقط',
      'other': 'تشاهد فقط',
    });
    String _temp1 = intl.Intl.selectLogic(gender, {
      'female': 'مساعدة',
      'other': 'مساعد',
    });
    String _temp2 = intl.Intl.selectLogic(gender, {
      'female': 'مساهمة',
      'other': 'مساهم',
    });
    String _temp3 = intl.Intl.selectLogic(gender, {
      'female': 'مديرة',
      'other': 'مدير',
    });
    String _temp4 = intl.Intl.selectLogic(gender, {
      'female': 'شريكة',
      'other': 'شريك',
    });
    String _temp5 = intl.Intl.selectLogic(gender, {
      'female': 'مشاركة',
      'other': 'مشارك',
    });
    String _temp6 = intl.Intl.selectLogic(role, {
      'viewer': '$_temp0',
      'family': 'من الأهل',
      'helper': '$_temp1',
      'contributor': '$_temp2',
      'manager': '$_temp3',
      'partner': '$_temp4',
      'other': '$_temp5',
    });
    return '$_temp6';
  }

  @override
  String accountMemberYou(String role, String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'أنتِ تشاهدين فقط',
      'other': 'أنت تشاهد فقط',
    });
    String _temp1 = intl.Intl.selectLogic(gender, {
      'female': 'أنتِ من الأهل',
      'other': 'أنت من الأهل',
    });
    String _temp2 = intl.Intl.selectLogic(gender, {
      'female': 'أنتِ مساعدة',
      'other': 'أنت مساعد',
    });
    String _temp3 = intl.Intl.selectLogic(gender, {
      'female': 'أنتِ مساهمة',
      'other': 'أنت مساهم',
    });
    String _temp4 = intl.Intl.selectLogic(gender, {
      'female': 'أنتِ مديرة',
      'other': 'أنت مدير',
    });
    String _temp5 = intl.Intl.selectLogic(gender, {
      'female': 'أنتِ شريكة',
      'other': 'أنت شريك',
    });
    String _temp6 = intl.Intl.selectLogic(gender, {
      'female': 'أنتِ مشاركة',
      'other': 'أنت مشارك',
    });
    String _temp7 = intl.Intl.selectLogic(role, {
      'viewer': '$_temp0',
      'family': '$_temp1',
      'helper': '$_temp2',
      'contributor': '$_temp3',
      'manager': '$_temp4',
      'partner': '$_temp5',
      'other': '$_temp6',
    });
    return '$_temp7';
  }

  @override
  String accountRecordedNothing(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'لم تسجّلي شيئًا بعد',
      'other': 'لم تسجّل شيئًا بعد',
    });
    return '$_temp0';
  }

  @override
  String sharingReadingNote(String plan, String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'تفتحينه',
      'other': 'تفتحه',
    });
    String _temp1 = intl.Intl.selectLogic(gender, {
      'female': 'تفتحينه',
      'other': 'تفتحه',
    });
    String _temp2 = intl.Intl.selectLogic(plan, {
      'bride':
          'كل مشارك يرى أسماء الضيفات والمهام والحجوزات، ويعدّل فقط في القسم الذي $_temp0 له. أرقام جوالات الضيفات لك ولمن أضافهن، ومصادر مالك وسُلفك تبقى لك.',
      'other':
          'كل مشارك يرى أسماء الضيوف والمهام والحجوزات، ويعدّل فقط في القسم الذي $_temp1 له. أرقام جوالات الضيوف لك ولمن أضافهم، ومصادر مالك وسُلفك تبقى لك.',
    });
    return '$_temp2';
  }

  @override
  String sharingRoleName(String role, String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'مساعدة',
      'other': 'مساعد',
    });
    String _temp1 = intl.Intl.selectLogic(gender, {
      'female': 'مشاهدة',
      'other': 'مشاهد',
    });
    String _temp2 = intl.Intl.selectLogic(gender, {
      'female': 'صاحبة الخطة',
      'other': 'صاحب الخطة',
    });
    String _temp3 = intl.Intl.selectLogic(gender, {
      'female': 'مديرة',
      'other': 'مدير',
    });
    String _temp4 = intl.Intl.selectLogic(gender, {
      'female': 'مساهمة',
      'other': 'مساهم',
    });
    String _temp5 = intl.Intl.selectLogic(gender, {
      'female': 'مشاركة',
      'other': 'مشارك',
    });
    String _temp6 = intl.Intl.selectLogic(role, {
      'HELPER': '$_temp0',
      'FAMILY': 'أهل',
      'VIEWER': '$_temp1',
      'OWNER': '$_temp2',
      'GROOM': 'شريك',
      'BRIDE': 'شريكة',
      'MANAGER': '$_temp3',
      'CONTRIBUTOR': '$_temp4',
      'other': '$_temp5',
    });
    return '$_temp6';
  }

  @override
  String guestRowGroup(String name) {
    return 'المجموعة: $name';
  }

  @override
  String guestWithCompanions(String plan, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'معها $count مرافقة',
      few: 'معها $count مرافقات',
      two: 'معها مرافقتان',
      one: 'معها مرافقة واحدة',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'معه $count مرافق',
      many: 'معه $count مرافقًا',
      few: 'معه $count مرافقين',
      two: 'معه مرافقان',
      one: 'معه مرافق واحد',
    );
    String _temp2 = intl.Intl.selectLogic(plan, {
      'bride': '$_temp0',
      'other': '$_temp1',
    });
    return '$_temp2';
  }

  @override
  String guestsConfirmedPresence(String plan) {
    String _temp0 = intl.Intl.selectLogic(plan, {
      'bride': 'أكّدن الحضور',
      'other': 'أكّدوا الحضور',
    });
    return '$_temp0';
  }

  @override
  String guestsGroupsManage(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'عدّلي المجموعات',
      'other': 'عدّل المجموعات',
    });
    return '$_temp0';
  }

  @override
  String get guestsInviteCardLine => 'التصميم والنص';

  @override
  String get guestsInviteCardReady => 'جاهزة';

  @override
  String get guestsInvitesNeedInternet => 'الدعوات تحتاج إلى الإنترنت.';

  @override
  String guestsOccasionsDoorLine(String plan) {
    String _temp0 = intl.Intl.selectLogic(plan, {
      'bride': 'العرس والحفلة',
      'other': 'العرس والسمرة',
    });
    return '$_temp0';
  }

  @override
  String get guestsReplySaveFailed => 'لم نتمكن من حفظ الرد';

  @override
  String get guestsReplyUndoFailed => 'لم نتمكن من إرجاع الرد كما كان';

  @override
  String guestsShareOf(int part, int whole) {
    return '$part من $whole';
  }

  @override
  String guestsSwipeReply(String plan, String answer) {
    String _temp0 = intl.Intl.selectLogic(answer, {
      'CONFIRMED': 'أكّدت',
      'other': 'اعتذرت',
    });
    String _temp1 = intl.Intl.selectLogic(answer, {
      'CONFIRMED': 'أكّد',
      'other': 'اعتذر',
    });
    String _temp2 = intl.Intl.selectLogic(plan, {
      'bride': '$_temp0',
      'other': '$_temp1',
    });
    return '$_temp2';
  }

  @override
  String get guestsSwipeUndo => 'تراجع';

  @override
  String guestsTabGroups(int count) {
    return 'المجموعات ($count)';
  }

  @override
  String guestsTabPeople(int count) {
    return 'الأشخاص ($count)';
  }

  @override
  String get homeFocusNotInvitedEyebrow => 'بلا دعوة';

  @override
  String homeFocusNotInvitedReason(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'أرسلي الدعوة ليصلك ردّهن ويصحّ العدد.',
      'other': 'أرسل الدعوة ليصلك ردّهم ويصحّ العدد.',
    });
    return '$_temp0';
  }

  @override
  String homeFocusNotInvitedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ضيفًا بلا دعوة',
      few: '$count ضيوف بلا دعوة',
      two: 'ضيفان بلا دعوة',
      one: 'ضيف واحد بلا دعوة',
    );
    return '$_temp0';
  }

  @override
  String homeFocusNotInvitedTitleBride(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ضيفة بلا دعوة',
      few: '$count ضيفات بلا دعوة',
      two: 'ضيفتان بلا دعوة',
      one: 'ضيفة واحدة بلا دعوة',
    );
    return '$_temp0';
  }

  @override
  String homeFocusOpenGuests(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'افتحي الضيفات',
      'other': 'افتح الضيوف',
    });
    return '$_temp0';
  }

  @override
  String homeGuestsNotInvited(int count) {
    return '$count بلا دعوة';
  }

  @override
  String get eventMapUrlBehindPin =>
      'الموقع المحدد على الخريطة يصل بدل هذا الرابط.';

  @override
  String get eventPinHelper => 'يصل رابطه مع الدعوة.';

  @override
  String mapPickerConfirm(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'ثبّتي المكان هنا',
      'other': 'ثبّت المكان هنا',
    });
    return '$_temp0';
  }

  @override
  String mapPickerHint(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'حرّكي الخريطة حتى يقع الدبوس على المكان، أو المسي المكان.',
      'other': 'حرّك الخريطة حتى يقع الدبوس على المكان، أو المس المكان.',
    });
    return '$_temp0';
  }

  @override
  String get mapPickerOffline =>
      'الخريطة تحتاج إلى الإنترنت. يمكنك كتابة العنوان بدلها.';

  @override
  String get mapPickerPin => 'الدبوس على المكان المختار';

  @override
  String mapPickerTitle(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'حدّدي المكان',
      'other': 'حدّد المكان',
    });
    return '$_temp0';
  }

  @override
  String get mapPinLabel => 'الموقع على الخريطة';

  @override
  String mapPinPick(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'حدّدي على الخريطة',
      'other': 'حدّد على الخريطة',
    });
    return '$_temp0';
  }

  @override
  String mapPinRemove(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'احذفي الموقع من الخريطة',
      'other': 'احذف الموقع من الخريطة',
    });
    return '$_temp0';
  }

  @override
  String get mapPinSet => 'محدد على الخريطة';

  @override
  String get providerAddressHint => 'شارع تعز، جوار جامع النور';

  @override
  String get providerAddressLabel => 'مكان المحل';

  @override
  String get providerPinHelper => 'يفتحه العرسان من «افتح الخريطة» في صفحتك.';

  @override
  String budgetItemAnswerFailed(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'لم يُحفظ ردّكِ. أعيدي المحاولة.',
      'other': 'لم يُحفظ ردّك. أعد المحاولة.',
    });
    return '$_temp0';
  }

  @override
  String get budgetItemAnsweredLater =>
      'هذا البند مؤجَّل، وتقترحه الرئيسية مرة أخرى بعد أسبوع.';

  @override
  String get budgetItemAnsweredNotNeeded =>
      'سُجّل أن الخطة لا تحتاج هذا البند، فلا تقترحه الرئيسية.';

  @override
  String get budgetItemLater => 'لاحقًا';

  @override
  String get budgetItemLaterDone => 'ستقترحه الرئيسية مرة أخرى بعد أسبوع.';

  @override
  String get budgetItemNotNeeded => 'لا أحتاجه';

  @override
  String budgetItemNotNeededDone(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'يمكنكِ إرجاعه من هذه الشاشة متى احتجتِه.',
      'other': 'يمكنك إرجاعه من هذه الشاشة متى احتجته.',
    });
    return '$_temp0';
  }

  @override
  String budgetItemQuestion(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'هل تحتاجين هذا البند؟',
      'other': 'هل تحتاج هذا البند؟',
    });
    return '$_temp0';
  }

  @override
  String budgetItemTakeBack(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'أعيديه إلى اقتراحات الرئيسية',
      'other': 'أعِده إلى اقتراحات الرئيسية',
    });
    return '$_temp0';
  }

  @override
  String get budgetItemTakenBack => 'عاد البند إلى اقتراحات الرئيسية.';

  @override
  String get moneyNothingDueByWedding => 'لا شيء عليك حتى العرس';

  @override
  String mahrAdvanceDueLabel(String side) {
    String _temp0 = intl.Intl.selectLogic(side, {
      'receives': 'موعد استلام باقي المقدّم',
      'other': 'موعد تسليم باقي المقدّم',
    });
    return '$_temp0';
  }

  @override
  String mahrAdvanceLeft(String amount) {
    return 'باقي المقدّم $amount';
  }

  @override
  String get mahrDeferredDueLabel => 'موعد المؤخّر';

  @override
  String get mahrDeferredHelper =>
      'ما يُسلَّم بعد العرس. اتركه فارغًا إن لم يكن.';

  @override
  String get mahrDeferredLabel => 'منه مؤخّر';

  @override
  String mahrDeferredNoDay(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'بلا موعد، أو اختاري اليوم',
      'other': 'بلا موعد، أو اختر اليوم',
    });
    return '$_temp0';
  }

  @override
  String get mahrDeferredTooMuch => 'أكثر من الباقي من المهر';

  @override
  String get mahrSavedOnPhone => 'حُفظ على الجوال، ويُرسل حين يعود الاتصال.';

  @override
  String mahrStillWaiting(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'المهر الذي سجّلتِه ما زال ينتظر الاتصال. بعد إرساله يمكن تعديله من المال.',
      'other':
          'المهر الذي سجّلته ما زال ينتظر الاتصال. بعد إرساله يمكن تعديله من المال.',
    });
    return '$_temp0';
  }

  @override
  String moneyAfterWeddingShort(String amount, String day) {
    return 'وبعد العرس يصير النقص $amount في $day';
  }

  @override
  String get moneyAllPayments => 'كل الدفعات';

  @override
  String moneyCashNow(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'معكِ الآن',
      'other': 'معك الآن',
    });
    return '$_temp0';
  }

  @override
  String get moneyColumnAfterWedding => 'بعد العرس';

  @override
  String moneyColumnAgreed(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'اتفقتِ على',
      'other': 'اتفقت على',
    });
    return '$_temp0';
  }

  @override
  String get moneyColumnAgreedPlain => 'المتفق عليه';

  @override
  String get moneyColumnBudget => 'الميزانية';

  @override
  String get moneyColumnEstimates => 'تقديرات باقية';

  @override
  String get moneyColumnFree => 'متاح منها';

  @override
  String get moneyColumnLeftToPay => 'لم يُدفع';

  @override
  String moneyColumnOnOthers(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'على غيركِ',
      'other': 'على غيرك',
    });
    return '$_temp0';
  }

  @override
  String moneyColumnOnOthersOf(String name) {
    return 'على غير $name';
  }

  @override
  String get moneyColumnOver => 'فوق الميزانية';

  @override
  String get moneyColumnPaid => 'دُفع';

  @override
  String moneyColumnPaidBy(String name) {
    return 'دفع $name';
  }

  @override
  String moneyColumnPaidByYou(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'دفعتِ أنتِ',
      'other': 'دفعت أنت',
    });
    return '$_temp0';
  }

  @override
  String get moneyColumnUnpaid => 'لم يُدفع بعد';

  @override
  String moneyDeferredMahrOn(String day) {
    return 'مؤخّر المهر · $day';
  }

  @override
  String moneyDeferredMahrUndated(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'مؤخّر المهر · بلا موعد، حدّدي موعده لنحسبه',
      'other': 'مؤخّر المهر · بلا موعد، حدّد موعده لنحسبه',
    });
    return '$_temp0';
  }

  @override
  String get moneyDuplicateSuspect => 'قد يكون مكررًا';

  @override
  String moneyDuplicateWhere(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'نفس المال أم مال آخر؟ أجيبي في «من أين»',
      'other': 'نفس المال أم مال آخر؟ أجب في «من أين»',
    });
    return '$_temp0';
  }

  @override
  String get moneyEnoughWithPledges => 'يكفي مع الموعود';

  @override
  String moneyEstimatesLeft(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'بقي في تقديراتكِ',
      'other': 'بقي في تقديراتك',
    });
    return '$_temp0';
  }

  @override
  String moneyFirstShort(String amount, String day, String title) {
    return 'أول نقص $amount في $day، عند $title';
  }

  @override
  String moneyFirstShortBeforeWedding(String amount, String title) {
    return 'أول نقص $amount قبل العرس، عند $title';
  }

  @override
  String get moneyHiddenSpoken => 'مخفي';

  @override
  String moneyHideAmounts(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'أخفي',
      'other': 'أخفِ',
    });
    return '$_temp0';
  }

  @override
  String get moneyHideAmountsSpoken => 'إخفاء المبالغ';

  @override
  String get moneyHowCounted => 'كيف حسبناها؟';

  @override
  String moneyIfEstimatesAgreed(String gender, String amount) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'إن اتفقتِ على ما بقي في تقديراتكِ $amount',
      'other': 'إن اتفقت على ما بقي في تقديراتك $amount',
    });
    return '$_temp0';
  }

  @override
  String moneyIfPledgeArrives(String names) {
    return 'إن وصل موعود $names في موعده';
  }

  @override
  String moneyLeftAfterLast(String gender, String amount) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'يبقى معكِ $amount بعد آخر دفعة قبل العرس',
      'other': 'يبقى معك $amount بعد آخر دفعة قبل العرس',
    });
    return '$_temp0';
  }

  @override
  String moneyLoansUnplanned(String amount) {
    return 'منها بلا مواعيد سداد $amount';
  }

  @override
  String moneyNoBudgetRow(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'حدّدي ميزانيتك',
      'other': 'حدّد ميزانيتك',
    });
    return '$_temp0';
  }

  @override
  String get moneyNoBudgetRowSub => 'نقارن بها التكلفة المتوقعة';

  @override
  String moneyNotAgreedYet(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'لم تتفقي عليه بعد',
      'other': 'لم تتفق عليه بعد',
    });
    return '$_temp0';
  }

  @override
  String moneyNothingOnYou(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'لا شيء عليكِ',
      'other': 'لا شيء عليك',
    });
    return '$_temp0';
  }

  @override
  String moneyNothingOnYouNow(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'لا شيء عليكِ الآن',
      'other': 'لا شيء عليك الآن',
    });
    return '$_temp0';
  }

  @override
  String moneyOwedAfterWedding(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'عليكِ بعد العرس',
      'other': 'عليك بعد العرس',
    });
    return '$_temp0';
  }

  @override
  String moneyOwedByWedding(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'عليكِ حتى العرس',
      'other': 'عليك حتى العرس',
    });
    return '$_temp0';
  }

  @override
  String moneyOwedByWeddingOn(String name) {
    return 'على $name حتى العرس';
  }

  @override
  String get moneyPaidAll => 'المدفوع كله';

  @override
  String get moneyPaidAllWithMahr => 'المدفوع كله، مع المهر';

  @override
  String moneyPaidOnCancelled(String amount) {
    return 'منها على اتفاق ملغى $amount';
  }

  @override
  String moneyPaySoon(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'ادفعي قريبًا',
      'other': 'ادفع قريبًا',
    });
    return '$_temp0';
  }

  @override
  String get moneyPaySoonPlain => 'الدفعات القادمة';

  @override
  String moneyPledgeLate(String name) {
    return 'موعود $name تأخر';
  }

  @override
  String moneyPledgeLateSub(String day) {
    return 'كان موعده $day · وصل؟';
  }

  @override
  String get moneyPrepBudget => 'ميزانية التجهيزات';

  @override
  String moneyPrepBudgetEdit(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'عدّليها',
      'other': 'عدّلها',
    });
    return '$_temp0';
  }

  @override
  String moneyPrepOnOthers(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'منها على غيركِ',
      'other': 'منها على غيرك',
    });
    return '$_temp0';
  }

  @override
  String get moneyPrepUnknown => 'تُعرف بعد تحديد المهر';

  @override
  String moneySameMoneyBody(String gender, String amount) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'سجّلتِ أنه أعطاكِ $amount، وأن دفعة بالمبلغ نفسه دُفعت عنكِ في الأيام نفسها.',
      'other':
          'سجّلت أنه أعطاك $amount، وأن دفعة بالمبلغ نفسه دُفعت عنك في الأيام نفسها.',
    });
    return '$_temp0';
  }

  @override
  String moneySameMoneyIfSame(String gender, String amount) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'إن كان نفس المال: يصير معكِ $amount، وتُحسب الدفعة منكِ.',
      'other': 'إن كان نفس المال: يصير معك $amount، وتُحسب الدفعة منك.',
    });
    return '$_temp0';
  }

  @override
  String get moneySameMoneyNo => 'مال آخر';

  @override
  String moneySameMoneyTitle(String name) {
    return '$name: نفس المال أم مال آخر؟';
  }

  @override
  String get moneySameMoneyYes => 'نفس المال';

  @override
  String moneyShortWithEstimates(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'ينقصكِ بالتقديرات',
      'other': 'ينقصك بالتقديرات',
    });
    return '$_temp0';
  }

  @override
  String moneyShortWithPledges(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'ينقصكِ مع الموعود',
      'other': 'ينقصك مع الموعود',
    });
    return '$_temp0';
  }

  @override
  String moneyShowAmounts(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'أظهري',
      'other': 'أظهر',
    });
    return '$_temp0';
  }

  @override
  String get moneyShowAmountsSpoken => 'إظهار المبالغ';

  @override
  String moneyUndatedDue(String title) {
    return '$title: بلا موعد';
  }

  @override
  String get moneyUnknownSpoken => 'غير معروف';

  @override
  String moneyUnrecordedSpend(String gender, String amount) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'سجّلتِ دفعات أكثر مما وصلكِ بـ$amount',
      'other': 'سجّلت دفعات أكثر مما وصلك بـ$amount',
    });
    return '$_temp0';
  }

  @override
  String get moneyVerdictAtBudget => 'بقدر الميزانية';

  @override
  String get moneyVerdictEnough => 'يكفي';

  @override
  String get moneyVerdictIfPledges => 'يكفي إن وصل الموعود';

  @override
  String get moneyVerdictLate => 'متأخر';

  @override
  String moneyVerdictNoSources(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'سجّلي من أين مالكِ لنعرف إن كان يكفي',
      'other': 'سجّل من أين مالك لنعرف إن كان يكفي',
    });
    return '$_temp0';
  }

  @override
  String get moneyVerdictOverBudget => 'فوقها بـ';

  @override
  String moneyVerdictShort(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'ينقصكِ',
      'other': 'ينقصك',
    });
    return '$_temp0';
  }

  @override
  String get moneyVerdictUnderBudget => 'تحت الميزانية بـ';

  @override
  String quickAddExpense(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'مصروف دفعتِه',
      'other': 'مصروف دفعته',
    });
    return '$_temp0';
  }

  @override
  String quickAddExpenseHint(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'دفعتِه كاملًا اليوم، بلا اتفاق ولا مواعيد.',
      'other': 'دفعته كاملًا اليوم، بلا اتفاق ولا مواعيد.',
    });
    return '$_temp0';
  }

  @override
  String quickAddSource(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'مال وصلكِ أو موعود',
      'other': 'مال وصلك أو موعود',
    });
    return '$_temp0';
  }

  @override
  String get quickAddSourceHint => 'مدخرات، أو دعم من الأهل، أو هدية، أو سلفة.';

  @override
  String get ownAddBooking => 'سجّل حجزًا';

  @override
  String get ownAm => 'ص';

  @override
  String get ownBooked => 'محجوز';

  @override
  String get ownBookingCurrencyLocked =>
      'على الحجز دفعات مسجلة، فلا تتغير عملته.';

  @override
  String get ownByPeriodOff => 'اليوم كله فترة واحدة';

  @override
  String get ownByPeriodOn => 'صباحية وليلية، ولكل فترة عددها';

  @override
  String get ownByPeriodSaveFailed => 'لم نتمكن من حفظ اختيارك. أعد المحاولة.';

  @override
  String get ownByPeriodTitle => 'تعمل بفترتين في اليوم';

  @override
  String get ownByYou => 'سجّلته أنت';

  @override
  String get ownCancel => 'ألغِ الحجز';

  @override
  String get ownCancelBody =>
      'يفتح اليوم للعرسان. الدفعات المسجّلة وسنداتها تبقى.';

  @override
  String get ownCancelConfirm => 'نعم، ألغِه';

  @override
  String ownCancelTitle(String name) {
    return 'تلغي حجز $name؟';
  }

  @override
  String get ownCancelledBadge => 'ملغى';

  @override
  String get ownCancelledNote =>
      'ألغيت هذا الحجز. يبقى في سجلك بإيصالاته، ويومه متاح.';

  @override
  String get ownDayHasBooking => 'عندك حجز';

  @override
  String ownDayPeriods(String morning, String evening) {
    return 'الصباح $morning، والمساء $evening';
  }

  @override
  String get ownDeletedPayments => 'دفعات حذفتها';

  @override
  String get ownEdit => 'عدّل';

  @override
  String get ownEditTitle => 'تعديل الحجز';

  @override
  String get ownEmptyDay =>
      'حجزت هذا اليوم خارج التطبيق؟ سجّله هنا ليُقفل للعرسان.';

  @override
  String get ownErrorAmount => 'اكتب المبلغ بالأرقام';

  @override
  String get ownErrorDayClosed =>
      'هذا اليوم مغلق عندك. افتحه من التقويم أولًا.';

  @override
  String get ownErrorDayFull => 'هذا اليوم ممتلئ بحجوزاتك.';

  @override
  String get ownErrorDepositOver => 'العربون أكثر من السعر';

  @override
  String get ownErrorNotActive => 'يتاح هذا حين يكون ملفك نشطًا.';

  @override
  String get ownErrorNumbering => 'بدأ ترقيم سنداتك، فلا يتغير أول رقم.';

  @override
  String get ownErrorOverPrice => 'المستلم صار أكثر من السعر المتفق.';

  @override
  String get ownFieldAddress => 'العنوان';

  @override
  String get ownFieldBusiness => 'اسم النشاط';

  @override
  String get ownFieldBusinessPhone => 'الجوال';

  @override
  String get ownFieldClient => 'اسم العميل';

  @override
  String get ownFieldClientError => 'اكتب اسم العميل';

  @override
  String get ownFieldDeposit => 'العربون المستلم';

  @override
  String get ownFieldDepositDay => 'يوم استلام العربون';

  @override
  String get ownFieldFirstNo => 'أول رقم للسندات';

  @override
  String get ownFieldFirstNoHelper =>
      'إن كان عندك دفتر سندات قديم، ابدأ بعد آخر رقم فيه';

  @override
  String ownFieldFirstNoLocked(String no) {
    return 'بدأ الترقيم، والسند القادم رقم $no';
  }

  @override
  String get ownFieldFooter => 'ملاحظة أسفل السند';

  @override
  String get ownFieldFooterHint => 'مثلًا: العربون لا يُرد بعد 7 أيام من الحجز';

  @override
  String get ownFieldNextDue => 'الدفعة القادمة';

  @override
  String get ownFieldNextDueDate => 'موعدها';

  @override
  String get ownFieldNote => 'ملاحظة';

  @override
  String get ownFieldNoteHint => 'مثلًا: ألبوم إضافي';

  @override
  String get ownFieldOccasion => 'المناسبة';

  @override
  String get ownFieldPeriod => 'الفترة';

  @override
  String get ownFieldPhone => 'جواله';

  @override
  String get ownFieldPhoneHelper => 'لترسل له السند واتساب';

  @override
  String get ownFieldPrice => 'السعر المتفق';

  @override
  String get ownFieldRegistration => 'السجل التجاري، إن وُجد';

  @override
  String get ownFieldTime => 'الساعة، إن اتفقتما عليها';

  @override
  String get ownFormEyebrow => 'حجزك';

  @override
  String get ownFormQuestion => 'من حجز هذا اليوم؟';

  @override
  String get ownFormSupport =>
      'يُقفل اليوم للعرسان بكلمة «محجوز»، واسم عميلك لا يراه غيرك.';

  @override
  String get ownHomeDue => 'دفعات حان موعدها';

  @override
  String ownHomeDueOn(String date) {
    return 'موعدها $date';
  }

  @override
  String ownHomeDueRow(String amount, String when) {
    return '$amount · $when';
  }

  @override
  String ownHomeLate(String date) {
    return 'تأخرت منذ $date';
  }

  @override
  String get ownHomeNext => 'أقرب عرس مؤكد';

  @override
  String get ownHomePerformance => 'أداؤك في آخر 30 يومًا';

  @override
  String ownHomePerformanceLine(int requests, int accepted) {
    String _temp0 = intl.Intl.pluralLogic(
      requests,
      locale: localeName,
      other: '$requests طلب',
      many: '$requests طلبًا',
      few: '$requests طلبات',
      two: 'طلبان',
      one: 'طلب واحد',
      zero: 'لا طلبات',
    );
    String _temp1 = intl.Intl.pluralLogic(
      accepted,
      locale: localeName,
      other: '$accepted عرض مقبول',
      many: '$accepted عرضًا مقبولًا',
      few: '$accepted عروض مقبولة',
      two: 'عرضان مقبولان',
      one: 'عرض واحد مقبول',
      zero: 'لا عرض مقبول بعد',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get ownLedgerCouples => 'ما سجّله العرسان لك';

  @override
  String get ownLedgerEachCurrency => 'كل عملة على حدة، لا تُجمع ولا تُحوَّل.';

  @override
  String get ownLedgerMine => 'حجوزاتك من خارج التطبيق';

  @override
  String ownLedgerNoPrice(String date) {
    return '$date · بلا سعر مسجّل';
  }

  @override
  String get ownLedgerNoneMine => 'لم تسجّل حجزًا من الخارج في هذا الشهر.';

  @override
  String get ownLedgerOwed => 'باقي لك في أشهر أخرى';

  @override
  String ownLedgerOwedRow(String date, String left) {
    return '$date · باقي $left';
  }

  @override
  String ownLedgerSub(String month) {
    return '$month · ما سجّلته أنت وما سجّله العرسان';
  }

  @override
  String get ownLedgerTitle => 'حساباتك';

  @override
  String get ownLoadFailed => 'لم نتمكن من قراءة حجوزاتك.';

  @override
  String get ownLoadOffline => 'لا اتصال الآن، فلم نقرأ حجوزاتك.';

  @override
  String get ownMakeReceipt => 'أنشئ سندًا';

  @override
  String get ownMoveDay => 'غيّر اليوم';

  @override
  String get ownNeedsNet => 'حفظه يحتاج اتصالًا.';

  @override
  String get ownNewTitle => 'حجز جديد';

  @override
  String ownNextDueLine(String amount) {
    return 'الدفعة القادمة $amount';
  }

  @override
  String get ownNoPaymentYet => 'سجّل دفعة أولًا، فالسند يُنشأ لدفعة.';

  @override
  String get ownOccasionEngagement => 'خطوبة';

  @override
  String get ownOccasionMilka => 'ملكة';

  @override
  String get ownOccasionOther => 'مناسبة';

  @override
  String get ownOccasionOtherChip => 'أخرى';

  @override
  String get ownOccasionWedding => 'عرس';

  @override
  String get ownOffline =>
      'لا اتصال الآن. الحفظ يحتاج الإنترنت، فأعد المحاولة حين يعود.';

  @override
  String get ownPaymentAmount => 'المبلغ';

  @override
  String get ownPaymentDay => 'يوم الاستلام';

  @override
  String ownPaymentLeft(String amount) {
    return 'الباقي $amount';
  }

  @override
  String get ownPaymentSave => 'سجّل الدفعة';

  @override
  String ownPaymentTitle(String name) {
    return 'دفعة من $name';
  }

  @override
  String get ownPeriodAfternoon => 'عصرية';

  @override
  String get ownPeriodEvening => 'ليلية';

  @override
  String get ownPeriodMorning => 'صباحية';

  @override
  String get ownPeriodRequired => 'اختر الفترة: صباحية أو ليلية.';

  @override
  String get ownPickDay => 'اختر يومًا';

  @override
  String get ownPickReceipt => 'سند أي دفعة؟';

  @override
  String get ownPm => 'م';

  @override
  String get ownPrice => 'السعر';

  @override
  String get ownReceiptFor => 'عن';

  @override
  String ownReceiptForLine(String occasion, String date) {
    return '$occasion يوم $date';
  }

  @override
  String get ownReceiptFrom => 'استلمنا من';

  @override
  String get ownReceiptLeft => 'الباقي بعد هذا السند';

  @override
  String ownReceiptMessage(
    String no,
    String business,
    String client,
    String amount,
    String words,
    String forLine,
    String left,
    String date,
  ) {
    return 'سند قبض رقم $no\n$business\nاستلمنا من $client مبلغ $amount ($words لا غير)\nعن $forLine\nالباقي بعده: $left\nبتاريخ $date';
  }

  @override
  String ownReceiptNo(String no) {
    return 'رقم $no';
  }

  @override
  String get ownReceiptNoPhone => 'لا جوال للعميل. أضفه من «عدّل» لترسل السند.';

  @override
  String get ownReceiptProfileFailed =>
      'لم نتمكن من قراءة ترويسة إيصالاتك، فلا يُحفظ شيء قبل قراءتها.';

  @override
  String get ownReceiptQuestion => 'ماذا يظهر في رأس سندك؟';

  @override
  String get ownReceiptReceiver => 'المستلم';

  @override
  String get ownReceiptRemovedNote =>
      'حذفت هذه الدفعة. يبقى إيصالها للاطلاع، ورقمه لا يُعطى لغيرها.';

  @override
  String ownReceiptRow(String no, String date) {
    return 'سند $no · $date';
  }

  @override
  String get ownReceiptSend => 'أرسله واتساب';

  @override
  String get ownReceiptSettings => 'بيانات السند';

  @override
  String get ownReceiptSettingsRow => 'اسم نشاطك وجوالك وشروطك أسفل السند';

  @override
  String get ownReceiptSettingsSub => 'تظهر في رأس كل سند ترسله';

  @override
  String get ownReceiptSetup => 'أكمل بيانات السند';

  @override
  String get ownReceiptStamp => 'الختم';

  @override
  String get ownReceiptTitle => 'سند قبض';

  @override
  String ownReceiptWords(String words) {
    return '$words لا غير';
  }

  @override
  String get ownReceived => 'استلمت';

  @override
  String get ownRecordPayment => 'سجّل دفعة';

  @override
  String get ownRemaining => 'باقي';

  @override
  String get ownRemovePayment => 'احذف هذه الدفعة';

  @override
  String ownRemovePaymentBody(String no) {
    return 'تُطرح من «استلمت». ورقم سندها $no لا يُعطى لدفعة أخرى.';
  }

  @override
  String get ownRemovePaymentConfirm => 'احذف الدفعة';

  @override
  String ownRemovePaymentTitle(String amount) {
    return 'تحذف دفعة $amount؟';
  }

  @override
  String get ownRemovedPayment => 'حُذفت الدفعة.';

  @override
  String get ownRetry => 'أعد المحاولة';

  @override
  String get ownSave => 'احفظ الحجز';

  @override
  String get ownSaveFailed => 'لم يُحفظ. أعد المحاولة.';

  @override
  String get ownSaveReceipt => 'احفظ البيانات';

  @override
  String get ownSavedReceipt => 'حُفظت بيانات السند.';

  @override
  String get ownSlotFree => 'متاح';

  @override
  String get ownSlotFull => 'ممتلئ';

  @override
  String ownSlotLeft(int count) {
    return 'باقي $count';
  }

  @override
  String get ownSlotTaken => 'محجوز';

  @override
  String get ownWhatsApp => 'راسله واتساب';

  @override
  String get providerAccountTitle => 'الحساب';

  @override
  String get providerConfirmCancel => 'إلغاء';

  @override
  String providerDeleteBlockedSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'لديك $count حجز مؤكَّد قادم، ألغِها قبل حذف الحساب',
      many: 'لديك $count حجزًا مؤكَّدًا قادمًا، ألغِها قبل حذف الحساب',
      few: 'لديك $count حجوزات مؤكَّدة قادمة، ألغِها قبل حذف الحساب',
      two: 'لديك حجزان مؤكَّدان قادمان، ألغِهما قبل حذف الحساب',
      one: 'لديك حجز مؤكَّد قادم، ألغِه قبل حذف الحساب',
    );
    return '$_temp0';
  }

  @override
  String get providerDeleteRow => 'حذف الحساب';

  @override
  String get providerDeleteSub => 'يُحذف بعد 30 يومًا، ويمكنك التراجع قبلها';

  @override
  String get providerOpenPlanConfirm => 'فتح خطة عرسي';

  @override
  String get providerOpenPlanConfirmBody =>
      'نغلق واجهة المزوّد، ويبقى دخولك إليها بالرقم نفسه.';

  @override
  String get providerOpenPlanConfirmTitle => 'فتح خطة عرسك؟';

  @override
  String get providerOpenPlanRow => 'خطة عرسي';

  @override
  String get providerOpenPlanSub => 'بالحساب نفسه';

  @override
  String get providerSettingsActionFailed =>
      'لم نتمكن من إكمال ذلك. أعد المحاولة.';

  @override
  String get providerSettingsTitle => 'الإعدادات';

  @override
  String get providerSignOutConfirmBody =>
      'ستحتاج إلى الدخول من جديد للوصول إلى حساب المزوّد.';

  @override
  String get providerSignOutConfirmTitle => 'تسجيل الخروج؟';

  @override
  String get providerSignOutRow => 'تسجيل الخروج';

  @override
  String get providerSignOutSub => 'من هذا الجوال';

  @override
  String get providerSwitchCustomers => 'طلبات العملاء ورسائلهم';

  @override
  String providerOfferLineLabel(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'included': 'ما يشمله السعر',
      'excluded': 'ما لا يشمله السعر',
      'extra': 'اسم الإضافة',
      'other': 'تفصيل العرض',
    });
    return '$_temp0';
  }

  @override
  String get providerPriceCurrency => 'عملة السعر';

  @override
  String providerServiceIncludesExample(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'hall': 'مثلًا: تتسع لـ500 ضيف مع الإضاءة والصوت',
      'food': 'مثلًا: ثلاثة أصناف رئيسية مع الحلى',
      'photo': 'مثلًا: 300 صورة معدّلة وفيلم 10 دقائق',
      'decor': 'مثلًا: كوشة كاملة مع ورد الطاولات',
      'music': 'مثلًا: ثلاث ساعات مع المعدات',
      'attire': 'مثلًا: القياس والتعديل حتى يوم العرس',
      'beauty': 'مثلًا: مكياج وتسريحة وبروفة قبلها',
      'qat': 'مثلًا: التوصيل إلى المقيل',
      'perfume': 'مثلًا: مبخرة لكل مجلس',
      'henna': 'مثلًا: نقش اليدين والقدمين',
      'other': 'مثلًا: ما يحصل عليه العميل بهذا السعر',
    });
    return '$_temp0';
  }

  @override
  String providerServiceNameExample(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'hall': 'مثلًا: قاعة الأفراح لليلة كاملة',
      'food': 'مثلًا: وجبة عشاء للضيوف',
      'photo': 'مثلًا: صور وفيديو للزفاف',
      'decor': 'مثلًا: تنسيق الكوشة والورد',
      'music': 'مثلًا: فرقة شعبية للزفة',
      'attire': 'مثلًا: تفصيل فستان الزفاف',
      'beauty': 'مثلًا: مكياج العروس وتسريحتها',
      'qat': 'مثلًا: قات المقيل للضيوف',
      'perfume': 'مثلًا: بخور وعطور العرس',
      'henna': 'مثلًا: نقش الحناء للعروس',
      'other': 'مثلًا: اسم الخدمة كما يعرفه الناس',
    });
    return '$_temp0';
  }

  @override
  String get providersAllPhotos => 'كل الصور';

  @override
  String get providersBack => 'رجوع';

  @override
  String providersBoardEmptyHelp(String wedding, String gender, String venue) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'أضيفي بنود عرسك في المال ($venue، الضيافة، التصوير…) فتظهر هنا، أو ابحثي في «الدليل».',
      'other':
          'أضف بنود عرسك في المال ($venue، الضيافة، التصوير…) فتظهر هنا، أو ابحث في «الدليل».',
    });
    String _temp1 = intl.Intl.selectLogic(gender, {
      'female':
          'أضيفي بنود العرس في المال ($venue، الضيافة، التصوير…) فتظهر هنا، أو ابحثي في «الدليل».',
      'other':
          'أضف بنود العرس في المال ($venue، الضيافة، التصوير…) فتظهر هنا، أو ابحث في «الدليل».',
    });
    String _temp2 = intl.Intl.selectLogic(wedding, {
      'own': '$_temp0',
      'other': '$_temp1',
    });
    return '$_temp2';
  }

  @override
  String providersBoardEmptyHelpReader(String gender, String venue) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'تظهر هنا خدمات العرس حين تُضاف بنودها في المال ($venue، الضيافة، التصوير…)، أو ابحثي في «الدليل».',
      'other':
          'تظهر هنا خدمات العرس حين تُضاف بنودها في المال ($venue، الضيافة، التصوير…)، أو ابحث في «الدليل».',
    });
    return '$_temp0';
  }

  @override
  String providersBoardEmptyTitle(String wedding) {
    String _temp0 = intl.Intl.selectLogic(wedding, {
      'own': 'لا خدمات في خطتك بعد',
      'other': 'لا خدمات في الخطة بعد',
    });
    return '$_temp0';
  }

  @override
  String get providersBoardStages => 'طلب · عرض · طلب حجز · محجوز';

  @override
  String providersBoardTitle(String wedding) {
    String _temp0 = intl.Intl.selectLogic(wedding, {
      'own': 'خدمات عرسك',
      'other': 'خدمات العرس',
    });
    return '$_temp0';
  }

  @override
  String providersBudgetAbove(String wedding) {
    String _temp0 = intl.Intl.selectLogic(wedding, {
      'own': 'أعلى من بندك',
      'other': 'أعلى من بند العرس',
    });
    return '$_temp0';
  }

  @override
  String get providersBudgetClear => 'إلغاء تصفية البند';

  @override
  String providersBudgetLine(String item) {
    return 'حسب بند $item';
  }

  @override
  String providersBudgetLineAmount(String item, String amount) {
    return 'حسب بند $item: $amount';
  }

  @override
  String providersBudgetWithin(String wedding) {
    String _temp0 = intl.Intl.selectLogic(wedding, {
      'own': 'ضمن بندك',
      'other': 'ضمن بند العرس',
    });
    return '$_temp0';
  }

  @override
  String providersCall(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'اتصلي',
      'other': 'اتصل',
    });
    return '$_temp0';
  }

  @override
  String get providersCallFailed => 'لم نتمكن من الاتصال من هذا الجوال.';

  @override
  String get providersChipAll => 'الكل';

  @override
  String providersChipWithCount(String name, int count) {
    return '$name ($count)';
  }

  @override
  String providersChooseNote(String wedding, String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'حين تختارين، تطلبين منهم حجز يوم عرسك، وحين تطلبين الحجز يدخل السعر في المال.',
      'other':
          'حين تختار، تطلب منهم حجز يوم عرسك، وحين تطلب الحجز يدخل السعر في المال.',
    });
    String _temp1 = intl.Intl.selectLogic(gender, {
      'female':
          'حين تختارين، تطلبين منهم حجز يوم العرس، وحين تطلبين الحجز يدخل السعر في المال.',
      'other':
          'حين تختار، تطلب منهم حجز يوم العرس، وحين تطلب الحجز يدخل السعر في المال.',
    });
    String _temp2 = intl.Intl.selectLogic(wedding, {
      'own': '$_temp0',
      'other': '$_temp1',
    });
    return '$_temp2';
  }

  @override
  String providersChosenAskDay(String wedding, String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'بقي أن تطلبي منهم حجز يوم عرسك',
      'other': 'بقي أن تطلب منهم حجز يوم عرسك',
    });
    String _temp1 = intl.Intl.selectLogic(gender, {
      'female': 'بقي أن تطلبي منهم حجز يوم العرس',
      'other': 'بقي أن تطلب منهم حجز يوم العرس',
    });
    String _temp2 = intl.Intl.selectLogic(wedding, {
      'own': '$_temp0',
      'other': '$_temp1',
    });
    return '$_temp2';
  }

  @override
  String providersCompare(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'قارني بين الاثنين',
      'other': 'قارن بين الاثنين',
    });
    return '$_temp0';
  }

  @override
  String get providersComparePick => 'اختيار للمقارنة';

  @override
  String get providersCompareSameKind =>
      'تكون المقارنة بين اثنين من القسم نفسه.';

  @override
  String providersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مزوّد',
      many: '$count مزوّدًا',
      few: '$count مزوّدين',
      two: 'مزوّدان',
      one: 'مزوّد واحد',
      zero: 'لا مزوّدين',
    );
    return '$_temp0';
  }

  @override
  String providersCountInCity(String count, String city) {
    return '$count في $city';
  }

  @override
  String providersDayClosed(String wedding) {
    String _temp0 = intl.Intl.selectLogic(wedding, {
      'own': 'مغلق يوم عرسك',
      'other': 'مغلق يوم العرس',
    });
    return '$_temp0';
  }

  @override
  String providersDayClosedReason(String wedding) {
    String _temp0 = intl.Intl.selectLogic(wedding, {
      'own': 'أغلق يوم عرسك في تقويمه، فلا يستقبل طلبًا لهذا اليوم.',
      'other': 'أغلق يوم العرس في تقويمه، فلا يستقبل طلبًا لهذا اليوم.',
    });
    return '$_temp0';
  }

  @override
  String providersDayFull(String wedding) {
    String _temp0 = intl.Intl.selectLogic(wedding, {
      'own': 'محجوز يوم عرسك',
      'other': 'محجوز يوم العرس',
    });
    return '$_temp0';
  }

  @override
  String providersDayFullReason(String wedding) {
    String _temp0 = intl.Intl.selectLogic(wedding, {
      'own': 'امتلأ يوم عرسك بحجوزاته في أعرست، فلا يستقبل طلبًا لهذا اليوم.',
      'other':
          'امتلأ يوم العرس بحجوزاته في أعرست، فلا يستقبل طلبًا لهذا اليوم.',
    });
    return '$_temp0';
  }

  @override
  String providersDayUnknown(String wedding, String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'لا نعرف تقويمه ليوم عرسك، اسأليه في الطلب',
      'other': 'لا نعرف تقويمه ليوم عرسك، اسأله في الطلب',
    });
    String _temp1 = intl.Intl.selectLogic(gender, {
      'female': 'لا نعرف تقويمه ليوم العرس، اسأليه في الطلب',
      'other': 'لا نعرف تقويمه ليوم العرس، اسأله في الطلب',
    });
    String _temp2 = intl.Intl.selectLogic(wedding, {
      'own': '$_temp0',
      'other': '$_temp1',
    });
    return '$_temp2';
  }

  @override
  String providersDayUnknownCall(String wedding, String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'لا نعرف تقويمه ليوم عرسك، اسأليه حين تتصلين به',
      'other': 'لا نعرف تقويمه ليوم عرسك، اسأله حين تتصل به',
    });
    String _temp1 = intl.Intl.selectLogic(gender, {
      'female': 'لا نعرف تقويمه ليوم العرس، اسأليه حين تتصلين به',
      'other': 'لا نعرف تقويمه ليوم العرس، اسأله حين تتصل به',
    });
    String _temp2 = intl.Intl.selectLogic(wedding, {
      'own': '$_temp0',
      'other': '$_temp1',
    });
    return '$_temp2';
  }

  @override
  String providersDayYours(String wedding) {
    String _temp0 = intl.Intl.selectLogic(wedding, {
      'own': 'محجوز لك يوم عرسك',
      'other': 'محجوز للخطة يوم العرس',
    });
    return '$_temp0';
  }

  @override
  String get providersDetailsErrorTitle => 'لم تصل صفحة المزوّد';

  @override
  String get providersDetailsMissingBody => 'ربما حُذف ملفه من الدليل.';

  @override
  String get providersDetailsMissingTitle => 'لم نجد هذا المزوّد';

  @override
  String get providersDetailsStale =>
      'لم تتحدّث الصفحة كاملة، فهذه آخر نسخة منها.';

  @override
  String get providersEmptyDirectoryBody =>
      'يظهر المزوّدون هنا بعد أن يسجّلوا ويعتمدهم فريق أعرست.';

  @override
  String get providersEmptyDirectoryTitle => 'لا مزوّدين في الدليل بعد';

  @override
  String get providersFavoriteAdd => 'إضافة إلى المفضلة';

  @override
  String get providersFavoriteFailed => 'لم تُحفظ المفضلة، فالاتصال لم يصل.';

  @override
  String providersFavoriteNeedsAccount(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'تُحفظ المفضلة في حسابك. سجّلي الدخول لتحفظي المزوّد.',
      'other': 'تُحفظ المفضلة في حسابك. سجّل الدخول لتحفظ المزوّد.',
    });
    return '$_temp0';
  }

  @override
  String get providersFavoriteRemove => 'إزالة من المفضلة';

  @override
  String get providersFavoritesBrowse => 'تصفّح الدليل';

  @override
  String providersFavoritesEmptyBody(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'احفظي المزوّد بالقلب ليظهر هنا، وقارني بينه وبين غيره.',
      'other': 'احفظ المزوّد بالقلب ليظهر هنا، وقارن بينه وبين غيره.',
    });
    return '$_temp0';
  }

  @override
  String get providersFavoritesEmptyTitle => 'لا مزوّدين في المفضلة بعد';

  @override
  String get providersFavoritesErrorTitle => 'لم تصل المفضلة';

  @override
  String get providersFavoritesStale =>
      'لم تتحدّث المفضلة، فقد تكون علامات القلب قديمة.';

  @override
  String get providersFeatured => 'مميز';

  @override
  String get providersFeaturedSpoken => 'مميز: لماذا يظهر أولًا؟';

  @override
  String get providersFeaturedWhy =>
      'دفع هذا المزوّد ليظهر أولًا. ليس ترشيحًا من أعرست.';

  @override
  String get providersFilterAllCities => 'كل المدن';

  @override
  String providersFilterButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'التصفية ($count)',
      zero: 'التصفية',
    );
    return '$_temp0';
  }

  @override
  String get providersFilterCity => 'المدينة';

  @override
  String get providersFilterClear => 'مسح التصفية';

  @override
  String get providersFilterCounting => 'نحسب…';

  @override
  String providersFilterHideBusy(String wedding) {
    String _temp0 = intl.Intl.selectLogic(wedding, {
      'own': 'إخفاء المحجوزين يوم عرسك',
      'other': 'إخفاء المحجوزين يوم العرس',
    });
    return '$_temp0';
  }

  @override
  String providersFilterHideBusyHelp(String wedding) {
    String _temp0 = intl.Intl.selectLogic(wedding, {
      'own':
          'نخفي من أغلق يوم عرسك أو امتلأ بحجوزات أعرست. ومن يبقى قد يكون محجوزًا خارج أعرست.',
      'other':
          'نخفي من أغلق يوم العرس أو امتلأ بحجوزات أعرست. ومن يبقى قد يكون محجوزًا خارج أعرست.',
    });
    return '$_temp0';
  }

  @override
  String providersFilterMissBody(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'جرّبي مدينة أو قسمًا آخر، أو امسحي التصفية.',
      'other': 'جرّب مدينة أو قسمًا آخر، أو امسح التصفية.',
    });
    return '$_temp0';
  }

  @override
  String get providersFilterMissTitle => 'لا مزوّدين بهذه التصفية';

  @override
  String providersFilterShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'عرض $count مزوّد',
      many: 'عرض $count مزوّدًا',
      few: 'عرض $count مزوّدين',
      two: 'عرض المزوّدَين',
      one: 'عرض مزوّد واحد',
      zero: 'لا مزوّدين بهذه التصفية',
    );
    return '$_temp0';
  }

  @override
  String get providersFilterTitle => 'التصفية';

  @override
  String providersFirstHalls(String wedding, String plan) {
    String _temp0 = intl.Intl.selectLogic(plan, {
      'bride': 'صالات لعرسك',
      'other': 'قاعات لعرسك',
    });
    String _temp1 = intl.Intl.selectLogic(plan, {
      'bride': 'صالات للعرس',
      'other': 'قاعات للعرس',
    });
    String _temp2 = intl.Intl.selectLogic(wedding, {
      'own': '$_temp0',
      'other': '$_temp1',
    });
    return '$_temp2';
  }

  @override
  String providersFirstHallsAll(String plan) {
    String _temp0 = intl.Intl.selectLogic(plan, {
      'bride': 'كل الصالات في الدليل',
      'other': 'كل القاعات في الدليل',
    });
    return '$_temp0';
  }

  @override
  String providersFirstHallsCity(String city) {
    return 'في $city';
  }

  @override
  String providersFollowRequest(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'تابعي طلبك',
      'other': 'تابع طلبك',
    });
    return '$_temp0';
  }

  @override
  String get providersGotIt => 'فهمت';

  @override
  String providersGuestNote(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'تصفّحي الآن، واطلبي العروض بعد حفظ خطتك برقم جوالك.',
      'other': 'تصفّح الآن، واطلب العروض بعد حفظ خطتك برقم جوالك.',
    });
    return '$_temp0';
  }

  @override
  String get providersHeaderBookings => 'الحجوزات';

  @override
  String providersHeaderBrowse(String wedding, String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'ابحثي عن مزوّدي عرسك',
      'other': 'ابحث عن مزوّدي عرسك',
    });
    String _temp1 = intl.Intl.selectLogic(gender, {
      'female': 'ابحثي عن مزوّدي العرس',
      'other': 'ابحث عن مزوّدي العرس',
    });
    String _temp2 = intl.Intl.selectLogic(wedding, {
      'own': '$_temp0',
      'other': '$_temp1',
    });
    return '$_temp2';
  }

  @override
  String get providersHeaderLoading => 'لحظة…';

  @override
  String providersHeaderNothingAsked(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'لم تطلبي من أحد بعد',
      'other': 'لم تطلب من أحد بعد',
    });
    return '$_temp0';
  }

  @override
  String providersKindAndCity(String kind, String city) {
    return '$kind · $city';
  }

  @override
  String get providersLinkFailed => 'لم نتمكن من فتح الرابط.';

  @override
  String get providersListSeparator => '، ';

  @override
  String providersLoadErrorBody(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'تحقّقي من الاتصال ثم أعيدي المحاولة.',
      'other': 'تحقّق من الاتصال ثم أعد المحاولة.',
    });
    return '$_temp0';
  }

  @override
  String get providersLoadErrorTitle => 'لم يصل الدليل';

  @override
  String get providersLoadMore => 'عرض المزيد';

  @override
  String get providersLoadMoreFailed => 'لم تصل بقية القائمة.';

  @override
  String providersLocationBody(String wedding, String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'أكملي مكان العرس لنعرض مزوّدي مدينتك.',
      'other': 'أكمل مكان العرس لنعرض مزوّدي مدينتك.',
    });
    String _temp1 = intl.Intl.selectLogic(gender, {
      'female': 'أكملي مكان العرس لنعرض مزوّدي مدينة العرس.',
      'other': 'أكمل مكان العرس لنعرض مزوّدي مدينة العرس.',
    });
    String _temp2 = intl.Intl.selectLogic(wedding, {
      'own': '$_temp0',
      'other': '$_temp1',
    });
    return '$_temp2';
  }

  @override
  String providersLocationTitle(String wedding) {
    String _temp0 = intl.Intl.selectLogic(wedding, {
      'own': 'أين عرسك؟',
      'other': 'أين العرس؟',
    });
    return '$_temp0';
  }

  @override
  String get providersMapFailed => 'لم نتمكن من فتح الخريطة على هذا الجوال.';

  @override
  String get providersNew => 'جديد';

  @override
  String get providersNoReviews => 'لا تقييمات بعد';

  @override
  String providersOpenBooking(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'افتحي الحجز',
      'other': 'افتح الحجز',
    });
    return '$_temp0';
  }

  @override
  String providersOpenDetails(String name) {
    return 'صفحة $name';
  }

  @override
  String providersOpenInRequests(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'افتحيه في طلباتي',
      'other': 'افتحه في طلباتي',
    });
    return '$_temp0';
  }

  @override
  String providersOpenMap(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'افتحي الخريطة',
      'other': 'افتح الخريطة',
    });
    return '$_temp0';
  }

  @override
  String providersOpenOffer(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'افتحي العرض',
      'other': 'افتح العرض',
    });
    return '$_temp0';
  }

  @override
  String providersOpenPhotos(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'افتحي الصور',
      'other': 'افتح الصور',
    });
    return '$_temp0';
  }

  @override
  String get providersOtherPlanOffer =>
      'هذا العرض لخطة أخرى غير المفتوحة الآن.';

  @override
  String providersPhotoCounter(int index, int total) {
    return '$index من $total';
  }

  @override
  String providersPriceFrom(String amount) {
    return 'من $amount';
  }

  @override
  String get providersPriceOnRequest => 'السعر عند الطلب';

  @override
  String providersPriceWithinItem(String wedding, String price) {
    String _temp0 = intl.Intl.selectLogic(wedding, {
      'own': '$price · ضمن بندك',
      'other': '$price · ضمن بند العرس',
    });
    return '$_temp0';
  }

  @override
  String providersRatingSpoken(String average, String count) {
    return 'التقييم $average من 5، $count';
  }

  @override
  String providersReplyFrom(String name) {
    return 'ردّ $name';
  }

  @override
  String get providersReportReview => 'الإبلاغ عن التقييم';

  @override
  String providersRequestAgain(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'اطلبي عرضًا جديدًا',
      'other': 'اطلب عرضًا جديدًا',
    });
    return '$_temp0';
  }

  @override
  String providersRequestQuote(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'اطلبي عرض سعر',
      'other': 'اطلب عرض سعر',
    });
    return '$_temp0';
  }

  @override
  String providersRespondsDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'يردّ عادة خلال $days يوم',
      many: 'يردّ عادة خلال $days يومًا',
      few: 'يردّ عادة خلال $days أيام',
      two: 'يردّ عادة خلال يومين',
      one: 'يردّ عادة خلال يوم',
    );
    return '$_temp0';
  }

  @override
  String providersRespondsHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: 'يردّ عادة خلال $hours ساعة',
      many: 'يردّ عادة خلال $hours ساعة',
      few: 'يردّ عادة خلال $hours ساعات',
      two: 'يردّ عادة خلال ساعتين',
      one: 'يردّ عادة خلال ساعة',
    );
    return '$_temp0';
  }

  @override
  String providersRespondsShare(int percent) {
    return 'يردّ على $percent% من الطلبات';
  }

  @override
  String providersRetry(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'أعيدي المحاولة',
      'other': 'أعد المحاولة',
    });
    return '$_temp0';
  }

  @override
  String providersReviewCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count تقييم',
      many: '$count تقييمًا',
      few: '$count تقييمات',
      two: 'تقييمان',
      one: 'تقييم واحد',
      zero: 'لا تقييمات',
    );
    return '$_temp0';
  }

  @override
  String providersReviewNeedsAccount(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'ادخلي حسابك أولًا لتبلّغي عن التقييم.',
      'other': 'ادخل حسابك أولًا لتبلّغ عن التقييم.',
    });
    return '$_temp0';
  }

  @override
  String get providersReviewerFallback => 'من أعرست';

  @override
  String providersReviewsAll(int count) {
    return 'كل التقييمات ($count)';
  }

  @override
  String get providersReviewsMore => 'المزيد من التقييمات';

  @override
  String get providersSavedCopy => 'نسخة محفوظة';

  @override
  String get providersSavedCopyNote =>
      'لم يصل الدليل، فهذه آخر نسخة في جوالك، بلا ترتيب ولا إخفاء. سنحدّثها حين يعود الاتصال.';

  @override
  String get providersSearchClear => 'مسح البحث';

  @override
  String providersSearchHint(String plan) {
    String _temp0 = intl.Intl.selectLogic(plan, {
      'bride': 'صالة، كوافيرة، اسم مزوّد…',
      'other': 'قاعة، مصوّر، اسم مزوّد…',
    });
    return '$_temp0';
  }

  @override
  String providersSearchInCategory(String name) {
    return 'البحث في قسم $name';
  }

  @override
  String providersSearchMissBody(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'تأكدي من الاسم، أو ابحثي في قسم.',
      'other': 'تأكد من الاسم، أو ابحث في قسم.',
    });
    return '$_temp0';
  }

  @override
  String providersSearchMissTitle(String query) {
    return 'لم نجد «$query»';
  }

  @override
  String get providersSectionAbout => 'عن المزوّد';

  @override
  String get providersSectionLinks => 'روابط أعماله';

  @override
  String get providersSectionLocation => 'الموقع';

  @override
  String get providersSectionPackages => 'الباقات';

  @override
  String get providersSectionReviews => 'التقييمات';

  @override
  String get providersSectionServices => 'الخدمات';

  @override
  String get providersShelfAll => 'عرض الكل';

  @override
  String get providersSortBest => 'الأنسب';

  @override
  String providersSortButtonLabel(String sort) {
    return 'الترتيب: $sort';
  }

  @override
  String get providersSortHow => 'كيف نرتّب؟';

  @override
  String get providersSortHowBest1 =>
      'الموثّقون أولًا: راجع فريق أعرست وثائقهم.';

  @override
  String get providersSortHowBest2 =>
      'ثم المميزون، وعلى بطاقتهم «مميز» لأنهم دفعوا ليظهروا أولًا.';

  @override
  String get providersSortHowBest3 =>
      'ثم الأجود: تقييماتهم وعددها، وصور أعمالهم وأسعارهم المنشورة، وسرعة ردّهم.';

  @override
  String get providersSortHowPrice =>
      '«الأقل سعرًا»: بأقل سعر في القسم المختار، ومن لم ينشر سعرًا يأتي بعدهم.';

  @override
  String get providersSortHowRating =>
      '«الأعلى تقييمًا»: من لا تقييم له يأتي بعد كل من له تقييم.';

  @override
  String get providersSortPrice => 'الأقل سعرًا';

  @override
  String get providersSortPriceNeedsCategory =>
      'يظهر بعد اختيار قسم، فالأسعار تُقارن داخل القسم الواحد.';

  @override
  String get providersSortRating => 'الأعلى تقييمًا';

  @override
  String get providersSortTitle => 'الترتيب';

  @override
  String providersStarsSpoken(int stars) {
    return '$stars من 5';
  }

  @override
  String get providersTabChats => 'المحادثات';

  @override
  String providersTabChatsUnread(int count) {
    return 'المحادثات $count';
  }

  @override
  String get providersTabDirectory => 'الدليل';

  @override
  String get providersTabFavorites => 'المفضلة';

  @override
  String get providersTabRequests => 'طلباتي';

  @override
  String get providersTitle => 'المزوّدون';

  @override
  String providersUnclaimedFooter(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'لم يستلم صاحبه ملفه بعد، فتواصلي معه مباشرة.',
      'other': 'لم يستلم صاحبه ملفه بعد، فتواصل معه مباشرة.',
    });
    return '$_temp0';
  }

  @override
  String get providersUnclaimedLine => 'لا يستقبل طلبات بعد';

  @override
  String providersVenueItem(String plan) {
    String _temp0 = intl.Intl.selectLogic(plan, {
      'bride': 'الصالة',
      'other': 'القاعة',
    });
    return '$_temp0';
  }

  @override
  String providersVenueKind(String plan) {
    String _temp0 = intl.Intl.selectLogic(plan, {
      'bride': 'صالة',
      'other': 'قاعة',
    });
    return '$_temp0';
  }

  @override
  String get providersVerified => 'موثّق';

  @override
  String get providersWhatsApp => 'واتساب';

  @override
  String get providersWhatsAppFailed =>
      'لم نتمكن من فتح واتساب على هذا الجوال.';

  @override
  String providersWomenAlbum(int count) {
    return 'ألبوم النساء ($count)';
  }

  @override
  String get noticeGone => 'لم يعد هذا متاحًا';

  @override
  String noticeUnreachable(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'لا اتصال بالشبكة، حاولي فتحه بعد قليل.',
      'other': 'لا اتصال بالشبكة، حاول فتحه بعد قليل.',
    });
    return '$_temp0';
  }

  @override
  String pushPermissionAllow(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'اسمحي بالإشعارات',
      'other': 'اسمح بالإشعارات',
    });
    return '$_temp0';
  }

  @override
  String get pushPermissionLater => 'لاحقًا';

  @override
  String get pushPermissionParticipantBody =>
      'تصلك المهام المسندة إليك وتذكيراتها حتى لو كان التطبيق مغلقًا.';

  @override
  String get pushPermissionParticipantTitle => 'نخبرك بما يخصّك';

  @override
  String get pushPermissionPlanBody =>
      'تصلك مواعيد الدفعات والمهام وردود المزوّدين حتى لو كان التطبيق مغلقًا.';

  @override
  String get pushPermissionPlanTitle => 'نذكّرك بمواعيدك';

  @override
  String get pushPermissionProviderBody =>
      'يصلك قرار مراجعة طلبك والطلبات الجديدة من العرسان حتى لو كان التطبيق مغلقًا.';

  @override
  String get pushPermissionProviderTitle => 'نخبرك بكل جديد';

  @override
  String coverageAlways(String parts) {
    return 'تصلك دائمًا: $parts.';
  }

  @override
  String get coverageAppNews => 'أخبار أعرست';

  @override
  String get coverageBookingNews => 'تغيّر الحجز أو إلغاءه';

  @override
  String get coverageBookingReminder => 'الحجوزات المؤكَّدة';

  @override
  String get coverageBudget => 'تجاوز الميزانية في بند';

  @override
  String get coverageChats => 'المحادثات';

  @override
  String get coverageCountdown => 'العدّ إلى العرس';

  @override
  String get coverageCustomerBookings => 'تغيّر الحجوزات أو إلغاءها';

  @override
  String get coverageCustomerChats => 'رسائل العملاء';

  @override
  String get coverageCustomerRequests => 'طلبات العرض والحجز';

  @override
  String get coverageFeatured => 'تغيّر ظهورك المميّز';

  @override
  String coverageGuestReplies(String plan) {
    String _temp0 = intl.Intl.selectLogic(plan, {
      'bride': 'ملخص ردود الضيفات',
      'other': 'ملخص ردود الضيوف',
    });
    return '$_temp0';
  }

  @override
  String coverageIncludes(String parts) {
    return 'يشمل $parts.';
  }

  @override
  String get coverageInvitations => 'الدعوات';

  @override
  String get coverageLoans => 'سداد السُّلف';

  @override
  String get coverageMemberAccess => 'تغيّر صلاحياتك في الخطة';

  @override
  String coverageNext(String first, String next) {
    return '$first، و$next';
  }

  @override
  String get coverageOfferAnswers => 'قبول عروضك أو رفضها';

  @override
  String get coverageOffers => 'عروض المزوّدين وردودهم';

  @override
  String coveragePair(String first, String second) {
    return '$first و$second';
  }

  @override
  String get coveragePayments => 'مواعيد الدفعات';

  @override
  String get coveragePlanStatus => 'توقّف الخطة أو عودتها';

  @override
  String get coveragePromised => 'المال الموعود';

  @override
  String get coverageReviewReply => 'الردّ على تقييمك';

  @override
  String get coverageReviews => 'التقييمات الجديدة';

  @override
  String get coverageSignInMethods => 'ربط طريقة دخول بحسابك أو فكّها';

  @override
  String get coverageTaskAssigned => 'إسناد مهمة إليك';

  @override
  String get coverageTaskReminders => 'تذكيرات المهام';

  @override
  String get coverageTeamDecisions => 'قرارات الفريق على ملفك وصورك';

  @override
  String get coverageYourCustomers => 'طلبات عملائك ورسائلهم';

  @override
  String nightHoldAllLine(String start, String end) {
    return 'بين $start و$end نؤجّل إشعارات الجوال إلى $end.';
  }

  @override
  String nightHoldLine(String start, String end) {
    return 'بين $start و$end نؤجّل إشعارات الجوال إلى $end، إلا الرسائل وطلبات الحجز.';
  }

  @override
  String nightWeddingDaysLine(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other:
          'وفي آخر $days يوم قبل العرس ويوم العرس يصلك ما يغيّر عرسك في أي وقت.',
      many:
          'وفي آخر $days يومًا قبل العرس ويوم العرس يصلك ما يغيّر عرسك في أي وقت.',
      few:
          'وفي آخر $days أيام قبل العرس ويوم العرس يصلك ما يغيّر عرسك في أي وقت.',
    );
    return '$_temp0';
  }

  @override
  String get nightWeddingWeekLine =>
      'وفي آخر أسبوع قبل العرس ويوم العرس يصلك ما يغيّر عرسك في أي وقت.';

  @override
  String get notificationSettingsTitle => 'إعدادات الإشعارات';

  @override
  String get phoneChannelMessages => 'الرسائل';

  @override
  String get phoneChannelMoney => 'المال';

  @override
  String phoneChannelPair(String first, String second) {
    return '$first و$second';
  }

  @override
  String get phoneChannelTasks => 'المهام والتذكيرات';

  @override
  String phoneOpenChannel(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'افتحي إعداداتها',
      'other': 'افتح إعداداتها',
    });
    return '$_temp0';
  }

  @override
  String phoneOpenSettings(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'افتحي إعدادات الجوال',
      'other': 'افتح إعدادات الجوال',
    });
    return '$_temp0';
  }

  @override
  String get phoneSectionTitle => 'هذا الجوال';

  @override
  String phoneSettingsByHand(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'لم تُفتح الإعدادات. افتحيها بنفسك: الإعدادات، ثم التطبيقات، ثم أعرست، ثم الإشعارات.',
      'other':
          'لم تُفتح الإعدادات. افتحها بنفسك: الإعدادات، ثم التطبيقات، ثم أعرست، ثم الإشعارات.',
    });
    return '$_temp0';
  }

  @override
  String phoneStateChannelsOff(String channels) {
    return 'إشعارات $channels متوقفة في الجوال';
  }

  @override
  String get phoneStateNotAsked => 'إشعارات الجوال غير مفعّلة';

  @override
  String get phoneStateNotLinked => 'لم يكتمل ربط هذا الجوال، وسنعيد المحاولة';

  @override
  String get phoneStateOff => 'إشعارات الجوال متوقفة من إعدادات الجوال';

  @override
  String get phoneStateOn => 'إشعارات الجوال تعمل';

  @override
  String get phoneStateUnavailable =>
      'هذا الجوال لا يستقبل إشعارات خارج التطبيق';

  @override
  String get phoneTurnedOn => 'فُعّلت إشعارات الجوال.';

  @override
  String get preferencesTitle => 'ما يصلك منّا';

  @override
  String get preferencesWhere => 'داخل التطبيق وعلى الجوال';

  @override
  String get settingsLoadFailed => 'لم نتمكن من تحميل اختياراتك.';

  @override
  String get settingsOfflineLine =>
      'آخر نسخة محفوظة، وتغييراتك تُرسل عند الاتصال';

  @override
  String settingsRetry(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'أعيدي المحاولة',
      'other': 'أعد المحاولة',
    });
    return '$_temp0';
  }

  @override
  String settingsSaveFailed(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'لم يُحفظ التغيير، فأعدنا المفتاح كما كان. أعيدي المحاولة.',
      'other': 'لم يُحفظ التغيير، فأعدنا المفتاح كما كان. أعد المحاولة.',
    });
    return '$_temp0';
  }

  @override
  String get settingsSignInBody => 'ترتبط الإشعارات بحسابك لنحفظ اختياراتك.';

  @override
  String settingsSignInTitle(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'سجّلي الدخول لإدارة الإعدادات',
      'other': 'سجّل الدخول لإدارة الإعدادات',
    });
    return '$_temp0';
  }

  @override
  String get switchBookingReminders => 'تذكير بموعد الحجز';

  @override
  String get switchMoney => 'المال';

  @override
  String get switchOffLine =>
      'لا يصلك شيء من هذا، لا داخل التطبيق ولا على الجوال.';

  @override
  String get switchProviders => 'المزوّدون والحجوزات';

  @override
  String get switchTasks => 'المهام';

  @override
  String get taskMessageAsk => 'اسألني كل مرة';

  @override
  String taskMessageBody(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'نجهّز له رسالة فيها المهمة وموعدها، تُرسل من جوالك أنتِ.',
      'other': 'نجهّز له رسالة فيها المهمة وموعدها، تُرسل من جوالك أنت.',
    });
    return '$_temp0';
  }

  @override
  String get taskMessageOff => 'بلا رسالة';

  @override
  String taskMessageTitle(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'حين تسندين مهمة إلى أحد',
      'other': 'حين تسند مهمة إلى أحد',
    });
    return '$_temp0';
  }

  @override
  String get taskMessageWhatsApp => 'فتح واتساب مباشرة';

  @override
  String timingBefore(String owner, String when) {
    String _temp0 = intl.Intl.selectLogic(owner, {
      'masculine': 'قبل موعده $when',
      'other': 'قبل موعدها $when',
    });
    return '$_temp0';
  }

  @override
  String timingClauses(String first, String second) {
    return '$first، $second';
  }

  @override
  String timingDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'بـ$days يوم',
      many: 'بـ$days يومًا',
      few: 'بـ$days أيام',
      two: 'بيومين',
      one: 'بيوم',
    );
    return '$_temp0';
  }

  @override
  String get timingMonth => 'بشهر';

  @override
  String timingOnTheDay(String owner) {
    String _temp0 = intl.Intl.selectLogic(owner, {
      'masculine': 'وفي يومه',
      'other': 'وفي يومها',
    });
    return '$_temp0';
  }

  @override
  String timingOnlyOnTheDay(String owner) {
    String _temp0 = intl.Intl.selectLogic(owner, {
      'masculine': 'في يومه',
      'other': 'في يومها',
    });
    return '$_temp0';
  }

  @override
  String get timingOverdueOnce => 'ومرة إن تأخرت';

  @override
  String timingOwnDay(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'أو في يوم التذكير الذي تحددينه',
      'other': 'أو في يوم التذكير الذي تحدده',
    });
    return '$_temp0';
  }

  @override
  String timingOwnTime(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'وفي الوقت الذي تختارينه لها، وإن كان ليلًا وصل جوالك صباحًا',
      'other': 'وفي الوقت الذي تختاره لها، وإن كان ليلًا وصل جوالك صباحًا',
    });
    return '$_temp0';
  }

  @override
  String timingPair(String first, String second) {
    return '$first و$second';
  }

  @override
  String timingPromised(String when) {
    return 'والمال الموعود $when';
  }

  @override
  String get timingTwoWeeks => 'بأسبوعين';

  @override
  String get timingWeek => 'بأسبوع';

  @override
  String get accountConfirmByEmail => 'رمز إلى بريدك';

  @override
  String accountConfirmHelp(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'اختاري طريقة من طرق حسابك لنتأكد أنه لك، ثم نكمل ما بدأتِه.',
      'other': 'اختر طريقة من طرق حسابك لنتأكد أنه لك، ثم نكمل ما بدأته.',
    });
    return '$_temp0';
  }

  @override
  String accountConfirmMismatch(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'هذا ليس الحساب المربوط بحسابك في أعرست. اختاري الحساب نفسه، أو طريقة أخرى.',
      'other':
          'هذا ليس الحساب المربوط بحسابك في أعرست. اختر الحساب نفسه، أو طريقة أخرى.',
    });
    return '$_temp0';
  }

  @override
  String get accountConfirmNeeded =>
      'لحماية حسابك، نتأكد أولًا أنه حسابك قبل تغيير طرق الدخول.';

  @override
  String accountConfirmNoWay(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'لا تعمل على هذا الجهاز أي طريقة مربوطة بحسابك. أكملي من جهاز تعمل عليه.',
      'other':
          'لا تعمل على هذا الجهاز أي طريقة مربوطة بحسابك. أكمل من جهاز تعمل عليه.',
    });
    return '$_temp0';
  }

  @override
  String get accountConfirmTitle => 'تأكيد الحساب';

  @override
  String accountLastMethod(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'هذه آخر طريقة تدخلين بها حسابك، فلا تُفكّ. اربطي طريقة أخرى أولًا.',
      'other':
          'هذه آخر طريقة تدخل بها حسابك، فلا تُفكّ. اربط طريقة أخرى أولًا.',
    });
    return '$_temp0';
  }

  @override
  String get accountMethodTaken =>
      'هذه الطريقة مربوطة بحساب آخر في أعرست، فلا تُربط بهذا الحساب.';

  @override
  String get adminAccountMethodsRefused =>
      'طرق دخول حساب الإدارة تُدار من لوحة الإدارة، لا من التطبيق.';

  @override
  String authEmailUnavailable(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'لا نستطيع إرسال رموز البريد الآن. ادخلي برقم جوالك، أو أعيدي المحاولة لاحقًا.',
      'other':
          'لا نستطيع إرسال رموز البريد الآن. ادخل برقم جوالك، أو أعد المحاولة لاحقًا.',
    });
    return '$_temp0';
  }

  @override
  String authLinkFromEmail(String gender, String email, String provider) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'البريد $email مسجّل في حساب في أعرست. ادخلي به برمز يصل إليه، ثم اربطي $provider من «حسابي ← طرق الدخول».',
      'other':
          'البريد $email مسجّل في حساب في أعرست. ادخل به برمز يصل إليه، ثم اربط $provider من «حسابي ← طرق الدخول».',
    });
    return '$_temp0';
  }

  @override
  String get authLinkFromEmailAction => 'الدخول بالبريد';

  @override
  String authLinkFromEmailUnknown(String gender, String provider) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'بريد حساب $provider هذا مسجّل في حساب في أعرست. ادخلي بالبريد نفسه برمز يصل إليه، ثم اربطي $provider من «حسابي ← طرق الدخول».',
      'other':
          'بريد حساب $provider هذا مسجّل في حساب في أعرست. ادخل بالبريد نفسه برمز يصل إليه، ثم اربط $provider من «حسابي ← طرق الدخول».',
    });
    return '$_temp0';
  }

  @override
  String authProviderUnavailable(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'هذه الطريقة متوقفة الآن. اختاري طريقة أخرى.',
      'other': 'هذه الطريقة متوقفة الآن. اختر طريقة أخرى.',
    });
    return '$_temp0';
  }

  @override
  String get codeConfirm => 'تأكيد الرمز';

  @override
  String get codeFieldLabel => 'رمز التحقق';

  @override
  String get codeLength => 'الرمز ستة أرقام.';

  @override
  String codeResend(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'أرسليه مجددًا',
      'other': 'أرسله مجددًا',
    });
    return '$_temp0';
  }

  @override
  String codeSend(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'أرسلي الرمز',
      'other': 'أرسل الرمز',
    });
    return '$_temp0';
  }

  @override
  String get emailChange => 'تغيير البريد';

  @override
  String emailCodeSent(String email) {
    return 'أرسلنا رمزًا إلى $email';
  }

  @override
  String emailCodeUncertain(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'لم يؤكد البريد وصول الرمز بعد. افتحي بريدك، والرسائل غير المرغوبة أيضًا، قبل أن تطلبي رمزًا جديدًا.',
      'other':
          'لم يؤكد البريد وصول الرمز بعد. افتح بريدك، والرسائل غير المرغوبة أيضًا، قبل أن تطلب رمزًا جديدًا.',
    });
    return '$_temp0';
  }

  @override
  String get emailFieldLabel => 'البريد الإلكتروني';

  @override
  String emailInvalid(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'البريد غير مكتمل. تحقّقي منه.',
      'other': 'البريد غير مكتمل. تحقّق منه.',
    });
    return '$_temp0';
  }

  @override
  String get emailLinkTitle => 'ربط البريد الإلكتروني';

  @override
  String emailSignInHelp(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'نرسل رمزًا من ستة أرقام إلى بريدك، وبه تدخلين حسابك أو تنشئينه.',
      'other': 'نرسل رمزًا من ستة أرقام إلى بريدك، وبه تدخل حسابك أو تنشئه.',
    });
    return '$_temp0';
  }

  @override
  String localPlanSaveLabel(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'احفظي خطتك في حساب',
      'other': 'احفظ خطتك في حساب',
    });
    return '$_temp0';
  }

  @override
  String localPlanSaveShort(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'احفظيها',
      'other': 'احفظها',
    });
    return '$_temp0';
  }

  @override
  String logoutPlanStaysAccount(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'خطتك تبقى، وتعودين إليها بحسابك',
      'other': 'خطتك تبقى، وتعود إليها بحسابك',
    });
    return '$_temp0';
  }

  @override
  String get methodAddPhone => 'إضافة';

  @override
  String get methodEmail => 'البريد الإلكتروني';

  @override
  String get methodLink => 'ربط';

  @override
  String get methodLinked => 'مربوط';

  @override
  String get methodLinkedToast => 'رُبطت طريقة الدخول بحسابك.';

  @override
  String get methodNotLinked => 'غير مربوط';

  @override
  String get methodPhone => 'رقم الجوال';

  @override
  String get methodUnlink => 'فكّ';

  @override
  String get methodUnlinkedToast =>
      'فُكّت طريقة الدخول من حسابك، وخرج حسابك من الأجهزة الأخرى.';

  @override
  String methodsHelp(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'تدخلين حسابك بأي طريقة مربوطة به.',
      'other': 'تدخل حسابك بأي طريقة مربوطة به.',
    });
    return '$_temp0';
  }

  @override
  String methodsLoadFailed(String reason) {
    return 'لم نتمكن من تحميل طرق الدخول. $reason';
  }

  @override
  String get methodsTitle => 'طرق الدخول';

  @override
  String otherSidePlanChoice(String side) {
    String _temp0 = intl.Intl.selectLogic(side, {
      'bride': 'هذه خطة العروس: تحفظها هي بحسابها',
      'other': 'هذه خطة العريس: يحفظها هو بحسابه',
    });
    return '$_temp0';
  }

  @override
  String otherSidePlanStrip(String side) {
    String _temp0 = intl.Intl.selectLogic(side, {
      'bride': 'على هذا الجوال خطة العروس. تحفظها هي بحسابها.',
      'other': 'على هذا الجوال خطة العريس. يحفظها هو بحسابه.',
    });
    return '$_temp0';
  }

  @override
  String otpChannelUnavailable(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'لم يُرسل الرمز. رسائل واتساب متوقفة عندنا الآن. اطلبيه بعد قليل.',
      'other':
          'لم يُرسل الرمز. رسائل واتساب متوقفة عندنا الآن. اطلبه بعد قليل.',
    });
    return '$_temp0';
  }

  @override
  String phoneAlreadyLinked(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'لحسابك رقم مربوط من قبل. لتغييره استعملي «تغيير رقم الجوال» في «حسابي».',
      'other':
          'لحسابك رقم مربوط من قبل. لتغييره استعمل «تغيير رقم الجوال» في «حسابي».',
    });
    return '$_temp0';
  }

  @override
  String get phoneChange => 'تغيير الرقم';

  @override
  String phoneCodeSent(String phone) {
    return 'أرسلنا رمزًا على واتساب إلى $phone';
  }

  @override
  String phoneCodeUncertain(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'لم نتأكد من وصول الرمز على واتساب. إن وصلك فاكتبيه هنا، وإلا فاطلبي رمزًا جديدًا بعد دقيقة.',
      'other':
          'لم نتأكد من وصول الرمز على واتساب. إن وصلك فاكتبه هنا، وإلا فاطلب رمزًا جديدًا بعد دقيقة.',
    });
    return '$_temp0';
  }

  @override
  String get phoneCountryNone => 'لا توجد دولة بهذا الاسم أو المفتاح.';

  @override
  String get phoneCountryPick => 'دولة الرقم';

  @override
  String phoneCountrySearch(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'ابحثي عن دولتك',
      'other': 'ابحث عن دولتك',
    });
    return '$_temp0';
  }

  @override
  String get phoneCountrySearchHint => 'الاسم أو المفتاح';

  @override
  String phoneInUse(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'هذا الرقم لحساب آخر. خطتك هناك؟ ادخلي به.',
      'other': 'هذا الرقم لحساب آخر. خطتك هناك؟ ادخل به.',
    });
    return '$_temp0';
  }

  @override
  String get phoneLinkHelp =>
      'نرسل رمزًا على واتساب إلى الرقم، وبه يُربط بحسابك.';

  @override
  String get phoneLinkTitle => 'إضافة رقم الجوال';

  @override
  String get phoneLinkedToast => 'رُبط رقم الجوال بحسابك.';

  @override
  String phoneRequiredInvite(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'قبول الدعوة يحتاج رقم جوال في حسابك، ليعرفك صاحب الخطة. أضيفيه برمز على واتساب، ثم نكمل القبول.',
      'other':
          'قبول الدعوة يحتاج رقم جوال في حسابك، ليعرفك صاحب الخطة. أضفه برمز على واتساب، ثم نكمل القبول.',
    });
    return '$_temp0';
  }

  @override
  String phoneRequiredQuote(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'طلب العرض يحتاج رقم جوال في حسابك، ليتواصل معك المزوّد. أضيفيه برمز على واتساب، ثم نرسل طلبك.',
      'other':
          'طلب العرض يحتاج رقم جوال في حسابك، ليتواصل معك المزوّد. أضفه برمز على واتساب، ثم نرسل طلبك.',
    });
    return '$_temp0';
  }

  @override
  String planOnPhoneOnly(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'خطتك الآن على هذا الجوال فقط: إن حذفتِ التطبيق أو ضاع الجوال ضاعت.',
      'other':
          'خطتك الآن على هذا الجوال فقط: إن حذفت التطبيق أو ضاع الجوال ضاعت.',
    });
    return '$_temp0';
  }

  @override
  String planSaveAction(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'احفظي خطتك',
      'other': 'احفظ خطتك',
    });
    return '$_temp0';
  }

  @override
  String proofHelp(String phone) {
    return 'لحماية حسابك نرسل رمزًا على واتساب إلى $phone قبل أي تغيير في طرق الدخول.';
  }

  @override
  String get proofTitle => 'رمز إلى رقمك';

  @override
  String providerJoiningAfterCode(String steps) {
    return 'بعد الرمز: طلب الانضمام، $steps.';
  }

  @override
  String providerJoiningStepsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count خطوة',
      many: '$count خطوة',
      few: '$count خطوات',
      two: 'خطوتان',
      one: 'خطوة واحدة',
    );
    return '$_temp0';
  }

  @override
  String signInAppleFailed(String gender, String provider) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'لم يكتمل الدخول باستخدام $provider. تأكدي أن الجهاز مسجّل بحساب $provider، أو ادخلي برقم جوالك.',
      'other':
          'لم يكتمل الدخول باستخدام $provider. تأكد أن الجهاز مسجّل بحساب $provider، أو ادخل برقم جوالك.',
    });
    return '$_temp0';
  }

  @override
  String get signInBack => 'رجوع';

  @override
  String get signInLastUsed => 'آخر دخول';

  @override
  String signInNativeFailed(String gender, String provider) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'لم يكتمل الدخول باستخدام $provider. أعيدي المحاولة، أو ادخلي برقم جوالك.',
      'other':
          'لم يكتمل الدخول باستخدام $provider. أعد المحاولة، أو ادخل برقم جوالك.',
    });
    return '$_temp0';
  }

  @override
  String signInNativeInterrupted(String gender, String provider) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'انقطع الدخول باستخدام $provider قبل أن يكتمل. أعيدي المحاولة، أو ادخلي برقم جوالك.',
      'other':
          'انقطع الدخول باستخدام $provider قبل أن يكتمل. أعد المحاولة، أو ادخل برقم جوالك.',
    });
    return '$_temp0';
  }

  @override
  String signInNativeNoAccount(String gender, String provider) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'لم يجد $provider حسابًا على هذا الجوال. أضيفي حسابك من إعدادات الجوال، أو ادخلي برقم جوالك.',
      'other':
          'لم يجد $provider حسابًا على هذا الجوال. أضف حسابك من إعدادات الجوال، أو ادخل برقم جوالك.',
    });
    return '$_temp0';
  }

  @override
  String signInNativeNotConfigured(String gender, String provider) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'الدخول باستخدام $provider غير مكتمل الإعداد في هذه النسخة من التطبيق. ادخلي برقم جوالك أو بالبريد الإلكتروني.',
      'other':
          'الدخول باستخدام $provider غير مكتمل الإعداد في هذه النسخة من التطبيق. ادخل برقم جوالك أو بالبريد الإلكتروني.',
    });
    return '$_temp0';
  }

  @override
  String signInNativeOffline(String gender, String provider) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'لم نتمكن من الاتصال بـ$provider. تحقّقي من الاتصال، أو ادخلي برقم جوالك.',
      'other':
          'لم نتمكن من الاتصال بـ$provider. تحقّق من الاتصال، أو ادخل برقم جوالك.',
    });
    return '$_temp0';
  }

  @override
  String signInNativeUnreadable(String gender, String provider) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'وصل من $provider رد لم نتمكن من قراءته. أعيدي المحاولة، أو ادخلي برقم جوالك.',
      'other':
          'وصل من $provider رد لم نتمكن من قراءته. أعد المحاولة، أو ادخل برقم جوالك.',
    });
    return '$_temp0';
  }

  @override
  String signInNativeUnsupported(String gender, String provider) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'هذا الجوال لا يتيح الدخول باستخدام $provider. ادخلي برقم جوالك أو بالبريد الإلكتروني.',
      'other':
          'هذا الجوال لا يتيح الدخول باستخدام $provider. ادخل برقم جوالك أو بالبريد الإلكتروني.',
    });
    return '$_temp0';
  }

  @override
  String get signInOr => 'أو';

  @override
  String signInRetry(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'أعيدي المحاولة',
      'other': 'أعد المحاولة',
    });
    return '$_temp0';
  }

  @override
  String get signInWithEmail => 'الدخول بالبريد الإلكتروني';

  @override
  String signInWithProvider(String provider) {
    return 'المتابعة باستخدام $provider';
  }

  @override
  String signOutOfAccount(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'اخرجي من حسابك',
      'other': 'اخرج من حسابك',
    });
    return '$_temp0';
  }

  @override
  String signUpPasswordEmpty(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'اختاري كلمة مرور',
      'other': 'اختر كلمة مرور',
    });
    return '$_temp0';
  }

  @override
  String signUpPasswordHelp(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': '8 أحرف أو أكثر، وبها تدخلين مع رقمك',
      'other': '8 أحرف أو أكثر، وبها تدخل مع رقمك',
    });
    return '$_temp0';
  }

  @override
  String get signUpPasswordLabel => 'كلمة المرور';

  @override
  String get signUpPasswordLong => 'كلمة المرور طويلة جدًّا، وتحتاج إلى اختصار';

  @override
  String signUpPasswordShort(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'قصيرة. اجعليها 8 أحرف أو أكثر',
      'other': 'قصيرة. اجعلها 8 أحرف أو أكثر',
    });
    return '$_temp0';
  }

  @override
  String get startupFailureBody =>
      'لم نحفظ شيئًا بلا حماية. أعد المحاولة، وتأكد أن قفل الشاشة مفعّل في الجوال.';

  @override
  String get startupFailureReset => 'ابدأ من جديد على هذا الجوال';

  @override
  String get startupFailureResetBody =>
      'يُمسح من هذا الجوال ما لم يُرسل بعد، وتدخل بحسابك من جديد. ما في حسابك محفوظ.';

  @override
  String get startupFailureResetCancel => 'تراجع';

  @override
  String get startupFailureResetConfirm => 'ابدأ من جديد';

  @override
  String get startupFailureResetTitle => 'تبدأ من جديد على هذا الجوال؟';

  @override
  String get startupFailureRetry => 'أعد المحاولة';

  @override
  String get startupFailureTitle => 'لم نتمكن من فتح التطبيق بأمان';

  @override
  String unlinkBody(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'لن تدخلي بها بعد ذلك، ويخرج حسابك من الأجهزة الأخرى. يبقى هذا الجوال داخلًا.',
      'other':
          'لن تدخل بها بعد ذلك، ويخرج حسابك من الأجهزة الأخرى. يبقى هذا الجوال داخلًا.',
    });
    return '$_temp0';
  }

  @override
  String get unlinkConfirm => 'فكّ الربط';

  @override
  String unlinkTitle(String method) {
    return 'فكّ $method من حسابك؟';
  }

  @override
  String unsentSwitchBack(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'ارجعي وادخلي بالحساب السابق',
      'other': 'ارجع وادخل بالحساب السابق',
    });
    return '$_temp0';
  }

  @override
  String unsentSwitchConfirm(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'ادخلي وامسحي التغييرات',
      'other': 'ادخل وامسح التغييرات',
    });
    return '$_temp0';
  }

  @override
  String unsentSwitchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'على هذا الجوال $count تغيير للحساب السابق لم يُرسل بعد.',
      many: 'على هذا الجوال $count تغييرًا للحساب السابق لم يُرسل بعد.',
      few: 'على هذا الجوال $count تغييرات للحساب السابق لم تُرسل بعد.',
      two: 'على هذا الجوال تغييران للحساب السابق لم يُرسلا بعد.',
      one: 'على هذا الجوال تغيير واحد للحساب السابق لم يُرسل بعد.',
      zero: 'لا تغييرات لم تُرسل على هذا الجوال.',
    );
    return '$_temp0';
  }

  @override
  String unsentSwitchEffect(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'إن دخلتِ بهذا الحساب مُسحت من هذا الجوال، ولا يمكن التراجع عن ذلك.',
      'other':
          'إن دخلت بهذا الحساب مُسحت من هذا الجوال، ولا يمكن التراجع عن ذلك.',
    });
    return '$_temp0';
  }

  @override
  String unsentSwitchTitle(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'تدخلين بحساب آخر؟',
      'other': 'تدخل بحساب آخر؟',
    });
    return '$_temp0';
  }

  @override
  String get listLoadFailed => 'لم نتمكن من التحميل';

  @override
  String pendingChangeKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'wedding_plan': 'خطة العرس',
      'money_budget': 'الميزانية',
      'budget_category': 'تصنيف الميزانية',
      'cost': 'التكلفة',
      'cost_payment': 'الدفعة',
      'payment_schedule': 'موعد الدفع',
      'task': 'مهمة',
      'favorite_provider': 'مزوّد مفضّل',
      'guest': 'ضيف',
      'guest_group': 'مجموعة ضيوف',
      'guest_invitation_card': 'بطاقة الدعوة',
      'plan_event': 'مناسبة',
      'funding_source': 'مصدر المال',
      'notification': 'إشعار',
      'conversation': 'محادثة',
      'user_settings': 'الإعدادات',
      'user_privacy': 'الخصوصية',
      'other': 'التغيير المحلي',
    });
    return '$_temp0';
  }

  @override
  String sectionLoadFailed(String section) {
    return 'لم نتمكن من تحميل $section';
  }

  @override
  String supportOwnerInviteAnswer(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'من حسابي › المشاركون › أضيفي مشاركًا. يصله رابط على واتساب، فيدخل برقمه ويوافق، وأنتِ تختارين ما يراه.',
      'other':
          'من حسابي › المشاركون › أضف مشاركًا. يصله رابط على واتساب، فيدخل برقمه ويوافق، وأنت تختار ما يراه.',
    });
    return '$_temp0';
  }

  @override
  String get supportOwnerInviteQuestion => 'كيف أضيف مشاركًا إلى خطتي؟';

  @override
  String supportOwnerMoneyPrivacyAnswer(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'لا يراها إلا أنتِ ومن أعطيتِه صلاحية المال، ويمكنكِ تغيير صلاحية أي مشارك من «المشاركون».',
      'other':
          'لا يراها إلا أنت ومن أعطيته صلاحية المال، ويمكنك تغيير صلاحية أي مشارك من «المشاركون».',
    });
    return '$_temp0';
  }

  @override
  String get supportOwnerMoneyPrivacyQuestion => 'من يرى أرقامي؟';

  @override
  String supportOwnerPostponeAnswer(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'غيّري الموعد من حسابي › تأجيل العرس. خطتك كلها تبقى، والعدّ التنازلي يتبع الموعد الجديد، ويمكنكِ إبلاغ المزوّدين الذين حجزتِهم من محادثاتهم.',
      'other':
          'غيّر الموعد من حسابي › تأجيل العرس. خطتك كلها تبقى، والعدّ التنازلي يتبع الموعد الجديد، ويمكنك إبلاغ المزوّدين الذين حجزتهم من محادثاتهم.',
    });
    return '$_temp0';
  }

  @override
  String supportOwnerPostponeQuestion(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'ماذا يحدث إن أجّلتِ العرس؟',
      'other': 'ماذا يحدث إن أجّلت العرس؟',
    });
    return '$_temp0';
  }

  @override
  String supportOwnerQuoteAnswer(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'افتحي صفحة المزوّد واضغطي «اطلبي عرض سعر». يصله طلبك مع موعد عرسك، ويردّ عليكِ بعرض في المحادثة.',
      'other':
          'افتح صفحة المزوّد واضغط «اطلب عرض سعر». يصله طلبك مع موعد عرسك، ويرد عليك بعرض في المحادثة.',
    });
    return '$_temp0';
  }

  @override
  String get supportOwnerQuoteQuestion => 'كيف أطلب عرض سعر من مزوّد؟';

  @override
  String supportOwnerTransferAnswer(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'لا. أعرست يسجّل ما دفعتِه وما بقي عليكِ فقط، والمال تدفعينه أنتِ للمزوّد مباشرة.',
      'other':
          'لا. أعرست يسجّل ما دفعته وما بقي عليك فقط، والمال تدفعه أنت للمزوّد مباشرة.',
    });
    return '$_temp0';
  }

  @override
  String get supportOwnerTransferQuestion => 'هل يحوّل أعرست المال؟';

  @override
  String supportParticipantLeaveAnswer(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'من «حسابي» في الخطة المفتوحة، اختاري «اخرجي من الخطة». يمكنكِ العودة بدعوة جديدة.',
      'other':
          'من «حسابي» في الخطة المفتوحة، اختر «اخرج من الخطة». يمكنك العودة بدعوة جديدة.',
    });
    return '$_temp0';
  }

  @override
  String get supportParticipantLeaveQuestion => 'كيف أخرج من خطة أشارك فيها؟';

  @override
  String get supportParticipantPermissionsAnswer =>
      'تتحدد الخيارات حسب صلاحيتك في كل خطة. المبالغ تظهر لمن له صلاحية المال.';

  @override
  String get supportParticipantPermissionsQuestion =>
      'لماذا تختلف الخيارات بين الخطط؟';

  @override
  String get supportParticipantPlansAnswer =>
      'تظهر في «حسابي» تحت «الخطط التي أشارك فيها». يمكنك فتح خطة أخرى من القائمة.';

  @override
  String get supportParticipantPlansQuestion =>
      'أين أجد الخطط التي أشارك فيها؟';

  @override
  String get supportProviderBookingAnswer =>
      'يصبح الحجز مؤكدًا حين تؤكّده من تفاصيل الطلب. يظهر إجراء التأكيد بعد طلب العميل الحجز.';

  @override
  String get supportProviderBookingQuestion => 'متى يصبح الحجز مؤكدًا؟';

  @override
  String get supportProviderQuoteAnswer =>
      'يظهر الطلب الجديد في «الطلبات». يمكنك إرسال عرض يبيّن السعر وما يشمله، أو الاعتذار عن الطلب.';

  @override
  String get supportProviderQuoteQuestion => 'كيف أرد على طلب عرض سعر؟';

  @override
  String get supportProviderReceiveMoneyAnswer =>
      'يدفع العميل لك مباشرة خارج التطبيق.';

  @override
  String get supportProviderReceiveMoneyQuestion => 'هل أستلم المال عبر أعرست؟';

  @override
  String get supportProviderReviseAnswer =>
      'تظهر الملاحظات بجانب ما يحتاج إلى تعديل. بعد تحديث البيانات المطلوبة، يمكنك إرسال الطلب للمراجعة مجددًا.';

  @override
  String get supportProviderReviseQuestion =>
      'ماذا أفعل إذا احتاج طلبي إلى تعديل؟';

  @override
  String get supportProviderSettingsSubtitle => 'أسئلة عن نشاطك وطلبات العملاء';

  @override
  String get supportProviderTrackAnswer =>
      'بعد إرسال الطلب تظهر حالته عند فتح أعرست. إذا احتاج إلى تعديل، تظهر ملاحظات المراجعة في شاشة طلبك نفسها.';

  @override
  String get supportProviderTrackQuestion => 'كيف أتابع طلب الانضمام؟';

  @override
  String get supportTitle => 'المساعدة';

  @override
  String taskStepExample(String category) {
    String _temp0 = intl.Intl.selectLogic(category, {
      'VENUE': 'مثلًا: زيارة القاعة قبل الحجز',
      'GUESTS': 'مثلًا: جمع أرقام ضيوف العائلة',
      'MONEY': 'مثلًا: تحديد أعلى مبلغ ممكن',
      'PROVIDERS': 'مثلًا: سؤال المزوّد عن الأيام المتاحة',
      'ATTIRE': 'مثلًا: أخذ المقاس عند الخياط',
      'PHOTOGRAPHY': 'مثلًا: مشاهدة أعمال المصوّر السابقة',
      'CATERING': 'مثلًا: تذوّق الأصناف قبل الاتفاق',
      'DECOR': 'مثلًا: اختيار ألوان الزينة',
      'DOCUMENTS': 'مثلًا: تصوير البطاقات الشخصية',
      'other': 'خطوة صغيرة واحدة تقرّب إنجاز المهمة',
    });
    return '$_temp0';
  }

  @override
  String tasksThisWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مهمة خلال أسبوع',
      many: '$count مهمة خلال أسبوع',
      few: '$count مهام خلال أسبوع',
      two: 'مهمتان خلال أسبوع',
      one: 'مهمة واحدة خلال أسبوع',
    );
    return '$_temp0';
  }
}
