import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../core/experience_v3/aarast_journey.dart';
import '../../../core/experience_v3/aarast_journey_profile.dart';
import '../../../core/l10n/aarast_text.dart';
import '../../../core/routing/app_router.dart';
import '../../finance/finance_api.dart'
    show MoneyCostActionIntent, openMoneyCostAction;
import '../../wedding_plans/wedding_plans_api.dart'
    show DashboardSummary, WeddingPlanStage, resolveWeddingPlanStage;

// The plan's floating «+» (D33): which tabs show it, what it is called on
// each, what its sheet offers and in which order, and where each choice
// goes. Kept by the owner's explicit instruction; every choice opens a
// screen or sheet that exists today.

/// The plan's tabs as both shells number them; 0 is the home.
const _moneyTab = 1;
const _tasksTab = 2;
const _guestsTab = 3;
const _providersTab = 4;

/// One thing the «+» can add. Its section gives the row its colour.
enum PlanQuickAddKind {
  cost(
    ('إضافة اتفاق', 'إضافة اتفاق'),
    (
      'سجّل ما اتفقت عليه وقيمته، والدفعات لاحقًا.',
      'سجّلي ما اتفقتِ عليه وقيمته، والدفعات لاحقًا.',
    ),
    LucideIcons.receipt,
    JourneySection.money,
  ),
  payment(
    ('تسجيل دفعة', 'تسجيل دفعة'),
    (
      'اختر الاتفاق وسجّل ما دفعته فعلًا.',
      'اختاري الاتفاق وسجّلي ما دفعتِه فعلًا.',
    ),
    LucideIcons.badgeDollarSign,
    JourneySection.money,
  ),
  // Q8 (D184): a direct expense from any screen, not only from its item's
  // page; the item is picked in the form (EXPERIENCE §2).
  // Its words are in parts/money_tab.arb.
  expense(null, null, LucideIcons.wallet, JourneySection.money),
  // EXPERIENCE §1: money that reached him or is promised, from the «+».
  source(null, null, LucideIcons.piggyBank, JourneySection.money),
  schedule(
    ('إضافة موعد دفع', 'إضافة موعد دفع'),
    (
      'تذكير بدفعة قادمة على اتفاق، والمال لا يُحجز.',
      'تذكير بدفعة قادمة على اتفاق، والمال لا يُحجز.',
    ),
    LucideIcons.calendarPlus,
    JourneySection.money,
  ),
  category(
    ('إضافة بند', 'إضافة بند'),
    (
      'قسّم ميزانيتك إلى بنود واضحة تتابعها.',
      'قسّمي ميزانيتك إلى بنود واضحة تتابعينها.',
    ),
    LucideIcons.folderPlus,
    JourneySection.money,
  ),
  task(
    ('إضافة مهمة', 'إضافة مهمة'),
    (
      'حوّل الخطوة التالية إلى مهمة بموعد ومسؤول.',
      'حوّلي الخطوة التالية إلى مهمة بموعد ومسؤول.',
    ),
    LucideIcons.listPlus,
    JourneySection.tasks,
  ),
  guest(
    ('إضافة ضيف', 'إضافة ضيفة'),
    ('الاسم أولًا، والتفاصيل لاحقًا.', 'الاسم أولًا، والتفاصيل لاحقًا.'),
    LucideIcons.userPlus,
    JourneySection.guests,
  ),
  quote(
    ('طلب عرض سعر', 'طلب عرض سعر'),
    (
      'ابحث عن مزوّد واطلب منه عرضًا واضحًا.',
      'ابحثي عن مزوّد واطلبي منه عرضًا واضحًا.',
    ),
    LucideIcons.filePlus2,
    JourneySection.providers,
  );

  const PlanQuickAddKind(
    this._label,
    this._description,
    this.icon,
    this.section,
  );

  /// The groom's and the bride's words; null where they are in the .arb.
  final (String, String)? _label;
  final (String, String)? _description;
  final IconData icon;
  final JourneySection section;

  String labelFor(JourneyProfile profile) {
    final gender = readerGender(feminine: profile.feminine);
    return switch (this) {
      expense => aarastText.quickAddExpense(gender),
      source => aarastText.quickAddSource(gender),
      _ => profile.say(_label!.$1, _label.$2),
    };
  }

