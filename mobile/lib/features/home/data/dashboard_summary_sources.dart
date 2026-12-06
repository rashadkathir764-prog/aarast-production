import '../../../core/experience_v3/aarast_v3.dart' show ReaderVoice;
import '../../../core/offline/local_database.dart';
import '../../../core/offline/offline_tables.dart';
import '../../../core/utils/plan_day.dart';
import '../../finance/finance_api.dart'
    show LocalFinancePlanContext, MoneySummary, localPlanMoneySummary;
import '../../onboarding/onboarding_api.dart'
    show
        GeneratedDashboardSeed,
        GuestOnboardingDraft,
        GuestOnboardingStorage,
        GuestPersona;
import '../../wedding_plans/wedding_plans_api.dart'
    show
        DashboardFinancialWarning,
        DashboardHomeMahr,
        DashboardImportantItem,
        DashboardMoneySummary,
        DashboardNextPaymentSchedule,
        DashboardPermissionSummary,
        DashboardSummary,
        MahrHomeSide;

class LocalGuestDashboardSummarySource {
  const LocalGuestDashboardSummarySource(
    this._storage, {
    LocalDatabase? database,
  }) : _database = database;

  final GuestOnboardingStorage _storage;
  final LocalDatabase? _database;

  Future<LocalGuestDashboardSummary?> loadSummary() async {
    final plan = await _storage.loadGuestPlan();
    if (plan == null) return null;
    final database = _database;
    if (database == null) return LocalGuestDashboardSummary.fromPlan(plan);
    final planId = plan.guestPlanId ?? 'local-guest-plan';
    final metrics = await LocalDashboardMetrics.load(
      database: database,
      planId: planId,
      persona: switch (plan.persona) {
        GuestPersona.groom => 'GROOM',
        GuestPersona.bride => 'BRIDE',
        _ => null,
      },
      draft: plan,
    );
    return LocalGuestDashboardSummary.fromPlan(plan, metrics: metrics);
  }
}

class LocalGuestDashboardSummary {
  const LocalGuestDashboardSummary({
    required this.plan,
    required this.seed,
    required this.daysRemaining,
    required this.progressPercent,
    required this.taskCount,
    required this.completedTaskCount,
    required this.overdueTaskCount,
    required this.todayTaskCount,
    required this.guestCount,
    required this.confirmedGuestCount,
    required this.pendingGuestCount,
    required this.declinedGuestCount,
    required this.incompleteGuestCount,
    required this.providerCount,
    required this.confirmedCostTotal,
    required this.paidTotal,
    required this.outstandingTotal,
    this.ownerOutstandingTotal = 0,
    this.ownerMahrOutstandingTotal = 0,
    this.money,
    required this.duePaymentSchedulesCount,
    required this.nextPaymentScheduleDue,
    required this.localImportantItems,
    required this.localRecentActivity,
    required this.financialWarnings,
    this.budgetTotal,
    this.remainingBudget,
    this.budgetLeft,
    this.overBudget,
    this.budgetIncludesMahr = false,
    this.providerAgreementsCount,
  });

  final GuestOnboardingDraft plan;

  /// The plan's mahr for the home's cards, from the answer the plan's
  /// questions kept (a06): the groom hands it over, the bride receives it.
  /// Null on a plan of neither.
  DashboardHomeMahr? get homeMahr {
    final side = switch (plan.persona) {
      GuestPersona.groom => MahrHomeSide.pays,
      GuestPersona.bride => MahrHomeSide.receives,
      _ => null,
    };
    if (side == null) return null;
    final draft = plan.mahr;
    if (draft == null) return DashboardHomeMahr.notRecorded(side);
    return DashboardHomeMahr.fromDraft(
      side: side,
      total: draft.total,
      settled: draft.settled,
      remainingDueDate: draft.remainingDueDate,
    );
  }

  /// The plan's agreements with providers (`budget.count`: the mahr is
  /// never one), for the home's «سجّل أول اتفاق». Null before the money is
  /// worked out.
  final int? providerAgreementsCount;

  /// The budget as the money tab reads it (D59): what is left after the
  /// agreements, and whether what is expected passes it (D105). D114: the
  /// mahr's in both when the groom counts it inside the budget.
  final String? budgetTotal;
  final String? remainingBudget;

