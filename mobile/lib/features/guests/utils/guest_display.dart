import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/l10n/aarast_text.dart';
import '../../../core/utils/arabic_count.dart';
import '../models/guest.dart';
import '../models/guest_invitations.dart' show OccasionStanding;

/// عرض الضيوف — مصدر حقيقة واحد للتسميات والألوان.

String guestSideLabel(String side) {
  return switch (side) {
    'GROOM' => 'أهل العريس',
    'BRIDE' => 'أهل العروس',
    _ => 'غير محدد',
  };
}

/// The guest words of the open plan, each in one place: the groom's guests
/// are men and the bride's are women (JOURNEY_PROFILE.md: «ضيوف، مدعو،
/// أكّدوا» become «ضيفات، مدعوة، أكّدن»).
class GuestWords {
  const GuestWords(this.profile);

  factory GuestWords.of(BuildContext context) =>
      GuestWords(context.journeyProfile);

  final JourneyProfile profile;

  /// The plan's guest word: the bride's guests are women whoever reads.
  String _say(String groom, String bride) => profile.plan(groom, bride);

  /// «الضيوف» / «الضيفات».
  String get guests => _say('الضيوف', 'الضيفات');

  /// «ضيوفك» / «ضيفاتك» to the plan's owner; to a participant they are the
  /// plan's, «الضيوف» (RA-MO-236: a helper read «ضيوفك»).
  String get yourGuests =>
      profile.readerIsOwner ? _say('ضيوفك', 'ضيفاتك') : guests;

  /// «كل الضيوف» / «كل الضيفات».
  String get allGuests => _say('كل الضيوف', 'كل الضيفات');

  /// «ضيف جديد» / «ضيفة جديدة».
  String get newGuest => _say('ضيف جديد', 'ضيفة جديدة');

  /// «مدعو» / «مدعوة» after a count.
  String get invited => _say('مدعو', 'مدعوة');

  /// «أكّدوا» / «أكّدن».
  String get confirmed => _say('أكّدوا', 'أكّدن');

  /// «لم يردّوا» / «لم يرددن».
  String get pending => _say('لم يردّوا', 'لم يرددن');

  /// «لم يؤكدوا بعد» / «لم يؤكدن بعد»: who has not confirmed, invited yet or
  /// not (RA-MO-219: «لم يردّوا» said it of guests never asked).
  String get notYetConfirmed => _say('لم يؤكدوا بعد', 'لم يؤكدن بعد');

  /// «بلا دعوة»: no invitation went to them yet.
  String get noInvitation => 'بلا دعوة';

  /// «اعتذروا» / «اعتذرن».
  String get declined => _say('اعتذروا', 'اعتذرن');

  /// «مع المرافقين» / «مع المرافقات» (the server's own words for her plan).
  String get withCompanions => _say('مع المرافقين', 'مع المرافقات');

  /// «لم تضف أحدًا بعد» / «لم تضيفي أحدًا بعد»: said to the reader.
  String get noneAdded => profile.say('لم تضف أحدًا بعد', 'لم تضيفي أحدًا بعد');

  /// Critique ض1: the word after a count agrees with it. One guest
  /// «أكّد», more «أكّدوا» (the plan's side for her guests).
  String confirmedOf(int count) =>
      count == 1 ? _say('أكّد', 'أكّدت') : confirmed;

  /// «اعتذر» for one, «اعتذروا» for more (critique ض1).
  String declinedOf(int count) =>
      count == 1 ? _say('اعتذر', 'اعتذرت') : declined;

  /// «لم يردّ» for one, «لم يردّوا» for more.
  String pendingOf(int count) =>
      count == 1 ? _say('لم يردّ', 'لم تردّ') : pending;

  /// «لم يؤكد بعد» for one, «لم يؤكدوا بعد» for more.
  String notYetConfirmedOf(int count) =>
      count == 1 ? _say('لم يؤكد بعد', 'لم تؤكد بعد') : notYetConfirmed;

  /// «ضيف واحد», «ضيفان», «3 ضيوف», «12 ضيفًا», «200 ضيف» or their feminine
  /// forms. [governed]: the count comes after a preposition or as a verb's
  /// object («لضيفين», «ذكّر ضيفين»), where the two are «ضيفين»; alone or as
  /// the subject they are «ضيفان» (LANGUAGE.md §4.6).
  String count(int count, {bool governed = false}) => arabicCount(
    count,
    one: _say('ضيف واحد', 'ضيفة واحدة'),
    two: governed ? _say('ضيفين', 'ضيفتين') : _say('ضيفان', 'ضيفتان'),
    few: _say('ضيوف', 'ضيفات'),
    many: _say('ضيفًا', 'ضيفة'),
    other: _say('ضيف', 'ضيفة'),
  );
}

