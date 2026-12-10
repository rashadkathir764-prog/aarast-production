import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_text_ar.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppText
/// returned by `AppText.of(context)`.
///
/// Applications need to include `AppText.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_text.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppText.localizationsDelegates,
///   supportedLocales: AppText.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppText.supportedLocales
/// property.
abstract class AppText {
  AppText(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppText of(BuildContext context) {
    return Localizations.of<AppText>(context, AppText)!;
  }

  static const LocalizationsDelegate<AppText> delegate = _AppTextDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('ar')];

  /// Accessible label and tooltip of the account photo edit button in More.
  ///
  /// In ar, this message translates to:
  /// **'تعديل صورة الحساب'**
  String get accountEditPhoto;

  /// NEW-963: the one name of a participant's membership, as a tag: on the path choice, in «خططك» and in «حسابي». The member's exact role the server keeps; from an older server without it, «مشارك» to whoever changes something in the plan and «تشاهد فقط» to whoever only follows it.
  ///
  /// In ar, this message translates to:
  /// **'{role, select, viewer{{gender, select, female{تشاهدين فقط} other{تشاهد فقط}}} family{من الأهل} helper{{gender, select, female{مساعدة} other{مساعد}}} contributor{{gender, select, female{مساهمة} other{مساهم}}} manager{{gender, select, female{مديرة} other{مدير}}} partner{{gender, select, female{شريكة} other{شريك}}} other{{gender, select, female{مشاركة} other{مشارك}}}}'**
  String accountMemberName(String role, String gender);

  /// NEW-963: the same name said to the participant in a sentence: beside the plan's name on their home and its locked tabs, and as the line of the plan in «خططك».
  ///
  /// In ar, this message translates to:
  /// **'{role, select, viewer{{gender, select, female{أنتِ تشاهدين فقط} other{أنت تشاهد فقط}}} family{{gender, select, female{أنتِ من الأهل} other{أنت من الأهل}}} helper{{gender, select, female{أنتِ مساعدة} other{أنت مساعد}}} contributor{{gender, select, female{أنتِ مساهمة} other{أنت مساهم}}} manager{{gender, select, female{أنتِ مديرة} other{أنت مدير}}} partner{{gender, select, female{أنتِ شريكة} other{أنت شريك}}} other{{gender, select, female{أنتِ مشاركة} other{أنت مشارك}}}}'**
  String accountMemberYou(String role, String gender);

  /// «حسابي» of a participant, under «اللي سجّلته», when the server counts nothing recorded by them in the open plan. It read «0 شي · تبقى باسمك», a zero promised to be kept.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{لم تسجّلي شيئًا بعد} other{لم تسجّل شيئًا بعد}}'**
  String accountRecordedNothing(String gender);

  /// D80, said to the plan's owner on the participants screen and when one is added (features/sharing/widgets/participant_access_editor.dart): what every participant reads, where they edit, and what stays the owner's. NEW-995: the bride's guests are women (D43); it read «الضيوف … أضافهم» to her.
  ///
  /// In ar, this message translates to:
  /// **'{plan, select, bride{كل مشارك يرى أسماء الضيفات والمهام والحجوزات، ويعدّل فقط في القسم الذي {gender, select, female{تفتحينه} other{تفتحه}} له. أرقام جوالات الضيفات لك ولمن أضافهن، ومصادر مالك وسُلفك تبقى لك.} other{كل مشارك يرى أسماء الضيوف والمهام والحجوزات، ويعدّل فقط في القسم الذي {gender, select, female{تفتحينه} other{تفتحه}} له. أرقام جوالات الضيوف لك ولمن أضافهم، ومصادر مالك وسُلفك تبقى لك.}}'**
  String sharingReadingNote(String plan, String gender);

  /// A participant's role beside their name in the owner's list of participants and on their page (features/sharing/models/participant_access.dart, participantRoleLabel). NEW-996: said in the participant's own gender, which the owner set when adding them (Q-67): «نورة · مساعدة», «الوالدة · مشاهدة»; they read «مساعد» and «مشاهد».
  ///
  /// In ar, this message translates to:
  /// **'{role, select, HELPER{{gender, select, female{مساعدة} other{مساعد}}} FAMILY{أهل} VIEWER{{gender, select, female{مشاهدة} other{مشاهد}}} OWNER{{gender, select, female{صاحبة الخطة} other{صاحب الخطة}}} GROOM{شريك} BRIDE{شريكة} MANAGER{{gender, select, female{مديرة} other{مدير}}} CONTRIBUTOR{{gender, select, female{مساهمة} other{مساهم}}} other{{gender, select, female{مشاركة} other{مشارك}}}}'**
  String sharingRoleName(String role, String gender);

  /// D177: the line under a guest's name in the guests list (features/guests/widgets/guest_row.dart), the guest's group, followed by the number. A guest in no group reads «بدون مجموعة» instead.
  ///
  /// In ar, this message translates to:
  /// **'المجموعة: {name}'**
  String guestRowGroup(String name);

  /// NEW-992: who comes with a confirmed guest, on the guest's page (features/guests/screens/guest_details_screen.dart) before the seats, and after an occasion's answer. The guest is the plan's side: the bride's guests are women whoever reads (D43). It read «معه 1» before.
  ///
  /// In ar, this message translates to:
  /// **'{plan, select, bride{{count, plural, =1{معها مرافقة واحدة} =2{معها مرافقتان} few{معها {count} مرافقات} other{معها {count} مرافقة}}} other{{count, plural, =1{معه مرافق واحد} =2{معه مرافقان} few{معه {count} مرافقين} many{معه {count} مرافقًا} other{معه {count} مرافق}}}}'**
  String guestWithCompanions(String plan, int count);

  /// D177 (G8, the approved drawing): the filter chip in the guests tab that narrows the list to who confirmed, followed by its count «(1)», and the same words in «لا أحد تحت «أكّدوا الحضور»». The bride's guests are women whoever reads (D43).
  ///
  /// In ar, this message translates to:
  /// **'{plan, select, bride{أكّدن الحضور} other{أكّدوا الحضور}}'**
  String guestsConfirmedPresence(String plan);

  /// D177: the link at the top of the groups tab that opens the groups sheet (add, rename, delete a group). Addressed to the reader in their gender.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{عدّلي المجموعات} other{عدّل المجموعات}}'**
  String guestsGroupsManage(String gender);

  /// D177: under «بطاقة الدعوة» on its small card in the guests tab; the card opens the invitation's design and text. Neutral form.
  ///
  /// In ar, this message translates to:
  /// **'التصميم والنص'**
  String get guestsInviteCardLine;

  /// G5 (D184 (3)): on the lower edge of the «بطاقة الدعوة» small card in the guests tab, with a check, once the card's text is whole (who invites, the wedding's day and place); the default design counts. The card is feminine (بطاقة). Neutral form.
  ///
  /// In ar, this message translates to:
  /// **'جاهزة'**
  String get guestsInviteCardReady;

  /// NEW-956: the guests tab's offline card when the shell's status line is up (it already says what is kept on the phone). Neutral form.
  ///
  /// In ar, this message translates to:
  /// **'الدعوات تحتاج إلى الإنترنت.'**
  String get guestsInvitesNeedInternet;

  /// D177 (Rashad: a fixed line): under «المناسبات» on its small card in the guests tab, what the occasions are. The example is the plan's own word (D43, D68): the bride's plan says «حفلة», the groom's «سمرة».
  ///
  /// In ar, this message translates to:
  /// **'{plan, select, bride{العرس والحفلة} other{العرس والسمرة}}'**
  String guestsOccasionsDoorLine(String plan);

  /// A guest's reply set by a swipe was not saved.
  ///
  /// In ar, this message translates to:
  /// **'لم نتمكن من حفظ الرد'**
  String get guestsReplySaveFailed;

  /// The swipe's «تراجع» failed: the new answer stays.
  ///
  /// In ar, this message translates to:
  /// **'لم نتمكن من إرجاع الرد كما كان'**
  String get guestsReplyUndoFailed;

  /// UI-02: a group's share confirmed in the guests tab's groups (features/guests/screens/guest_list_screen_helpers.dart), «86 من 124» with «أكّدوا» under it; it read «86/124» while every other share said «من».
  ///
  /// In ar, this message translates to:
  /// **'{part} من {whole}'**
  String guestsShareOf(int part, int whole);

  /// Owner 2026-12-09: the word a guest row's swipe shows behind it and in the toast after it (features/guests/widgets/guest_reply_swipe.dart): the guest confirmed or declined, in the plan's guests' gender.
  ///
  /// In ar, this message translates to:
  /// **'{plan, select, bride{{answer, select, CONFIRMED{أكّدت} other{اعتذرت}}} other{{answer, select, CONFIRMED{أكّد} other{اعتذر}}}}'**
  String guestsSwipeReply(String plan, String answer);

  /// The toast's action after a swipe set a guest's reply: puts the answer back.
  ///
  /// In ar, this message translates to:
  /// **'تراجع'**
  String get guestsSwipeUndo;

  /// D177: the second tab of the guests tab, the groups with each one's share confirmed; it took the place of the section «حسب المجموعة».
  ///
  /// In ar, this message translates to:
  /// **'المجموعات ({count})'**
  String guestsTabGroups(int count);

  /// D177: the first of the guests tab's two tabs (features/guests/screens/guest_list_screen.dart), the guests of the occasion followed as one list. Neutral word, read by groom, bride or a helper.
  ///
  /// In ar, this message translates to:
  /// **'الأشخاص ({count})'**
  String guestsTabPeople(int count);

  /// D116: the eyebrow of the home's next step (aarast_dashboard_focus.dart) when the plan's pending guests have no invitation yet.
  ///
  /// In ar, this message translates to:
  /// **'بلا دعوة'**
  String get homeFocusNotInvitedEyebrow;