  /// What is left of the budget by the current estimates
  /// (`expected.prepLeft`, D170): «متاح منها», as the money tab says it.
  final String? budgetLeft;
  final bool? overBudget;
  final bool budgetIncludesMahr;
  final GeneratedDashboardSeed seed;
  final int? daysRemaining;
  final int progressPercent;
  final int taskCount;
  final int completedTaskCount;
  final int overdueTaskCount;
  final int todayTaskCount;
  final int guestCount;
  final int confirmedGuestCount;
  final int pendingGuestCount;
  final int declinedGuestCount;
  final int incompleteGuestCount;
  final int providerCount;
  final String confirmedCostTotal;
  final String paidTotal;
  final String outstandingTotal;

  /// RA-MO-91 (D59): of [outstandingTotal], what is on the owner.
  final num ownerOutstandingTotal;

  /// Of [ownerOutstandingTotal], the mahr (`outstanding.ownerMahr`): the
  /// money tab's figure, so the home never says a larger «منها المهر».
  final num ownerMahrOutstandingTotal;

  /// D176 (B11): the money tab's own picture of the plan, so the home's
  /// money hero says exactly what the summary's says. Null before the
  /// phone's money is read.
  final MoneySummary? money;
  final int duePaymentSchedulesCount;
  final DashboardNextPaymentSchedule? nextPaymentScheduleDue;
  final List<DashboardImportantItem> localImportantItems;
  final List<DashboardImportantItem> localRecentActivity;
  final List<DashboardFinancialWarning> financialWarnings;

  factory LocalGuestDashboardSummary.fromPlan(
    GuestOnboardingDraft plan, {
    DateTime? now,
    LocalDashboardMetrics metrics = LocalDashboardMetrics.empty,
  }) {
    final weddingDate = plan.weddingDate;
    // D11: from today in Sana'a, as the server counts an account plan's
    // (RA-MO-20).
    final daysRemaining = weddingDate == null
        ? null
        : daysUntilPlanDay(weddingDate, now: now);
    // Without the phone's records (no database) the plan's own budget, and
    // nothing agreed against it.
    final budget = metrics.moneyWorkedOut
        ? metrics.budgetTotal
        : _cleanAmount(plan.estimatedBudget);
    final remainingBudget = metrics.moneyWorkedOut
        ? metrics.remainingBudget
        : budget;
    final budgetLeft = metrics.moneyWorkedOut ? metrics.budgetLeft : budget;

    return LocalGuestDashboardSummary(
      budgetTotal: budget,
      remainingBudget: remainingBudget,
      budgetLeft: budgetLeft,
      // Unknown while the prep budget is (B11), as the account sends it.
      overBudget: budget == null
          ? null
          : metrics.moneyWorkedOut
          ? (metrics.budgetLeft == null
                ? null
                : _moneyValue(metrics.budgetLeft) < 0)
          : false,
      budgetIncludesMahr: metrics.budgetIncludesMahr,
      providerAgreementsCount: metrics.moneyWorkedOut
          ? metrics.providerAgreementsCount
          : null,
      plan: plan,
      seed: GeneratedDashboardSeed.fromDraft(plan),
      // Not clamped at zero: a wedding that has passed is a negative
      // count, and the home reads it to say «عرسك كان». Clamping made the
      // day after the wedding read «اليوم عرسك», right beside the «بعد
      // العرس» tag that the same screen works out from the date.
      daysRemaining: daysRemaining,
      progressPercent: metrics.progressPercent,
      taskCount: metrics.taskCount,
      completedTaskCount: metrics.completedTaskCount,
      overdueTaskCount: metrics.overdueTaskCount,
      todayTaskCount: metrics.todayTaskCount,
      guestCount: metrics.guestCount,
      confirmedGuestCount: metrics.confirmedGuestCount,
      pendingGuestCount: metrics.pendingGuestCount,
      declinedGuestCount: metrics.declinedGuestCount,
      incompleteGuestCount: metrics.incompleteGuestCount,
      providerCount: 0,
      confirmedCostTotal: _amountString(metrics.confirmedCostTotal),
      paidTotal: _amountString(metrics.paidTotal),
      outstandingTotal: _amountString(metrics.outstandingTotal),
      ownerOutstandingTotal: metrics.ownerOutstandingTotal,
      ownerMahrOutstandingTotal: metrics.ownerMahrOutstandingTotal,
      money: metrics.money,
      duePaymentSchedulesCount: metrics.duePaymentSchedulesCount,
      nextPaymentScheduleDue: metrics.nextPaymentScheduleDue,
      localImportantItems: metrics.importantItems,
      localRecentActivity: metrics.recentActivity,
      financialWarnings: metrics.financialWarnings(
        budget: budget,
        hasLocation: plan.weddingLocation.shortLabel != null,
      ),
    );
  }