  String descriptionFor(JourneyProfile profile) {
    final gender = readerGender(feminine: profile.feminine);
    return switch (this) {
      expense => aarastText.quickAddExpenseHint(gender),
      source => aarastText.quickAddSourceHint,
      _ => profile.say(_description!.$1, _description.$2),
    };
  }

  /// Adds to the plan's money, so it needs the right to manage money.
  bool get isMoney => section == JourneySection.money;
}

/// A row of the «+» sheet; the first one is marked «الأنسب الآن».
@immutable
class PlanQuickAction {
  const PlanQuickAction(this.kind, {this.recommended = false});

  final PlanQuickAddKind kind;
  final bool recommended;
}

/// What the plan needs now, from its home summary, to rank the choices.
class PlanQuickAddSignals {
  const PlanQuickAddSignals({
    this.overdueTasks = 0,
    this.pendingGuests = 0,
    this.incompleteGuests = 0,
    this.duePaymentSchedules = 0,
    this.providerCount = 0,
    this.stage,
  });

  factory PlanQuickAddSignals.fromDashboard(DashboardSummary summary) {
    return PlanQuickAddSignals(
      overdueTasks: summary.overdueTasks,
      pendingGuests: summary.pendingGuests,
      incompleteGuests: summary.incompleteGuestsCount,
      duePaymentSchedules: summary.duePaymentSchedulesCount ?? 0,
      providerCount: summary.providerCount,
      stage: resolveWeddingPlanStage(summary.weddingDate).stage,
    );
  }

  final int overdueTasks;
  final int pendingGuests;
  final int incompleteGuests;
  final int duePaymentSchedules;
  final int providerCount;
  final WeddingPlanStage? stage;
}

final Map<String, PlanQuickAddKind> _lastByPlan = <String, PlanQuickAddKind>{};

/// The last choice used on this plan in this app session; a long press on
/// the «+» repeats it.
PlanQuickAddKind? lastPlanQuickAdd(String planId) => _lastByPlan[planId];

void rememberPlanQuickAdd(String planId, PlanQuickAddKind kind) {
  _lastByPlan[planId] = kind;
}

/// The same visibility in both shells. Money shows it only at the tab root
/// and only to whoever manages the money; the providers tab never shows it
/// because its own search is the way to a quote. Adding never waits for the
/// server (D85): a new guest, task or agreement is saved on the phone and
/// sent with the first answer, so no tab hides it without a connection.
///
/// The providers tab stays without one on purpose, and not only for the
/// reason above: `quote` resolves to onFindProviders, which goes to the
/// providers tab, so a «+» there would send the reader to the screen they
/// are already on.
bool shouldShowPlanQuickAdd({
  required int tabIndex,
  bool isRootDestination = true,
  bool canManageMoney = false,
}) {
  return tabIndex != _providersTab &&
      (tabIndex != _moneyTab || canManageMoney) &&
      (tabIndex != _moneyTab || isRootDestination);
}

/// D112 (Q-19): the «+» in a participant's shell, by their rights. Their
/// tasks and guests pages carry their own add button and their home is
/// their tasks, so the shell's «+» is the money's: for whoever sees the
/// money and may manage it.
bool shouldShowParticipantQuickAdd({
  required int tabIndex,
  required bool canViewMoney,
  required bool canManageMoney,
}) {
  return tabIndex == _moneyTab && canViewMoney && canManageMoney;
}

IconData planQuickAddIconForTab(int tabIndex) {
  return switch (tabIndex) {
    // Folded while the page scrolls it is the icon alone: «+» says «add»,
    // a wallet said nothing (Rashad 2026-11-17).
    _moneyTab => LucideIcons.plus,
    _tasksTab => LucideIcons.listPlus,
    _guestsTab => LucideIcons.userPlus,
    _ => LucideIcons.plus,
  };
}

String planQuickAddLabelForTab(int tabIndex, JourneyProfile profile) {
  return switch (tabIndex) {
    // It opens a sheet of an agreement, a payment, a payment date and an
    // item; «إضافة اتفاق» named one of the four (2026-11-17).
    _moneyTab => 'اتفاق أو دفعة',
    _tasksTab => PlanQuickAddKind.task.labelFor(profile),
    _guestsTab => PlanQuickAddKind.guest.labelFor(profile),
    _ => 'إضافة',
  };
}

