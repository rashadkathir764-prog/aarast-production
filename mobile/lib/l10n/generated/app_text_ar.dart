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
  String accountRecordedNothing(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'لم تسجّلي شيئًا بعد',
      'other': 'لم تسجّل شيئًا بعد',
    });
    return '$_temp0';
  }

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
  String get providerApplyActDetails => 'نصف ساعة مع التجهيزات';

  @override
  String get providerApplyActName => 'فقرة غنائية أو استعراضية';

  @override
  String get providerApplyActOfferingInstruction =>
      'ما نوع الفقرة ومدتها؟ وما التجهيزات التي يشملها السعر؟';

  @override
  String get providerApplyActPhotoExample =>
      'صور للفرقة أو من الفقرات التي تقدّمها';

  @override
  String get providerApplyApartmentsOfferingInstruction =>
      'هل السعر للإيجار أم للبيع؟ وإذا كان للإيجار، ما المدة التي يشملها؟';

  @override
  String get providerApplyApartmentsPhotoExample => 'صور للشقة وغرفها';

  @override
  String get providerApplyBeautyOfferingInstruction =>
      'ما الخدمة التي يشملها السعر؟ وهل يشمل أي تجهيز أو زيارة؟';

  @override
  String get providerApplyBeautyPhotoExample => 'صور من نتائج أعمالك';

  @override
  String get providerApplyCarDetails => 'أربع ساعات مع سائق';

  @override
  String get providerApplyCarName => 'تأجير سيارة للزفاف';

  @override
  String get providerApplyCarOfferingInstruction =>
      'ما مدة التأجير؟ وهل يشمل السعر سائقًا؟';

  @override
  String get providerApplyCarPhotoExample => 'صور للسيارة من الداخل والخارج';

  @override
  String get providerApplyCoordinationOfferingInstruction =>
      'ما الأعمال التي يشملها السعر؟ وفي أي فترة من المناسبة؟';

  @override
  String get providerApplyCoordinationPhotoExample =>
      'صور من المناسبات التي نظّمها فريقك';

  @override
  String providerApplyExample(String example) {
    return 'مثلًا: $example';
  }

  @override
  String get providerApplyFavorsDetails => '50 قطعة مع التغليف';

  @override
  String get providerApplyFavorsName => 'توزيعات للضيوف';

  @override
  String get providerApplyFurnitureOfferingInstruction =>
      'هل السعر لقطعة واحدة أم لمجموعة؟ وهل يشمل النقل أو التركيب؟';

  @override
  String get providerApplyFurniturePhotoExample => 'صور لقطع الأثاث المعروضة';

  @override
  String get providerApplyMealsDetails => '50 وجبة مع التوصيل';

  @override
  String get providerApplyMealsName => 'وجبات ضيافة';

  @override
  String get providerApplyMealsOfferingInstruction =>
      'كم وجبة يشمل السعر؟ وهل يشمل التقديم أو التوصيل؟';

  @override
  String get providerApplyMealsPhotoExample => 'صور للوجبات وطريقة تقديمها';

  @override
  String get providerApplyMoreOfferings =>
      'بعد الموافقة يمكنك إضافة عروض في قسمك. تغيير القسم يمر بالمراجعة.';

  @override
  String get providerApplyOfferingDetailsHint =>
      'الكمية أو المدة أو ما يشمله السعر';

  @override
  String get providerApplyOfferingHelp =>
      'خدمة أو منتج واحد من قسمك بسعره يكفي للمراجعة. بعد الموافقة يمكنك إضافة عروض أخرى في القسم نفسه.';

  @override
  String providerApplyOfferingHelpByActivity(String instruction) {
    return '$instruction يكفي عرض واحد بسعره للمراجعة.';
  }

  @override
  String get providerApplyOfferingName => 'اسم الخدمة أو المنتج';

  @override
  String get providerApplyOfferingNameRequired => 'اكتب اسم الخدمة أو المنتج';

  @override
  String get providerApplyPhotoDetails => '300 صورة معدّلة وفيلم 10 دقائق';

  @override
  String get providerApplyPhotoName => 'صور وفيديو للزفاف';

  @override
  String get providerApplyPhotoOfferingInstruction =>
      'ما مدة التصوير؟ وما الذي يتسلّمه العرسان من صور أو فيديو؟';

  @override
  String get providerApplyPhotoPhotoExample =>
      'صور من تغطياتك أو جلساتك السابقة';

  @override
  String get providerApplyPhotosHelp =>
      'ثلاث صور على الأقل من أعمال نشاطك. نراجعها مع طلبك، ولا يراها العرسان قبل موافقتنا.';

  @override
  String providerApplyPhotosHelpByActivity(String example) {
    return 'ثلاث صور على الأقل من أعمال نشاطك، مثل $example. نراجعها مع طلبك، ولا يراها العرسان قبل موافقتنا.';
  }

  @override
  String get providerApplyProductOfferingInstruction =>
      'ما الكمية التي يشملها السعر؟ وهل يشمل التوصيل؟';

  @override
  String get providerApplyProductPhotoExample => 'صور للمنتجات وتغليفها';

  @override
  String get providerApplySaleOrRentalOfferingInstruction =>
      'في البيع، ما الكمية التي يشملها السعر؟ وفي التأجير، ما المدة وما الذي يشمله السعر؟';

  @override
  String get providerApplySaleOrRentalPhotoExample =>
      'صور للقطع التي تبيعها أو تؤجّرها';

  @override
  String get providerApplySessionDetails => 'جلسة لمدة ساعة و20 صورة';

  @override
  String get providerApplySessionName => 'جلسة تصوير للعرسان';

  @override
  String get providerApplySetupOfferingInstruction =>
      'ما التجهيزات المشمولة ومدة استخدامها؟ وهل يشمل السعر التركيب أو النقل؟';

  @override
  String get providerApplySetupPhotoExample => 'صور للتجهيزات وهي مركّبة';

  @override
  String get providerApplyTravelOfferingInstruction =>
      'كم شخصًا وليلة يشمل السعر؟ وهل يشمل النقل أو الإقامة؟';

  @override
  String get providerApplyTravelPhotoExample =>
      'صور للإقامة أو الأماكن المشمولة في الرحلة';

  @override
  String get providerApplyVenueDetails => 'القاعة والكراسي لمدة خمس ساعات';

  @override
  String get providerApplyVenueName => 'حجز قاعة للزفاف';

  @override
  String get providerApplyVenueOfferingInstruction =>
      'ما مدة الحجز؟ وما تجهيزات القاعة التي يشملها السعر؟';

  @override
  String get providerApplyVenuePhotoExample => 'صور للقاعة وتجهيزاتها';

  @override
  String get providerApplyWaterDetails => '100 عبوة مع التوصيل';

  @override
  String get providerApplyWaterName => 'عبوات مياه للضيافة';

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
  String get providersAllPhotos => 'كل الصور';

  @override
  String get providersBack => 'رجوع';

  @override
  String get providersBudgetAbove => 'أعلى من بندك';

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
  String get providersBudgetWithin => 'ضمن بندك';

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
  String get providersDayClosed => 'مغلق يوم عرسك';

  @override
  String get providersDayClosedReason =>
      'أغلق يوم عرسك في تقويمه، فلا يستقبل طلبًا لهذا اليوم.';

  @override
  String get providersDayFull => 'محجوز يوم عرسك';

  @override
  String get providersDayFullReason =>
      'امتلأ يوم عرسك بحجوزاته في اعّرست، فلا يستقبل طلبًا لهذا اليوم.';

  @override
  String providersDayUnknown(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'لا نعرف تقويمه ليوم عرسك، اسأليه في الطلب',
      'other': 'لا نعرف تقويمه ليوم عرسك، اسأله في الطلب',
    });
    return '$_temp0';
  }

  @override
  String providersDayUnknownCall(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'لا نعرف تقويمه ليوم عرسك، اسأليه حين تتصلين به',
      'other': 'لا نعرف تقويمه ليوم عرسك، اسأله حين تتصل به',
    });
    return '$_temp0';
  }

  @override
  String get providersDayYours => 'محجوز لك يوم عرسك';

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
      'يظهر المزوّدون هنا بعد أن يسجّلوا ويعتمدهم فريق اعّرست.';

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
      'دفع هذا المزوّد ليظهر أولًا. ليس ترشيحًا من اعّرست.';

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
  String get providersFilterHideBusy => 'إخفاء المحجوزين يوم عرسك';

  @override
  String get providersFilterHideBusyHelp =>
      'نخفي من أغلق يوم عرسك أو امتلأ بحجوزات اعّرست. ومن يبقى قد يكون محجوزًا خارج اعّرست.';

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
  String providersHeaderBrowse(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'ابحثي عن مزوّدي عرسك',
      'other': 'ابحث عن مزوّدي عرسك',
    });
    return '$_temp0';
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
  String providersLocationBody(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'أكملي مكان العرس لنعرض مزوّدي مدينتك.',
      'other': 'أكمل مكان العرس لنعرض مزوّدي مدينتك.',
    });
    return '$_temp0';
  }

  @override
  String get providersLocationTitle => 'أين عرسك؟';

  @override
  String get providersMapFailed => 'لم نتمكن من فتح الخريطة على هذا الجوال.';

  @override
  String get providersNew => 'جديد';

  @override
  String get providersNoReviews => 'لا تقييمات بعد';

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
  String providersPriceWithinItem(String price) {
    return '$price · ضمن بندك';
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
  String get providersReviewerFallback => 'من اعّرست';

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
      'الموثّقون أولًا: راجع فريق اعّرست وثائقهم.';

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
  String get providersUnclaimedLine => 'لا يستقبل طلبات العروض بعد';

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
  String clockHour(String period, int hour) {
    String _temp0 = intl.Intl.selectLogic(period, {
      'morning': '$hour صباحًا',
      'noon': '$hour ظهرًا',
      'evening': '$hour مساءً',
      'other': 'منتصف الليل',
    });
    return '$_temp0';
  }

  @override
  String coverageAlways(String parts) {
    return 'تصلك دائمًا: $parts.';
  }

  @override
  String get coverageAppNews => 'أخبار اعّرست';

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
          'لم تُفتح الإعدادات. افتحيها بنفسك: الإعدادات، ثم التطبيقات، ثم اعّرست، ثم الإشعارات.',
      'other':
          'لم تُفتح الإعدادات. افتحها بنفسك: الإعدادات، ثم التطبيقات، ثم اعّرست، ثم الإشعارات.',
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
          'هذا ليس الحساب المربوط بحسابك في اعّرست. اختاري الحساب نفسه، أو طريقة أخرى.',
      'other':
          'هذا ليس الحساب المربوط بحسابك في اعّرست. اختر الحساب نفسه، أو طريقة أخرى.',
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
      'هذه الطريقة مربوطة بحساب آخر في اعّرست، فلا تُربط بهذا الحساب.';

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
          'البريد $email مسجّل في حساب في اعّرست. ادخلي به برمز يصل إليه، ثم اربطي $provider من «حسابي ← طرق الدخول».',
      'other':
          'البريد $email مسجّل في حساب في اعّرست. ادخل به برمز يصل إليه، ثم اربط $provider من «حسابي ← طرق الدخول».',
    });
    return '$_temp0';
  }

  @override
  String get authLinkFromEmailAction => 'الدخول بالبريد';

  @override
  String authLinkFromEmailUnknown(String gender, String provider) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'بريد حساب $provider هذا مسجّل في حساب في اعّرست. ادخلي بالبريد نفسه برمز يصل إليه، ثم اربطي $provider من «حسابي ← طرق الدخول».',
      'other':
          'بريد حساب $provider هذا مسجّل في حساب في اعّرست. ادخل بالبريد نفسه برمز يصل إليه، ثم اربط $provider من «حسابي ← طرق الدخول».',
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
  String get providerOtpJoiningNext => 'بعد الرمز تتابع طلب الانضمام.';

  @override
  String get providerRegisterStepBusiness => 'النشاط ونوعه';

  @override
  String get providerRegisterStepLocation => 'مكان العمل';

  @override
  String get providerRegisterStepOffering => 'الخدمة وسعرها';

  @override
  String get providerRegisterStepPhotos => 'صور من أعمال النشاط';

  @override
  String get providerRegisterStepReview => 'معاينة الطلب وإرساله للمراجعة';

  @override
  String get providerRegisterStepsTitle => 'بعد رمز واتساب، خمس خطوات';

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
          'من حسابي › المشاركون › أضف مشاركًا. يصله رابط على واتساب، فيدخل برقمه ويوافق، وأنتِ تختارين ما يراه.',
      'other':
          'من حسابي › المشاركون › أضف مشاركًا. يصله رابط على واتساب، فيدخل برقمه ويوافق، وأنت تختار ما يراه.',
    });
    return '$_temp0';
  }

  @override
  String supportOwnerInviteQuestion(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female': 'كيف أضيف العريس أو أختي مشاركة؟',
      'other': 'كيف أضيف العروس أو أخي مشاركًا؟',
    });
    return '$_temp0';
  }

  @override
  String supportOwnerMoneyPrivacyAnswer(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'يراها من له صلاحية المال في خطتك، ويمكنكِ تغيير صلاحية أي مشارك من «المشاركون».',
      'other':
          'يراها من له صلاحية المال في خطتك، ويمكنك تغيير صلاحية أي مشارك من «المشاركون».',
    });
    return '$_temp0';
  }

  @override
  String get supportOwnerMoneyPrivacyQuestion => 'من يرى أرقامي؟';

  @override
  String supportOwnerPostponeAnswer(String gender) {
    String _temp0 = intl.Intl.selectLogic(gender, {
      'female':
          'غيّري الموعد من حسابي › تأجيل العرس. خطتك كلها تبقى، والعدّ يتبع الموعد الجديد، ويمكنكِ إبلاغ المزوّدين الذين حجزتِهم من محادثاتهم.',
      'other':
          'غيّر الموعد من حسابي › تأجيل العرس. خطتك كلها تبقى، والعدّ يتبع الموعد الجديد، ويمكنك إبلاغ المزوّدين الذين حجزتهم من محادثاتهم.',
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
          'افتحي صفحة المزوّد واضغطي «اطلبي عرض سعر». يصله طلبك مع موعد عرسك، ويرد عليك بعرض في المحادثة.',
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
          'لا. اعّرست يسجّل ما دفعتِه وما بقي عليك فقط، والمال تدفعينه أنتِ للمزوّد مباشرة.',
      'other':
          'لا. اعّرست يسجّل ما دفعته وما بقي عليك فقط، والمال تدفعه أنت للمزوّد مباشرة.',
    });
    return '$_temp0';
  }

  @override
  String get supportOwnerTransferQuestion => 'هل يحوّل اعّرست المال؟';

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
  String get supportProviderReceiveMoneyQuestion =>
      'هل أستلم المال عبر اعّرست؟';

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
      'بعد إرسال الطلب تظهر حالته في صفحة نشاطك. إذا احتاج إلى تعديل، تظهر ملاحظات المراجعة في الصفحة نفسها.';

  @override
  String get supportProviderTrackQuestion => 'كيف أتابع طلب الانضمام؟';

  @override
  String get supportTitle => 'المساعدة';
}