  /// What the plan still owes on its agreements, for the home after the
  /// wedding (D22, C12; RA-MO-22). A plan kept on the phone has no server to
  /// ask, so these are the phone's own figures, the same its money tab shows.
  /// No loans: money sources need an account.
  ({num total, num left}) get agreementsOwed => (
    total: _moneyValue(confirmedCostTotal),
    left: _moneyValue(outstandingTotal),
  );

  DashboardSummary toDashboardSummary() {
    final budget = budgetTotal;
    return DashboardSummary(
      dataScope: 'LOCAL',
      accountBacked: false,
      planId: plan.guestPlanId ?? 'local-guest-plan',
      persona: switch (plan.persona) {
        GuestPersona.groom => 'GROOM',
        GuestPersona.bride => 'BRIDE',
        _ => null,
      },
      title: seed.title,
      currency: plan.currency ?? 'YER',
      weddingDate: plan.weddingDate,
      city: plan.weddingLocation.shortLabel ?? seed.shortLocationLabel,
      location: plan.weddingLocation.toJson(),
      status: 'PLANNING',
      daysRemaining: daysRemaining,
      progressPercentage: progressPercent,
      budgetTotal: budget,
      confirmedCostTotal: confirmedCostTotal,
      paidTotal: paidTotal,
      outstandingTotal: outstandingTotal,
      remainingBudget: remainingBudget,
      budgetIncludesMahr: budgetIncludesMahr,
      providerAgreementsCount: providerAgreementsCount,
      duePaymentSchedulesCount: duePaymentSchedulesCount,
      totalTasks: taskCount,
      completedTasks: completedTaskCount,
      overdueTasks: overdueTaskCount,
      todayTasks: todayTaskCount,
      guestCount: guestCount,
      confirmedGuests: confirmedGuestCount,
      pendingGuests: pendingGuestCount,
      declinedGuests: declinedGuestCount,
      incompleteGuestsCount: incompleteGuestCount,
      providerCount: providerCount,
      quoteRequestsCount: 0,
      pendingQuoteRequests: 0,
      receivedQuotes: 0,
      acceptedProviders: 0,
      quoteStatusBreakdown: const {
        'pending': 0,
        'offered': 0,
        'accepted': 0,
        'rejectedClosed': 0,
      },
      participantCount: 1,
      pendingInvites: 0,
      unreadNotificationsCount: 0,
      importantItems: localImportantItems,
      recentActivity: localRecentActivity,
      planProviders: const [],
      importantNotifications: const [],
      nextPaymentScheduleDue: nextPaymentScheduleDue,
      moneySummary: DashboardMoneySummary(
        totalBudget: budget,
        confirmedCost: confirmedCostTotal,
        paid: paidTotal,
        outstanding: outstandingTotal,
        // As the account's home: the budget less the agreements, what is
        // left of it by the expected cost, and over it by that cost (D105;
        // the mahr's with it inside, D114).
        remainingBudget: remainingBudget,
        budgetLeft: budgetLeft,
        // The phone's figure, unknown included: never replaced by the
        // budget less the agreements (B11).
        budgetLeftSent: true,
        overBudget: overBudget,
      ),
      financialWarnings: financialWarnings,
      generatedAt: plan.createdAt,
      currentUserRole: 'GUEST',
      permissions: const DashboardPermissionSummary(
        isOwner: true,
        role: 'GUEST_LOCAL',
        canViewMoney: true,
        canManageTasks: true,
        canManageGuests: true,
        canManageMoney: true,
        canManagePlan: true,
      ),
    );
  }

  // ignore: unused_element
  DashboardImportantItem? _localImportantItem() {
    final title = seed.nextBestAction.trim();
    if (title.isEmpty) return null;
    return DashboardImportantItem(
      id: 'local-next-step',
      type: 'LOCAL_NEXT_STEP',
      title: title,
      subtitle: 'خطة على الجوال',
      icon: 'calendar',
      tone: 'info',
      actionLabel: ReaderVoice.say('أكمل', 'أكملي'),
      data: {
        'source': 'guest_local',
        'selectedCategories': seed.selectedCategories.join(','),
      },
    );
  }
}

