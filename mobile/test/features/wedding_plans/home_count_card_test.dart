import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/features/wedding_day/models/plan_event.dart';
import 'package:aarast_mobile/features/wedding_plans/models/dashboard_summary.dart';
import 'package:aarast_mobile/features/wedding_plans/widgets/dashboard/aarast_dashboard_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// D164 (Rashad 2026-12-04): the count card's phase tag sits in the stage
// bars' row, the bars taking the rest of it, at every width and text size.
// D166: «أسبوع العرس» is a white card with a border before its week, and
// takes the plan's soft colour once 7 days or fewer are left.

final _wedding = DateTime(2027, 1, 21);

DashboardSummary _summary() => DashboardSummary(
  planId: 'plan-1',
  title: 'عرس محمد',
  status: 'PLANNING',
  progressPercentage: 45,
  weddingDate: _wedding,
  daysRemaining: null,
  city: 'صنعاء',
  totalTasks: 3,
  completedTasks: 1,
  overdueTasks: 0,
  todayTasks: 0,
  guestCount: 25,
  confirmedGuests: 10,
  providerCount: 1,
  quoteRequestsCount: 1,
  unreadNotificationsCount: 0,
  importantItems: const [],
  planProviders: const [],
  importantNotifications: const [],
  permissions: const DashboardPermissionSummary(
    isOwner: true,
    canViewMoney: false,
    canManageTasks: true,
    canManageGuests: true,
    canManageProviders: true,
    canManageMembers: true,
    canManageMoney: false,
    canManagePlan: true,
  ),
);

Future<void> _pump(
  WidgetTester tester, {
  required DateTime now,
  double width = 420,
  double scale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 1600);
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: JourneyProfileScope(
        profile: JourneyProfile.groom,
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: AarastDashboardView(
              summary: _summary(),
              userName: 'محمد',
              bottomPadding: 24,
              now: now,
              events: PlanEventsView.fromJson({
                'weddingPlanId': 'plan-1',
                'canEdit': true,
                'items': const [],
                'suggestions': const [],
              }),
              onOpenWeek: () {},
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
    ),
  );
  await tester.pumpAndSettle();
}

Rect _rect(WidgetTester tester, String key) =>
    tester.getRect(find.byKey(ValueKey(key)));

void main() {
  for (final (width, scale) in [
    (320.0, 1.3),
    (360.0, 1.3),
    (400.0, 1.3),
    (400.0, 1.15),
    (420.0, 1.0),
  ]) {
    testWidgets('D164: the phase tag is in the bars row at $width and $scale', (
      tester,
    ) async {
      await _pump(
        tester,
        now: DateTime.utc(2026, 12, 4, 9),
        width: width,
        scale: scale,
      );
      final tag = _rect(tester, 'aarast-dashboard-moment-tag');
      final first = _rect(tester, 'aarast-dashboard-moment-0');
      final last = _rect(tester, 'aarast-dashboard-moment-4');
      final card = _rect(tester, 'aarast-dashboard-countdown');
      // On the bars' line, at its far end, the bars taking the rest.
      expect((tag.center.dy - first.center.dy).abs(), lessThan(1));
      expect(tag.right, lessThanOrEqualTo(last.left));
      expect(first.right, closeTo(card.right - AarastV3Space.x4, 0.5));
      // Touched in 48 (NEW-875).
      expect(tag.height, greaterThanOrEqualTo(AarastV3Size.touch));
      expect(tester.takeException(), isNull);
    });
  }

  JourneyBox weekCard(WidgetTester tester) => tester.widget<JourneyBox>(
    find.byKey(const ValueKey('aarast-dashboard-week-card')),
  );

  testWidgets('D166: before its week «أسبوع العرس» is white with a border', (
    tester,
  ) async {
    // 48 days: the week opens in 41.
    await _pump(tester, now: DateTime.utc(2026, 12, 4, 9));
    final card = weekCard(tester);
    expect(card.color, AarastV3Color.paper);
    expect(card.borderColor, AarastV3Color.line);
  });

  testWidgets('D166: 8 days before, the week has not opened: still white', (
    tester,
  ) async {
    await _pump(tester, now: DateTime.utc(2027, 1, 13, 9));
    expect(weekCard(tester).color, AarastV3Color.paper);
  });

  testWidgets('D166: in its week «أسبوع العرس» is filled', (tester) async {
    // 7 days left.
    await _pump(tester, now: DateTime.utc(2027, 1, 14, 9));
    final element = tester.element(
      find.byKey(const ValueKey('aarast-dashboard-week-card')),
    );
    final card = weekCard(tester);
    expect(card.color, element.accent.primarySoft);
    expect(card.borderColor, isNull);
  });
}