/// How a row says a guest's state (D177, the approved drawing): its words,
/// colour, soft colour and icon.
typedef GuestStateLook = ({
  String label,
  Color color,
  Color soft,
  IconData icon,
});

/// The guest's state for the wedding: «أكّد الحضور» (with «مع 2» when
/// others come along), «لم يردّ بعد» once an invitation reached them, «بلا
/// دعوة» before, or «اعتذر»; a bride's guest in the feminine.
GuestStateLook guestStateLook(Guest guest, JourneyProfile profile) => _look(
  confirmed: guest.isConfirmed,
  declined: guest.isDeclined,
  told: guest.everTold,
  companions: guest.companionsCount,
  profile: profile,
);

/// The words of [guestStateLook].
String guestReplyLabel(Guest guest, JourneyProfile profile) =>
    guestStateLook(guest, profile).label;

/// D116, D177: [guestStateLook] for one occasion beyond the wedding, from
/// where the guest stands with it: the list that follows the lunch says the
/// lunch's state, in the same words, colours and icons.
GuestStateLook guestStandingReply(
  OccasionStanding standing, {
  required int companions,
  required JourneyProfile profile,
}) => _look(
  confirmed: standing.isConfirmed,
  declined: standing == OccasionStanding.declined,
  told: standing != OccasionStanding.notTold,
  companions: companions,
  profile: profile,
);

/// D177: «أكّد الحضور» green with a check, «لم يردّ بعد» amber with an
/// hourglass, «بلا دعوة» red with a warning, as drawn. A decline is not in
/// the drawing: it is an answer, not a send due, so it keeps the neutral
/// tone the unanswered tag had, with a cross.
GuestStateLook _look({
  required bool confirmed,
  required bool declined,
  required bool told,
  required int companions,
  required JourneyProfile profile,
}) {
  // The guest's own gender: the plan's guests.
  final say = profile.plan;
  if (confirmed) {
    final word = say('أكّد الحضور', 'أكّدت الحضور');
    return (
      label: companions > 0 ? '$word مع $companions' : word,
      color: AarastV3Color.mint,
      soft: AarastV3Color.mintSoft,
      icon: LucideIcons.check,
    );
  }
  if (declined) {
    return (
      label: say('اعتذر', 'اعتذرت'),
      color: AarastV3Color.textMuted,
      soft: AarastV3Color.line,
      icon: LucideIcons.x,
    );
  }
  if (!told) {
    return (
      label: _noAnswer(told: false, profile: profile),
      color: AarastV3Color.danger,
      soft: AarastV3Color.dangerSoft,
      icon: LucideIcons.alertTriangle,
    );
  }
  return (
    label: _noAnswer(told: true, profile: profile),
    color: AarastV3Color.amber,
    soft: AarastV3Color.amberSoft,
    icon: LucideIcons.hourglass,
  );
}

/// A guest with no answer: «لم يردّ بعد» once an invitation reached them,
/// «بلا دعوة» before. D22 of the closing round: the tag and the choice on
/// the guest's page say the same of the same guest.
String guestNoAnswerLabel(Guest guest, JourneyProfile profile) =>
    _noAnswer(told: guest.everTold, profile: profile);

String _noAnswer({required bool told, required JourneyProfile profile}) =>
    !told ? 'بلا دعوة' : profile.plan('لم يردّ بعد', 'لم تردّ بعد');

/// The words for a guest in no group, one place for the list's rows, its
/// groups and its family title.
const guestNoGroupLabel = 'بدون مجموعة';

/// The group's name, or «بدون مجموعة».
String guestGroupLabel(Guest guest, List<GuestGroup> groups) =>
    _groupNameOf(guest, groups) ?? guestNoGroupLabel;

/// D177: the line under a guest's name says the group: «المجموعة:
/// الأصدقاء», or «بدون مجموعة».
String guestGroupLine(Guest guest, List<GuestGroup> groups) {
  final name = _groupNameOf(guest, groups);
  return name == null
      ? guestGroupLabel(guest, groups)
      : aarastText.guestRowGroup(name);
}

/// The guest's group's name; null when in none, or in one since removed.
String? _groupNameOf(Guest guest, List<GuestGroup> groups) {
  final groupId = guest.groupId;
  if (groupId == null || groupId.trim().isEmpty) return null;
  for (final group in groups) {
    if (group.id == groupId) return group.name;
  }
  return null;
}

/// The attendance a manual answer saves alongside the status.
String guestAttendanceForStatus(String status) {
  return switch (status) {
    'CONFIRMED' => 'CONFIRMED',
    'DECLINED' => 'DECLINED',
    _ => 'PENDING',
  };
}