String? _cleanAmount(String? value) {
  final trimmed = value?.replaceAll(',', '').trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}

class LocalDashboardMetrics {
  const LocalDashboardMetrics({
    required this.taskCount,
    required this.completedTaskCount,
    required this.overdueTaskCount,
    required this.todayTaskCount,
    required this.guestCount,
    required this.confirmedGuestCount,
    required this.pendingGuestCount,
    required this.declinedGuestCount,
    required this.incompleteGuestCount,
    required this.confirmedCostTotal,
    required this.paidTotal,
    required this.outstandingTotal,
    this.ownerOutstandingTotal = 0,
    this.ownerMahrOutstandingTotal = 0,
    this.money,
    required this.duePaymentSchedulesCount,
    required this.overduePaymentSchedulesCount,
    required this.dueSoonPaymentSchedulesCount,
    required this.nextPaymentScheduleDue,
    required this.importantItems,
    required this.recentActivity,
    this.budgetTotal,
    this.remainingBudget,
    this.budgetLeft,
    this.budgetIncludesMahr = false,
    this.providerAgreementsCount,
    this.moneyWorkedOut = false,
  });

  static const empty = LocalDashboardMetrics(
    taskCount: 0,
    completedTaskCount: 0,
    overdueTaskCount: 0,
    todayTaskCount: 0,
    guestCount: 0,
    confirmedGuestCount: 0,
    pendingGuestCount: 0,
    declinedGuestCount: 0,
    incompleteGuestCount: 0,
    confirmedCostTotal: 0,
    paidTotal: 0,
    outstandingTotal: 0,
    duePaymentSchedulesCount: 0,
    overduePaymentSchedulesCount: 0,
    dueSoonPaymentSchedulesCount: 0,
    nextPaymentScheduleDue: null,
    importantItems: [],
    recentActivity: [],
  );

  final int taskCount;
  final int completedTaskCount;
  final int overdueTaskCount;
  final int todayTaskCount;
  final int guestCount;
  final int confirmedGuestCount;
  final int pendingGuestCount;
  final int declinedGuestCount;
  final int incompleteGuestCount;
  final num confirmedCostTotal;
  final num paidTotal;
  final num outstandingTotal;

  /// RA-MO-91 (D59): of [outstandingTotal], what is on the owner.
  final num ownerOutstandingTotal;

  /// Of [ownerOutstandingTotal], the mahr (`outstanding.ownerMahr`).
  final num ownerMahrOutstandingTotal;

  /// The money tab's own picture of the plan (D176, B11).
  final MoneySummary? money;
  final int duePaymentSchedulesCount;
  final int overduePaymentSchedulesCount;
  final int dueSoonPaymentSchedulesCount;
  final DashboardNextPaymentSchedule? nextPaymentScheduleDue;
  final List<DashboardImportantItem> importantItems;
  final List<DashboardImportantItem> recentActivity;

  /// The money tab's figures for the plan (`localPlanMoneySummary`, one
  /// formula with the money tab and the account, D59): the budget, what is
  /// left of it after the agreements (`budget.remaining`) and after what is
  /// expected (`expected.prepLeft`, D105, D170: the prep budget, the mahr
  /// never in it; null while the mahr counts inside the budget, D114, and is
  /// not agreed yet). Null without a budget.
  final String? budgetTotal;
  final String? remainingBudget;
  final String? budgetLeft;
  final bool budgetIncludesMahr;

  /// The agreements with providers, the mahr's never counted
  /// (`budget.count`).
  final int? providerAgreementsCount;

  /// The money figures above and the totals were worked out by the money
  /// tab's formula; false for [empty].
  final bool moneyWorkedOut;

  int get progressPercent {
    if (taskCount == 0) return 0;
    return ((completedTaskCount / taskCount) * 100).round().clamp(0, 100);
  }