  /// D116: why the next step asks to invite: a reply needs an invitation first. In the plan's voice (the bride's guests are women).
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{أرسلي الدعوة ليصلك ردّهن ويصحّ العدد.} other{أرسل الدعوة ليصلك ردّهم ويصحّ العدد.}}'**
  String homeFocusNotInvitedReason(String gender);

  /// D116: the groom's plan's next step title: how many guests have no invitation yet. The bride's guests are women: homeFocusNotInvitedTitleBride.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{ضيف واحد بلا دعوة} =2{ضيفان بلا دعوة} few{{count} ضيوف بلا دعوة} other{{count} ضيفًا بلا دعوة}}'**
  String homeFocusNotInvitedTitle(int count);

  /// D116, D43: the bride's plan's next step title: how many of her guests (women) have no invitation yet.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{ضيفة واحدة بلا دعوة} =2{ضيفتان بلا دعوة} few{{count} ضيفات بلا دعوة} other{{count} ضيفة بلا دعوة}}'**
  String homeFocusNotInvitedTitleBride(int count);

  /// The home's next step button that opens the guests tab (aarast_dashboard_focus.dart), in the plan's voice.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{افتحي الضيفات} other{افتح الضيوف}}'**
  String homeFocusOpenGuests(String gender);

  /// D116: the home's guests tile (features/wedding_plans/widgets/dashboard/aarast_dashboard_tiles.dart) when no guest is waited on and some have no invitation yet. The guests tab's own word; the home called them «لم يردّوا» before (walk fresh_groom, 2026-12-06).
  ///
  /// In ar, this message translates to:
  /// **'{count} بلا دعوة'**
  String homeGuestsNotInvited(int count);

  /// D181: helper under an occasion's pasted map link once a place is also picked on the map: the picked place is the one the guests receive (D116 keeps the link field).
  ///
  /// In ar, this message translates to:
  /// **'الموقع المحدد على الخريطة يصل بدل هذا الرابط.'**
  String get eventMapUrlBehindPin;

  /// D181: line under an occasion's map field (plan_event_sheet.dart): the place's map link reaches the guests with the invitation.
  ///
  /// In ar, this message translates to:
  /// **'يصل رابطه مع الدعوة.'**
  String get eventPinHelper;

  /// D181: the map's one button: keeps the place under the pin and goes back to the form.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{ثبّتي المكان هنا} other{ثبّت المكان هنا}}'**
  String mapPickerConfirm(String gender);

  /// D181: line under the map's title: the pin stays in the middle and the map moves under it; a touch moves the map to that point.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{حرّكي الخريطة حتى يقع الدبوس على المكان، أو المسي المكان.} other{حرّك الخريطة حتى يقع الدبوس على المكان، أو المس المكان.}}'**
  String mapPickerHint(String gender);

  /// D181: note over the map once a piece of it could not be loaded (no internet): the typed address still works.
  ///
  /// In ar, this message translates to:
  /// **'الخريطة تحتاج إلى الإنترنت. يمكنك كتابة العنوان بدلها.'**
  String get mapPickerOffline;

  /// D181: what a screen reader says for the pin in the middle of the map.
  ///
  /// In ar, this message translates to:
  /// **'الدبوس على المكان المختار'**
  String get mapPickerPin;

  /// D181: title of the full-screen map where a place is picked (core/maps/map_pin_picker.dart).
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{حدّدي المكان} other{حدّد المكان}}'**
  String mapPickerTitle(String gender);

  /// D181: label of the field that holds a place picked on the map (core/maps/map_pin_field.dart), in the provider's profile edit and in an occasion's sheet. Shown only when the build has a map (AARAST_MAP_TILE_URL).
  ///
  /// In ar, this message translates to:
  /// **'الموقع على الخريطة'**
  String get mapPinLabel;

  /// D181: what the map field says before a place is picked; pressing it opens the map.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{حدّدي على الخريطة} other{حدّد على الخريطة}}'**
  String mapPinPick(String gender);

  /// D181: text action under the map field once a place is picked: clears the pin (the typed address stays).
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{احذفي الموقع من الخريطة} other{احذف الموقع من الخريطة}}'**
  String mapPinRemove(String gender);

  /// D181: the map field's value once a place is picked. The coordinates themselves are never shown.
  ///
  /// In ar, this message translates to:
  /// **'محدد على الخريطة'**
  String get mapPinSet;

  /// D181: example inside the provider's empty address field.
  ///
  /// In ar, this message translates to:
  /// **'شارع تعز، جوار جامع النور'**
  String get providerAddressHint;

  /// D181: the provider's typed address in his profile edit (edit_provider_profile_screen.dart), the same name as at joining («مكان المحل (اختياري)»); customers read it on his page under «الموقع».
  ///
  /// In ar, this message translates to:
  /// **'مكان المحل'**
  String get providerAddressLabel;

  /// D181: line under the provider's map field: what the picked place is for. Providers are addressed neutrally (D70).
  ///
  /// In ar, this message translates to:
  /// **'يفتحه العرسان من «افتح الخريطة» في صفحتك.'**
  String get providerPinHelper;

  /// Toast when «لا أحتاجه» or «لاحقًا» was not saved (not a network failure, which says its own words).
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{لم يُحفظ ردّكِ. أعيدي المحاولة.} other{لم يُحفظ ردّك. أعد المحاولة.}}'**
  String budgetItemAnswerFailed(String gender);

  /// On a money item's screen after «لاحقًا» (suggestion LATER, its week not over). Said of the item, with no «you postponed it»: another member with the money right reads it too.
  ///
  /// In ar, this message translates to:
  /// **'هذا البند مؤجَّل، وتقترحه الرئيسية مرة أخرى بعد أسبوع.'**
  String get budgetItemAnsweredLater;

  /// On a money item's screen after «لا أحتاجه» (suggestion NOT_NEEDED): what the answer did. Said of the plan, with no «you said»: the answer is kept on the item, and whoever manages the money reads it, not only the one who gave it.
  ///
  /// In ar, this message translates to:
  /// **'سُجّل أن الخطة لا تحتاج هذا البند، فلا تقترحه الرئيسية.'**
  String get budgetItemAnsweredNotNeeded;

  /// D72: answer on an essential money item's screen while it has no agreement: not now. Sends LATER; the home suggests the item again after a week.
  ///
  /// In ar, this message translates to:
  /// **'لاحقًا'**
  String get budgetItemLater;

  /// Toast after «لاحقًا» on a money item's screen: the home suggests the item again after a week. No notice is sent (RA-MO-63).
  ///
  /// In ar, this message translates to:
  /// **'ستقترحه الرئيسية مرة أخرى بعد أسبوع.'**
  String get budgetItemLaterDone;

  /// D72: answer on an essential money item's screen while it has no agreement (ESSENTIAL_MISSING): the plan does not need it. Sends NOT_NEEDED; the home stops suggesting the item until it is taken back here.
  ///
  /// In ar, this message translates to:
  /// **'لا أحتاجه'**
  String get budgetItemNotNeeded;

  /// Toast after «لا أحتاجه» on a money item's screen: where the item can be taken back (the same screen).
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{يمكنكِ إرجاعه من هذه الشاشة متى احتجتِه.} other{يمكنك إرجاعه من هذه الشاشة متى احتجته.}}'**
  String budgetItemNotNeededDone(String gender);

  /// D72 on an essential money item's own screen, while it has no agreement: the title over «لاحقًا» and «لا أحتاجه».
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{هل تحتاجين هذا البند؟} other{هل تحتاج هذا البند؟}}'**
  String budgetItemQuestion(String gender);

  /// Clears the D72 answer on a money item's screen: the home may suggest it again.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{أعيديه إلى اقتراحات الرئيسية} other{أعِده إلى اقتراحات الرئيسية}}'**
  String budgetItemTakeBack(String gender);

  /// Toast after the D72 answer was cleared on a money item's screen.
  ///
  /// In ar, this message translates to:
  /// **'عاد البند إلى اقتراحات الرئيسية.'**
  String get budgetItemTakenBack;

  /// D174 (docs/project/money/MODEL.md R3): the money's verdict NOTHING_DUE_BY_WEDDING: nothing is on the owner before the wedding day, something is after it (the deferred mahr, a loan's repayment). The same words in both forms.
  ///
  /// In ar, this message translates to:
  /// **'لا شيء عليك حتى العرس'**
  String get moneyNothingDueByWedding;

  /// With a deferred part, the day the rest of the advance is handed over (pays) or received (receives).
  ///
  /// In ar, this message translates to:
  /// **'{side, select, receives{موعد استلام باقي المقدّم} other{موعد تسليم باقي المقدّم}}'**
  String mahrAdvanceDueLabel(String side);

  /// Beside the mahr in words, with a deferred part: what is left of the advance.
  ///
  /// In ar, this message translates to:
  /// **'باقي المقدّم {amount}'**
  String mahrAdvanceLeft(String amount);

  /// The deferred part's optional day.
  ///
  /// In ar, this message translates to:
  /// **'موعد المؤخّر'**
  String get mahrDeferredDueLabel;

  /// Under the deferred part's field: what it is, and that it may stay empty.
  ///
  /// In ar, this message translates to:
  /// **'ما يُسلَّم بعد العرس. اتركه فارغًا إن لم يكن.'**
  String get mahrDeferredHelper;

  /// a06 (B5, D171): the field of the mahr's deferred part.
  ///
  /// In ar, this message translates to:
  /// **'منه مؤخّر'**
  String get mahrDeferredLabel;

  /// The deferred part's day before one is picked: none is fine.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{بلا موعد، أو اختاري اليوم} other{بلا موعد، أو اختر اليوم}}'**
  String mahrDeferredNoDay(String gender);

  /// The deferred part's error: more than the mahr less what was handed over (the server's rule).
  ///
  /// In ar, this message translates to:
  /// **'أكثر من الباقي من المهر'**
  String get mahrDeferredTooMuch;

  /// The mahr saved without a connection, queued (D85, B5).
  ///
  /// In ar, this message translates to:
  /// **'حُفظ على الجوال، ويُرسل حين يعود الاتصال.'**
  String get mahrSavedOnPhone;

  /// B5: a second mahr while the first waits in the queue and may be on the server already: refused on the phone, not sent as a second record.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{المهر الذي سجّلتِه ما زال ينتظر الاتصال. بعد إرساله يمكن تعديله من المال.} other{المهر الذي سجّلته ما زال ينتظر الاتصال. بعد إرساله يمكن تعديله من المال.}}'**
  String mahrStillWaiting(String gender);

  /// MODEL R3: when the walk after the wedding falls deeper than before it; the amount is cumulative, with the day of its deepest point.
  ///
  /// In ar, this message translates to:
  /// **'وبعد العرس يصير النقص {amount} في {day}'**
  String moneyAfterWeddingShort(String amount, String day);

  /// The link beside the summary's next dates: opens the payments section.
  ///
  /// In ar, this message translates to:
  /// **'كل الدفعات'**
  String get moneyAllPayments;

  /// MODEL R1: the money in the owner's hand now (funding.availableCash), a row of the summary and the head of «من أين».
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{معكِ الآن} other{معك الآن}}'**
  String moneyCashNow(String gender);

  /// A column of the payments hero: what is on the owner after the wedding (outstanding.ownerAfterWedding), and a group of the payments list.
  ///
  /// In ar, this message translates to:
  /// **'بعد العرس'**
  String get moneyColumnAfterWedding;

  /// A column of the money hero without a prep budget (D163): what was agreed on the wedding's items.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{اتفقتِ على} other{اتفقت على}}'**
  String moneyColumnAgreed(String gender);

  /// The same column for a member who reads the money but did not agree: what was agreed on the wedding's items.
  ///
  /// In ar, this message translates to:
  /// **'المتفق عليه'**
  String get moneyColumnAgreedPlain;

  /// A column of the summary's and the home's money hero: the prep budget (D170: never with the mahr).
  ///
  /// In ar, this message translates to:
  /// **'الميزانية'**
  String get moneyColumnBudget;

  /// A column of the items hero (MODEL §5): what is still only estimated on the wedding's items.
  ///
  /// In ar, this message translates to:
  /// **'تقديرات باقية'**
  String get moneyColumnEstimates;

  /// A column of the summary's and the home's money hero: what is left of the prep budget after the expected cost (expected.prepLeft).
  ///
  /// In ar, this message translates to:
  /// **'متاح منها'**
  String get moneyColumnFree;

  /// A column of the summary's and the home's bar (MODEL §5): what the wedding's items still cost by the current plan, agreed or estimated, not paid yet.
  ///
  /// In ar, this message translates to:
  /// **'لم يُدفع'**
  String get moneyColumnLeftToPay;

  /// A column of the payments hero and a row of the summary: what is left on the agreements someone else pays (the family and others).
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{على غيركِ} other{على غيرك}}'**
  String moneyColumnOnOthers(String gender);

  /// The same, for a member who reads the plan of someone else.
  ///
  /// In ar, this message translates to:
  /// **'على غير {name}'**
  String moneyColumnOnOthersOf(String name);

  /// A column of the summary's and the home's money hero, in red: how far the expected cost is over the prep budget.
  ///
  /// In ar, this message translates to:
  /// **'فوق الميزانية'**
  String get moneyColumnOver;

  /// A column of the money hero (MODEL §5): what was paid on the wedding's items, by everyone.
  ///
  /// In ar, this message translates to:
  /// **'دُفع'**
  String get moneyColumnPaid;

  /// The payments hero's paid column for a member who reads the plan of someone else.
  ///
  /// In ar, this message translates to:
  /// **'دفع {name}'**
  String moneyColumnPaidBy(String name);

  /// A column of the payments hero (MODEL §5): what the owner paid from his own money (costs.paidByOwner).
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{دفعتِ أنتِ} other{دفعت أنت}}'**
  String moneyColumnPaidByYou(String gender);

  /// A column of the items hero (MODEL §5): agreed on the wedding's items and not paid yet.
  ///
  /// In ar, this message translates to:
  /// **'لم يُدفع بعد'**
  String get moneyColumnUnpaid;

  /// MODEL R6: the deferred mahr with its date.
  ///
  /// In ar, this message translates to:
  /// **'مؤخّر المهر · {day}'**
  String moneyDeferredMahrOn(String day);

  /// MODEL R6: the deferred mahr with no date, in no walk; asks for its date.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{مؤخّر المهر · بلا موعد، حدّدي موعده لنحسبه} other{مؤخّر المهر · بلا موعد، حدّد موعده لنحسبه}}'**
  String moneyDeferredMahrUndated(String gender);

  /// MODEL R8: a summary row until the owner answers «نفس المال أم مال آخر؟» on money received and a payment made for him, of one amount within three days.
  ///
  /// In ar, this message translates to:
  /// **'قد يكون مكررًا'**
  String get moneyDuplicateSuspect;

  /// Under «قد يكون مكررًا»: where the question is answered.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{نفس المال أم مال آخر؟ أجيبي في «من أين»} other{نفس المال أم مال آخر؟ أجب في «من أين»}}'**
  String moneyDuplicateWhere(String gender);

  /// MODEL R3 COVERED_IF_PLEDGES: a summary row, the promised money that would cover what the money in hand lacks.
  ///
  /// In ar, this message translates to:
  /// **'يكفي مع الموعود'**
  String get moneyEnoughWithPledges;

  /// MODEL R3 NOTHING_DUE: a summary row, what is still only estimated on the items (X) while nothing agreed is on the owner.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{بقي في تقديراتكِ} other{بقي في تقديراتك}}'**
  String moneyEstimatesLeft(String gender);

  /// MODEL R3: under «معك الآن» when the money falls short: how much it lacks on the first day it falls short, the day, and the payment of that day.
  ///
  /// In ar, this message translates to:
  /// **'أول نقص {amount} في {day}، عند {title}'**
  String moneyFirstShort(String amount, String day, String title);

  /// MODEL R3: the same when the first shortfall is an agreement's rest with no date, taken on the wedding day; no day is invented.
  ///
  /// In ar, this message translates to:
  /// **'أول نقص {amount} قبل العرس، عند {title}'**
  String moneyFirstShortBeforeWedding(String amount, String title);

  /// What the screen reader says for an amount hidden by «أخفِ المبالغ».
  ///
  /// In ar, this message translates to:
  /// **'مخفي'**
  String get moneyHiddenSpoken;

  /// The word beside the eye on the home's money hero: hides every amount.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{أخفي} other{أخفِ}}'**
  String moneyHideAmounts(String gender);

  /// The screen reader's name of the eye on the home's money hero while the amounts show.
  ///
  /// In ar, this message translates to:
  /// **'إخفاء المبالغ'**
  String get moneyHideAmountsSpoken;

  /// What a tap on the summary's money hero opens: the account of the verdict, line by line.
  ///
  /// In ar, this message translates to:
  /// **'كيف حسبناها؟'**
  String get moneyHowCounted;

  /// Under the summary's estimates row: the condition, the estimates still left (X).
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{إن اتفقتِ على ما بقي في تقديراتكِ {amount}} other{إن اتفقت على ما بقي في تقديراتك {amount}}}'**
  String moneyIfEstimatesAgreed(String gender, String amount);

  /// Under the summary's pledges row: the condition, the promised money counted by name.
  ///
  /// In ar, this message translates to:
  /// **'إن وصل موعود {names} في موعده'**
  String moneyIfPledgeArrives(String names);

  /// MODEL R3 COVERED: under «معك الآن», what is left after the last date before the wedding (endBeforeWedding).
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{يبقى معكِ {amount} بعد آخر دفعة قبل العرس} other{يبقى معك {amount} بعد آخر دفعة قبل العرس}}'**
  String moneyLeftAfterLast(String gender, String amount);

  /// MODEL R7: what of the loans has no repayment dates; in no walk.
  ///
  /// In ar, this message translates to:
  /// **'منها بلا مواعيد سداد {amount}'**
  String moneyLoansUnplanned(String amount);

  /// A summary row while the plan has no budget: opens the budget sheet (J4).
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{حدّدي ميزانيتك} other{حدّد ميزانيتك}}'**
  String moneyNoBudgetRow(String gender);

  /// Under «حدّد ميزانيتك».
  ///
  /// In ar, this message translates to:
  /// **'نقارن بها التكلفة المتوقعة'**
  String get moneyNoBudgetRowSub;

  /// Under «بقي في تقديراتك».
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{لم تتفقي عليه بعد} other{لم تتفق عليه بعد}}'**
  String moneyNotAgreedYet(String gender);

  /// D163, MODEL R3 NOTHING_DUE: stands in the money hero's figure when nothing is left on the owner.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{لا شيء عليكِ} other{لا شيء عليك}}'**
  String moneyNothingOnYou(String gender);

  /// MODEL R3 NOTHING_DUE while estimates are still left on the items: nothing agreed is on the owner yet.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{لا شيء عليكِ الآن} other{لا شيء عليك الآن}}'**
  String moneyNothingOnYouNow(String gender);

  /// MODEL R2: a summary row, what is on the owner after the wedding (outstanding.ownerAfterWedding), the deferred mahr and the dates after it.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{عليكِ بعد العرس} other{عليك بعد العرس}}'**
  String moneyOwedAfterWedding(String gender);

  /// D174-1, D184 (5): the title of the money hero on the home and on the money tab's summary and payments: what is on the plan's owner to pay up to the wedding day (outstanding.ownerByWedding). The deferred mahr after the wedding is not in it.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{عليكِ حتى العرس} other{عليك حتى العرس}}'**
  String moneyOwedByWedding(String gender);

  /// The money hero's title for a member who reads the money but does not own the plan (EXPERIENCE §3.1 roles): what is on the groom or the bride up to the wedding.
  ///
  /// In ar, this message translates to:
  /// **'على {name} حتى العرس'**
  String moneyOwedByWeddingOn(String name);

  /// The payments page's total, everyone together.
  ///
  /// In ar, this message translates to:
  /// **'المدفوع كله'**
  String get moneyPaidAll;

  /// The payments page's total when it holds the mahr the groom paid, which the money hero's «دُفع» (the wedding's items) does not.
  ///
  /// In ar, this message translates to:
  /// **'المدفوع كله، مع المهر'**
  String get moneyPaidAllWithMahr;

  /// MODEL R1 (V2-5), dictionary paid_on_cancelled: under «وصلك − دفعت أنت − سددت», what of «دفعت أنت» was paid on an agreement cancelled and not taken back.
  ///
  /// In ar, this message translates to:
  /// **'منها على اتفاق ملغى {amount}'**
  String moneyPaidOnCancelled(String amount);

  /// EXPERIENCE §3.1: the summary's list of the next three dates on the owner, the overdue first.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{ادفعي قريبًا} other{ادفع قريبًا}}'**
  String moneyPaySoon(String gender);

  /// The same list for a member who reads the plan of someone else.
  ///
  /// In ar, this message translates to:
  /// **'الدفعات القادمة'**
  String get moneyPaySoonPlain;

  /// A summary row: promised money whose day has passed and that was not recorded as received.
  ///
  /// In ar, this message translates to:
  /// **'موعود {name} تأخر'**
  String moneyPledgeLate(String name);

  /// Under «موعود X تأخر».
  ///
  /// In ar, this message translates to:
  /// **'كان موعده {day} · وصل؟'**
  String moneyPledgeLateSub(String day);

  /// The items hero's title (D170): the budget of the wedding's items, never with the mahr.
  ///
  /// In ar, this message translates to:
  /// **'ميزانية التجهيزات'**
  String get moneyPrepBudget;

  /// The items hero's corner: opens the budget sheet.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{عدّليها} other{عدّلها}}'**
  String moneyPrepBudgetEdit(String gender);

  /// Q5 (أ), D184 (1): a row under the items hero, what of the wedding items' expected cost the family and others pay.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{منها على غيركِ} other{منها على غيرك}}'**
  String moneyPrepOnOthers(String gender);

  /// D170, MODEL R4: the prep budget while the entered budget holds the mahr and the mahr is not agreed yet; never written as zero.
  ///
  /// In ar, this message translates to:
  /// **'تُعرف بعد تحديد المهر'**
  String get moneyPrepUnknown;

  /// Under the question: why it is asked.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{سجّلتِ أنه أعطاكِ {amount}، وأن دفعة بالمبلغ نفسه دُفعت عنكِ في الأيام نفسها.} other{سجّلت أنه أعطاك {amount}، وأن دفعة بالمبلغ نفسه دُفعت عنك في الأيام نفسها.}}'**
  String moneySameMoneyBody(String gender, String amount);

  /// Under the question: what «نفس المال» changes (MODEL R1, R8).
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{إن كان نفس المال: يصير معكِ {amount}، وتُحسب الدفعة منكِ.} other{إن كان نفس المال: يصير معك {amount}، وتُحسب الدفعة منك.}}'**
  String moneySameMoneyIfSame(String gender, String amount);

  /// Answer: two different moneys; never asked again.
  ///
  /// In ar, this message translates to:
  /// **'مال آخر'**
  String get moneySameMoneyNo;

  /// MODEL R8, Q11 (D184): the one question on «من أين» when money recorded as received from the family and a payment someone else made for the owner are of one amount within three days.
  ///
  /// In ar, this message translates to:
  /// **'{name}: نفس المال أم مال آخر؟'**
  String moneySameMoneyTitle(String name);

  /// Answer: the money received paid the payment; it leaves «معك» and «دفع عنك غيرك».
  ///
  /// In ar, this message translates to:
  /// **'نفس المال'**
  String get moneySameMoneyYes;

  /// MODEL R3 (Z): a summary row under a verdict that says all is well, what the money in hand would lack if the estimates still left were agreed.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{ينقصكِ بالتقديرات} other{ينقصك بالتقديرات}}'**
  String moneyShortWithEstimates(String gender);

  /// MODEL R3 SHORT: a summary row, what the money would still lack by the wedding if the promised money came on its day (shortfallIfPledges).
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{ينقصكِ مع الموعود} other{ينقصك مع الموعود}}'**
  String moneyShortWithPledges(String gender);

  /// The word beside the eye on the home's money hero while the amounts are hidden.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{أظهري} other{أظهر}}'**
  String moneyShowAmounts(String gender);

  /// The screen reader's name of the eye on the home's money hero while the amounts are hidden.
  ///
  /// In ar, this message translates to:
  /// **'إظهار المبالغ'**
  String get moneyShowAmountsSpoken;

  /// A summary row: the rest of an agreement with no date, counted on the wedding day; a tap opens its agreement to give it one.
  ///
  /// In ar, this message translates to:
  /// **'{title}: بلا موعد'**
  String moneyUndatedDue(String title);

  /// What the screen reader says for a hero column whose figure is not known yet (written «—»).
  ///
  /// In ar, this message translates to:
  /// **'غير معروف'**
  String get moneyUnknownSpoken;

  /// MODEL R1 (unrecordedSpend): the payments recorded are more than the money recorded as received; «معك» stays at zero.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{سجّلتِ دفعات أكثر مما وصلكِ بـ{amount}} other{سجّلت دفعات أكثر مما وصلك بـ{amount}}}'**
  String moneyUnrecordedSpend(String gender, String amount);

  /// The items hero's verdict when the expected cost equals the prep budget exactly (D109's words): no amount, «تحت الميزانية بـ0» read as a raw zero.
  ///
  /// In ar, this message translates to:
  /// **'بقدر الميزانية'**
  String get moneyVerdictAtBudget;

  /// MODEL R3 COVERED: the verdict beside the money hero's figure, the owner's money covers every date up to the wedding.
  ///
  /// In ar, this message translates to:
  /// **'يكفي'**
  String get moneyVerdictEnough;

  /// MODEL R3 COVERED_IF_PLEDGES: the verdict when the money in hand falls short and the promised money with a date would cover it.
  ///
  /// In ar, this message translates to:
  /// **'يكفي إن وصل الموعود'**
  String get moneyVerdictIfPledges;

  /// The payments hero's verdict slot (EXPERIENCE §3.0): what of the owner's dates is overdue; the amount follows.
  ///
  /// In ar, this message translates to:
  /// **'متأخر'**
  String get moneyVerdictLate;

  /// MODEL R3: something is on the owner and no money in hand or promised is recorded, so there is no verdict yet. Beside or under the hero's figure; a tap opens «من أين».
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{سجّلي من أين مالكِ لنعرف إن كان يكفي} other{سجّل من أين مالك لنعرف إن كان يكفي}}'**
  String moneyVerdictNoSources(String gender);

  /// The items hero's verdict (MODEL R4): the expected cost is over the prep budget by the amount written straight after it.
  ///
  /// In ar, this message translates to:
  /// **'فوقها بـ'**
  String get moneyVerdictOverBudget;

  /// MODEL R3 SHORT: the verdict's word; the amount the money in hand lacks by the wedding follows it. With «أخفِ المبالغ» the word stays and the amount is hidden (Q10).
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{ينقصكِ} other{ينقصك}}'**
  String moneyVerdictShort(String gender);

  /// The items hero's verdict (MODEL R4): the expected cost is under the prep budget by the amount written straight after it.
  ///
  /// In ar, this message translates to:
  /// **'تحت الميزانية بـ'**
  String get moneyVerdictUnderBudget;

  /// The «+» sheet's row for an expense paid in full today (D184 Q8).
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{مصروف دفعتِه} other{مصروف دفعته}}'**
  String quickAddExpense(String gender);

  /// Under the «+» sheet's expense row.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{دفعتِه كاملًا اليوم، بلا اتفاق ولا مواعيد.} other{دفعته كاملًا اليوم، بلا اتفاق ولا مواعيد.}}'**
  String quickAddExpenseHint(String gender);

  /// The «+» sheet's row for money that reached the owner or is promised (EXPERIENCE §1).
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{مال وصلكِ أو موعود} other{مال وصلك أو موعود}}'**
  String quickAddSource(String gender);

  /// Under the «+» sheet's money-in row.
  ///
  /// In ar, this message translates to:
  /// **'مدخرات، أو دعم من الأهل، أو هدية، أو سلفة.'**
  String get quickAddSourceHint;

  /// D189: the day sheet's main button: record a booking he took outside Aarast.
  ///
  /// In ar, this message translates to:
  /// **'سجّل حجزًا'**
  String get ownAddBooking;

  /// D189: before noon after an hour («10:00 ص»).
  ///
  /// In ar, this message translates to:
  /// **'ص'**
  String get ownAm;

  /// D189: the tag on an own booking.
  ///
  /// In ar, this message translates to:
  /// **'محجوز'**
  String get ownBooked;

  /// D195 (3): under the currency chips of his own booking when it has payments; the currency cannot change then (the server's OWN_BOOKING_CURRENCY_LOCKED).
  ///
  /// In ar, this message translates to:
  /// **'على الحجز دفعات مسجلة، فلا تتغير عملته.'**
  String get ownBookingCurrencyLocked;

  /// D189 (8): profile row line when he works whole days.
  ///
  /// In ar, this message translates to:
  /// **'اليوم كله فترة واحدة'**
  String get ownByPeriodOff;

  /// D189 (8): profile row line when he works by period.
  ///
  /// In ar, this message translates to:
  /// **'صباحية وليلية، ولكل فترة عددها'**
  String get ownByPeriodOn;

  /// D189 (8): the period choice was not saved.
  ///
  /// In ar, this message translates to:
  /// **'لم نتمكن من حفظ اختيارك. أعد المحاولة.'**
  String get ownByPeriodSaveFailed;

  /// D189 (8): profile row title; he chooses to work each day in a morning and an evening.
  ///
  /// In ar, this message translates to:
  /// **'تعمل بفترتين في اليوم'**
  String get ownByPeriodTitle;

  /// D189: under an own booking's title: he wrote it, it did not come through Aarast.
  ///
  /// In ar, this message translates to:
  /// **'سجّلته أنت'**
  String get ownByYou;

  /// D189: card action.
  ///
  /// In ar, this message translates to:
  /// **'ألغِ الحجز'**
  String get ownCancel;

  /// D189: what cancelling does.
  ///
  /// In ar, this message translates to:
  /// **'يفتح اليوم للعرسان. الدفعات المسجّلة وسنداتها تبقى.'**
  String get ownCancelBody;

  /// D189: confirm cancelling.
  ///
  /// In ar, this message translates to:
  /// **'نعم، ألغِه'**
  String get ownCancelConfirm;

  /// D189: the cancel sheet's title.
  ///
  /// In ar, this message translates to:
  /// **'تلغي حجز {name}؟'**
  String ownCancelTitle(String name);

  /// D189 (2): ledger row and booking card, a booking he cancelled.
  ///
  /// In ar, this message translates to:
  /// **'ملغى'**
  String get ownCancelledBadge;

  /// D189 (2): a cancelled booking opened from his ledger; read-only.
  ///
  /// In ar, this message translates to:
  /// **'ألغيت هذا الحجز. يبقى في سجلك بإيصالاته، ويومه متاح.'**
  String get ownCancelledNote;

  /// D189: the day sheet's state line when his own booking holds the day.
  ///
  /// In ar, this message translates to:
  /// **'عندك حجز'**
  String get ownDayHasBooking;

  /// D189 (8): the day sheet's state line when he works by period.
  ///
  /// In ar, this message translates to:
  /// **'الصباح {morning}، والمساء {evening}'**
  String ownDayPeriods(String morning, String evening);

  /// D189 (3): booking card, the payments he removed; their receipts stay readable and their numbers are not reused.
  ///
  /// In ar, this message translates to:
  /// **'دفعات حذفتها'**
  String get ownDeletedPayments;

  /// D189: card action.
  ///
  /// In ar, this message translates to:
  /// **'عدّل'**
  String get ownEdit;

  /// D189: title of the own-booking form for a change.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الحجز'**
  String get ownEditTitle;

  /// D189: the free day sheet's line over «سجّل حجزًا».
  ///
  /// In ar, this message translates to:
  /// **'حجزت هذا اليوم خارج التطبيق؟ سجّله هنا ليُقفل للعرسان.'**
  String get ownEmptyDay;

  /// D189: an amount field holds no whole number.
  ///
  /// In ar, this message translates to:
  /// **'اكتب المبلغ بالأرقام'**
  String get ownErrorAmount;

  /// D189: server OWN_BOOKING_DAY_CLOSED.
  ///
  /// In ar, this message translates to:
  /// **'هذا اليوم مغلق عندك. افتحه من التقويم أولًا.'**
  String get ownErrorDayClosed;

  /// D189: server OWN_BOOKING_DAY_FULL: his daily number is taken.
  ///
  /// In ar, this message translates to:
  /// **'هذا اليوم ممتلئ بحجوزاتك.'**
  String get ownErrorDayFull;

  /// D189: the deposit is over the agreed price.
  ///
  /// In ar, this message translates to:
  /// **'العربون أكثر من السعر'**
  String get ownErrorDepositOver;

  /// D189: server PROVIDER_NOT_ACTIVE.
  ///
  /// In ar, this message translates to:
  /// **'يتاح هذا حين يكون ملفك نشطًا.'**
  String get ownErrorNotActive;

  /// D189: server RECEIPT_NUMBERING_STARTED.
  ///
  /// In ar, this message translates to:
  /// **'بدأ ترقيم سنداتك، فلا يتغير أول رقم.'**
  String get ownErrorNumbering;

  /// D189: server OWN_BOOKING_PAID_OVER_PRICE.
  ///
  /// In ar, this message translates to:
  /// **'المستلم صار أكثر من السعر المتفق.'**
  String get ownErrorOverPrice;

  /// D189: receipt header field.
  ///
  /// In ar, this message translates to:
  /// **'العنوان'**
  String get ownFieldAddress;

  /// D189: receipt header field.
  ///
  /// In ar, this message translates to:
  /// **'اسم النشاط'**
  String get ownFieldBusiness;

  /// D189: receipt header field.
  ///
  /// In ar, this message translates to:
  /// **'الجوال'**
  String get ownFieldBusinessPhone;

  /// D189: form field.
  ///
  /// In ar, this message translates to:
  /// **'اسم العميل'**
  String get ownFieldClient;

  /// D189: the client's name is empty.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اسم العميل'**
  String get ownFieldClientError;

  /// D189: what he received when booking; it becomes the first payment with a receipt.
  ///
  /// In ar, this message translates to:
  /// **'العربون المستلم'**
  String get ownFieldDeposit;

  /// D189 (11): new own booking, the day the deposit came in; its receipt carries it.
  ///
  /// In ar, this message translates to:
  /// **'يوم استلام العربون'**
  String get ownFieldDepositDay;

  /// D189: where receipt numbering starts.
  ///
  /// In ar, this message translates to:
  /// **'أول رقم للسندات'**
  String get ownFieldFirstNo;

  /// D189: why the first number is asked.
  ///
  /// In ar, this message translates to:
  /// **'إن كان عندك دفتر سندات قديم، ابدأ بعد آخر رقم فيه'**
  String get ownFieldFirstNoHelper;

  /// D189: numbering already started.
  ///
  /// In ar, this message translates to:
  /// **'بدأ الترقيم، والسند القادم رقم {no}'**
  String ownFieldFirstNoLocked(String no);

  /// D189: a fixed line at the receipt's foot.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة أسفل السند'**
  String get ownFieldFooter;

  /// D189: the footer's example.
  ///
  /// In ar, this message translates to:
  /// **'مثلًا: العربون لا يُرد بعد 7 أيام من الحجز'**
  String get ownFieldFooterHint;

  /// D189: the next payment's amount.
  ///
  /// In ar, this message translates to:
  /// **'الدفعة القادمة'**
  String get ownFieldNextDue;

  /// D189: the next payment's day.
  ///
  /// In ar, this message translates to:
  /// **'موعدها'**
  String get ownFieldNextDueDate;

  /// D189: form field.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة'**
  String get ownFieldNote;

  /// D189: the note's example.
  ///
  /// In ar, this message translates to:
  /// **'مثلًا: ألبوم إضافي'**
  String get ownFieldNoteHint;

  /// D189: form label over the occasion chips.
  ///
  /// In ar, this message translates to:
  /// **'المناسبة'**
  String get ownFieldOccasion;

  /// D189: form label over the period chips.
  ///
  /// In ar, this message translates to:
  /// **'الفترة'**
  String get ownFieldPeriod;

  /// D189: the client's phone field.
  ///
  /// In ar, this message translates to:
  /// **'جواله'**
  String get ownFieldPhone;

  /// D189: why the phone is asked.
  ///
  /// In ar, this message translates to:
  /// **'لترسل له السند واتساب'**
  String get ownFieldPhoneHelper;

  /// D189: form field.
  ///
  /// In ar, this message translates to:
  /// **'السعر المتفق'**
  String get ownFieldPrice;

  /// D189: receipt header field.
  ///
  /// In ar, this message translates to:
  /// **'السجل التجاري، إن وُجد'**
  String get ownFieldRegistration;

  /// D189: the optional hour field.
  ///
  /// In ar, this message translates to:
  /// **'الساعة، إن اتفقتما عليها'**
  String get ownFieldTime;

  /// D189: the booking form's prompt eyebrow.
  ///
  /// In ar, this message translates to:
  /// **'حجزك'**
  String get ownFormEyebrow;

  /// D189: the booking form's prompt.
  ///
  /// In ar, this message translates to:
  /// **'من حجز هذا اليوم؟'**
  String get ownFormQuestion;

  /// D189: under the booking form's prompt: what saving does, and the client's privacy.
  ///
  /// In ar, this message translates to:
  /// **'يُقفل اليوم للعرسان بكلمة «محجوز»، واسم عميلك لا يراه غيرك.'**
  String get ownFormSupport;

  /// D189: home section of his clients' payments due within three days or late.
  ///
  /// In ar, this message translates to:
  /// **'دفعات حان موعدها'**
  String get ownHomeDue;

  /// D189: a payment due soon.
  ///
  /// In ar, this message translates to:
  /// **'موعدها {date}'**
  String ownHomeDueOn(String date);

  /// D189: a due payment's line.
  ///
  /// In ar, this message translates to:
  /// **'{amount} · {when}'**
  String ownHomeDueRow(String amount, String when);

  /// D189: a payment past its day.
  ///
  /// In ar, this message translates to:
  /// **'تأخرت منذ {date}'**
  String ownHomeLate(String date);

  /// NEW-991: home section under an empty week: his next confirmed wedding after it, from Aarast or his own book.
  ///
  /// In ar, this message translates to:
  /// **'أقرب عرس مؤكد'**
  String get ownHomeNext;

  /// NEW-991: home section of his last 30 days (the summary's stats, p39).
  ///
  /// In ar, this message translates to:
  /// **'أداؤك في آخر 30 يومًا'**
  String get ownHomePerformance;

  /// NEW-991: the home's performance row: requests he received and offers accepted in the window.
  ///
  /// In ar, this message translates to:
  /// **'{requests, plural, =0{لا طلبات} =1{طلب واحد} =2{طلبان} few{{requests} طلبات} many{{requests} طلبًا} other{{requests} طلب}} · {accepted, plural, =0{لا عرض مقبول بعد} =1{عرض واحد مقبول} =2{عرضان مقبولان} few{{accepted} عروض مقبولة} many{{accepted} عرضًا مقبولًا} other{{accepted} عرض مقبول}}'**
  String ownHomePerformanceLine(int requests, int accepted);

  /// D189: the ledger section of Aarast bookings as couples recorded them.
  ///
  /// In ar, this message translates to:
  /// **'ما سجّله العرسان لك'**
  String get ownLedgerCouples;

  /// D195 (3): under his own month's totals when his bookings are in more than one currency; each currency's total stands alone.
  ///
  /// In ar, this message translates to:
  /// **'كل عملة على حدة، لا تُجمع ولا تُحوَّل.'**
  String get ownLedgerEachCurrency;

  /// D189: the ledger section of his own bookings in the month.
  ///
  /// In ar, this message translates to:
  /// **'حجوزاتك من خارج التطبيق'**
  String get ownLedgerMine;

  /// D189: an own booking without a price.
  ///
  /// In ar, this message translates to:
  /// **'{date} · بلا سعر مسجّل'**
  String ownLedgerNoPrice(String date);

  /// D189: no own booking in the month.
  ///
  /// In ar, this message translates to:
  /// **'لم تسجّل حجزًا من الخارج في هذا الشهر.'**
  String get ownLedgerNoneMine;

  /// D189: his own bookings in other months with money still owed.
  ///
  /// In ar, this message translates to:
  /// **'باقي لك في أشهر أخرى'**
  String get ownLedgerOwed;

  /// D189: an owed booking's line.
  ///
  /// In ar, this message translates to:
  /// **'{date} · باقي {left}'**
  String ownLedgerOwedRow(String date, String left);

  /// D189: the ledger's subtitle.
  ///
  /// In ar, this message translates to:
  /// **'{month} · ما سجّلته أنت وما سجّله العرسان'**
  String ownLedgerSub(String month);

  /// D189: the ledger's title now that it holds his own bookings too.
  ///
  /// In ar, this message translates to:
  /// **'حساباتك'**
  String get ownLedgerTitle;

  /// D189 (1): calendar and ledger, his own bookings could not be read; never shown as an empty day.
  ///
  /// In ar, this message translates to:
  /// **'لم نتمكن من قراءة حجوزاتك.'**
  String get ownLoadFailed;

  /// D189 (1): calendar and ledger, his own bookings could not be read for no network.
  ///
  /// In ar, this message translates to:
  /// **'لا اتصال الآن، فلم نقرأ حجوزاتك.'**
  String get ownLoadOffline;

  /// D189: card action: a receipt for a payment.
  ///
  /// In ar, this message translates to:
  /// **'أنشئ سندًا'**
  String get ownMakeReceipt;

  /// D189: editing his own booking, move it to another day.
  ///
  /// In ar, this message translates to:
  /// **'غيّر اليوم'**
  String get ownMoveDay;

  /// D189: why a write of the provider's own booking, payment or receipt header waits for the server (the receipt number and the day's lock are decided there).
  ///
  /// In ar, this message translates to:
  /// **'حفظه يحتاج اتصالًا.'**
  String get ownNeedsNet;

  /// D189: title of the own-booking form for a new one.
  ///
  /// In ar, this message translates to:
  /// **'حجز جديد'**
  String get ownNewTitle;

  /// D189: the card's next-payment line; the day stands at its end.
  ///
  /// In ar, this message translates to:
  /// **'الدفعة القادمة {amount}'**
  String ownNextDueLine(String amount);

  /// D189: «أنشئ سندًا» on a booking with no payment.
  ///
  /// In ar, this message translates to:
  /// **'سجّل دفعة أولًا، فالسند يُنشأ لدفعة.'**
  String get ownNoPaymentYet;

  /// D189: occasion ENGAGEMENT.
  ///
  /// In ar, this message translates to:
  /// **'خطوبة'**
  String get ownOccasionEngagement;

  /// D189: occasion MILKA.
  ///
  /// In ar, this message translates to:
  /// **'ملكة'**
  String get ownOccasionMilka;

  /// D189: occasion OTHER before the client's name («مناسبة محمد»).
  ///
  /// In ar, this message translates to:
  /// **'مناسبة'**
  String get ownOccasionOther;

  /// D189: occasion OTHER as a chip.
  ///
  /// In ar, this message translates to:
  /// **'أخرى'**
  String get ownOccasionOtherChip;

  /// D189: occasion WEDDING, as a chip and before the client's name.
  ///
  /// In ar, this message translates to:
  /// **'عرس'**
  String get ownOccasionWedding;

  /// D189: an own-booking write failed for no network.
  ///
  /// In ar, this message translates to:
  /// **'لا اتصال الآن. الحفظ يحتاج الإنترنت، فأعد المحاولة حين يعود.'**
  String get ownOffline;

  /// D189: the payment's amount.
  ///
  /// In ar, this message translates to:
  /// **'المبلغ'**
  String get ownPaymentAmount;

  /// D189: the payment's day.
  ///
  /// In ar, this message translates to:
  /// **'يوم الاستلام'**
  String get ownPaymentDay;

  /// D189: under the payment sheet's title.
  ///
  /// In ar, this message translates to:
  /// **'الباقي {amount}'**
  String ownPaymentLeft(String amount);

  /// D189: the payment sheet's button.
  ///
  /// In ar, this message translates to:
  /// **'سجّل الدفعة'**
  String get ownPaymentSave;

  /// D189: the payment sheet's title.
  ///
  /// In ar, this message translates to:
  /// **'دفعة من {name}'**
  String ownPaymentTitle(String name);

  /// D189: the afternoon period.
  ///
  /// In ar, this message translates to:
  /// **'عصرية'**
  String get ownPeriodAfternoon;

  /// D189: the evening period.
  ///
  /// In ar, this message translates to:
  /// **'ليلية'**
  String get ownPeriodEvening;

  /// D189: the morning period of a day.
  ///
  /// In ar, this message translates to:
  /// **'صباحية'**
  String get ownPeriodMorning;

  /// D189: under the period chips when he works by period and chose none.
  ///
  /// In ar, this message translates to:
  /// **'اختر الفترة: صباحية أو ليلية.'**
  String get ownPeriodRequired;

  /// D189: an empty day picker.
  ///
  /// In ar, this message translates to:
  /// **'اختر يومًا'**
  String get ownPickDay;

  /// D189: the sheet picking a payment's receipt.
  ///
  /// In ar, this message translates to:
  /// **'سند أي دفعة؟'**
  String get ownPickReceipt;

  /// D189: after noon after an hour («8:00 م»).
  ///
  /// In ar, this message translates to:
  /// **'م'**
  String get ownPm;

  /// D189: the booking card's money column.
  ///
  /// In ar, this message translates to:
  /// **'السعر'**
  String get ownPrice;

  /// D189: receipt line: what the money is for.
  ///
  /// In ar, this message translates to:
  /// **'عن'**
  String get ownReceiptFor;

  /// D189: receipt «عن» value: «عرس يوم الخميس 14 يناير 2027».
  ///
  /// In ar, this message translates to:
  /// **'{occasion} يوم {date}'**
  String ownReceiptForLine(String occasion, String date);

  /// D189: receipt line: the client.
  ///
  /// In ar, this message translates to:
  /// **'استلمنا من'**
  String get ownReceiptFrom;

  /// D189: receipt line.
  ///
  /// In ar, this message translates to:
  /// **'الباقي بعد هذا السند'**
  String get ownReceiptLeft;

  /// D189: the receipt as the WhatsApp message the client receives.
  ///
  /// In ar, this message translates to:
  /// **'سند قبض رقم {no}\n{business}\nاستلمنا من {client} مبلغ {amount} ({words} لا غير)\nعن {forLine}\nالباقي بعده: {left}\nبتاريخ {date}'**
  String ownReceiptMessage(
    String no,
    String business,
    String client,
    String amount,
    String words,
    String forLine,
    String left,
    String date,
  );

  /// D189: the receipt's number.
  ///
  /// In ar, this message translates to:
  /// **'رقم {no}'**
  String ownReceiptNo(String no);

  /// D189: sending needs the client's phone.
  ///
  /// In ar, this message translates to:
  /// **'لا جوال للعميل. أضفه من «عدّل» لترسل السند.'**
  String get ownReceiptNoPhone;

  /// D189 (5): receipt header settings, the read failed; saving is held so an empty form never overwrites it.
  ///
  /// In ar, this message translates to:
  /// **'لم نتمكن من قراءة ترويسة إيصالاتك، فلا يُحفظ شيء قبل قراءتها.'**
  String get ownReceiptProfileFailed;

  /// D189: the receipt settings' prompt.
  ///
  /// In ar, this message translates to:
  /// **'ماذا يظهر في رأس سندك؟'**
  String get ownReceiptQuestion;

  /// D189: the receipt's signature line.
  ///
  /// In ar, this message translates to:
  /// **'المستلم'**
  String get ownReceiptReceiver;

  /// D189 (3): the receipt of a payment he removed, opened from his record.
  ///
  /// In ar, this message translates to:
  /// **'حذفت هذه الدفعة. يبقى إيصالها للاطلاع، ورقمه لا يُعطى لغيرها.'**
  String get ownReceiptRemovedNote;

  /// D189: one payment in the receipt picker.
  ///
  /// In ar, this message translates to:
  /// **'سند {no} · {date}'**
  String ownReceiptRow(String no, String date);

  /// D189: send the receipt to the client by WhatsApp (as a written message).
  ///
  /// In ar, this message translates to:
  /// **'أرسله واتساب'**
  String get ownReceiptSend;

  /// D189: title of the receipt header settings, and its row in «ملفي».
  ///
  /// In ar, this message translates to:
  /// **'بيانات السند'**
  String get ownReceiptSettings;

  /// D189: the settings row's line in «ملفي».
  ///
  /// In ar, this message translates to:
  /// **'اسم نشاطك وجوالك وشروطك أسفل السند'**
  String get ownReceiptSettingsRow;

  /// D189: under the settings title.
  ///
  /// In ar, this message translates to:
  /// **'تظهر في رأس كل سند ترسله'**
  String get ownReceiptSettingsSub;

  /// D189: link from the receipt to its header settings.
  ///
  /// In ar, this message translates to:
  /// **'أكمل بيانات السند'**
  String get ownReceiptSetup;

  /// D189: the receipt's stamp line.
  ///
  /// In ar, this message translates to:
  /// **'الختم'**
  String get ownReceiptStamp;

  /// D189: the receipt's title.
  ///
  /// In ar, this message translates to:
  /// **'سند قبض'**
  String get ownReceiptTitle;

  /// D189: the amount in words on the receipt.
  ///
  /// In ar, this message translates to:
  /// **'{words} لا غير'**
  String ownReceiptWords(String words);

  /// D189: the booking card's money column: what he received.
  ///
  /// In ar, this message translates to:
  /// **'استلمت'**
  String get ownReceived;

  /// D189: card action.
  ///
  /// In ar, this message translates to:
  /// **'سجّل دفعة'**
  String get ownRecordPayment;

  /// D189: the booking card's money column: what is left.
  ///
  /// In ar, this message translates to:
  /// **'باقي'**
  String get ownRemaining;

  /// D189: on a receipt, remove a payment written by mistake.
  ///
  /// In ar, this message translates to:
  /// **'احذف هذه الدفعة'**
  String get ownRemovePayment;

  /// D189: what removing a payment does; its receipt number stays spent.
  ///
  /// In ar, this message translates to:
  /// **'تُطرح من «استلمت». ورقم سندها {no} لا يُعطى لدفعة أخرى.'**
  String ownRemovePaymentBody(String no);

  /// D189: the confirm button.
  ///
  /// In ar, this message translates to:
  /// **'احذف الدفعة'**
  String get ownRemovePaymentConfirm;

  /// D189: confirm removing a payment.
  ///
  /// In ar, this message translates to:
  /// **'تحذف دفعة {amount}؟'**
  String ownRemovePaymentTitle(String amount);

  /// D189: a payment was removed.
  ///
  /// In ar, this message translates to:
  /// **'حُذفت الدفعة.'**
  String get ownRemovedPayment;

  /// D189 (1): button under a failed read of his bookings or receipt header.
  ///
  /// In ar, this message translates to:
  /// **'أعد المحاولة'**
  String get ownRetry;

  /// D189: the form's button.
  ///
  /// In ar, this message translates to:
  /// **'احفظ الحجز'**
  String get ownSave;

  /// D189: an own-booking write failed for an unknown reason.
  ///
  /// In ar, this message translates to:
  /// **'لم يُحفظ. أعد المحاولة.'**
  String get ownSaveFailed;

  /// D189: the settings button.
  ///
  /// In ar, this message translates to:
  /// **'احفظ البيانات'**
  String get ownSaveReceipt;

  /// D189: the settings were saved.
  ///
  /// In ar, this message translates to:
  /// **'حُفظت بيانات السند.'**
  String get ownSavedReceipt;

  /// D189 (8): a free period.
  ///
  /// In ar, this message translates to:
  /// **'متاح'**
  String get ownSlotFree;

  /// D189 (8): a period with no place left, when he takes more than one a day.
  ///
  /// In ar, this message translates to:
  /// **'ممتلئ'**
  String get ownSlotFull;

  /// D189 (8): places left in a period.
  ///
  /// In ar, this message translates to:
  /// **'باقي {count}'**
  String ownSlotLeft(int count);

  /// D189 (8): a period taken, when he takes one a day.
  ///
  /// In ar, this message translates to:
  /// **'محجوز'**
  String get ownSlotTaken;

  /// D189: card action: open a WhatsApp chat with the client.
  ///
  /// In ar, this message translates to:
  /// **'راسله واتساب'**
  String get ownWhatsApp;

  /// Section title over the provider's account rows: his wedding plan, signing out, deleting the account.
  ///
  /// In ar, this message translates to:
  /// **'الحساب'**
  String get providerAccountTitle;

  /// Second button of the provider's confirm sheets: closes the sheet and changes nothing.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get providerConfirmCancel;

  /// Line under providerDeleteRow when confirmed bookings are ahead: the server refuses the deletion until they are handed over (B-33).
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{لديك حجز مؤكَّد قادم، ألغِه قبل حذف الحساب} =2{لديك حجزان مؤكَّدان قادمان، ألغِهما قبل حذف الحساب} few{لديك {count} حجوزات مؤكَّدة قادمة، ألغِها قبل حذف الحساب} many{لديك {count} حجزًا مؤكَّدًا قادمًا، ألغِها قبل حذف الحساب} other{لديك {count} حجز مؤكَّد قادم، ألغِها قبل حذف الحساب}}'**
  String providerDeleteBlockedSub(int count);

  /// Row on the provider's settings: opens the one account deletion page (D63).
  ///
  /// In ar, this message translates to:
  /// **'حذف الحساب'**
  String get providerDeleteRow;

  /// Line under providerDeleteRow when no confirmed booking is ahead: the account waits 30 days and can be restored meanwhile.
  ///
  /// In ar, this message translates to:
  /// **'يُحذف بعد 30 يومًا، ويمكنك التراجع قبلها'**
  String get providerDeleteSub;

  /// Main button of the open-plan sheet.
  ///
  /// In ar, this message translates to:
  /// **'فتح خطة عرسي'**
  String get providerOpenPlanConfirm;

  /// Line of the open-plan sheet: the provider's side closes, and the same number still opens it.
  ///
  /// In ar, this message translates to:
  /// **'نغلق واجهة المزوّد، ويبقى دخولك إليها بالرقم نفسه.'**
  String get providerOpenPlanConfirmBody;

  /// Title of the sheet confirming the move from the provider's side to his wedding plan.
  ///
  /// In ar, this message translates to:
  /// **'فتح خطة عرسك؟'**
  String get providerOpenPlanConfirmTitle;

  /// Row on the provider's settings: leave the provider's side for his own wedding plan.
  ///
  /// In ar, this message translates to:
  /// **'خطة عرسي'**
  String get providerOpenPlanRow;

  /// Line under providerOpenPlanRow: the same account opens both sides. An account may sign in by Google, Apple or email and have no phone number (D139), so it names the account, not the number.
  ///
  /// In ar, this message translates to:
  /// **'بالحساب نفسه'**
  String get providerOpenPlanSub;

  /// Line under the provider's account rows when opening his plan or signing out failed.
  ///
  /// In ar, this message translates to:
  /// **'لم نتمكن من إكمال ذلك. أعد المحاولة.'**
  String get providerSettingsActionFailed;

  /// Header of the provider's settings page (features/provider_portal/screens/provider_settings_screen.dart): his notifications and his account. Providers are addressed neutrally or with the usual masculine imperative (D70).
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات'**
  String get providerSettingsTitle;

  /// Line of the sign-out sheet: what signing out means.
  ///
  /// In ar, this message translates to:
  /// **'ستحتاج إلى الدخول من جديد للوصول إلى حساب المزوّد.'**
  String get providerSignOutConfirmBody;

  /// Title of the sheet confirming a provider's sign out.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الخروج؟'**
  String get providerSignOutConfirmTitle;

  /// Row on the provider's settings: signs out of this phone; also the confirm sheet's button.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الخروج'**
  String get providerSignOutRow;

  /// Line under providerSignOutRow.
  ///
  /// In ar, this message translates to:
  /// **'من هذا الجوال'**
  String get providerSignOutSub;

  /// The provider's one notification switch (the server's providerMessagesEnabled): requests, messages, answers to his offers, bookings changed, new reviews.
  ///
  /// In ar, this message translates to:
  /// **'طلبات العملاء ورسائلهم'**
  String get providerSwitchCustomers;

  /// Label for the current detail in the provider offer editor.
  ///
  /// In ar, this message translates to:
  /// **'{kind, select, included{ما يشمله السعر} excluded{ما لا يشمله السعر} extra{اسم الإضافة} other{تفصيل العرض}}'**
  String providerOfferLineLabel(String kind);

  /// D195: above the three currency chips under a provider's price (a service, a package, the joining service, an own booking). The price is kept in that currency, never converted. Neutral form.
  ///
  /// In ar, this message translates to:
  /// **'عملة السعر'**
  String get providerPriceCurrency;

  /// The hint in «ما تشمله» in the provider application, by the chosen category like providerServiceNameExample.
  ///
  /// In ar, this message translates to:
  /// **'{kind, select, hall{مثلًا: تتسع لـ500 ضيف مع الإضاءة والصوت} food{مثلًا: ثلاثة أصناف رئيسية مع الحلى} photo{مثلًا: 300 صورة معدّلة وفيلم 10 دقائق} decor{مثلًا: كوشة كاملة مع ورد الطاولات} music{مثلًا: ثلاث ساعات مع المعدات} attire{مثلًا: القياس والتعديل حتى يوم العرس} beauty{مثلًا: مكياج وتسريحة وبروفة قبلها} qat{مثلًا: التوصيل إلى المقيل} perfume{مثلًا: مبخرة لكل مجلس} henna{مثلًا: نقش اليدين والقدمين} other{مثلًا: ما يحصل عليه العميل بهذا السعر}}'**
  String providerServiceIncludesExample(String kind);

  /// The hint in «اسم الخدمة» in the provider application (provider_apply_screen.dart). It follows the chosen category (providerServiceKind in provider_board_view.dart), so a hall is not told «صور وفيديو للزفاف» (Rashad 2026-12-06: examples must fit the screen).
  ///
  /// In ar, this message translates to:
  /// **'{kind, select, hall{مثلًا: قاعة الأفراح لليلة كاملة} food{مثلًا: وجبة عشاء للضيوف} photo{مثلًا: صور وفيديو للزفاف} decor{مثلًا: تنسيق الكوشة والورد} music{مثلًا: فرقة شعبية للزفة} attire{مثلًا: تفصيل فستان الزفاف} beauty{مثلًا: مكياج العروس وتسريحتها} qat{مثلًا: قات المقيل للضيوف} perfume{مثلًا: بخور وعطور العرس} henna{مثلًا: نقش الحناء للعروس} other{مثلًا: اسم الخدمة كما يعرفه الناس}}'**
  String providerServiceNameExample(String kind);

  /// Button on the page's photos, with more than one: opens every work photo. How many is the counter's («1 من 5»), so it is not said twice.
  ///
  /// In ar, this message translates to:
  /// **'كل الصور'**
  String get providersAllPhotos;

  /// The back button on a provider's page.
  ///
  /// In ar, this message translates to:
  /// **'رجوع'**
  String get providersBack;

  /// Under providersBoardEmptyTitle: where the services come from.
  ///
  /// In ar, this message translates to:
  /// **'{wedding, select, own{{gender, select, female{أضيفي بنود عرسك في المال ({venue}، الضيافة، التصوير…) فتظهر هنا، أو ابحثي في «الدليل».} other{أضف بنود عرسك في المال ({venue}، الضيافة، التصوير…) فتظهر هنا، أو ابحث في «الدليل».}}} other{{gender, select, female{أضيفي بنود العرس في المال ({venue}، الضيافة، التصوير…) فتظهر هنا، أو ابحثي في «الدليل».} other{أضف بنود العرس في المال ({venue}، الضيافة، التصوير…) فتظهر هنا، أو ابحث في «الدليل».}}}}'**
  String providersBoardEmptyHelp(String wedding, String gender, String venue);

  /// NEW-968: providersBoardEmptyHelp for a participant who manages the providers but not the money: where the services come from, without asking him to add the items he cannot add.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{تظهر هنا خدمات العرس حين تُضاف بنودها في المال ({venue}، الضيافة، التصوير…)، أو ابحثي في «الدليل».} other{تظهر هنا خدمات العرس حين تُضاف بنودها في المال ({venue}، الضيافة، التصوير…)، أو ابحث في «الدليل».}}'**
  String providersBoardEmptyHelpReader(String gender, String venue);

  /// f01 with no service yet.
  ///
  /// In ar, this message translates to:
  /// **'{wedding, select, own{لا خدمات في خطتك بعد} other{لا خدمات في الخطة بعد}}'**
  String providersBoardEmptyTitle(String wedding);

  /// f01, beside «خدمات عرسك»: what the four bars of each service row stand for, in order. The no-break spaces keep «طلب حجز» whole and each dot with the stage before it, so the line breaks only between stages (a break left «محجوز» alone, walks 2026-12-06).
  ///
  /// In ar, this message translates to:
  /// **'طلب · عرض · طلب حجز · محجوز'**
  String get providersBoardStages;

  /// f01, the title over the plan's services on «طلباتي». NEW-968: the owner's wedding to the owner, the wedding to a participant.
  ///
  /// In ar, this message translates to:
  /// **'{wedding, select, own{خدمات عرسك} other{خدمات العرس}}'**
  String providersBoardTitle(String wedding);

  /// The same: his lowest price is over the item's amount.
  ///
  /// In ar, this message translates to:
  /// **'{wedding, select, own{أعلى من بندك} other{أعلى من بند العرس}}'**
  String providersBudgetAbove(String wedding);

  /// Tooltip of the × on the money item's line.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء تصفية البند'**
  String get providersBudgetClear;

  /// Line above a list that came from one of the plan's money items without an amount.
  ///
  /// In ar, this message translates to:
  /// **'حسب بند {item}'**
  String providersBudgetLine(String item);

  /// The same with the item's amount (follows «أخفِ المبالغ»).
  ///
  /// In ar, this message translates to:
  /// **'حسب بند {item}: {amount}'**
  String providersBudgetLineAmount(String item, String amount);

  /// A card's status line when the list came from a money item: his lowest price in riyals does not pass the item's amount (the rule his page reads too, priceFitsItem). NEW-968: the owner's item to the owner, the wedding's to a participant.
  ///
  /// In ar, this message translates to:
  /// **'{wedding, select, own{ضمن بندك} other{ضمن بند العرس}}'**
  String providersBudgetWithin(String wedding);

  /// The main button of an unclaimed listing's page: calls his number.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{اتصلي} other{اتصل}}'**
  String providersCall(String gender);

  /// Toast when the phone could not start the call.
  ///
  /// In ar, this message translates to:
  /// **'لم نتمكن من الاتصال من هذا الجوال.'**
  String get providersCallFailed;

  /// First category chip: every kind of provider.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get providersChipAll;

  /// A category chip with how many providers it opens under the filter, from the server's category counts: «تصوير (12)». A chip whose count is zero is not shown.
  ///
  /// In ar, this message translates to:
  /// **'{name} ({count})'**
  String providersChipWithCount(String name, int count);

  /// f04, under the offers before one is chosen: what choosing does.
  ///
  /// In ar, this message translates to:
  /// **'{wedding, select, own{{gender, select, female{حين تختارين، تطلبين منهم حجز يوم عرسك، وحين تطلبين الحجز يدخل السعر في المال.} other{حين تختار، تطلب منهم حجز يوم عرسك، وحين تطلب الحجز يدخل السعر في المال.}}} other{{gender, select, female{حين تختارين، تطلبين منهم حجز يوم العرس، وحين تطلبين الحجز يدخل السعر في المال.} other{حين تختار، تطلب منهم حجز يوم العرس، وحين تطلب الحجز يدخل السعر في المال.}}}}'**
  String providersChooseNote(String wedding, String gender);

  /// f04, the chosen offer before its booking is asked for.
  ///
  /// In ar, this message translates to:
  /// **'{wedding, select, own{{gender, select, female{بقي أن تطلبي منهم حجز يوم عرسك} other{بقي أن تطلب منهم حجز يوم عرسك}}} other{{gender, select, female{بقي أن تطلبي منهم حجز يوم العرس} other{بقي أن تطلب منهم حجز يوم العرس}}}}'**
  String providersChosenAskDay(String wedding, String gender);

  /// The favourites' button: opens the two picked providers side by side.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{قارني بين الاثنين} other{قارن بين الاثنين}}'**
  String providersCompare(String gender);

  /// What a screen reader says for the compare box on a saved provider's row.
  ///
  /// In ar, this message translates to:
  /// **'اختيار للمقارنة'**
  String get providersComparePick;

  /// Over the compare button while fewer than two of one kind are picked.
  ///
  /// In ar, this message translates to:
  /// **'تكون المقارنة بين اثنين من القسم نفسه.'**
  String get providersCompareSameKind;

  /// How many providers the list holds, from the page's total, at the start of the line above the list: «32 مزوّدًا».
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لا مزوّدين} =1{مزوّد واحد} =2{مزوّدان} few{{count} مزوّدين} many{{count} مزوّدًا} other{{count} مزوّد}}'**
  String providersCount(int count);

  /// The count line with the picked city: «32 مزوّدًا في صنعاء».
  ///
  /// In ar, this message translates to:
  /// **'{count} في {city}'**
  String providersCountInCity(String count, String city);

  /// A card's status line and the page's day line: the provider closed the plan's wedding day in his calendar (dayStatus CLOSED).
  ///
  /// In ar, this message translates to:
  /// **'{wedding, select, own{مغلق يوم عرسك} other{مغلق يوم العرس}}'**
  String providersDayClosed(String wedding);

  /// Over the disabled «اطلب عرض سعر» on a provider's page when he closed the wedding day.
  ///
  /// In ar, this message translates to:
  /// **'{wedding, select, own{أغلق يوم عرسك في تقويمه، فلا يستقبل طلبًا لهذا اليوم.} other{أغلق يوم العرس في تقويمه، فلا يستقبل طلبًا لهذا اليوم.}}'**
  String providersDayClosedReason(String wedding);

  /// A card's status line and the page's day line: Aarast's confirmed bookings filled the provider's own daily number that day (dayStatus FULL).
  ///
  /// In ar, this message translates to:
  /// **'{wedding, select, own{محجوز يوم عرسك} other{محجوز يوم العرس}}'**
  String providersDayFull(String wedding);

  /// Over the disabled «اطلب عرض سعر» when Aarast's bookings filled his day.
  ///
  /// In ar, this message translates to:
  /// **'{wedding, select, own{امتلأ يوم عرسك بحجوزاته في أعرست، فلا يستقبل طلبًا لهذا اليوم.} other{امتلأ يوم العرس بحجوزاته في أعرست، فلا يستقبل طلبًا لهذا اليوم.}}'**
  String providersDayFullReason(String wedding);

  /// The page's day line when nothing is known of the wedding day in his calendar (never «free»).
  ///
  /// In ar, this message translates to:
  /// **'{wedding, select, own{{gender, select, female{لا نعرف تقويمه ليوم عرسك، اسأليه في الطلب} other{لا نعرف تقويمه ليوم عرسك، اسأله في الطلب}}} other{{gender, select, female{لا نعرف تقويمه ليوم العرس، اسأليه في الطلب} other{لا نعرف تقويمه ليوم العرس، اسأله في الطلب}}}}'**
  String providersDayUnknown(String wedding, String gender);

  /// The same for a listing its owner has not claimed: it takes no request, so the day is asked on the phone.
  ///
  /// In ar, this message translates to:
  /// **'{wedding, select, own{{gender, select, female{لا نعرف تقويمه ليوم عرسك، اسأليه حين تتصلين به} other{لا نعرف تقويمه ليوم عرسك، اسأله حين تتصل به}}} other{{gender, select, female{لا نعرف تقويمه ليوم العرس، اسأليه حين تتصلين به} other{لا نعرف تقويمه ليوم العرس، اسأله حين تتصل به}}}}'**
  String providersDayUnknownCall(String wedding, String gender);

  /// A card's status line and the page's day line when the reader's own confirmed booking holds the provider on the plan's wedding day: said as theirs, in the good colour, instead of «محجوز يوم عرسك» (the day's count includes their booking). Unvocalised «لك» reads for him and for her. A participant booked him for the plan, not for himself: «محجوز للخطة».
  ///
  /// In ar, this message translates to:
  /// **'{wedding, select, own{محجوز لك يوم عرسك} other{محجوز للخطة يوم العرس}}'**
  String providersDayYours(String wedding);

  /// A provider's page that could not be read, with no copy on the phone.
  ///
  /// In ar, this message translates to:
  /// **'لم تصل صفحة المزوّد'**
  String get providersDetailsErrorTitle;

  /// Line under providersDetailsMissingTitle.
  ///
  /// In ar, this message translates to:
  /// **'ربما حُذف ملفه من الدليل.'**
  String get providersDetailsMissingBody;

  /// A provider's page whose provider the server does not know.
  ///
  /// In ar, this message translates to:
  /// **'لم نجد هذا المزوّد'**
  String get providersDetailsMissingTitle;

  /// Line at the top of a provider's page when it or one of its sections could not be refreshed.
  ///
  /// In ar, this message translates to:
  /// **'لم تتحدّث الصفحة كاملة، فهذه آخر نسخة منها.'**
  String get providersDetailsStale;

  /// Line under providersEmptyDirectoryTitle.
  ///
  /// In ar, this message translates to:
  /// **'يظهر المزوّدون هنا بعد أن يسجّلوا ويعتمدهم فريق أعرست.'**
  String get providersEmptyDirectoryBody;

  /// The directory with no filter has nobody.
  ///
  /// In ar, this message translates to:
  /// **'لا مزوّدين في الدليل بعد'**
  String get providersEmptyDirectoryTitle;

  /// What a screen reader says for an empty heart on a card or a page.
  ///
  /// In ar, this message translates to:
  /// **'إضافة إلى المفضلة'**
  String get providersFavoriteAdd;

  /// Toast when a heart could not be saved or removed.
  ///
  /// In ar, this message translates to:
  /// **'لم تُحفظ المفضلة، فالاتصال لم يصل.'**
  String get providersFavoriteFailed;

  /// A heart tapped without an account.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{تُحفظ المفضلة في حسابك. سجّلي الدخول لتحفظي المزوّد.} other{تُحفظ المفضلة في حسابك. سجّل الدخول لتحفظ المزوّد.}}'**
  String providersFavoriteNeedsAccount(String gender);

  /// What a screen reader says for a filled heart.
  ///
  /// In ar, this message translates to:
  /// **'إزالة من المفضلة'**
  String get providersFavoriteRemove;

  /// The empty favourites' button: opens the directory tab.
  ///
  /// In ar, this message translates to:
  /// **'تصفّح الدليل'**
  String get providersFavoritesBrowse;

  /// Line under providersFavoritesEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{احفظي المزوّد بالقلب ليظهر هنا، وقارني بينه وبين غيره.} other{احفظ المزوّد بالقلب ليظهر هنا، وقارن بينه وبين غيره.}}'**
  String providersFavoritesEmptyBody(String gender);

  /// The favourites tab with nobody saved.
  ///
  /// In ar, this message translates to:
  /// **'لا مزوّدين في المفضلة بعد'**
  String get providersFavoritesEmptyTitle;

  /// The saved providers could not be read (not «nothing saved»).
  ///
  /// In ar, this message translates to:
  /// **'لم تصل المفضلة'**
  String get providersFavoritesErrorTitle;

  /// Line above the directory when the saved providers could not be read.
  ///
  /// In ar, this message translates to:
  /// **'لم تتحدّث المفضلة، فقد تكون علامات القلب قديمة.'**
  String get providersFavoritesStale;

  /// The badge at the start of a card's picture: a paid placement (B-43). Renaming it «إعلان» waits for the owner.
  ///
  /// In ar, this message translates to:
  /// **'مميز'**
  String get providersFeatured;

  /// What a screen reader says for the «مميز» badge, which opens its explanation.
  ///
  /// In ar, this message translates to:
  /// **'مميز: لماذا يظهر أولًا؟'**
  String get providersFeaturedSpoken;

  /// The sheet a tap on «مميز» opens: what the badge means.
  ///
  /// In ar, this message translates to:
  /// **'دفع هذا المزوّد ليظهر أولًا. ليس ترشيحًا من أعرست.'**
  String get providersFeaturedWhy;

  /// City choice: no city filter.
  ///
  /// In ar, this message translates to:
  /// **'كل المدن'**
  String get providersFilterAllCities;

  /// Button at the end of the search row that opens the filter sheet; the number is how many filters are on (the city, hiding the busy).
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{التصفية} other{التصفية ({count})}}'**
  String providersFilterButton(int count);

  /// Label over the city choices in the filter sheet.
  ///
  /// In ar, this message translates to:
  /// **'المدينة'**
  String get providersFilterCity;

  /// Clears the city, the category, the money item and hiding the busy: in the filter sheet and under a list the filter emptied.
  ///
  /// In ar, this message translates to:
  /// **'مسح التصفية'**
  String get providersFilterClear;

  /// The filter sheet's button while the list answers a changed filter.
  ///
  /// In ar, this message translates to:
  /// **'نحسب…'**
  String get providersFilterCounting;

  /// Switch in the filter sheet, only with a wedding day still to come: leaves out those known to take nothing that day.
  ///
  /// In ar, this message translates to:
  /// **'{wedding, select, own{إخفاء المحجوزين يوم عرسك} other{إخفاء المحجوزين يوم العرس}}'**
  String providersFilterHideBusy(String wedding);

  /// Line under the hide-busy switch: what it hides, and that the rest are not known to be free.
  ///
  /// In ar, this message translates to:
  /// **'{wedding, select, own{نخفي من أغلق يوم عرسك أو امتلأ بحجوزات أعرست. ومن يبقى قد يكون محجوزًا خارج أعرست.} other{نخفي من أغلق يوم العرس أو امتلأ بحجوزات أعرست. ومن يبقى قد يكون محجوزًا خارج أعرست.}}'**
  String providersFilterHideBusyHelp(String wedding);

  /// Line under providersFilterMissTitle.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{جرّبي مدينة أو قسمًا آخر، أو امسحي التصفية.} other{جرّب مدينة أو قسمًا آخر، أو امسح التصفية.}}'**
  String providersFilterMissBody(String gender);

  /// The filter (city, category, money item, hiding the busy) left nobody.
  ///
  /// In ar, this message translates to:
  /// **'لا مزوّدين بهذه التصفية'**
  String get providersFilterMissTitle;

  /// The filter sheet's button, with how many the filter shows (the page's total).
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لا مزوّدين بهذه التصفية} =1{عرض مزوّد واحد} =2{عرض المزوّدَين} few{عرض {count} مزوّدين} many{عرض {count} مزوّدًا} other{عرض {count} مزوّد}}'**
  String providersFilterShow(int count);

  /// Title of the filter sheet: the city and hiding those busy on the wedding day.
  ///
  /// In ar, this message translates to:
  /// **'التصفية'**
  String get providersFilterTitle;

  /// x22, the way to the halls. The hall named by the plan's side; the wedding the owner's to the owner, the wedding to a participant (NEW-968).
  ///
  /// In ar, this message translates to:
  /// **'{wedding, select, own{{plan, select, bride{صالات لعرسك} other{قاعات لعرسك}}} other{{plan, select, bride{صالات للعرس} other{قاعات للعرس}}}}'**
  String providersFirstHalls(String wedding, String plan);

  /// x22, under providersFirstHalls when the plan has no city and no item amount.
  ///
  /// In ar, this message translates to:
  /// **'{plan, select, bride{كل الصالات في الدليل} other{كل القاعات في الدليل}}'**
  String providersFirstHallsAll(String plan);

  /// x22, under providersFirstHalls, after providersBudgetWithin when the item fits: the plan's city.
  ///
  /// In ar, this message translates to:
  /// **'في {city}'**
  String providersFirstHallsCity(String city);

  /// The main button while a request waits for his answer: opens its conversation.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{تابعي طلبك} other{تابع طلبك}}'**
  String providersFollowRequest(String gender);

  /// Closes an explanation sheet («مميز», «كيف نرتّب؟»).
  ///
  /// In ar, this message translates to:
  /// **'فهمت'**
  String get providersGotIt;

  /// Line above the directory for a reader without an account.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{تصفّحي الآن، واطلبي العروض بعد حفظ خطتك برقم جوالك.} other{تصفّح الآن، واطلب العروض بعد حفظ خطتك برقم جوالك.}}'**
  String providersGuestNote(String gender);

  /// What a screen reader says the tappable status line opens: the plan's bookings.
  ///
  /// In ar, this message translates to:
  /// **'الحجوزات'**
  String get providersHeaderBookings;

  /// Status line beside the title when the tab is the directory alone (no plan or no account yet).
  ///
  /// In ar, this message translates to:
  /// **'{wedding, select, own{{gender, select, female{ابحثي عن مزوّدي عرسك} other{ابحث عن مزوّدي عرسك}}} other{{gender, select, female{ابحثي عن مزوّدي العرس} other{ابحث عن مزوّدي العرس}}}}'**
  String providersHeaderBrowse(String wedding, String gender);

  /// Status line beside the tab's title while the plan's requests are still being read.
  ///
  /// In ar, this message translates to:
  /// **'لحظة…'**
  String get providersHeaderLoading;

  /// Status line beside the title on a plan's first visit: no request, booking or favourite yet.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{لم تطلبي من أحد بعد} other{لم تطلب من أحد بعد}}'**
  String providersHeaderNothingAsked(String gender);

  /// A card's second line when the category he was found under differs from his own: «تصوير · صنعاء».
  ///
  /// In ar, this message translates to:
  /// **'{kind} · {city}'**
  String providersKindAndCity(String kind, String city);

  /// Toast when one of his links could not be opened.
  ///
  /// In ar, this message translates to:
  /// **'لم نتمكن من فتح الرابط.'**
  String get providersLinkFailed;

  /// Joins a package's lines into one natural line («مصوران، فيلم 10 دقائق») and a city with an address («صنعاء، شارع حدة»), never a chain of dots.
  ///
  /// In ar, this message translates to:
  /// **'، '**
  String get providersListSeparator;

  /// Line under providersLoadErrorTitle.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{تحقّقي من الاتصال ثم أعيدي المحاولة.} other{تحقّق من الاتصال ثم أعد المحاولة.}}'**
  String providersLoadErrorBody(String gender);

  /// The directory could not be read and the phone has no copy of it.
  ///
  /// In ar, this message translates to:
  /// **'لم يصل الدليل'**
  String get providersLoadErrorTitle;

  /// Under the list: loads the next page of providers.
  ///
  /// In ar, this message translates to:
  /// **'عرض المزيد'**
  String get providersLoadMore;

  /// Under the list when the next page could not be read.
  ///
  /// In ar, this message translates to:
  /// **'لم تصل بقية القائمة.'**
  String get providersLoadMoreFailed;

  /// Line under providersLocationTitle, to whoever sets the plan's details (NEW-968: the city is the wedding's to a participant).
  ///
  /// In ar, this message translates to:
  /// **'{wedding, select, own{{gender, select, female{أكملي مكان العرس لنعرض مزوّدي مدينتك.} other{أكمل مكان العرس لنعرض مزوّدي مدينتك.}}} other{{gender, select, female{أكملي مكان العرس لنعرض مزوّدي مدينة العرس.} other{أكمل مكان العرس لنعرض مزوّدي مدينة العرس.}}}}'**
  String providersLocationBody(String wedding, String gender);

  /// Row above the list when the plan's place is incomplete: opens the plan's details.
  ///
  /// In ar, this message translates to:
  /// **'{wedding, select, own{أين عرسك؟} other{أين العرس؟}}'**
  String providersLocationTitle(String wedding);

  /// Toast when the phone could not open the map.
  ///
  /// In ar, this message translates to:
  /// **'لم نتمكن من فتح الخريطة على هذا الجوال.'**
  String get providersMapFailed;

  /// In place of the rating: a provider with no review whose listing is under 30 days old.
  ///
  /// In ar, this message translates to:
  /// **'جديد'**
  String get providersNew;

  /// In place of the rating: a provider with no review, listed 30 days or more.
  ///
  /// In ar, this message translates to:
  /// **'لا تقييمات بعد'**
  String get providersNoReviews;

  /// NEW-985: the main button on a provider the plan has booked for its wedding day: opens the booking, not a new request.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{افتحي الحجز} other{افتح الحجز}}'**
  String providersOpenBooking(String gender);

  /// What a screen reader says a card opens.
  ///
  /// In ar, this message translates to:
  /// **'صفحة {name}'**
  String providersOpenDetails(String name);

  /// The main button when the request was accepted: opens it in «طلباتي».
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{افتحيه في طلباتي} other{افتحه في طلباتي}}'**
  String providersOpenInRequests(String gender);

  /// Under the address: opens his place in the phone's maps (from his latitude and longitude).
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{افتحي الخريطة} other{افتح الخريطة}}'**
  String providersOpenMap(String gender);

  /// The main button when he answered with an offer.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{افتحي العرض} other{افتح العرض}}'**
  String providersOpenOffer(String gender);

  /// What a screen reader says a tap on the page's photo does.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{افتحي الصور} other{افتح الصور}}'**
  String providersOpenPhotos(String gender);

  /// Toast when the latest request belongs to another plan than the open one.
  ///
  /// In ar, this message translates to:
  /// **'هذا العرض لخطة أخرى غير المفتوحة الآن.'**
  String get providersOtherPlanOffer;

  /// On the page's photo: which photo is shown of how many, «2 من 9».
  ///
  /// In ar, this message translates to:
  /// **'{index} من {total}'**
  String providersPhotoCounter(int index, int total);

  /// A provider's price line: where his published prices (services and packages, inside the asked category) start, whole on his card and his page alike (D173): «من 250,000 ر.ي».
  ///
  /// In ar, this message translates to:
  /// **'من {amount}'**
  String providersPriceFrom(String amount);

  /// In place of the price line when the provider published no price.
  ///
  /// In ar, this message translates to:
  /// **'السعر عند الطلب'**
  String get providersPriceOnRequest;

  /// The page's price line when his lowest riyal price fits the plan's item for his kind.
  ///
  /// In ar, this message translates to:
  /// **'{wedding, select, own{{price} · ضمن بندك} other{{price} · ضمن بند العرس}}'**
  String providersPriceWithinItem(String wedding, String price);

  /// What a screen reader says for «★ 4.8 (63)».
  ///
  /// In ar, this message translates to:
  /// **'التقييم {average} من 5، {count}'**
  String providersRatingSpoken(String average, String count);

  /// Over the provider's published reply under a review.
  ///
  /// In ar, this message translates to:
  /// **'ردّ {name}'**
  String providersReplyFrom(String name);

  /// Tooltip of the flag on a review.
  ///
  /// In ar, this message translates to:
  /// **'الإبلاغ عن التقييم'**
  String get providersReportReview;

  /// The main button when the latest request to him is over (cancelled, declined, expired).
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{اطلبي عرضًا جديدًا} other{اطلب عرضًا جديدًا}}'**
  String providersRequestAgain(String gender);

  /// The page's main button: asks this provider for a quote (a claimed listing).
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{اطلبي عرض سعر} other{اطلب عرض سعر}}'**
  String providersRequestQuote(String gender);

  /// The same when his usual answer takes a day or more.
  ///
  /// In ar, this message translates to:
  /// **'{days, plural, =1{يردّ عادة خلال يوم} =2{يردّ عادة خلال يومين} few{يردّ عادة خلال {days} أيام} many{يردّ عادة خلال {days} يومًا} other{يردّ عادة خلال {days} يوم}}'**
  String providersRespondsDays(int days);

  /// His usual answer time, said only when he answered 80% of his requests or more (responsiveness.typicalResponseHours under a day).
  ///
  /// In ar, this message translates to:
  /// **'{hours, plural, =1{يردّ عادة خلال ساعة} =2{يردّ عادة خلال ساعتين} few{يردّ عادة خلال {hours} ساعات} many{يردّ عادة خلال {hours} ساعة} other{يردّ عادة خلال {hours} ساعة}}'**
  String providersRespondsHours(int hours);

  /// His answered share when it is under 80%: his answer time is then not said.
  ///
  /// In ar, this message translates to:
  /// **'يردّ على {percent}% من الطلبات'**
  String providersRespondsShare(int percent);

  /// Retries what could not load: the directory, the rest of the list, a provider's page.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{أعيدي المحاولة} other{أعد المحاولة}}'**
  String providersRetry(String gender);

  /// How many published reviews: in the rating's spoken label and under the average in the reviews summary.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لا تقييمات} =1{تقييم واحد} =2{تقييمان} few{{count} تقييمات} many{{count} تقييمًا} other{{count} تقييم}}'**
  String providersReviewCount(int count);

  /// A review reported without an account.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{ادخلي حسابك أولًا لتبلّغي عن التقييم.} other{ادخل حسابك أولًا لتبلّغ عن التقييم.}}'**
  String providersReviewNeedsAccount(String gender);

  /// A review's author when no name is sent.
  ///
  /// In ar, this message translates to:
  /// **'من أعرست'**
  String get providersReviewerFallback;

  /// Under the newest three reviews: shows the rest on the page.
  ///
  /// In ar, this message translates to:
  /// **'كل التقييمات ({count})'**
  String providersReviewsAll(int count);

  /// Under the shown reviews: reads the next page of them.
  ///
  /// In ar, this message translates to:
  /// **'المزيد من التقييمات'**
  String get providersReviewsMore;

  /// At the end of the count line, in place of the order, when the list is the phone's saved copy: no order and no hiding were applied to it.
  ///
  /// In ar, this message translates to:
  /// **'نسخة محفوظة'**
  String get providersSavedCopy;

  /// Line above the list when it is the phone's saved copy.
  ///
  /// In ar, this message translates to:
  /// **'لم يصل الدليل، فهذه آخر نسخة في جوالك، بلا ترتيب ولا إخفاء. سنحدّثها حين يعود الاتصال.'**
  String get providersSavedCopyNote;

  /// Tooltip of the × in the search box, and the action under a search that found nobody.
  ///
  /// In ar, this message translates to:
  /// **'مسح البحث'**
  String get providersSearchClear;

  /// Hint inside the directory's search box: kinds people look for, in the plan's words (the venue is «القاعة» in a groom's plan and «الصالة» in a bride's).
  ///
  /// In ar, this message translates to:
  /// **'{plan, select, bride{صالة، كوافيرة، اسم مزوّد…} other{قاعة، مصوّر، اسم مزوّد…}}'**
  String providersSearchHint(String plan);

  /// Under a search that found nobody, when the typed word names a category («مصور» → «تصوير»): opens that category.
  ///
  /// In ar, this message translates to:
  /// **'البحث في قسم {name}'**
  String providersSearchInCategory(String name);

  /// Line under providersSearchMissTitle.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{تأكدي من الاسم، أو ابحثي في قسم.} other{تأكد من الاسم، أو ابحث في قسم.}}'**
  String providersSearchMissBody(String gender);

  /// A typed search found nobody.
  ///
  /// In ar, this message translates to:
  /// **'لم نجد «{query}»'**
  String providersSearchMissTitle(String query);

  /// Section of a provider's page: what he wrote about himself.
  ///
  /// In ar, this message translates to:
  /// **'عن المزوّد'**
  String get providersSectionAbout;

  /// Section of a provider's page: his TikTok, Instagram and Facebook.
  ///
  /// In ar, this message translates to:
  /// **'روابط أعماله'**
  String get providersSectionLinks;

  /// Section of a venue's or a caterer's page: his address and the map.
  ///
  /// In ar, this message translates to:
  /// **'الموقع'**
  String get providersSectionLocation;

  /// Section of a provider's page: his packages.
  ///
  /// In ar, this message translates to:
  /// **'الباقات'**
  String get providersSectionPackages;

  /// Section of a provider's page: the summary and the newest reviews.
  ///
  /// In ar, this message translates to:
  /// **'التقييمات'**
  String get providersSectionReviews;

  /// Section of a provider's page: his services, each with its price or «السعر عند الطلب».
  ///
  /// In ar, this message translates to:
  /// **'الخدمات'**
  String get providersSectionServices;

  /// Link at the end of a category shelf's title: opens the category as a list.
  ///
  /// In ar, this message translates to:
  /// **'عرض الكل'**
  String get providersShelfAll;

  /// The server's default order (docs/project/PROVIDER_RANKING.md «الأنسب»): on the sort button and in the sort sheet.
  ///
  /// In ar, this message translates to:
  /// **'الأنسب'**
  String get providersSortBest;

  /// What a screen reader says for the sort button at the end of the count line.
  ///
  /// In ar, this message translates to:
  /// **'الترتيب: {sort}'**
  String providersSortButtonLabel(String sort);

  /// Link in the sort sheet that opens, in place, how each order works.
  ///
  /// In ar, this message translates to:
  /// **'كيف نرتّب؟'**
  String get providersSortHow;

  /// First step of «الأنسب» in «كيف نرتّب؟».
  ///
  /// In ar, this message translates to:
  /// **'الموثّقون أولًا: راجع فريق أعرست وثائقهم.'**
  String get providersSortHowBest1;

  /// Second step of «الأنسب»: the paid placement, marked on the card.
  ///
  /// In ar, this message translates to:
  /// **'ثم المميزون، وعلى بطاقتهم «مميز» لأنهم دفعوا ليظهروا أولًا.'**
  String get providersSortHowBest2;

  /// Third step of «الأنسب»: the quality score (rating, work photos and a published price, answering).
  ///
  /// In ar, this message translates to:
  /// **'ثم الأجود: تقييماتهم وعددها، وصور أعمالهم وأسعارهم المنشورة، وسرعة ردّهم.'**
  String get providersSortHowBest3;

  /// How «الأقل سعرًا» orders, in «كيف نرتّب؟».
  ///
  /// In ar, this message translates to:
  /// **'«الأقل سعرًا»: بأقل سعر في القسم المختار، ومن لم ينشر سعرًا يأتي بعدهم.'**
  String get providersSortHowPrice;

  /// How «الأعلى تقييمًا» orders, in «كيف نرتّب؟».
  ///
  /// In ar, this message translates to:
  /// **'«الأعلى تقييمًا»: من لا تقييم له يأتي بعد كل من له تقييم.'**
  String get providersSortHowRating;

  /// Order by the lowest price inside the chosen category; offered only with a category.
  ///
  /// In ar, this message translates to:
  /// **'الأقل سعرًا'**
  String get providersSortPrice;

  /// Under «الأقل سعرًا» in the sort sheet while no category is chosen: why it cannot be picked.
  ///
  /// In ar, this message translates to:
  /// **'يظهر بعد اختيار قسم، فالأسعار تُقارن داخل القسم الواحد.'**
  String get providersSortPriceNeedsCategory;

  /// Order by the corrected rating; whoever has no review comes after every rated provider.
  ///
  /// In ar, this message translates to:
  /// **'الأعلى تقييمًا'**
  String get providersSortRating;

  /// Title of the sort sheet opened from «الأنسب ▾».
  ///
  /// In ar, this message translates to:
  /// **'الترتيب'**
  String get providersSortTitle;

  /// What a screen reader says for a review's stars.
  ///
  /// In ar, this message translates to:
  /// **'{stars} من 5'**
  String providersStarsSpoken(int stars);

  /// Third tab: the conversations with providers.
  ///
  /// In ar, this message translates to:
  /// **'المحادثات'**
  String get providersTabChats;

  /// The conversations tab with this plan's unread messages, «المحادثات 2»; the bare tab name when none is unread.
  ///
  /// In ar, this message translates to:
  /// **'المحادثات {count}'**
  String providersTabChatsUnread(int count);

  /// First tab of the providers tab: the directory of providers (was «استكشف», REFINEMENT_SPEC 2.8 glossary).
  ///
  /// In ar, this message translates to:
  /// **'الدليل'**
  String get providersTabDirectory;

  /// Fourth tab: the providers the reader saved with the heart.
  ///
  /// In ar, this message translates to:
  /// **'المفضلة'**
  String get providersTabFavorites;

  /// Second tab: the plan's quote requests and bookings, by service.
  ///
  /// In ar, this message translates to:
  /// **'طلباتي'**
  String get providersTabRequests;

  /// Title of the providers tab (features/marketplace/screens/provider_marketplace_screen.dart), over its four tabs; scrolls away with them on the directory.
  ///
  /// In ar, this message translates to:
  /// **'المزوّدون'**
  String get providersTitle;

  /// Over «اتصل» and «واتساب» on an unclaimed listing's page.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{لم يستلم صاحبه ملفه بعد، فتواصلي معه مباشرة.} other{لم يستلم صاحبه ملفه بعد، فتواصل معه مباشرة.}}'**
  String providersUnclaimedFooter(String gender);

  /// A card's status line for a listing its owner has not claimed: it takes no quote request in the app.
  ///
  /// In ar, this message translates to:
  /// **'لا يستقبل طلبات بعد'**
  String get providersUnclaimedLine;

  /// The hall as a plan's item: «القاعة» in a groom's plan, «الصالة» in a bride's (LANGUAGE.md: by the plan's side, not the reader).
  ///
  /// In ar, this message translates to:
  /// **'{plan, select, bride{الصالة} other{القاعة}}'**
  String providersVenueItem(String plan);

  /// The venue category's name in the plan's word, wherever a category is named (chips, shelves, cards).
  ///
  /// In ar, this message translates to:
  /// **'{plan, select, bride{صالة} other{قاعة}}'**
  String providersVenueKind(String plan);

  /// What the check mark beside a provider's name means (the admin checked his documents); tooltip and screen reader.
  ///
  /// In ar, this message translates to:
  /// **'موثّق'**
  String get providersVerified;

  /// The page's second button: opens a WhatsApp chat with his number.
  ///
  /// In ar, this message translates to:
  /// **'واتساب'**
  String get providersWhatsApp;

  /// Toast when WhatsApp could not be opened.
  ///
  /// In ar, this message translates to:
  /// **'لم نتمكن من فتح واتساب على هذا الجوال.'**
  String get providersWhatsAppFailed;

  /// Button under the photos, for a bride only (the server sends the women's album to brides alone): opens it apart from the other photos.
  ///
  /// In ar, this message translates to:
  /// **'ألبوم النساء ({count})'**
  String providersWomenAlbum(int count);

  /// One line shown in the notifications inbox when a tapped push's notice no longer exists for this account (deleted, or access lost).
  ///
  /// In ar, this message translates to:
  /// **'لم يعد هذا متاحًا'**
  String get noticeGone;

  /// One line in the inbox when a tapped push's notice cannot be read: no network and no copy on the phone. Addressed in the reader's gender.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{لا اتصال بالشبكة، حاولي فتحه بعد قليل.} other{لا اتصال بالشبكة، حاول فتحه بعد قليل.}}'**
  String noticeUnreachable(String gender);

  /// Main button of the permission sheet; pressing it shows the phone's own permission prompt. Addressed to the reader in their gender.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{اسمحي بالإشعارات} other{اسمح بالإشعارات}}'**
  String pushPermissionAllow(String gender);

  /// Secondary button of the permission sheet: closes it without asking the phone.
  ///
  /// In ar, this message translates to:
  /// **'لاحقًا'**
  String get pushPermissionLater;

  /// Line under pushPermissionParticipantTitle: what the notifications are for a participant.
  ///
  /// In ar, this message translates to:
  /// **'تصلك المهام المسندة إليك وتذكيراتها حتى لو كان التطبيق مغلقًا.'**
  String get pushPermissionParticipantBody;

  /// Title of the permission sheet for a participant who just joined a plan from an invitation.
  ///
  /// In ar, this message translates to:
  /// **'نخبرك بما يخصّك'**
  String get pushPermissionParticipantTitle;

  /// Line under pushPermissionPlanTitle: what the notifications are for the plan's owner. Neutral form, read by groom and bride.
  ///
  /// In ar, this message translates to:
  /// **'تصلك مواعيد الدفعات والمهام وردود المزوّدين حتى لو كان التطبيق مغلقًا.'**
  String get pushPermissionPlanBody;

  /// Title of the sheet shown before the phone's own notifications permission prompt, for a groom or bride after the first plan or reminder (core/push/push_permission_sheet.dart). Read by the plan's owner.
  ///
  /// In ar, this message translates to:
  /// **'نذكّرك بمواعيدك'**
  String get pushPermissionPlanTitle;

  /// Line under pushPermissionProviderTitle: what the notifications are for a provider.
  ///
  /// In ar, this message translates to:
  /// **'يصلك قرار مراجعة طلبك والطلبات الجديدة من العرسان حتى لو كان التطبيق مغلقًا.'**
  String get pushPermissionProviderBody;

  /// Title of the permission sheet for a provider, after his application or claim is sent. Providers are addressed neutrally (D70).
  ///
  /// In ar, this message translates to:
  /// **'نخبرك بكل جديد'**
  String get pushPermissionProviderTitle;

  /// Faint line under the switches: the notices no switch governs, from the server's preferenceCoverage.always.
  ///
  /// In ar, this message translates to:
  /// **'تصلك دائمًا: {parts}.'**
  String coverageAlways(String parts);

  /// Words of SYNC_REQUIRED and GENERAL, types no server writer makes today; kept so every type has words, and not shown.
  ///
  /// In ar, this message translates to:
  /// **'أخبار أعرست'**
  String get coverageAppNews;

  /// Coverage phrase after «يشمل» (accusative), for the couple's side: BOOKING_NEWS, every booking notice but the day's reminder.
  ///
  /// In ar, this message translates to:
  /// **'تغيّر الحجز أو إلغاءه'**
  String get coverageBookingNews;

  /// Coverage phrase after «يشمل»: BOOKING_REMINDER, the reminder of a confirmed booking's day.
  ///
  /// In ar, this message translates to:
  /// **'الحجوزات المؤكَّدة'**
  String get coverageBookingReminder;

  /// Coverage phrase after «يشمل», for a plan's owner only: BUDGET_CATEGORY_EXCEEDED.
  ///
  /// In ar, this message translates to:
  /// **'تجاوز الميزانية في بند'**
  String get coverageBudget;

  /// Coverage phrase after «يشمل», for the couple's side: CHAT_MESSAGE_RECEIVED and CONVERSATION_REPORT_CLOSED.
  ///
  /// In ar, this message translates to:
  /// **'المحادثات'**
  String get coverageChats;

  /// Coverage phrase after «يشمل»: WEDDING_COUNTDOWN.
  ///
  /// In ar, this message translates to:
  /// **'العدّ إلى العرس'**
  String get coverageCountdown;

  /// Coverage phrase after «يشمل» (accusative), on the provider's page: BOOKING_NEWS.
  ///
  /// In ar, this message translates to:
  /// **'تغيّر الحجوزات أو إلغاءها'**
  String get coverageCustomerBookings;

  /// Coverage phrase after «يشمل», on the provider's page: CHAT_MESSAGE_RECEIVED and CONVERSATION_REPORT_CLOSED.
  ///
  /// In ar, this message translates to:
  /// **'رسائل العملاء'**
  String get coverageCustomerChats;

  /// Coverage phrase after «يشمل», on the provider's page: QUOTE_REQUEST_SUBMITTED, BOOKING_REQUESTED, QUOTE_REQUEST_EXPIRING.
  ///
  /// In ar, this message translates to:
  /// **'طلبات العرض والحجز'**
  String get coverageCustomerRequests;

  /// Coverage phrase after «تصلك دائمًا:», on the provider's page: LISTING_PLAN_CHANGED (a featured period starts or ends).
  ///
  /// In ar, this message translates to:
  /// **'تغيّر ظهورك المميّز'**
  String get coverageFeatured;

  /// Coverage phrase after «تصلك دائمًا:»: GUEST_RESPONDED, sent as one digest. The guests follow the plan's side (planWord), not the reader.
  ///
  /// In ar, this message translates to:
  /// **'{plan, select, bride{ملخص ردود الضيفات} other{ملخص ردود الضيوف}}'**
  String coverageGuestReplies(String plan);

  /// Line under a switch's title: what it covers, from the server's preferenceCoverage, as the reader receives it.
  ///
  /// In ar, this message translates to:
  /// **'يشمل {parts}.'**
  String coverageIncludes(String parts);

  /// Coverage phrase after «تصلك دائمًا:»: SHARING_INVITATION and its answers (SHARING_INVITE_ACCEPTED, SHARING_INVITE_DECLINED).
  ///
  /// In ar, this message translates to:
  /// **'الدعوات'**
  String get coverageInvitations;

  /// Coverage phrase after «يشمل», for a plan's owner only: LOAN_REPAYMENT_DUE_SOON and LOAN_REPAYMENT_OVERDUE.
  ///
  /// In ar, this message translates to:
  /// **'سداد السُّلف'**
  String get coverageLoans;

  /// Coverage phrase after «تصلك دائمًا:», for a member of someone else's plan: SHARING_UPDATED.
  ///
  /// In ar, this message translates to:
  /// **'تغيّر صلاحياتك في الخطة'**
  String get coverageMemberAccess;

  /// Three or more coverage phrases joined one by one: «أ، وب، وج».
  ///
  /// In ar, this message translates to:
  /// **'{first}، و{next}'**
  String coverageNext(String first, String next);

  /// Coverage phrase after «يشمل», on the provider's page: QUOTE_ACCEPTED and QUOTE_REJECTED.
  ///
  /// In ar, this message translates to:
  /// **'قبول عروضك أو رفضها'**
  String get coverageOfferAnswers;

  /// Coverage phrase after «يشمل», for the couple's side: QUOTE_OFFER_RECEIVED, and a request received, an offer accepted, declined or withdrawn.
  ///
  /// In ar, this message translates to:
  /// **'عروض المزوّدين وردودهم'**
  String get coverageOffers;

  /// Two coverage phrases joined: «الدعوات وملخص ردود الضيوف».
  ///
  /// In ar, this message translates to:
  /// **'{first} و{second}'**
  String coveragePair(String first, String second);

  /// Coverage phrase after «يشمل»: PAYMENT_SCHEDULE_DUE_SOON and PAYMENT_SCHEDULE_OVERDUE.
  ///
  /// In ar, this message translates to:
  /// **'مواعيد الدفعات'**
  String get coveragePayments;

  /// Coverage phrase after «تصلك دائمًا:», for a member of someone else's plan: PLAN_UPDATED (the plan closed for deletion, or opened again).
  ///
  /// In ar, this message translates to:
  /// **'توقّف الخطة أو عودتها'**
  String get coveragePlanStatus;

  /// Coverage phrase after «يشمل», for a plan's owner only: FUNDING_EXPECTED.
  ///
  /// In ar, this message translates to:
  /// **'المال الموعود'**
  String get coveragePromised;

  /// Coverage phrase after «يشمل», for the couple's side: REVIEW_REPLIED.
  ///
  /// In ar, this message translates to:
  /// **'الردّ على تقييمك'**
  String get coverageReviewReply;

  /// Coverage phrase after «يشمل», on the provider's page: REVIEW_RECEIVED.
  ///
  /// In ar, this message translates to:
  /// **'التقييمات الجديدة'**
  String get coverageReviews;

  /// Coverage phrase after «تصلك دائمًا:», on the couple's and the provider's pages: ACCOUNT_SIGN_IN_CHANGED (D139 (5): Google, Apple, the email or a number tied to the account or untied, sent to its owner whatever the switches say).
  ///
  /// In ar, this message translates to:
  /// **'ربط طريقة دخول بحسابك أو فكّها'**
  String get coverageSignInMethods;

  /// Coverage phrase after «يشمل»: TASK_ASSIGNED.
  ///
  /// In ar, this message translates to:
  /// **'إسناد مهمة إليك'**
  String get coverageTaskAssigned;

  /// Coverage phrase after «يشمل»: TASK_DUE_SOON and TASK_OVERDUE.
  ///
  /// In ar, this message translates to:
  /// **'تذكيرات المهام'**
  String get coverageTaskReminders;

  /// Coverage phrase after «تصلك دائمًا:», on the provider's page: the team's decisions on his profile, his claim, his photos and his changes.
  ///
  /// In ar, this message translates to:
  /// **'قرارات الفريق على ملفك وصورك'**
  String get coverageTeamDecisions;

  /// Coverage phrase added to the providers' switch on the couple's page for an account that also has a provider profile: his customers' notices are under the same switch.
  ///
  /// In ar, this message translates to:
  /// **'طلبات عملائك ورسائلهم'**
  String get coverageYourCustomers;

  /// nightHoldLine when the server lets nothing through the quiet hours.
  ///
  /// In ar, this message translates to:
  /// **'بين {start} و{end} نؤجّل إشعارات الجوال إلى {end}.'**
  String nightHoldAllLine(String start, String end);

  /// Faint line under the phone section, shown only while phone notifications work: the quiet hours from the server's table, and what comes through them.
  ///
  /// In ar, this message translates to:
  /// **'بين {start} و{end} نؤجّل إشعارات الجوال إلى {end}، إلا الرسائل وطلبات الحجز.'**
  String nightHoldLine(String start, String end);

  /// nightWeddingWeekLine for a span other than seven days.
  ///
  /// In ar, this message translates to:
  /// **'{days, plural, few{وفي آخر {days} أيام قبل العرس ويوم العرس يصلك ما يغيّر عرسك في أي وقت.} many{وفي آخر {days} يومًا قبل العرس ويوم العرس يصلك ما يغيّر عرسك في أي وقت.} other{وفي آخر {days} يوم قبل العرس ويوم العرس يصلك ما يغيّر عرسك في أي وقت.}}'**
  String nightWeddingDaysLine(int days);

  /// Second sentence of the night line on the couple's page: in the last seven days before the wedding and on its day, news that changes it comes at night too (the server's weddingWeek rule). Other spans use nightWeddingDaysLine.
  ///
  /// In ar, this message translates to:
  /// **'وفي آخر أسبوع قبل العرس ويوم العرس يصلك ما يغيّر عرسك في أي وقت.'**
  String get nightWeddingWeekLine;

  /// Header of the couple's notification settings page (features/settings/screens/settings_screen.dart), opened from «المزيد». Read by a groom, a bride or a member of a plan.
  ///
  /// In ar, this message translates to:
  /// **'إعدادات الإشعارات'**
  String get notificationSettingsTitle;

  /// The phone's «رسائل» channel (aarast_messages), named in phoneStateChannelsOff.
  ///
  /// In ar, this message translates to:
  /// **'الرسائل'**
  String get phoneChannelMessages;

  /// The phone's «المال» channel (aarast_money), named in phoneStateChannelsOff.
  ///
  /// In ar, this message translates to:
  /// **'المال'**
  String get phoneChannelMoney;

  /// Two turned-off channels joined in phoneStateChannelsOff: «الرسائل والمال». Folded for three.
  ///
  /// In ar, this message translates to:
  /// **'{first} و{second}'**
  String phoneChannelPair(String first, String second);

  /// The phone's «مهام وتذكيرات» channel (aarast_tasks), named in phoneStateChannelsOff.
  ///
  /// In ar, this message translates to:
  /// **'المهام والتذكيرات'**
  String get phoneChannelTasks;

  /// Text button in the phone section when a channel is off: opens that channel's page in the phone's settings.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{افتحي إعداداتها} other{افتح إعداداتها}}'**
  String phoneOpenChannel(String gender);

  /// Text button in the phone section when notifications are off: opens this app's notification settings in the phone.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{افتحي إعدادات الجوال} other{افتح إعدادات الجوال}}'**
  String phoneOpenSettings(String gender);

  /// Title of the first section of the notification settings (couple's and provider's pages, features/settings/widgets/notification_settings_parts.dart): what this phone does with notifications, apart from the account's choices below it.
  ///
  /// In ar, this message translates to:
  /// **'هذا الجوال'**
  String get phoneSectionTitle;

  /// Line under the phone section when the phone would not open its settings from the app: the path to take by hand.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{لم تُفتح الإعدادات. افتحيها بنفسك: الإعدادات، ثم التطبيقات، ثم أعرست، ثم الإشعارات.} other{لم تُفتح الإعدادات. افتحها بنفسك: الإعدادات، ثم التطبيقات، ثم أعرست، ثم الإشعارات.}}'**
  String phoneSettingsByHand(String gender);

  /// The phone section's line when one or two of the app's notification channels are off in the phone while the rest work; the button under it is phoneOpenChannel.
  ///
  /// In ar, this message translates to:
  /// **'إشعارات {channels} متوقفة في الجوال'**
  String phoneStateChannelsOff(String channels);

  /// The phone section's line when the app never asked the phone for notifications; the button under it is pushPermissionAllow.
  ///
  /// In ar, this message translates to:
  /// **'إشعارات الجوال غير مفعّلة'**
  String get phoneStateNotAsked;

  /// The phone section's line when notifications are allowed but this phone is not registered with the account yet (no network, most often); the app tries again by itself, so there is no button.
  ///
  /// In ar, this message translates to:
  /// **'لم يكتمل ربط هذا الجوال، وسنعيد المحاولة'**
  String get phoneStateNotLinked;

  /// The phone section's line when the person turned this app's notifications off in the phone; the button under it is phoneOpenSettings.
  ///
  /// In ar, this message translates to:
  /// **'إشعارات الجوال متوقفة من إعدادات الجوال'**
  String get phoneStateOff;

  /// The phone section's line when notifications reach this phone: allowed, every channel on, the phone linked to the account.
  ///
  /// In ar, this message translates to:
  /// **'إشعارات الجوال تعمل'**
  String get phoneStateOn;

  /// The phone section's line when this phone cannot get phone notifications at all (no Google services, or a build without them); they still come inside the app.
  ///
  /// In ar, this message translates to:
  /// **'هذا الجوال لا يستقبل إشعارات خارج التطبيق'**
  String get phoneStateUnavailable;

  /// Toast when phone notifications start working: after the reader allowed them, or came back from the phone's settings with them on.
  ///
  /// In ar, this message translates to:
  /// **'فُعّلت إشعارات الجوال.'**
  String get phoneTurnedOn;

  /// Title of the account's notification switches on the couple's and the provider's settings pages: what the app sends, apart from what the phone allows.
  ///
  /// In ar, this message translates to:
  /// **'ما يصلك منّا'**
  String get preferencesTitle;

  /// Line under preferencesTitle: a switch turned off stops its notices in the app's inbox as well as on the phone.
  ///
  /// In ar, this message translates to:
  /// **'داخل التطبيق وعلى الجوال'**
  String get preferencesWhere;

  /// Line in place of the switches when they could not be loaded and the phone has no copy; settingsRetry follows it.
  ///
  /// In ar, this message translates to:
  /// **'لم نتمكن من تحميل اختياراتك.'**
  String get settingsLoadFailed;

  /// Faint line under preferencesTitle when the switches are the phone's copy because the server is out of reach; a change is kept and sent when the connection returns.
  ///
  /// In ar, this message translates to:
  /// **'آخر نسخة محفوظة، وتغييراتك تُرسل عند الاتصال'**
  String get settingsOfflineLine;

  /// Text button after settingsLoadFailed: loads the switches again.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{أعيدي المحاولة} other{أعد المحاولة}}'**
  String settingsRetry(String gender);

  /// Toast when a switch could not be saved; the switch goes back to what it was.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{لم يُحفظ التغيير، فأعدنا المفتاح كما كان. أعيدي المحاولة.} other{لم يُحفظ التغيير، فأعدنا المفتاح كما كان. أعد المحاولة.}}'**
  String settingsSaveFailed(String gender);

  /// Line under settingsSignInTitle: why the notification settings need an account.
  ///
  /// In ar, this message translates to:
  /// **'ترتبط الإشعارات بحسابك لنحفظ اختياراتك.'**
  String get settingsSignInBody;

  /// Title of the sign-in panel on the notification settings page, shown to someone without an account.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{سجّلي الدخول لإدارة الإعدادات} other{سجّل الدخول لإدارة الإعدادات}}'**
  String settingsSignInTitle(String gender);

  /// Switch: reminders of a confirmed booking's day (bookingRemindersEnabled).
  ///
  /// In ar, this message translates to:
  /// **'تذكير بموعد الحجز'**
  String get switchBookingReminders;

  /// Switch: payments' reminders; for a plan's owner also loans, promised money and a budget item gone over (paymentRemindersEnabled).
  ///
  /// In ar, this message translates to:
  /// **'المال'**
  String get switchMoney;

  /// Line in a switch's row while it is off, in place of its timing line: nothing of it comes, in the app or on the phone.
  ///
  /// In ar, this message translates to:
  /// **'لا يصلك شيء من هذا، لا داخل التطبيق ولا على الجوال.'**
  String get switchOffLine;

  /// Switch: providers' offers and answers, conversations, a booking changed or cancelled (providerMessagesEnabled).
  ///
  /// In ar, this message translates to:
  /// **'المزوّدون والحجوزات'**
  String get switchProviders;

  /// Switch on the couple's notification settings: tasks given to the reader, their reminders, and the countdown to the wedding (the server's taskRemindersEnabled).
  ///
  /// In ar, this message translates to:
  /// **'المهام'**
  String get switchTasks;

  /// Choice: ask each time whether to send the task message.
  ///
  /// In ar, this message translates to:
  /// **'اسألني كل مرة'**
  String get taskMessageAsk;

  /// Line under taskMessageTitle, above the three choices.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{نجهّز له رسالة فيها المهمة وموعدها، تُرسل من جوالك أنتِ.} other{نجهّز له رسالة فيها المهمة وموعدها، تُرسل من جوالك أنت.}}'**
  String taskMessageBody(String gender);

  /// Choice: never prepare the task message.
  ///
  /// In ar, this message translates to:
  /// **'بلا رسالة'**
  String get taskMessageOff;

  /// Section title on the couple's notification settings page, below the notifications: what happens right after a task is given to someone with a phone number. A choice of this phone, not a notification.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{حين تسندين مهمة إلى أحد} other{حين تسند مهمة إلى أحد}}'**
  String taskMessageTitle(String gender);

  /// Choice (a short fixed label, so a verbal noun): open WhatsApp with the message right away.
  ///
  /// In ar, this message translates to:
  /// **'فتح واتساب مباشرة'**
  String get taskMessageWhatsApp;

  /// First part of a settings timing line: «قبل موعدها بأسبوع وبيوم». The owner is the thing reminded of: feminine for tasks, payments and bookings (non-human plural), masculine for promised money.
  ///
  /// In ar, this message translates to:
  /// **'{owner, select, masculine{قبل موعده {when}} other{قبل موعدها {when}}}'**
  String timingBefore(String owner, String when);

  /// Two parts of one timing line joined with the Arabic comma: «قبل موعدها بأسبوع، ومرة إن تأخرت».
  ///
  /// In ar, this message translates to:
  /// **'{first}، {second}'**
  String timingClauses(String first, String second);

  /// How long before a due day a reminder comes, after «قبل موعدها»: «بيوم», «بـ3 أيام». Seven, fourteen and thirty use timingWeek, timingTwoWeeks and timingMonth. From the server's reminder table.
  ///
  /// In ar, this message translates to:
  /// **'{days, plural, =1{بيوم} =2{بيومين} few{بـ{days} أيام} many{بـ{days} يومًا} other{بـ{days} يوم}}'**
  String timingDays(int days);

  /// After «قبل موعدها»: thirty days before.
  ///
  /// In ar, this message translates to:
  /// **'بشهر'**
  String get timingMonth;

  /// Added after timingBefore when a reminder also comes on the due day itself.
  ///
  /// In ar, this message translates to:
  /// **'{owner, select, masculine{وفي يومه} other{وفي يومها}}'**
  String timingOnTheDay(String owner);

  /// The whole timing when a reminder comes on the due day only.
  ///
  /// In ar, this message translates to:
  /// **'{owner, select, masculine{في يومه} other{في يومها}}'**
  String timingOnlyOnTheDay(String owner);

  /// Added to a timing line: a late task or payment is told once.
  ///
  /// In ar, this message translates to:
  /// **'ومرة إن تأخرت'**
  String get timingOverdueOnce;

  /// Added after the payments' «قبل موعدها بأسبوع»: a payment with its own reminder day is told on that day instead.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{أو في يوم التذكير الذي تحددينه} other{أو في يوم التذكير الذي تحدده}}'**
  String timingOwnDay(String gender);

  /// Added to the tasks line: a task's own «ذكّرني» time is honoured in the app, and on the phone a time in the quiet hours waits for the morning.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{وفي الوقت الذي تختارينه لها، وإن كان ليلًا وصل جوالك صباحًا} other{وفي الوقت الذي تختاره لها، وإن كان ليلًا وصل جوالك صباحًا}}'**
  String timingOwnTime(String gender);

  /// Two timings joined: «بأسبوع وبيوم». Folded left for more than two.
  ///
  /// In ar, this message translates to:
  /// **'{first} و{second}'**
  String timingPair(String first, String second);

  /// Second sentence of the money line, for a plan's owner only: when promised money (the mahr's rest, every promised source) is reminded of.
  ///
  /// In ar, this message translates to:
  /// **'والمال الموعود {when}'**
  String timingPromised(String when);

  /// After «قبل موعدها»: fourteen days before.
  ///
  /// In ar, this message translates to:
  /// **'بأسبوعين'**
  String get timingTwoWeeks;

  /// After «قبل موعدها»: seven days before (timingDays for other counts).
  ///
  /// In ar, this message translates to:
  /// **'بأسبوع'**
  String get timingWeek;

  /// Text action in the confirmation step: a six-digit code to the account's own email, then typed here.
  ///
  /// In ar, this message translates to:
  /// **'رمز إلى بريدك'**
  String get accountConfirmByEmail;

  /// Under accountConfirmTitle: the account's own Google, Apple or email, then the change goes on by itself.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{اختاري طريقة من طرق حسابك لنتأكد أنه لك، ثم نكمل ما بدأتِه.} other{اختر طريقة من طرق حسابك لنتأكد أنه لك، ثم نكمل ما بدأته.}}'**
  String accountConfirmHelp(String gender);

  /// In the confirmation step when the Google, Apple or email chosen is not the one tied to this account (403 ACCOUNT_CONFIRM_MISMATCH); nothing changed.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{هذا ليس الحساب المربوط بحسابك في أعرست. اختاري الحساب نفسه، أو طريقة أخرى.} other{هذا ليس الحساب المربوط بحسابك في أعرست. اختر الحساب نفسه، أو طريقة أخرى.}}'**
  String accountConfirmMismatch(String gender);

  /// When a change to the account's ways in (or a first number) was refused until the account is confirmed as its holder's (403 ACCOUNT_SIGN_IN_AGAIN: an account without a number whose session is not recent). The confirmation step (accountConfirmTitle) opens in the same sheet; nothing asks the reader to sign out.
  ///
  /// In ar, this message translates to:
  /// **'لحماية حسابك، نتأكد أولًا أنه حسابك قبل تغيير طرق الدخول.'**
  String get accountConfirmNeeded;

  /// In the confirmation step when none of the account's ways in runs on this phone (an account with Apple alone, on Android).
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{لا تعمل على هذا الجهاز أي طريقة مربوطة بحسابك. أكملي من جهاز تعمل عليه.} other{لا تعمل على هذا الجهاز أي طريقة مربوطة بحسابك. أكمل من جهاز تعمل عليه.}}'**
  String accountConfirmNoWay(String gender);

  /// Heading of the step in «طرق الدخول» and in the number's sheet that confirms the account is the holder's, with one of its own ways in, before the change is sent again (D139 (5)).
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الحساب'**
  String get accountConfirmTitle;

  /// In «طرق الدخول» when untying the account's last way in was refused (409 ACCOUNT_LAST_METHOD).
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{هذه آخر طريقة تدخلين بها حسابك، فلا تُفكّ. اربطي طريقة أخرى أولًا.} other{هذه آخر طريقة تدخل بها حسابك، فلا تُفكّ. اربط طريقة أخرى أولًا.}}'**
  String accountLastMethod(String gender);

  /// In «طرق الدخول» when the Google, Apple or email being added belongs to another account (409 ACCOUNT_METHOD_ALREADY_LINKED).
  ///
  /// In ar, this message translates to:
  /// **'هذه الطريقة مربوطة بحساب آخر في أعرست، فلا تُربط بهذا الحساب.'**
  String get accountMethodTaken;

  /// In «طرق الدخول» when the account is an administrator's (403 ADMIN_ACCOUNT_METHODS_REFUSED, D139 (8)).
  ///
  /// In ar, this message translates to:
  /// **'طرق دخول حساب الإدارة تُدار من لوحة الإدارة، لا من التطبيق.'**
  String get adminAccountMethodsRefused;

  /// Under the email field when the server cannot send email now (503 AUTH_EMAIL_UNAVAILABLE).
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{لا نستطيع إرسال رموز البريد الآن. ادخلي برقم جوالك، أو أعيدي المحاولة لاحقًا.} other{لا نستطيع إرسال رموز البريد الآن. ادخل برقم جوالك، أو أعد المحاولة لاحقًا.}}'**
  String authEmailUnavailable(String gender);

  /// Under the sign-in when Google's address already belongs to an account made with email (409 AUTH_LINK_FROM_EMAIL, D139: no automatic merge). The button under it is authLinkFromEmailAction.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{البريد {email} مسجّل في حساب في أعرست. ادخلي به برمز يصل إليه، ثم اربطي {provider} من «حسابي ← طرق الدخول».} other{البريد {email} مسجّل في حساب في أعرست. ادخل به برمز يصل إليه، ثم اربط {provider} من «حسابي ← طرق الدخول».}}'**
  String authLinkFromEmail(String gender, String email, String provider);

  /// The button under authLinkFromEmail: opens the email code screen with Google's address filled in.
  ///
  /// In ar, this message translates to:
  /// **'الدخول بالبريد'**
  String get authLinkFromEmailAction;

  /// As authLinkFromEmail, when Google did not hand the phone the address.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{بريد حساب {provider} هذا مسجّل في حساب في أعرست. ادخلي بالبريد نفسه برمز يصل إليه، ثم اربطي {provider} من «حسابي ← طرق الدخول».} other{بريد حساب {provider} هذا مسجّل في حساب في أعرست. ادخل بالبريد نفسه برمز يصل إليه، ثم اربط {provider} من «حسابي ← طرق الدخول».}}'**
  String authLinkFromEmailUnknown(String gender, String provider);

  /// When the server cannot check Google or Apple now (AUTH_PROVIDER_UNAVAILABLE).
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{هذه الطريقة متوقفة الآن. اختاري طريقة أخرى.} other{هذه الطريقة متوقفة الآن. اختر طريقة أخرى.}}'**
  String authProviderUnavailable(String gender);

  /// The main button once a code was sent: checks it.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الرمز'**
  String get codeConfirm;

  /// The six-digit code field of the email code screen and of the WhatsApp code steps in «طرق الدخول».
  ///
  /// In ar, this message translates to:
  /// **'رمز التحقق'**
  String get codeFieldLabel;

  /// Under the code field when fewer or more than six digits were typed.
  ///
  /// In ar, this message translates to:
  /// **'الرمز ستة أرقام.'**
  String get codeLength;

  /// Text action under the code field: asks for a new code to the same address or number.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{أرسليه مجددًا} other{أرسله مجددًا}}'**
  String codeResend(String gender);

  /// The main button of the email code screen and of the WhatsApp code steps in «طرق الدخول» before a code is asked for.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{أرسلي الرمز} other{أرسل الرمز}}'**
  String codeSend(String gender);

  /// Text action under the email code field: back to the address field.
  ///
  /// In ar, this message translates to:
  /// **'تغيير البريد'**
  String get emailChange;

  /// Over the code field once the mail server took the code. {email} is the address as typed.
  ///
  /// In ar, this message translates to:
  /// **'أرسلنا رمزًا إلى {email}'**
  String emailCodeSent(String email);

  /// Over the code field when the mail server did not confirm it took the code (it may still arrive).
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{لم يؤكد البريد وصول الرمز بعد. افتحي بريدك، والرسائل غير المرغوبة أيضًا، قبل أن تطلبي رمزًا جديدًا.} other{لم يؤكد البريد وصول الرمز بعد. افتح بريدك، والرسائل غير المرغوبة أيضًا، قبل أن تطلب رمزًا جديدًا.}}'**
  String emailCodeUncertain(String gender);

  /// The email field's label on the email sign-in screen and in the email link step.
  ///
  /// In ar, this message translates to:
  /// **'البريد الإلكتروني'**
  String get emailFieldLabel;

  /// Under the email field when what was typed is not a whole address; nothing was sent.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{البريد غير مكتمل. تحقّقي منه.} other{البريد غير مكتمل. تحقّق منه.}}'**
  String emailInvalid(String gender);

  /// Title of the email step in «حسابي ← طرق الدخول», where a signed-in account adds its email as a way in.
  ///
  /// In ar, this message translates to:
  /// **'ربط البريد الإلكتروني'**
  String get emailLinkTitle;

  /// The line under the email sign-in screen's title: one code both signs in and makes the account.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{نرسل رمزًا من ستة أرقام إلى بريدك، وبه تدخلين حسابك أو تنشئينه.} other{نرسل رمزًا من ستة أرقام إلى بريدك، وبه تدخل حسابك أو تنشئه.}}'**
  String emailSignInHelp(String gender);

  /// The screen reader's label of localPlanSaveShort.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{احفظي خطتك في حساب} other{احفظ خطتك في حساب}}'**
  String localPlanSaveLabel(String gender);

  /// The pill on the home of a plan kept on the phone, for someone with no account (features/home/screens/local_guest_dashboard_screen.dart): opens the sign-up that saves it.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{احفظيها} other{احفظها}}'**
  String localPlanSaveShort(String gender);

  /// The line under «اخرج من هذا الجوال» in the sign-out sheet (features/more/widgets/logout_sheet.dart) for an account with no number (Google, Apple or email, D139), when nothing is unsent.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{خطتك تبقى، وتعودين إليها بحسابك} other{خطتك تبقى، وتعود إليها بحسابك}}'**
  String logoutPlanStaysAccount(String gender);

  /// The action on the number row of «طرق الدخول» for an account with no number: adds one by a WhatsApp code.
  ///
  /// In ar, this message translates to:
  /// **'إضافة'**
  String get methodAddPhone;

  /// A row of the «طرق الدخول» sheet: the account's email as a way in.
  ///
  /// In ar, this message translates to:
  /// **'البريد الإلكتروني'**
  String get methodEmail;

  /// The action on an untied Google, Apple or email row of «طرق الدخول».
  ///
  /// In ar, this message translates to:
  /// **'ربط'**
  String get methodLink;

  /// The line under the Google or Apple row of «طرق الدخول» when it is tied (the phone shows no address for them).
  ///
  /// In ar, this message translates to:
  /// **'مربوط'**
  String get methodLinked;

  /// Toast after Google, Apple or the email was tied to the account.
  ///
  /// In ar, this message translates to:
  /// **'رُبطت طريقة الدخول بحسابك.'**
  String get methodLinkedToast;

  /// The line under a «طرق الدخول» row whose method is not tied to the account.
  ///
  /// In ar, this message translates to:
  /// **'غير مربوط'**
  String get methodNotLinked;

  /// A row of the «طرق الدخول» sheet: the account's WhatsApp number as a way in.
  ///
  /// In ar, this message translates to:
  /// **'رقم الجوال'**
  String get methodPhone;

  /// The action on a tied Google, Apple or email row of «طرق الدخول»; asks first (unlinkTitle).
  ///
  /// In ar, this message translates to:
  /// **'فكّ'**
  String get methodUnlink;

  /// Toast after a way in was untied; the server ended the account's other sessions.
  ///
  /// In ar, this message translates to:
  /// **'فُكّت طريقة الدخول من حسابك، وخرج حسابك من الأجهزة الأخرى.'**
  String get methodUnlinkedToast;

  /// Under the «طرق الدخول» sheet's title.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{تدخلين حسابك بأي طريقة مربوطة به.} other{تدخل حسابك بأي طريقة مربوطة به.}}'**
  String methodsHelp(String gender);

  /// In the «طرق الدخول» sheet when the account's methods could not be read; signInRetry is under it.
  ///
  /// In ar, this message translates to:
  /// **'لم نتمكن من تحميل طرق الدخول. {reason}'**
  String methodsLoadFailed(String reason);

  /// The row in «حسابي» (features/more/screens/more_screen.dart) and the title of its sheet (features/auth/widgets/account_methods_sheet.dart): the ways the signed-in account can sign in.
  ///
  /// In ar, this message translates to:
  /// **'طرق الدخول'**
  String get methodsTitle;

  /// The line in the choice sheet of features/onboarding/screens/local_plan_migration_screen.dart when the plan on the phone is the other side's (D75).
  ///
  /// In ar, this message translates to:
  /// **'{side, select, bride{هذه خطة العروس: تحفظها هي بحسابها} other{هذه خطة العريس: يحفظها هو بحسابه}}'**
  String otherSidePlanChoice(String side);

  /// The strip over the shell (features/shell/widgets/phone_plan_kept_strip.dart) when the plan kept on this phone is the other side's, left for its owner to save in their own account (D75, D112).
  ///
  /// In ar, this message translates to:
  /// **'{side, select, bride{على هذا الجوال خطة العروس. تحفظها هي بحسابها.} other{على هذا الجوال خطة العريس. يحفظها هو بحسابه.}}'**
  String otherSidePlanStrip(String side);

  /// Wherever a WhatsApp code is asked (sign-in, sign-up, password reset, phone change, a sign-in method's proof) when the server's WhatsApp channel is down on its side (OTP_CHANNEL_UNAVAILABLE, D160): nothing was sent or spent. One idea per sentence; it promises nothing about an earlier code, which is not guaranteed. Shown in the screen's existing error line.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{لم يُرسل الرمز. رسائل واتساب متوقفة عندنا الآن. اطلبيه بعد قليل.} other{لم يُرسل الرمز. رسائل واتساب متوقفة عندنا الآن. اطلبه بعد قليل.}}'**
  String otpChannelUnavailable(String gender);

  /// When a first number is added to an account that already has one (409 PHONE_ALREADY_LINKED), e.g. tied from another phone meanwhile.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{لحسابك رقم مربوط من قبل. لتغييره استعملي «تغيير رقم الجوال» في «حسابي».} other{لحسابك رقم مربوط من قبل. لتغييره استعمل «تغيير رقم الجوال» في «حسابي».}}'**
  String phoneAlreadyLinked(String gender);

  /// Text action under the WhatsApp code field when a first number is added: back to the number field.
  ///
  /// In ar, this message translates to:
  /// **'تغيير الرقم'**
  String get phoneChange;

  /// Over the code field in «طرق الدخول» once WhatsApp took the code: to add a first number, or to the account's own number before a change to its ways in.
  ///
  /// In ar, this message translates to:
  /// **'أرسلنا رمزًا على واتساب إلى {phone}'**
  String phoneCodeSent(String phone);

  /// Over the code field when WhatsApp did not confirm the code arrived.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{لم نتأكد من وصول الرمز على واتساب. إن وصلك فاكتبيه هنا، وإلا فاطلبي رمزًا جديدًا بعد دقيقة.} other{لم نتأكد من وصول الرمز على واتساب. إن وصلك فاكتبه هنا، وإلا فاطلب رمزًا جديدًا بعد دقيقة.}}'**
  String phoneCodeUncertain(String gender);

  /// D158: shown in the phone country sheet when the search finds no country. Neutral form.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد دولة بهذا الاسم أو المفتاح.'**
  String get phoneCountryNone;

  /// D158: the title of the sheet that picks the phone number's country, opened from the «+967» beside the number. Neutral form.
  ///
  /// In ar, this message translates to:
  /// **'دولة الرقم'**
  String get phoneCountryPick;

  /// D158: the search field at the top of the phone country sheet.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{ابحثي عن دولتك} other{ابحث عن دولتك}}'**
  String phoneCountrySearch(String gender);

  /// D158: the hint inside phoneCountrySearch: a country is found by its Arabic name or its calling code. Neutral form.
  ///
  /// In ar, this message translates to:
  /// **'الاسم أو المفتاح'**
  String get phoneCountrySearchHint;

  /// When a number being added to an account belongs to another account (409 PHONE_IN_USE).
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{هذا الرقم لحساب آخر. خطتك هناك؟ ادخلي به.} other{هذا الرقم لحساب آخر. خطتك هناك؟ ادخل به.}}'**
  String phoneInUse(String gender);

  /// Under phoneLinkTitle when the sheet was opened from «طرق الدخول».
  ///
  /// In ar, this message translates to:
  /// **'نرسل رمزًا على واتساب إلى الرقم، وبه يُربط بحسابك.'**
  String get phoneLinkHelp;

  /// Title of the sheet that ties a first number to an account that has none (from «طرق الدخول», or when an action needs a number: PHONE_REQUIRED).
  ///
  /// In ar, this message translates to:
  /// **'إضافة رقم الجوال'**
  String get phoneLinkTitle;

  /// Toast after a first number was tied to the account.
  ///
  /// In ar, this message translates to:
  /// **'رُبط رقم الجوال بحسابك.'**
  String get phoneLinkedToast;

  /// Under phoneLinkTitle when accepting a plan invite was refused for an account without a number (409 PHONE_REQUIRED, D139 (4)); the acceptance is sent again once the number is tied.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{قبول الدعوة يحتاج رقم جوال في حسابك، ليعرفك صاحب الخطة. أضيفيه برمز على واتساب، ثم نكمل القبول.} other{قبول الدعوة يحتاج رقم جوال في حسابك، ليعرفك صاحب الخطة. أضفه برمز على واتساب، ثم نكمل القبول.}}'**
  String phoneRequiredInvite(String gender);

  /// Under phoneLinkTitle when a quote request to a provider was refused for an account without a number (409 PHONE_REQUIRED, D139 (4)); the request is sent again once the number is tied.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{طلب العرض يحتاج رقم جوال في حسابك، ليتواصل معك المزوّد. أضيفيه برمز على واتساب، ثم نرسل طلبك.} other{طلب العرض يحتاج رقم جوال في حسابك، ليتواصل معك المزوّد. أضفه برمز على واتساب، ثم نرسل طلبك.}}'**
  String phoneRequiredQuote(String gender);

  /// The note over planSaveAction on the welcome's «خطتك جاهزة» step: why save the plan in an account.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{خطتك الآن على هذا الجوال فقط: إن حذفتِ التطبيق أو ضاع الجوال ضاعت.} other{خطتك الآن على هذا الجوال فقط: إن حذفت التطبيق أو ضاع الجوال ضاعت.}}'**
  String planOnPhoneOnly(String gender);

  /// The main button of the welcome's «خطتك جاهزة» step (features/welcome_gateway/screens/smart_welcome_screen.plan.dart): opens the sign-up that saves the plan kept on this phone in an account, by number, Google, Apple or email (D139).
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{احفظي خطتك} other{احفظ خطتك}}'**
  String planSaveAction(String gender);

  /// Under proofTitle: why the code, and where it goes.
  ///
  /// In ar, this message translates to:
  /// **'لحماية حسابك نرسل رمزًا على واتساب إلى {phone} قبل أي تغيير في طرق الدخول.'**
  String proofHelp(String phone);

  /// Title of the step in «طرق الدخول» that sends a WhatsApp code to the account's own number before a way in is tied or untied (D139 (5)).
  ///
  /// In ar, this message translates to:
  /// **'رمز إلى رقمك'**
  String get proofTitle;

  /// The line under the code field (features/auth/screens/otp_screen.dart) when the code opens a provider's sign-up: what follows it (NEW-965).
  ///
  /// In ar, this message translates to:
  /// **'بعد الرمز: طلب الانضمام، {steps}.'**
  String providerJoiningAfterCode(String steps);

  /// How many steps the provider's joining application asks (features/provider_portal/provider_joining_steps.dart), read from its own list; said on the sign-up and under the code (NEW-965).
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{خطوة واحدة} =2{خطوتان} few{{count} خطوات} many{{count} خطوة} other{{count} خطوة}}'**
  String providerJoiningStepsCount(int count);

  /// Error under the sign-in when Apple's own sign-in refused (most often no Apple account on the device).
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{لم يكتمل الدخول باستخدام {provider}. تأكدي أن الجهاز مسجّل بحساب {provider}، أو ادخلي برقم جوالك.} other{لم يكتمل الدخول باستخدام {provider}. تأكد أن الجهاز مسجّل بحساب {provider}، أو ادخل برقم جوالك.}}'**
  String signInAppleFailed(String gender, String provider);

  /// The way back in the sheets of «طرق الدخول» and the unsent-changes question, and the back button's tooltip on the email sign-in screen.
  ///
  /// In ar, this message translates to:
  /// **'رجوع'**
  String get signInBack;

  /// Small caption beside the arrow of the Google, Apple or email button on the sign-in after an expired session: the way that session signed in with, put first (D139).
  ///
  /// In ar, this message translates to:
  /// **'آخر دخول'**
  String get signInLastUsed;

  /// Error under the sign-in for any other refusal from Google's own sign-in on the phone.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{لم يكتمل الدخول باستخدام {provider}. أعيدي المحاولة، أو ادخلي برقم جوالك.} other{لم يكتمل الدخول باستخدام {provider}. أعد المحاولة، أو ادخل برقم جوالك.}}'**
  String signInNativeFailed(String gender, String provider);

  /// Error under the sign-in when Google's or Apple's window was cut off (another app came up, the window could not open).
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{انقطع الدخول باستخدام {provider} قبل أن يكتمل. أعيدي المحاولة، أو ادخلي برقم جوالك.} other{انقطع الدخول باستخدام {provider} قبل أن يكتمل. أعد المحاولة، أو ادخل برقم جوالك.}}'**
  String signInNativeInterrupted(String gender, String provider);

  /// Error under the sign-in when Google's window found no Google account on the phone (Android's «no credential»). Said on the phone, not by our server.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{لم يجد {provider} حسابًا على هذا الجوال. أضيفي حسابك من إعدادات الجوال، أو ادخلي برقم جوالك.} other{لم يجد {provider} حسابًا على هذا الجوال. أضف حسابك من إعدادات الجوال، أو ادخل برقم جوالك.}}'**
  String signInNativeNoAccount(String gender, String provider);

  /// Error under the sign-in when Google refuses this build's setup (a missing client id, or the app's signing fingerprint not registered with Google). The reader can do nothing about it but use another way.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{الدخول باستخدام {provider} غير مكتمل الإعداد في هذه النسخة من التطبيق. ادخلي برقم جوالك أو بالبريد الإلكتروني.} other{الدخول باستخدام {provider} غير مكتمل الإعداد في هذه النسخة من التطبيق. ادخل برقم جوالك أو بالبريد الإلكتروني.}}'**
  String signInNativeNotConfigured(String gender, String provider);

  /// Error under the sign-in when Google's own sign-in could not reach Google.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{لم نتمكن من الاتصال بـ{provider}. تحقّقي من الاتصال، أو ادخلي برقم جوالك.} other{لم نتمكن من الاتصال بـ{provider}. تحقّق من الاتصال، أو ادخل برقم جوالك.}}'**
  String signInNativeOffline(String gender, String provider);

  /// Error under the sign-in when Google or Apple answered without the proof the server needs.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{وصل من {provider} رد لم نتمكن من قراءته. أعيدي المحاولة، أو ادخلي برقم جوالك.} other{وصل من {provider} رد لم نتمكن من قراءته. أعد المحاولة، أو ادخل برقم جوالك.}}'**
  String signInNativeUnreadable(String gender, String provider);

  /// Error under the sign-in when the phone's own services cannot run Google's or Apple's sign-in.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{هذا الجوال لا يتيح الدخول باستخدام {provider}. ادخلي برقم جوالك أو بالبريد الإلكتروني.} other{هذا الجوال لا يتيح الدخول باستخدام {provider}. ادخل برقم جوالك أو بالبريد الإلكتروني.}}'**
  String signInNativeUnsupported(String gender, String provider);

  /// The divider under the phone sign-in (features/auth/widgets/sign_in_alternatives.dart) before the Google and Apple circles and the email link (D139). Read by anyone signing in or saving a plan: a groom, a bride, a relative, a provider.
  ///
  /// In ar, this message translates to:
  /// **'أو'**
  String get signInOr;

  /// The retry action under methodsLoadFailed in «طرق الدخول».
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{أعيدي المحاولة} other{أعد المحاولة}}'**
  String signInRetry(String gender);

  /// The text link under the Google and Apple circles (D139): opens the email code screen. Also the title of that screen (features/auth/screens/email_sign_in_screen.dart).
  ///
  /// In ar, this message translates to:
  /// **'الدخول بالبريد الإلكتروني'**
  String get signInWithEmail;

  /// The screen reader's label of the round Google and Apple buttons under the phone sign-in (D139; Apple on iOS only), and the label of the wide button when an expired session was a Google or Apple one. One button both signs in and makes the account.
  ///
  /// In ar, this message translates to:
  /// **'المتابعة باستخدام {provider}'**
  String signInWithProvider(String provider);

  /// The way out of the account: the row in «حسابي» (features/more/screens/more_screen.dart) and, for an account already in with no plan and no listing, the bottom button of the door «أهلًا بك» (features/welcome_gateway, NEW-957). Both open the sign-out sheet.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{اخرجي من حسابك} other{اخرج من حسابك}}'**
  String signOutOfAccount(String gender);

  /// D194: the sign-up password field's error when it is left empty.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{اختاري كلمة مرور} other{اختر كلمة مرور}}'**
  String signUpPasswordEmpty(String gender);

  /// D194: under signUpPasswordLabel: the length the server takes and what the password is for.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{8 أحرف أو أكثر، وبها تدخلين مع رقمك} other{8 أحرف أو أكثر، وبها تدخل مع رقمك}}'**
  String signUpPasswordHelp(String gender);

  /// D194: the password field on the sign-up screens; the account is signed in to with the number and this password. Neutral form.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور'**
  String get signUpPasswordLabel;

  /// D194: the sign-up password field's error past the server's 72 bytes. Neutral form.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور طويلة جدًّا، وتحتاج إلى اختصار'**
  String get signUpPasswordLong;

  /// D194: the sign-up password field's error when it has fewer than 8 characters.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{قصيرة. اجعليها 8 أحرف أو أكثر} other{قصيرة. اجعلها 8 أحرف أو أكثر}}'**
  String signUpPasswordShort(String gender);

  /// RA-MO-97: under startupFailureTitle. Neutral form.
  ///
  /// In ar, this message translates to:
  /// **'لم نحفظ شيئًا بلا حماية. أعد المحاولة، وتأكد أن قفل الشاشة مفعّل في الجوال.'**
  String get startupFailureBody;

  /// RA-MO-97: shown only when the secure store failed: erases what this phone keeps and starts again (the account's data stays on the server).
  ///
  /// In ar, this message translates to:
  /// **'ابدأ من جديد على هذا الجوال'**
  String get startupFailureReset;

  /// RA-MO-97: what starting over loses and keeps. Neutral form.
  ///
  /// In ar, this message translates to:
  /// **'يُمسح من هذا الجوال ما لم يُرسل بعد، وتدخل بحسابك من جديد. ما في حسابك محفوظ.'**
  String get startupFailureResetBody;

  /// RA-MO-97: closes the confirmation without erasing.
  ///
  /// In ar, this message translates to:
  /// **'تراجع'**
  String get startupFailureResetCancel;

  /// RA-MO-97: confirms the erase.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ من جديد'**
  String get startupFailureResetConfirm;

  /// RA-MO-97: the confirmation before erasing what this phone keeps. Neutral form.
  ///
  /// In ar, this message translates to:
  /// **'تبدأ من جديد على هذا الجوال؟'**
  String get startupFailureResetTitle;

  /// RA-MO-97: the button that starts the app again.
  ///
  /// In ar, this message translates to:
  /// **'أعد المحاولة'**
  String get startupFailureRetry;

  /// RA-MO-97: the screen shown when the phone's secure store or offline database cannot be opened at start. Neutral form (no reader known yet).
  ///
  /// In ar, this message translates to:
  /// **'لم نتمكن من فتح التطبيق بأمان'**
  String get startupFailureTitle;

  /// Under unlinkTitle: what untying does, before it is done.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{لن تدخلي بها بعد ذلك، ويخرج حسابك من الأجهزة الأخرى. يبقى هذا الجوال داخلًا.} other{لن تدخل بها بعد ذلك، ويخرج حسابك من الأجهزة الأخرى. يبقى هذا الجوال داخلًا.}}'**
  String unlinkBody(String gender);

  /// The red button of the untie question.
  ///
  /// In ar, this message translates to:
  /// **'فكّ الربط'**
  String get unlinkConfirm;

  /// Title of the question before a way in is untied in «طرق الدخول».
  ///
  /// In ar, this message translates to:
  /// **'فكّ {method} من حسابك؟'**
  String unlinkTitle(String method);

  /// The other button of the question: nothing is saved, the sign-in screen stays, and signing in to the previous account sends the changes.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{ارجعي وادخلي بالحساب السابق} other{ارجع وادخل بالحساب السابق}}'**
  String unsentSwitchBack(String gender);

  /// The red button of the question: signs in and wipes the unsent changes.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{ادخلي وامسحي التغييرات} other{ادخل وامسح التغييرات}}'**
  String unsentSwitchConfirm(String gender);

  /// The first line of the question under unsentSwitchTitle: how many changes made on this phone for the previous account have not reached it.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لا تغييرات لم تُرسل على هذا الجوال.} =1{على هذا الجوال تغيير واحد للحساب السابق لم يُرسل بعد.} =2{على هذا الجوال تغييران للحساب السابق لم يُرسلا بعد.} few{على هذا الجوال {count} تغييرات للحساب السابق لم تُرسل بعد.} many{على هذا الجوال {count} تغييرًا للحساب السابق لم يُرسل بعد.} other{على هذا الجوال {count} تغيير للحساب السابق لم يُرسل بعد.}}'**
  String unsentSwitchCount(int count);

  /// The second line of the question: what the sign-in does to them (the result rule, LANGUAGE.md §4.1).
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{إن دخلتِ بهذا الحساب مُسحت من هذا الجوال، ولا يمكن التراجع عن ذلك.} other{إن دخلت بهذا الحساب مُسحت من هذا الجوال، ولا يمكن التراجع عن ذلك.}}'**
  String unsentSwitchEffect(String gender);

  /// Title of the question asked before a sign-in into another account wipes this phone's unsent changes (D139 (6)). Asked after the server answered and before anything is saved.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{تدخلين بحساب آخر؟} other{تدخل بحساب آخر؟}}'**
  String unsentSwitchTitle(String gender);

  /// Title of a list's failed-read state (core/experience_v3/aarast_journey_states.dart, JourneyListState) when the screen does not name what it reads. «تحميلها» pointed at nothing on the screen. Read by anyone: a groom, a bride, a participant or a provider; the measured cause, when known, is the line under it.
  ///
  /// In ar, this message translates to:
  /// **'لم نتمكن من التحميل'**
  String get listLoadFailed;

  /// What a change still on the phone is about, in the list of changes waiting to be sent or refused (w41, core/offline/offline_sync_service.dart): «مهمة: احجز القاعة», «الدفعة: 150,000». One name for each kind of change the queue carries (audit MOB-16: nine of them read «التغيير المحلي»).
  ///
  /// In ar, this message translates to:
  /// **'{kind, select, wedding_plan{خطة العرس} money_budget{الميزانية} budget_category{تصنيف الميزانية} cost{التكلفة} cost_payment{الدفعة} payment_schedule{موعد الدفع} task{مهمة} favorite_provider{مزوّد مفضّل} guest{ضيف} guest_group{مجموعة ضيوف} guest_invitation_card{بطاقة الدعوة} plan_event{مناسبة} funding_source{مصدر المال} notification{إشعار} conversation{محادثة} user_settings{الإعدادات} user_privacy{الخصوصية} other{التغيير المحلي}}'**
  String pendingChangeKind(String kind);

  /// Title of a tab's failed-read state when nothing of the tab was read yet: the money, tasks or guests tab names itself («لم نتمكن من تحميل المال»). The tab's own name in the open plan's words (JourneySection.labelOf).
  ///
  /// In ar, this message translates to:
  /// **'لم نتمكن من تحميل {section}'**
  String sectionLoadFailed(String section);

  /// Answer in the role-specific FAQ on the support screen: OwnerInvite.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{من حسابي › المشاركون › أضيفي مشاركًا. يصله رابط على واتساب، فيدخل برقمه ويوافق، وأنتِ تختارين ما يراه.} other{من حسابي › المشاركون › أضف مشاركًا. يصله رابط على واتساب، فيدخل برقمه ويوافق، وأنت تختار ما يراه.}}'**
  String supportOwnerInviteAnswer(String gender);

  /// Question in the role-specific FAQ on the support screen: OwnerInvite.
  ///
  /// In ar, this message translates to:
  /// **'كيف أضيف مشاركًا إلى خطتي؟'**
  String get supportOwnerInviteQuestion;

  /// Answer in the role-specific FAQ on the support screen: OwnerMoneyPrivacy.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{لا يراها إلا أنتِ ومن أعطيتِه صلاحية المال، ويمكنكِ تغيير صلاحية أي مشارك من «المشاركون».} other{لا يراها إلا أنت ومن أعطيته صلاحية المال، ويمكنك تغيير صلاحية أي مشارك من «المشاركون».}}'**
  String supportOwnerMoneyPrivacyAnswer(String gender);

  /// Question in the role-specific FAQ on the support screen: OwnerMoneyPrivacy.
  ///
  /// In ar, this message translates to:
  /// **'من يرى أرقامي؟'**
  String get supportOwnerMoneyPrivacyQuestion;

  /// Answer in the role-specific FAQ on the support screen: OwnerPostpone.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{غيّري الموعد من حسابي › تأجيل العرس. خطتك كلها تبقى، والعدّ التنازلي يتبع الموعد الجديد، ويمكنكِ إبلاغ المزوّدين الذين حجزتِهم من محادثاتهم.} other{غيّر الموعد من حسابي › تأجيل العرس. خطتك كلها تبقى، والعدّ التنازلي يتبع الموعد الجديد، ويمكنك إبلاغ المزوّدين الذين حجزتهم من محادثاتهم.}}'**
  String supportOwnerPostponeAnswer(String gender);

  /// Question in the role-specific FAQ on the support screen: OwnerPostpone.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{ماذا يحدث إن أجّلتِ العرس؟} other{ماذا يحدث إن أجّلت العرس؟}}'**
  String supportOwnerPostponeQuestion(String gender);

  /// Answer in the role-specific FAQ on the support screen: OwnerQuote.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{افتحي صفحة المزوّد واضغطي «اطلبي عرض سعر». يصله طلبك مع موعد عرسك، ويردّ عليكِ بعرض في المحادثة.} other{افتح صفحة المزوّد واضغط «اطلب عرض سعر». يصله طلبك مع موعد عرسك، ويرد عليك بعرض في المحادثة.}}'**
  String supportOwnerQuoteAnswer(String gender);

  /// Question in the role-specific FAQ on the support screen: OwnerQuote.
  ///
  /// In ar, this message translates to:
  /// **'كيف أطلب عرض سعر من مزوّد؟'**
  String get supportOwnerQuoteQuestion;

  /// Answer in the role-specific FAQ on the support screen: OwnerTransfer.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{لا. أعرست يسجّل ما دفعتِه وما بقي عليكِ فقط، والمال تدفعينه أنتِ للمزوّد مباشرة.} other{لا. أعرست يسجّل ما دفعته وما بقي عليك فقط، والمال تدفعه أنت للمزوّد مباشرة.}}'**
  String supportOwnerTransferAnswer(String gender);

  /// Question in the role-specific FAQ on the support screen: OwnerTransfer.
  ///
  /// In ar, this message translates to:
  /// **'هل يحوّل أعرست المال؟'**
  String get supportOwnerTransferQuestion;

  /// Answer in the role-specific FAQ on the support screen: ParticipantLeave.
  ///
  /// In ar, this message translates to:
  /// **'{gender, select, female{من «حسابي» في الخطة المفتوحة، اختاري «اخرجي من الخطة». يمكنكِ العودة بدعوة جديدة.} other{من «حسابي» في الخطة المفتوحة، اختر «اخرج من الخطة». يمكنك العودة بدعوة جديدة.}}'**
  String supportParticipantLeaveAnswer(String gender);

  /// Question in the role-specific FAQ on the support screen: ParticipantLeave.
  ///
  /// In ar, this message translates to:
  /// **'كيف أخرج من خطة أشارك فيها؟'**
  String get supportParticipantLeaveQuestion;

  /// Answer in the role-specific FAQ on the support screen: ParticipantPermissions.
  ///
  /// In ar, this message translates to:
  /// **'تتحدد الخيارات حسب صلاحيتك في كل خطة. المبالغ تظهر لمن له صلاحية المال.'**
  String get supportParticipantPermissionsAnswer;

  /// Question in the role-specific FAQ on the support screen: ParticipantPermissions.
  ///
  /// In ar, this message translates to:
  /// **'لماذا تختلف الخيارات بين الخطط؟'**
  String get supportParticipantPermissionsQuestion;

  /// Answer in the role-specific FAQ on the support screen: ParticipantPlans.
  ///
  /// In ar, this message translates to:
  /// **'تظهر في «حسابي» تحت «الخطط التي أشارك فيها». يمكنك فتح خطة أخرى من القائمة.'**
  String get supportParticipantPlansAnswer;

  /// Question in the role-specific FAQ on the support screen: ParticipantPlans.
  ///
  /// In ar, this message translates to:
  /// **'أين أجد الخطط التي أشارك فيها؟'**
  String get supportParticipantPlansQuestion;

  /// Answer in the role-specific FAQ on the support screen: ProviderBooking.
  ///
  /// In ar, this message translates to:
  /// **'يصبح الحجز مؤكدًا حين تؤكّده من تفاصيل الطلب. يظهر إجراء التأكيد بعد طلب العميل الحجز.'**
  String get supportProviderBookingAnswer;

  /// Question in the role-specific FAQ on the support screen: ProviderBooking.
  ///
  /// In ar, this message translates to:
  /// **'متى يصبح الحجز مؤكدًا؟'**
  String get supportProviderBookingQuestion;

  /// Answer in the role-specific FAQ on the support screen: ProviderQuote.
  ///
  /// In ar, this message translates to:
  /// **'يظهر الطلب الجديد في «الطلبات». يمكنك إرسال عرض يبيّن السعر وما يشمله، أو الاعتذار عن الطلب.'**
  String get supportProviderQuoteAnswer;

  /// Question in the role-specific FAQ on the support screen: ProviderQuote.
  ///
  /// In ar, this message translates to:
  /// **'كيف أرد على طلب عرض سعر؟'**
  String get supportProviderQuoteQuestion;

  /// Answer in the role-specific FAQ on the support screen: ProviderReceiveMoney.
  ///
  /// In ar, this message translates to:
  /// **'يدفع العميل لك مباشرة خارج التطبيق.'**
  String get supportProviderReceiveMoneyAnswer;

  /// Question in the role-specific FAQ on the support screen: ProviderReceiveMoney.
  ///
  /// In ar, this message translates to:
  /// **'هل أستلم المال عبر أعرست؟'**
  String get supportProviderReceiveMoneyQuestion;

  /// Answer in the role-specific FAQ on the support screen: ProviderRevise.
  ///
  /// In ar, this message translates to:
  /// **'تظهر الملاحظات بجانب ما يحتاج إلى تعديل. بعد تحديث البيانات المطلوبة، يمكنك إرسال الطلب للمراجعة مجددًا.'**
  String get supportProviderReviseAnswer;

  /// Question in the role-specific FAQ on the support screen: ProviderRevise.
  ///
  /// In ar, this message translates to:
  /// **'ماذا أفعل إذا احتاج طلبي إلى تعديل؟'**
  String get supportProviderReviseQuestion;

  /// Summary of the help entry in provider settings.
  ///
  /// In ar, this message translates to:
  /// **'أسئلة عن نشاطك وطلبات العملاء'**
  String get supportProviderSettingsSubtitle;

  /// Answer in the role-specific FAQ on the support screen: ProviderTrack.
  ///
  /// In ar, this message translates to:
  /// **'بعد إرسال الطلب تظهر حالته عند فتح أعرست. إذا احتاج إلى تعديل، تظهر ملاحظات المراجعة في شاشة طلبك نفسها.'**
  String get supportProviderTrackAnswer;

  /// Question in the role-specific FAQ on the support screen: ProviderTrack.
  ///
  /// In ar, this message translates to:
  /// **'كيف أتابع طلب الانضمام؟'**
  String get supportProviderTrackQuestion;

  /// Title of the support screen and link in provider settings.
  ///
  /// In ar, this message translates to:
  /// **'المساعدة'**
  String get supportTitle;

  /// The hint in a task's «أضف خطوة» field (features/tasks/widgets/task_checklist_section.dart). It follows the task's category so the example fits the task (Rashad 2026-12-06: a contract-papers task showed «اتصل بالقاعة»). Verbal nouns, so it reads the same for the groom and the bride. A general or unknown category gets no example, only what a step is.
  ///
  /// In ar, this message translates to:
  /// **'{category, select, VENUE{مثلًا: زيارة القاعة قبل الحجز} GUESTS{مثلًا: جمع أرقام ضيوف العائلة} MONEY{مثلًا: تحديد أعلى مبلغ ممكن} PROVIDERS{مثلًا: سؤال المزوّد عن الأيام المتاحة} ATTIRE{مثلًا: أخذ المقاس عند الخياط} PHOTOGRAPHY{مثلًا: مشاهدة أعمال المصوّر السابقة} CATERING{مثلًا: تذوّق الأصناف قبل الاتفاق} DECOR{مثلًا: اختيار ألوان الزينة} DOCUMENTS{مثلًا: تصوير البطاقات الشخصية} other{خطوة صغيرة واحدة تقرّب إنجاز المهمة}}'**
  String taskStepExample(String category);

  /// The tasks tab's header line: how many open tasks fall within a week. The count opens the line alone, so two are «مهمتان», not the «مهمتين» that follows «من» (seen on a phone, 2026-12-06).
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{مهمة واحدة خلال أسبوع} =2{مهمتان خلال أسبوع} few{{count} مهام خلال أسبوع} many{{count} مهمة خلال أسبوع} other{{count} مهمة خلال أسبوع}}'**
  String tasksThisWeek(int count);
}

class _AppTextDelegate extends LocalizationsDelegate<AppText> {
  const _AppTextDelegate();

  @override
  Future<AppText> load(Locale locale) {
    return SynchronousFuture<AppText>(lookupAppText(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppTextDelegate old) => false;
}

AppText lookupAppText(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppTextAr();
  }

  throw FlutterError(
    'AppText.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
