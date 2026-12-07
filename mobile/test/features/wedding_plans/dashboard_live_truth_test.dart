import 'package:aarast_mobile/core/experience_v3/aarast_v3_foundations.dart';
import 'package:aarast_mobile/core/utils/keep_currency_on_line.dart';
import 'package:aarast_mobile/features/wedding_plans/models/dashboard_summary.dart';
import 'package:aarast_mobile/features/wedding_plans/widgets/dashboard/aarast_dashboard_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../support/app_text_scale.dart';

void main() {
  test('dashboard parses compact live-truth sections and next actions', () {
    final summary = DashboardSummary.fromJson({
      'planId': 'plan-1',
      'title': 'خطة الزفاف',
      'currency': 'YER',
      'status': 'PLANNING',
      'progressPercentage': 40,
      'totalTasks': 10,
      'completedTasks': 4,
      'overdueTasks': 2,
      'todayTasks': 1,
      'guestCount': 50,
      'confirmedGuests': 30,
      'pendingGuests': 15,
      'declinedGuests': 5,
      'providerCount': 1,
      'quoteRequestsCount': 3,
      'pendingQuoteRequests': 1,
      'receivedQuotes': 1,
      'acceptedProviders': 1,
      'nextProviderAction': 'REVIEW_RECEIVED_QUOTES',
      'participantCount': 3,
      'pendingInvites': 2,
      'unreadNotificationsCount': 4,
      'highPriorityNotificationsCount': 2,
      'nextBestActions': [
        {
          'id': 'task-1',
          'type': 'TASK_OVERDUE',
          'title': 'مهمة متأخرة',
          'subtitle': 'اختيار القاعة',
          'icon': 'calendar',
          'tone': 'danger',
          'priority': 'URGENT',
          'actionLabel': 'فتح',
          'routeTarget': '/wedding-plans/plan-1/tasks',
          'entityId': 'task-1',
          'data': {'taskId': 'task-1'},
        },
      ],
      'planProviders': const [],
      'importantNotifications': const [],
      'permissions': {
        'isOwner': true,
        'canViewMoney': true,
        'canManageTasks': true,
        'canManageGuests': true,
        'canManageProviders': true,
        'canManageMembers': true,
        'canManageMoney': true,
        'canManagePlan': true,
      },
    });

    expect(summary.pendingGuests, 15);
    expect(summary.currency, 'YER');
    expect(summary.receivedQuotes, 1);
    expect(summary.acceptedProviders, 1);
    expect(summary.participantCount, 3);
    expect(summary.pendingInvites, 2);
    expect(summary.highPriorityNotificationsCount, 2);
    expect(summary.importantItems, hasLength(1));
    expect(summary.importantItems.first.priority, 'URGENT');
    expect(
      summary.importantItems.first.routeTarget,
      '/wedding-plans/plan-1/tasks',
    );
  });

  testWidgets('smart money card stays truthful and private at 320px', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = appTextScaler(
      1.3,
    ).scale(1);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final summary = DashboardSummary.fromJson({
      'planId': 'plan-1',
      'title': 'خطة',
      'currency': 'YER',
      'status': 'PLANNING',
      'progressPercentage': 0,
      'totalTasks': 0,
      'completedTasks': 0,
      'overdueTasks': 0,
      'todayTasks': 0,
      // A running plan: its first steps are done (b01).
      'guestCount': 40,
      'venueSecured': true,
      'confirmedGuests': 0,
      'providerCount': 0,
      'quoteRequestsCount': 0,
      'unreadNotificationsCount': 0,
      'nextBestActions': const [],
      'moneySummary': {
        'totalBudget': '1000000',
        'confirmedCost': '900000',
        'paid': '400000',
        'outstanding': '500000',
        'remainingBudget': '100000',
      },
      'permissions': {
        'isOwner': true,
        'canViewMoney': true,
        'canManageTasks': true,
        'canManageMoney': true,
        'canManagePlan': true,
      },
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AarastDashboardView(
            summary: summary,
            // The owner's money read before any source of money: what is
            // left on him is known, the money in is not.
            funding: const DashboardHomeFunding(
              inHand: 0,
              pledged: 0,
              shortfall: null,
              sourcesCount: 0,
              ownerLeft: 500000,
            ),
            userName: 'العريس',
            bottomPadding: 24,
            onNotifications: () {},
            onProfile: () {},
            onOpenPlan: () {},
            onOpenMoney: () {},
            onOpenTasks: () {},
            onOpenProviders: () {},
            onOpenGuests: () {},
            onOpenSharing: () {},
            onOpenNextStep: () {},
            onOpenImportantItem: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // b02 before any funding source: what is left to pay leads, what was
    // agreed and paid sit on the far side, the bar splits paid and left.
    // Changed on purpose (Rashad 2026-11-17): the title row names the lead
    // figure, so «المال» over «باقي تدفع» is one row.
    // Changed on purpose (D127, Q-53): one lead figure before and after a
    // source of money, «الملخص»'s «المتبقي عليك»; no «باقي تدفع».
    expect(find.text('المال'), findsNothing);
    expect(find.text('المتبقي عليك'), findsOneWidget);
    expect(find.textContaining('باقي تدفع'), findsNothing);
    // RA-MO-334: one money format in the card: the lead was «500,000 ر.ي»
    // over «اتفقت على 900 ألف»; D173: every figure whole, «500,000 ر.ي»
    // (see dashboard_money_card_figures_test).
    expect(find.text('500,000\u{00a0}ر.ي'), findsOneWidget);
    expect(find.textContaining('ألف'), findsNothing);
    expect(find.text('500\u00a0ألف\u00a0ر.ي'), findsNothing);
    // V-01: the far side writes every figure the one way, with its unit.
    // Changed on purpose (D113, Rashad 2026-11-27): the card is one height
    // and keeps one row of two figures, the budget's first; what was paid
    // is the money tab's.
    expect(find.textContaining('الميزانية'), findsOneWidget);
    expect(find.textContaining('دفعت'), findsNothing);
    expect(find.byKey(const ValueKey('dashboard-money-bar')), findsOneWidget);
    // The budget is not on b02's card.
    expect(find.text('المتاح من الميزانية'), findsNothing);
    expect(
      find.byKey(const ValueKey('dashboard-money-privacy-toggle')),
      findsOneWidget,
    );

    // The card sits under the tiles now (Rashad 2026-11-17): bring it up.
    await tester.ensureVisible(
      find.byKey(const ValueKey('dashboard-money-privacy-toggle')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('dashboard-money-privacy-toggle')),
    );
    await tester.pumpAndSettle();

    // Changed on purpose (EXPERIENCE §4, B12): the one mark «•••••••».
    expect(find.text('•••••••'), findsOneWidget);
    // D113: the one row's figures are hidden with the lead.
    expect(find.text('الميزانية •••••••'), findsOneWidget);
    expect(find.textContaining('دفعت'), findsNothing);
    expect(find.text('500,000\u{00a0}ر.ي'), findsNothing);
    // B12 (review 2026-12-06): the bar hides its share with the figures, a
    // grey track as the summary's hero draws; its split told how much of the
    // budget was used while every figure was hidden.
    final barColors = tester
        .widgetList<ColoredBox>(
          find.descendant(
            of: find.byKey(const ValueKey('dashboard-money-bar')),
            matching: find.byType(ColoredBox),
          ),
        )
        .map((box) => box.color)
        .toList();
    expect(barColors, [AarastV3Color.line]);
    expect(find.text('500\u00a0ألف\u00a0ر.ي'), findsNothing);
    expect(
      tester
          .getSemantics(
            find.byKey(const ValueKey('aarast-dashboard-money-card')),
          )
          .label,
      contains('المبالغ مخفية مؤقتًا'),
    );
  });

  testWidgets('the next step says its amount only while amounts are shown', (
    tester,
  ) async {
    final summary = DashboardSummary.fromJson({
      'planId': 'plan-1',
      'title': 'خطة',
      'currency': 'YER',
      'status': 'PLANNING',
      'progressPercentage': 0,
      'totalTasks': 0,
      'completedTasks': 0,
      'overdueTasks': 0,
      'todayTasks': 0,
      'guestCount': 40,
      'venueSecured': true,
      'confirmedGuests': 0,
      'providerCount': 0,
      'quoteRequestsCount': 0,
      'unreadNotificationsCount': 0,
      'moneySummary': {'totalBudget': '1000000'},
      'nextBestActions': [
        {
          'id': 'schedule-1',
          'type': 'PAYMENT_SCHEDULE_DUE',
          'title': 'القاعة',
          'subtitle': 'موعدها بعد 5 أيام',
          'icon': 'wallet',
          'tone': 'warning',
          'priority': 'HIGH',
          'actionLabel': 'سجّل الدفعة',
          'amount': '500000',
          'routeTarget': '/wedding-plans/plan-1/money',
          'data': <String, dynamic>{},
        },
      ],
      'permissions': {
        'isOwner': true,
        'canViewMoney': true,
        'canManageMoney': true,
      },
    });

    Widget home({required bool hidden}) => MaterialApp(
      home: Scaffold(
        body: AarastDashboardView(
          summary: summary,
          amountsHidden: hidden,
          userName: 'العريس',
          bottomPadding: 24,
          onNotifications: () {},
          onProfile: () {},
          onOpenPlan: () {},
          onOpenMoney: () {},
          onOpenTasks: () {},
          onOpenProviders: () {},
          onOpenGuests: () {},
          onOpenSharing: () {},
          onOpenNextStep: () {},
          onOpenImportantItem: (_) {},
        ),
      ),
    );

    await tester.pumpWidget(home(hidden: false));
    await tester.pumpAndSettle();
    // The amount has its own line under the title, with the reason.
    expect(find.text('القاعة'), findsOneWidget);
    // Whole, as it is written: the figure with its currency kept on its
    // line, then the reason.
    // Rashad 2026-12-06: the amount sits beside the title, the reason
    // alone on its line.
    expect(find.text(keepCurrencyOnLine('500,000 ر.ي')), findsOneWidget);
    expect(find.text('موعدها بعد 5 أيام'), findsOneWidget);
    // Changed on purpose (Rashad's phone 2026-11-17): the next step is the
    // app's list row with an arrow; its action is heard, not drawn.
    expect(find.bySemanticsLabel(RegExp('سجّل الدفعة')), findsOneWidget);

    await tester.pumpWidget(home(hidden: true));
    await tester.pumpAndSettle();
    expect(find.text('القاعة'), findsOneWidget);
    expect(find.textContaining('500,000', findRichText: true), findsNothing);
    expect(find.text('موعدها بعد 5 أيام', findRichText: true), findsOneWidget);
  });

  test('dashboard compact response does not require full entity lists', () {
    final summary = DashboardSummary.fromJson({
      'planId': 'plan-1',
      'title': 'خطة',
      'status': 'PLANNING',
      'progressPercentage': 0,
      'totalTasks': 0,
      'completedTasks': 0,
      'overdueTasks': 0,
      'todayTasks': 0,
      'guestCount': 0,
      'confirmedGuests': 0,
      'providerCount': 0,
      'quoteRequestsCount': 0,
      'unreadNotificationsCount': 0,
      'nextBestActions': const [],
      'permissions': {
        'isOwner': true,
        'canViewMoney': true,
        'canManageTasks': true,
        'canManageMoney': true,
        'canManagePlan': true,
      },
    });

    expect(summary.importantItems, isEmpty);
    expect(summary.planProviders, isEmpty);
    expect(summary.importantNotifications, isEmpty);
  });

  test('dashboard parses the unified money backend contract', () {
    final summary = DashboardSummary.fromJson({
      'dataScope': 'ACCOUNT_BACKED',
      'accountBacked': true,
      'planId': 'plan-1',
      'title': 'Ø®Ø·Ø©',
      'status': 'PLANNING',
      'progressPercentage': 0,
      'moneySummary': {
        'totalBudget': '1000000',
        'confirmedCost': '250000',
        'paid': '100000',
        'outstanding': '150000',
        'remainingBudget': '750000',
        'overBudget': false,
      },
      'taskSummary': {'total': 4, 'completed': 1, 'overdue': 2, 'dueToday': 1},
      'guestSummary': {
        'total': 10,
        'confirmed': 5,
        'pending': 4,
        'declined': 1,
        'incompleteGuestsCount': 3,
      },
      'providerCount': 1,
      'quoteRequestsCount': 2,
      'acceptedProvidersCount': 1,
      'quoteStatusBreakdown': {
        'pending': 1,
        'offered': 1,
        'accepted': 1,
        'rejectedClosed': 0,
      },
      'nextPaymentScheduleDue': {
        'id': 'schedule-1',
        'weddingCostId': 'cost-1',
        'title': 'القاعة',
        'amount': '50000',
        'dueDate': '2026-08-01T00:00:00.000Z',
        'status': 'PENDING',
      },
      'financialWarnings': [
        {
          'type': 'PAYMENT_SCHEDULE_DUE_SOON',
          'severity': 'WARNING',
          'message': 'ØªÙ†Ø¨ÙŠÙ‡ Ù…Ø§Ù„ÙŠ',
          'count': 1,
          'amount': '50000',
        },
      ],
      'participantSummary': {
        'count': 2,
        'pendingInvites': 1,
        'currentUserRole': 'OWNER',
      },
      'notificationSummary': {'unread': 2, 'highPriority': 1},
      'permissions': {
        'isOwner': true,
        'canViewMoney': true,
        'canManageTasks': true,
        'canManageMoney': true,
        'canManagePlan': true,
      },
    });

    expect(summary.dataScope, 'ACCOUNT_BACKED');
    expect(summary.accountBacked, isTrue);
    expect(summary.totalBudgetForDisplay, '1000000');
    expect(summary.totalTasks, 4);
    expect(summary.completedTasks, 1);
    expect(summary.incompleteGuestsCount, 3);
    expect(summary.quoteStatusBreakdown['offered'], 1);
    expect(summary.acceptedProviders, 1);
    expect(summary.confirmedCostForDisplay, '250000');
    expect(summary.paidForDisplay, '100000');
    expect(summary.outstandingForDisplay, '150000');
    expect(summary.nextPaymentScheduleDue?.amount, '50000');
    expect(summary.nextPaymentScheduleDue?.weddingCostId, 'cost-1');
    expect(summary.financialWarnings, hasLength(1));
    expect(summary.participantCount, 2);
    expect(summary.pendingInvites, 1);
    expect(summary.unreadNotificationsCount, 2);
  });
}