  static Future<LocalDashboardMetrics> load({
    required LocalDatabase database,
    required String planId,

    /// Whose plan it is (`GROOM`, `BRIDE`): whose side's agreements are his.
    String? persona,

    /// What the plan's questions recorded: the budget, the mahr (RA-MO-89)
    /// and whether the groom counts it inside the budget (D114).
    GuestOnboardingDraft? draft,
  }) async {
    final guests = await database.readCachedList(
      table: OfflineTables.cachedGuests,
      parentColumn: 'planId',
      parentId: planId,
    );
    final tasks = await database.readCachedList(
      table: OfflineTables.cachedTasks,
      parentColumn: 'planId',
      parentId: planId,
    );
    final costs = await database.readCachedList(
      table: OfflineTables.cachedCosts,
      parentColumn: 'planId',
      parentId: planId,
    );
    final paymentSchedules = await database.readCachedList(
      table: OfflineTables.cachedPaymentSchedules,
      parentColumn: 'planId',
      parentId: planId,
    );

    // D11, RA-MO-25: today in Sana'a, as an account plan's summary counts.
    final today = sanaaToday();
    final activeTasks = tasks.where((task) {
      return _statusOf(task) != 'DELETED';
    }).toList();
    final completedTasks = activeTasks.where((task) {
      return _statusOf(task) == 'DONE';
    }).length;
    final overdueTasks = activeTasks.where((task) {
      final dueDate = _dateTimeOrNull(task['dueDate']);
      return _statusOf(task) != 'DONE' &&
          dueDate != null &&
          _dateOnly(dueDate).isBefore(today);
    }).length;
    final todayTasks = activeTasks.where((task) {
      final dueDate = _dateTimeOrNull(task['dueDate']);
      return _statusOf(task) != 'DONE' &&
          dueDate != null &&
          _dateOnly(dueDate) == today;
    }).length;

    final activeCosts = costs.where((cost) {
      return _statusOf(cost) != 'CANCELLED';
    }).toList();
    // D59: the money tab's own picture of the plan, so the home says what
    // the money tab says, and what the account says once the plan is saved
    // there: every agreement with the draft mahr (D79, RA-MO-89), what was
    // paid by the payments ledger, the owner's share by the money's own
    // rule (RA-MO-91), and the budget by the expected cost (D105, D114).
    final money = await localPlanMoneySummary(
      database,
      planId,
      plan: LocalFinancePlanContext(
        estimatedBudget: draft?.estimatedBudget,
        currency: draft?.currency,
        persona: persona,
        mahrTotal: draft?.mahr?.total,
        mahrSettled: draft?.mahr?.settled,
        mahrDueDate: draft?.mahr?.remainingDueDate,
        mahrDeferred: draft?.mahr?.deferredAmount,
        mahrDeferredDueDate: draft?.mahr?.deferredDueDate,
        budgetIncludesMahr: draft?.budgetIncludesMahr,
        weddingDate: draft?.weddingDate,
      ),
      // Read above for the home's own lists: one read of each, not two.
      costRows: costs,
      scheduleRows: paymentSchedules,
    );
    final confirmedCostTotal = _moneyValue(money.costs.total);
    final paidTotal = _moneyValue(money.costs.paid);
    final outstandingTotal = _moneyValue(money.costs.outstanding);
    final ownerOutstandingTotal = _moneyValue(money.outstanding?.owner);
    final ownerMahrOutstandingTotal = _moneyValue(money.outstanding?.ownerMahr);
    final activeCostIds = activeCosts
        .map((cost) => cost['id']?.toString())
        .whereType<String>()
        .toSet();
    final pendingSchedules =
        paymentSchedules.where((schedule) {
          final costId = schedule['costId']?.toString();
          return _statusOf(schedule) == 'PENDING' &&
              costId != null &&
              activeCostIds.contains(costId) &&
              _dateTimeOrNull(schedule['dueDate']) != null;
        }).toList()..sort(
          (a, b) => _dateTimeOrNull(
            a['dueDate'],
          )!.compareTo(_dateTimeOrNull(b['dueDate'])!),
        );
    final dueSoonEnd = addPlanDays(today, 7);
    final overduePaymentSchedulesCount = pendingSchedules.where((schedule) {
      return _dateOnly(_dateTimeOrNull(schedule['dueDate'])!).isBefore(today);
    }).length;
    final dueSoonPaymentSchedulesCount = pendingSchedules.where((schedule) {
      final dueDate = _dateOnly(_dateTimeOrNull(schedule['dueDate'])!);
      return !dueDate.isBefore(today) && !dueDate.isAfter(dueSoonEnd);
    }).length;
    final actionableSchedules = pendingSchedules.where((schedule) {
      return !_dateOnly(
        _dateTimeOrNull(schedule['dueDate'])!,
      ).isAfter(dueSoonEnd);
    }).toList();
    final nextPaymentScheduleDue = pendingSchedules.isEmpty
        ? null
        : _toNextPaymentSchedule(pendingSchedules.first, activeCosts);
    final incompleteGuestCount = guests.where(_isIncompleteGuest).length;

    return LocalDashboardMetrics(
      taskCount: activeTasks.length,
      completedTaskCount: completedTasks,
      overdueTaskCount: overdueTasks,
      todayTaskCount: todayTasks,
      guestCount: guests.length,
      confirmedGuestCount: guests
          .where((guest) => _statusOf(guest) == 'CONFIRMED')
          .length,
      pendingGuestCount: guests
          .where((guest) => _statusOf(guest) == 'PENDING')
          .length,
      declinedGuestCount: guests
          .where((guest) => _statusOf(guest) == 'DECLINED')
          .length,
      incompleteGuestCount: incompleteGuestCount,
      confirmedCostTotal: confirmedCostTotal,
      paidTotal: paidTotal,
      outstandingTotal: outstandingTotal,
      ownerOutstandingTotal: ownerOutstandingTotal,
      ownerMahrOutstandingTotal: ownerMahrOutstandingTotal,
      money: money,
      duePaymentSchedulesCount: actionableSchedules.length,
      overduePaymentSchedulesCount: overduePaymentSchedulesCount,
      dueSoonPaymentSchedulesCount: dueSoonPaymentSchedulesCount,
      nextPaymentScheduleDue: nextPaymentScheduleDue,
      importantItems: _localPriorityItems(
        guests: guests,
        tasks: activeTasks,
        paymentSchedules: actionableSchedules,
        costs: activeCosts,
      ),
      recentActivity: _localActivityItems(
        guests: guests,
        tasks: activeTasks,
        costs: activeCosts,
      ),
      budgetTotal: money.budget.total,
      remainingBudget: money.budget.remaining,
      // D170 (MODEL R4, B11): the prep budget's left, as the account's home
      // reads it; null while the mahr counts inside and is not agreed yet.
      budgetLeft: money.expected?.prepLeft,
      budgetIncludesMahr: money.budget.includesMahr,
      providerAgreementsCount: money.budget.count,
      moneyWorkedOut: true,
    );
  }

