import '../../../core/experience_v3/aarast_journey_profile.dart'
    show JourneyProfile;
import '../../../core/l10n/aarast_text.dart';
import '../../../core/phone/phone_number_utils.dart';
import 'plan_role_permissions.dart';

/// The ready roles of g01 and g06, each one of today's backend roles (C63).
/// «العروسة» and «كاتب الرفد» are not offered: the partner role sees money
/// and the rafd book is not built.
enum ParticipantPreset {
  helper('HELPER', 'مساعد'),
  family('FAMILY', 'أهل'),
  viewer('VIEWER', 'مشاهد');

  const ParticipantPreset(this.role, this.label);

  final String role;
  final String label;

  /// What the role opens, with the guests' section named by the plan's side
  /// (NEW-995: the bride read «المهام والضيوف»).
  String describe(JourneyProfile plan) => switch (this) {
    helper => 'المهام و${plan.guestsSection} والمزوّدون',
    family => 'المهام و${plan.guestsSection}، ويرى المال إن سمحت',
    viewer => 'يرى الخطة، ولا يعدّل شيئًا',
  };

  /// The flags the server gives this role by default.
  PlanRolePermissions get permissions => PlanRolePermissions.forRole(role);

  static ParticipantPreset? ofRole(String role) {
    for (final preset in values) {
      if (preset.role == role) return preset;
    }
    return null;
  }
}

/// «يشوف بس» edits nothing: the server refuses it with any editing right
/// (J2-05, D52). The editor still let the owner open «يعدّل» for a viewer,
/// and the save came back with a refusal that did not say what to change
/// (RA-MO-269). Opening an editing level for a viewer makes them «مساعد»,
/// which is what the owner has just described; the chip moves with it.
String participantRoleForLevels(String role, PlanRolePermissions levels) {
  if (role != 'VIEWER') return role;
  final edits =
      levels.canManageTasks ||
      levels.canManageGuests ||
      levels.canManageProviders ||
      levels.canManageMoney;
  return edits ? ParticipantPreset.helper.role : role;
}

/// Money has three levels; the other sections have two (g06).
enum MoneyLevel { none, view, manage }

extension ParticipantLevels on PlanRolePermissions {
  MoneyLevel get moneyLevel => canManageMoney
      ? MoneyLevel.manage
      : canViewMoney
      ? MoneyLevel.view
      : MoneyLevel.none;

  PlanRolePermissions withMoneyLevel(MoneyLevel level) => copyWith(
    canManageMoney: level == MoneyLevel.manage,
    canViewMoney: level != MoneyLevel.none,
  );
}

/// The one line under a participant's name, built from the stored flags
/// (g01): «المهام والضيوف · بدون المال». Critique ش1: said without a verb,
/// so it reads right under «أم العريس» as under «أخو العريس» (it was «يساعد…
/// يشوف المال» for everyone).
String participantSummary(
  PlanRolePermissions permissions, {
  JourneyProfile plan = JourneyProfile.groom,
  bool feminine = false,
}) {
  final sections = [
    if (permissions.canManageTasks) 'المهام',
    if (permissions.canManageGuests) plan.guestsSection,
    if (permissions.canManageProviders) 'المزوّدون',
  ];
  final money = switch (permissions.moneyLevel) {
    MoneyLevel.manage => 'تسجيل في المال',
    // Bound, or «المال» falls alone on a narrow phone.
    MoneyLevel.view => 'مع المال',
    MoneyLevel.none => 'بدون المال',
  };
  if (sections.isEmpty) {
    // One name per role: the viewer is «يشوف بس» everywhere («متابعة بس»
    // stood beside it).
    return permissions.moneyLevel == MoneyLevel.none
        ? participantRoleLabel('VIEWER', feminine: feminine)
        : money;
  }
  return '${sections.join(' و')} · $money';
}

/// An invite's role said to the one invited before we know who they are
/// (D75). One name per role: the role's own name, as the owner's list says
/// it beside a man's or a woman's name («دورك: مساعد», «دورك: يشوف بس»);
/// «مساعدة في الترتيب» and «متابعة بس» were second names for the same roles.
String participantRoleDuty(String? role) => switch (role) {
  'FAMILY' => 'دورك: من الأهل',
  'HELPER' => 'دورك: ${ParticipantPreset.helper.label}',
  'VIEWER' => 'دورك: ${ParticipantPreset.viewer.label}',
  'CONTRIBUTOR' => 'دورك: مساهمة في الترتيب',
  'MANAGER' => 'دورك: إدارة الخطة',
  'GROOM' || 'BRIDE' => 'دورك: شراكة في الخطة',
  _ => 'دورك: مشاركة في الخطة',
};

/// The role word beside a participant's name.
String participantRoleLabel(String role, {bool feminine = false}) =>
    // NEW-996: in the participant's own gender (Q-67): «نورة · مساعدة».
    aarastText.sharingRoleName(role, readerGender(feminine: feminine));

/// «لأمينة», «للوالد»: «ل» joined to a name, the article's alif dropped
/// («لـالوالد» is not written).
String toPerson(String name) {
  final value = name.trim();
  if (value.startsWith('ال')) return 'ل${value.substring(1)}';
  return 'لـ$value';
}

/// «771 554 220»: a Yemeni mobile the way it is read out at home; any other
/// number as it is displayed elsewhere.
String? participantPhone(String? phone) {
  final display = PhoneNumberUtils.display(phone);
  if (display == null) return null;
  // The display joins its groups with no-break spaces (D118).
  const prefix = '+967\u00a0';
  return display.startsWith(prefix)
      ? display.substring(prefix.length)
      : display;
}
