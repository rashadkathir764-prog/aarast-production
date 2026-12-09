import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:aarast_mobile/features/wedding_plans/models/dashboard_summary.dart';
import 'package:aarast_mobile/features/wedding_plans/widgets/dashboard/aarast_dashboard_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// UX-004: the home said an overdue step in the grey of a plain reason
// («دفعة متأخرة منذ 8 أيام»), and «بعدها» the same, while the money tab, the
// tasks tab and the home's own tasks tile say overdue in the danger colour.
// An overdue line is the danger colour on the home too; a line still to come
// keeps the grey.

DashboardSummary _plan() => DashboardSummary.fromJson({
  'planId': 'plan-1',
  'title': 'عرس محمد',
  'currency': 'YER',
  'status': 'PLANNING',
  'daysRemaining': 43,
  'totalTasks': 20,
  'completedTasks': 12,
  'overdueTasks': 1,
  'guestCount': 124,
  'venueSecured': true,
  'confirmedGuests': 86,
  'nextBestActions': [
    {
      'id': 'step-1',
      'type': 'PAYMENT_DUE',
      'title': 'بدلة العريس',
      'subtitle': 'دفعة متأخرة منذ 8 أيام',
      'actionLabel': 'سجّل الدفعة',
      'priority': 'HIGH',
      'dueDate': '2026-12-01T00:00:00.000Z',
    },
    {
      'id': 'step-2',
      'type': 'TASK_OVERDUE',
      'title': 'حدد موعد عقد القران',
      'subtitle': 'متأخرة منذ 7 أيام',
      'actionLabel': 'افتح المهمة',
      'dueDate': '2026-12-02T00:00:00.000Z',
    },
    {
      'id': 'step-3',
      'type': 'PAYMENT_DUE',
      'title': 'قاعة سبأ',
      'subtitle': 'دفعة تستحق بعد 5 أيام',
      'actionLabel': 'افتح الدفعة',
      'dueDate': '2026-12-14T00:00:00.000Z',
    },
  ],
  'permissions': {
    'isOwner': true,
    'canViewMoney': false,
    'canManageTasks': true,
    'canManagePlan': true,
  },
});

Color? _colorOf(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.color;

void main() {
  testWidgets('an overdue line on the home is the danger colour', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: JourneyProfileScope(
          profile: JourneyProfile.groom,
          child: Scaffold(
            body: AarastDashboardView(
              summary: _plan(),
              now: DateTime(2026, 12, 9, 12),
              funding: const DashboardHomeFunding(
                inHand: 0,
                pledged: 0,
                shortfall: null,
                sourcesCount: 0,
                ownerLeft: 0,
              ),
              amountsHidden: false,
              onToggleAmounts: () {},
              userName: 'محمد',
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
      ),
    );
    await tester.pumpAndSettle();

    // The next step, overdue.
    expect(_colorOf(tester, 'دفعة متأخرة منذ 8 أيام'), AarastV3Color.danger);
    // «بعدها»: the overdue one in danger, the one to come in grey.
    expect(_colorOf(tester, 'متأخرة منذ 7 أيام'), AarastV3Color.danger);
    expect(_colorOf(tester, 'دفعة تستحق بعد 5 أيام'), AarastV3Color.textMuted);
    expect(tester.takeException(), isNull);
  });
}