  List<DashboardFinancialWarning> financialWarnings({
    required String? budget,
    required bool hasLocation,
  }) {
    final warnings = <DashboardFinancialWarning>[];
    final budgetValue = _moneyValue(budget);
    // D105: over the budget by the expected cost, as the account warns;
    // D114: the mahr's with it when the groom counts it inside.
    final over = moneyWorkedOut
        ? (budgetLeft == null ? 0 : -_moneyValue(budgetLeft))
        : confirmedCostTotal - budgetValue;
    if (!hasLocation) {
      warnings.add(
        DashboardFinancialWarning(
          type: 'MISSING_LOCATION',
          severity: 'WARNING',
          message: ReaderVoice.say(
            'أضف مكان العرس لتكون الخطة أوضح للمشاركين.',
            'أضيفي مكان العرس لتكون الخطة أوضح للمشاركين.',
          ),
        ),
      );
    }
    if (budget == null || budgetValue == 0) {
      warnings.add(
        DashboardFinancialWarning(
          type: 'MISSING_BUDGET',
          severity: 'WARNING',
          message: ReaderVoice.say(
            'أضف الميزانية المتوقعة لنعرض لك المتبقي بدقة.',
            'أضيفي الميزانية المتوقعة لنعرض لك المتبقي بدقة.',
          ),
        ),
      );
    } else if (over > 0) {
      warnings.add(
        DashboardFinancialWarning(
          type: 'BUDGET_EXCEEDED',
          severity: 'DANGER',
          message: 'الاتفاقات تجاوزت الميزانية.',
          amount: _amountString(over),
        ),
      );
    }
    if (overdueTaskCount > 0) {
      warnings.add(
        DashboardFinancialWarning(
          type: 'TASK_OVERDUE',
          severity: 'WARNING',
          message: 'عندك مهام متأخرة تحتاج مراجعة.',
          count: overdueTaskCount,
        ),
      );
    }
    if (overduePaymentSchedulesCount > 0) {
      warnings.add(
        DashboardFinancialWarning(
          type: 'PAYMENT_SCHEDULE_OVERDUE',
          severity: 'DANGER',
          message: 'عندك مواعيد دفع متأخرة تحتاج متابعة.',
          count: overduePaymentSchedulesCount,
        ),
      );
    }
    if (dueSoonPaymentSchedulesCount > 0) {
      warnings.add(
        DashboardFinancialWarning(
          type: 'PAYMENT_SCHEDULE_DUE_SOON',
          severity: 'WARNING',
          message: 'عندك مواعيد دفع في الأسبوع القادم.',
          count: dueSoonPaymentSchedulesCount,
        ),
      );
    }
    if (incompleteGuestCount > 0) {
      warnings.add(
        DashboardFinancialWarning(
          type: 'INCOMPLETE_GUESTS',
          severity: 'WARNING',
          message: 'ضيوف ينقصهم رقم جوال أو طريقة تواصل.',
          count: incompleteGuestCount,
        ),
      );
    }
    return warnings;
  }
}