/// Whether the tab's «+» shows its words beside the sign. The home's does
/// not: «إضافة» names nothing the sign does not, and on a 390-wide phone the
/// labelled button sat on the money card's verdict (RA-MO-129). The other
/// tabs say what they add, and fold while the page scrolls.
bool planQuickAddShowsLabel(int tabIndex) {
  return tabIndex == _moneyTab ||
      tabIndex == _tasksTab ||
      tabIndex == _guestsTab;
}

/// On the tasks and the guests the «+» adds a task or a guest straight away
/// (d01, e01); elsewhere it opens the sheet. D116: a shell that gives
/// `onGuestsTabAdd` opens the guests tab's own menu instead, a guest first.
PlanQuickAddKind? planQuickAddDirectKind(int tabIndex) {
  return switch (tabIndex) {
    _tasksTab => PlanQuickAddKind.task,
    _guestsTab => PlanQuickAddKind.guest,
    _ => null,
  };
}

/// The «+» sheet on a tab, best first. On the tasks and the guests the «+»
/// adds a task or a guest straight away, so their order only matters for
/// the long press. Money choices need [canManageMoney]; «تسجيل دفعة» and
/// «إضافة موعد دفع» are offered on the money tab when [offerAgreementActions].
/// The plan's state and stage move the most useful choice up, and the last
/// one used comes next.
List<PlanQuickAction> planQuickAddActions({
  required String planId,
  required int tabIndex,
  required bool canManageMoney,
  bool canManageBudget = true,
  bool offerAgreementActions = false,
  PlanQuickAddSignals? signals,
}) {
  const cost = PlanQuickAddKind.cost;
  const task = PlanQuickAddKind.task;
  const guest = PlanQuickAddKind.guest;
  const quote = PlanQuickAddKind.quote;
  const expense = PlanQuickAddKind.expense;
  // EXPERIENCE §1 (D184, Q8): the money «+» offers a payment, an expense,
  // an agreement and money in, in that order; then a payment date and a new
  // item. Money in and a new item are the owner's ([canManageBudget]): the
  // sources are his own money (R20).
  final money = canManageMoney
      ? [
          if (offerAgreementActions) PlanQuickAddKind.payment,
          expense,
          cost,
          if (canManageBudget) PlanQuickAddKind.source,
          if (offerAgreementActions) PlanQuickAddKind.schedule,
          if (canManageBudget) PlanQuickAddKind.category,
        ]
      : const <PlanQuickAddKind>[];

  final ordered = switch (tabIndex) {
    _moneyTab => money,
    _tasksTab => [task, if (canManageMoney) cost, guest, quote],
    _guestsTab => [guest, task, if (canManageMoney) cost, quote],
    _providersTab => [quote, if (canManageMoney) cost, task, guest],
    // The home: recording a payment sits beside the new agreement, and
    // comes first when one is due (RA-MO-140). An expense is recorded from
    // any screen (Q8); last here, so the plan's stage still ranks the
    // others as before.
    _ => [
      if (canManageMoney) cost,
      if (canManageMoney && offerAgreementActions) PlanQuickAddKind.payment,
      task,
      guest,
      quote,
      if (canManageMoney) expense,
    ],
  };
  if (ordered.isEmpty) return const [];

  final last = _lastByPlan[planId];
  final ranked =
      [
        for (final (index, kind) in ordered.indexed)
          (
            index: index,
            kind: kind,
            score:
                100 -
                index * 10 +
                (signals == null ? 0 : _signalBoost(signals, kind)) +
                (kind == last ? 45 : 0),
          ),
      ]..sort((a, b) {
        final byScore = b.score.compareTo(a.score);
        return byScore != 0 ? byScore : a.index.compareTo(b.index);
      });

  return [
    for (final (index, entry) in ranked.indexed)
      PlanQuickAction(entry.kind, recommended: index == 0),
  ];
}