List<DashboardImportantItem> _localPriorityItems({
  required List<Map<String, dynamic>> guests,
  required List<Map<String, dynamic>> tasks,
  required List<Map<String, dynamic>> paymentSchedules,
  required List<Map<String, dynamic>> costs,
}) {
  // D11, RA-MO-25: today in Sana'a, as an account plan's summary counts.
  final today = sanaaToday();
  final priorities = <DashboardImportantItem>[];
  final overdueTask = _firstOrNull(
    tasks.where((task) {
      final dueDate = _dateTimeOrNull(task['dueDate']);
      return _statusOf(task) != 'DONE' &&
          dueDate != null &&
          _dateOnly(dueDate).isBefore(today);
    }),
  );
  if (overdueTask != null) {
    priorities.add(
      DashboardImportantItem(
        id: overdueTask['id']?.toString() ?? 'local-overdue-task',
        type: 'TASK_OVERDUE',
        title: _textValue(overdueTask['title'], fallback: 'مهمة متأخرة'),
        subtitle: 'مهمة تحتاج متابعة',
        icon: 'calendar',
        tone: 'danger',
        priority: 'URGENT',
        actionLabel: ReaderVoice.say('افتح المهام', 'افتحي المهام'),
        data: const {'source': 'guest_local'},
      ),
    );
  }

  final nextPaymentSchedule = _firstOrNull(paymentSchedules);
  if (nextPaymentSchedule != null) {
    final cost = _costForSchedule(nextPaymentSchedule, costs);
    final dueDate = _dateTimeOrNull(nextPaymentSchedule['dueDate'])!;
    final overdue = _dateOnly(dueDate).isBefore(today);
    priorities.add(
      DashboardImportantItem(
        id: nextPaymentSchedule['id']?.toString() ?? 'local-payment-schedule',
        type: 'PAYMENT_SCHEDULE_DUE',
        title: overdue ? 'موعد دفع متأخر' : 'موعد دفع قريب',
        subtitle: _textValue(cost?['title'], fallback: 'اتفاق في الخطة'),
        icon: 'wallet',
        tone: overdue ? 'danger' : 'warning',
        priority: overdue ? 'URGENT' : 'HIGH',
        actionLabel: ReaderVoice.say('اعرض موعد الدفع', 'اعرضي موعد الدفع'),
        dueDate: dueDate,
        amount: _amountString(_moneyValue(nextPaymentSchedule['amount'])),
        entityId: nextPaymentSchedule['id']?.toString(),
        data: {
          'source': 'guest_local',
          'weddingCostId': cost?['id']?.toString(),
          'paymentScheduleId': nextPaymentSchedule['id']?.toString(),
        },
      ),
    );
  }

  final incompleteGuest = _firstOrNull(guests.where(_isIncompleteGuest));
  if (incompleteGuest != null) {
    priorities.add(
      DashboardImportantItem(
        id: incompleteGuest['id']?.toString() ?? 'local-incomplete-guest',
        type: 'GUEST_INCOMPLETE',
        title:
            'ضيف ينقصه رقم جوال: ${_textValue(incompleteGuest['name'], fallback: 'ضيف')}',
        subtitle: 'بيانات ضيف ناقصة',
        icon: 'people',
        tone: 'info',
        priority: 'NORMAL',
        actionLabel: ReaderVoice.say('اعرض الضيوف', 'اعرضي الضيوف'),
        data: const {'source': 'guest_local'},
      ),
    );
  }

  return priorities.take(3).toList();
}

List<DashboardImportantItem> _localActivityItems({
  required List<Map<String, dynamic>> guests,
  required List<Map<String, dynamic>> tasks,
  required List<Map<String, dynamic>> costs,
}) {
  final rows = <_LocalActivityRow>[
    for (final task in tasks)
      _LocalActivityRow(
        json: task,
        type: 'LOCAL_TASK',
        title: 'مهمة محفوظة: ${_textValue(task['title'], fallback: 'مهمة')}',
        subtitle: 'حُفظت في الجوال',
        icon: 'task',
        tone: 'info',
        actionLabel: ReaderVoice.say('اعرض المهام', 'اعرضي المهام'),
      ),
    for (final cost in costs)
      _LocalActivityRow(
        json: cost,
        type: 'LOCAL_MONEY_COST',
        title: 'اتفاق محفوظ: ${_textValue(cost['title'], fallback: 'اتفاق')}',
        subtitle: 'حُفظ في الجوال',
        icon: 'wallet',
        tone: 'warning',
        actionLabel: ReaderVoice.say('اعرض الاتفاق', 'اعرضي الاتفاق'),
        amount: _amountString(_moneyValue(cost['totalAmount'])),
      ),
    for (final guest in guests)
      _LocalActivityRow(
        json: guest,
        type: 'LOCAL_GUEST',
        title: 'ضيف محفوظ: ${_textValue(guest['name'], fallback: 'ضيف')}',
        subtitle: 'حُفظ في الجوال',
        icon: 'people',
        tone: 'success',
        actionLabel: ReaderVoice.say('اعرض الضيوف', 'اعرضي الضيوف'),
      ),
  ]..sort((a, b) => b.timestamp.compareTo(a.timestamp));

  return rows.take(4).map((row) => row.toImportantItem()).toList();
}

class _LocalActivityRow {
  _LocalActivityRow({
    required this.json,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.tone,
    required this.actionLabel,
    this.amount,
  });

  final Map<String, dynamic> json;
  final String type;
  final String title;
  final String subtitle;
  final String icon;
  final String tone;
  final String actionLabel;
  final String? amount;

  DateTime get timestamp =>
      _dateTimeOrNull(json['updatedAt']) ??
      _dateTimeOrNull(json['createdAt']) ??
      DateTime.fromMillisecondsSinceEpoch(0);

  DashboardImportantItem toImportantItem() {
    final id =
        json['id']?.toString() ?? '$type-${timestamp.microsecondsSinceEpoch}';
    return DashboardImportantItem(
      id: id,
      type: type,
      title: title,
      subtitle: subtitle,
      icon: icon,
      tone: tone,
      actionLabel: actionLabel,
      entityId: id,
      amount: amount,
      data: const {'source': 'guest_local'},
    );
  }
}

String _statusOf(Map<String, dynamic> json) =>
    json['status']?.toString().trim().toUpperCase() ?? '';

bool _isIncompleteGuest(Map<String, dynamic> guest) {
  final phone = guest['phone']?.toString().trim();
  return phone == null || phone.isEmpty;
}

T? _firstOrNull<T>(Iterable<T> values) {
  final iterator = values.iterator;
  return iterator.moveNext() ? iterator.current : null;
}

DashboardNextPaymentSchedule _toNextPaymentSchedule(
  Map<String, dynamic> schedule,
  List<Map<String, dynamic>> costs,
) {
  final cost = _costForSchedule(schedule, costs);
  return DashboardNextPaymentSchedule(
    id: schedule['id']?.toString() ?? '',
    weddingCostId: schedule['costId']?.toString() ?? '',
    title: _textValue(cost?['title'], fallback: 'اتفاق في الخطة'),
    amount: _amountString(_moneyValue(schedule['amount'])),
    dueDate: _dateTimeOrNull(schedule['dueDate'])!,
    status: 'PENDING',
  );
}

Map<String, dynamic>? _costForSchedule(
  Map<String, dynamic> schedule,
  List<Map<String, dynamic>> costs,
) {
  final costId = schedule['costId']?.toString();
  return _firstOrNull(costs.where((cost) => cost['id']?.toString() == costId));
}

String _textValue(Object? value, {required String fallback}) {
  final trimmed = value?.toString().trim();
  return trimmed == null || trimmed.isEmpty ? fallback : trimmed;
}

DateTime? _dateTimeOrNull(Object? value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString());
}

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

num _moneyValue(Object? value) {
  return num.tryParse(value?.toString().replaceAll(',', '').trim() ?? '') ?? 0;
}

String _amountString(num value) {
  if (value == value.roundToDouble()) return value.round().toString();
  return value.toStringAsFixed(2);
}