int _signalBoost(PlanQuickAddSignals signals, PlanQuickAddKind kind) {
  final state = switch (kind) {
    // A payment falling due asks for that payment to be recorded. On the
    // money tab and the home «تسجيل دفعة» is offered, and it has to beat
    // «إضافة اتفاق» there: writing another agreement is not what a due date
    // asks for. Its boost clears the one-step index penalty, so 130
    // against 100.
    PlanQuickAddKind.payment when signals.duePaymentSchedules > 0 => 130,
    // On the tasks and the guests tabs «تسجيل دفعة» is not on the sheet,
    // so the agreement stays the money door that a due date points at.
    PlanQuickAddKind.cost when signals.duePaymentSchedules > 0 => 100,
    PlanQuickAddKind.task when signals.overdueTasks > 0 => 100,
    PlanQuickAddKind.guest when signals.incompleteGuests > 0 => 90,
    PlanQuickAddKind.guest when signals.pendingGuests > 0 => 75,
    PlanQuickAddKind.quote when signals.providerCount == 0 => 65,
    _ => 0,
  };
  return state + _stageBoost(signals.stage, kind);
}

int _stageBoost(WeddingPlanStage? stage, PlanQuickAddKind kind) {
  return switch ((stage, kind)) {
    (WeddingPlanStage.foundation, PlanQuickAddKind.task) => 25,
    (WeddingPlanStage.foundation, PlanQuickAddKind.guest) => 15,
    (WeddingPlanStage.planning, PlanQuickAddKind.quote) => 35,
    (WeddingPlanStage.planning, PlanQuickAddKind.task) => 10,
    (WeddingPlanStage.finalMonth, PlanQuickAddKind.guest) => 40,
    (WeddingPlanStage.finalMonth, PlanQuickAddKind.quote) => 20,
    (WeddingPlanStage.finalMonth, PlanQuickAddKind.cost) => 10,
    (WeddingPlanStage.finalWeek, PlanQuickAddKind.task) => 70,
    (WeddingPlanStage.finalWeek, PlanQuickAddKind.guest) => 20,
    (WeddingPlanStage.finalWeek, PlanQuickAddKind.cost) => 15,
    (WeddingPlanStage.weddingDay, PlanQuickAddKind.task) => 80,
    (WeddingPlanStage.weddingDay, PlanQuickAddKind.quote) => -100,
    (WeddingPlanStage.wrapUp, PlanQuickAddKind.cost) => 25,
    (WeddingPlanStage.wrapUp, PlanQuickAddKind.task) => 10,
    _ => 0,
  };
}

/// Opens what [kind] names. The new agreement, item and task forms are
/// pushed; a payment or a payment date asks for its agreement first. The
/// guest sheet and the providers live inside the shell, which opens them
/// through [onAddGuest] and [onFindProviders]. [onChanged] runs when the
/// plan changed, so the home numbers follow; with [refreshOnReturn] it runs
/// on every return (a plan kept on the phone rereads its own summary, which
/// a new task does not report back).
Future<void> openPlanQuickAdd(
  BuildContext context, {
  required String planId,
  required PlanQuickAddKind kind,
  required VoidCallback onAddGuest,
  required VoidCallback onFindProviders,
  required Future<void> Function() onChanged,
  bool refreshOnReturn = false,
}) async {
  rememberPlanQuickAdd(planId, kind);
  final bool changed;
  switch (kind) {
    case PlanQuickAddKind.guest:
      onAddGuest();
      return;
    case PlanQuickAddKind.quote:
      onFindProviders();
      return;
    case PlanQuickAddKind.payment || PlanQuickAddKind.schedule:
      changed = await openMoneyCostAction(
        context,
        planId: planId,
        intent: kind == PlanQuickAddKind.payment
            ? MoneyCostActionIntent.payment
            : MoneyCostActionIntent.schedule,
      );
    case PlanQuickAddKind.source:
      // «من أين» opens with its new-source sheet; it rereads the money
      // itself, and the home follows on return.
      await context.push<Object?>(AppRouter.moneyFunding(planId, add: true));
      changed = true;
    case PlanQuickAddKind.cost ||
        PlanQuickAddKind.expense ||
        PlanQuickAddKind.category ||
        PlanQuickAddKind.task:
      final route = switch (kind) {
        PlanQuickAddKind.cost => AppRouter.moneyCostCreate(planId),
        PlanQuickAddKind.expense => AppRouter.moneyCostCreate(
          planId,
          expense: true,
        ),
        PlanQuickAddKind.category => AppRouter.moneyCategoryCreate(planId),
        _ => AppRouter.createTask(planId),
      };
      // The item form answers with the new item's id, the others with true.
      final result = await context.push<Object?>(route);
      changed = result != null && result != false;
  }
  if ((changed || refreshOnReturn) && context.mounted) await onChanged();
}
