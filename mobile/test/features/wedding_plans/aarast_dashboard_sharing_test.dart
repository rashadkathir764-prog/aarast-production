import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/features/wedding_day/models/plan_event.dart';
import 'package:aarast_mobile/features/wedding_plans/models/dashboard_summary.dart';
import 'package:aarast_mobile/features/wedding_plans/widgets/dashboard/aarast_dashboard_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/facts.dart';

void main() {
  testWidgets('dashboard shows the real plan team at 320px RTL', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 900);
    addTearDown(tester.view.reset);

    var sharingOpens = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: AarastDashboardView(
              summary: _summary(),
              userName: 'رشاد',
              bottomPadding: 24,
              now: DateTime(2026, 7, 7, 9),
              onNotifications: () {},
              onProfile: () {},
              onOpenPlan: () {},
              onOpenMoney: () {},
              onOpenTasks: () {},
              onOpenProviders: () {},
              onOpenGuests: () {},
              onOpenSharing: () => sharingOpens += 1,
              onOpenNextStep: () {},
              onOpenImportantItem: (_) {},
            ),
          ),
        ),
      ),
    );

    final sharing = find.byKey(const ValueKey('aarast-dashboard-sharing'));
    await tester.ensureVisible(sharing);
    await tester.pumpAndSettle();

    expect(find.text('فريق الخطة'), findsOneWidget);
    // RA-MO-148: the server's count is the members and the owner
    // (`participantMembersCount + 1`); the row counts the people the owner
    // brought in. It used to read «4 مشاركين» for three.
    expect(find.text('3 مشاركين · دعوتان تنتظران الرد'), findsOneWidget);

    await tester.tap(sharing);
    await tester.pump();
    expect(sharingOpens, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an owner alone is not counted as a participant', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 900);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: AarastDashboardView(
              summary: _summary(participantCount: 1, pendingInvites: 0),
              userName: 'رشاد',
              bottomPadding: 24,
              now: DateTime(2026, 7, 7, 9),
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
    await tester.ensureVisible(
      find.byKey(const ValueKey('aarast-dashboard-sharing')),
    );
    await tester.pumpAndSettle();

    expect(find.text('أضف من يساعدك في التجهيز'), findsOneWidget);
    expect(find.text('مشارك واحد'), findsNothing);
  });

  testWidgets(
    'the home keeps the next step, money and the three counts under the hero',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(420, 900);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: AarastDashboardView(
                summary: _summary(),
                userName: 'رشاد',
                bottomPadding: 24,
                now: DateTime(2026, 7, 7, 9),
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

      final hero = find.byKey(const ValueKey('aarast-dashboard-plan-moment'));
      expect(hero, findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget.key is ValueKey<String> &&
              (widget.key! as ValueKey<String>).value.startsWith(
                'aarast-dashboard-next-step-',
              ),
        ),
        findsOneWidget,
      );
      for (final tile in ['tasks', 'guests', 'providers']) {
        final found = find.byKey(ValueKey('aarast-dashboard-tile-$tile'));
        expect(found, findsOneWidget);
        expect(
          tester.getTopLeft(found).dy,
          greaterThan(tester.getBottomLeft(hero).dy),
        );
      }
      expect(
        find.byKey(const ValueKey('aarast-dashboard-money-card')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Q-20: on the wedding day a payment and tasks due today show, '
      'one line each, and open', (tester) async {
    final day = DateTime(2026, 7, 7);
    final taps = await _pumpWeddingDays(
      tester,
      now: DateTime(2026, 7, 7, 13),
      summary: _summary(
        weddingDate: day,
        todayTasks: 2,
        nextPayment: DashboardNextPaymentSchedule(
          id: 's1',
          weddingCostId: 'c1',
          title: 'قاعة سبأ',
          amount: '500000',
          status: 'PENDING',
          dueDate: day,
        ),
      ),
    );

    expect(find.byKey(const ValueKey('aarast-home-today')), findsOneWidget);
    expect(find.text('دفعة اليوم'), findsOneWidget);
    expect(find.textContaining(facts('قاعة سبأ')), findsOneWidget);
    expect(find.text('مهام اليوم'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('aarast-home-today-payment')));
    await tester.tap(find.byKey(const ValueKey('aarast-home-today-tasks')));
    expect(taps.payments(), 1);
    expect(taps.tasks(), 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Q-20: nothing due today, no line; a payment of another day '
      'is not today\'s', (tester) async {
    final day = DateTime(2026, 7, 7);
    await _pumpWeddingDays(
      tester,
      now: DateTime(2026, 7, 7, 13),
      summary: _summary(
        weddingDate: day,
        nextPayment: DashboardNextPaymentSchedule(
          id: 's1',
          weddingCostId: 'c1',
          title: 'قاعة سبأ',
          amount: '500000',
          status: 'PENDING',
          dueDate: DateTime(2026, 7, 20),
        ),
      ),
    );

    expect(find.byKey(const ValueKey('aarast-home-today')), findsNothing);
  });

  // RA-MO-326: the last week hid the money. Only a payment whose day is
  // today showed, so a payment already late, or one a day or two ahead with
  // the wedding after it, was nowhere on the home (the next step was an item
  // «قارن العروض» and the day's line asked for today's date).
  testWidgets('RA-MO-326: on the wedding day a late payment shows, said late', (
    tester,
  ) async {
    final day = DateTime(2026, 7, 7);
    final taps = await _pumpWeddingDays(
      tester,
      now: DateTime(2026, 7, 7, 13),
      summary: _summary(
        weddingDate: day,
        nextPayment: DashboardNextPaymentSchedule(
          id: 's1',
          weddingCostId: 'c1',
          title: 'قاعة سبأ',
          amount: '1250000',
          status: 'PENDING',
          dueDate: DateTime(2026, 7, 4),
        ),
      ),
    );

    expect(find.byKey(const ValueKey('aarast-home-today')), findsOneWidget);
    expect(find.text('دفعة متأخرة منذ 3 أيام'), findsOneWidget); // D204
    expect(find.text('دفعة اليوم'), findsNothing);
    // One payment, written whole (RA-MO-334), and it opens its recording.
    expect(find.textContaining('1,250,000'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('aarast-home-today-payment')));
    expect(taps.payments(), 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('RA-MO-326: in the week a payment due before the wedding shows, '
      'and opens its recording', (tester) async {
    final taps = await _pumpWeddingDays(
      tester,
      now: DateTime(2026, 7, 4, 10),
      summary: _summary(
        weddingDate: DateTime(2026, 7, 7),
        nextPayment: DashboardNextPaymentSchedule(
          id: 's1',
          weddingCostId: 'c1',
          title: 'قاعة سبأ',
          amount: '500000',
          status: 'PENDING',
          dueDate: DateTime(2026, 7, 6),
        ),
      ),
    );

    expect(find.text('دفعة بعد يومين'), findsOneWidget);
    expect(find.textContaining(facts('قاعة سبأ')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('aarast-home-today-payment')));
    expect(taps.payments(), 1);
  });

  // D134: the home no longer turns into the week, so in the week it still
  // names the due payment as its next step, once, with its money card.
  testWidgets('D134: in the week the home names the due payment as its next '
      'step, once', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 1600);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: AarastDashboardView(
              summary: _summary(
                weddingDate: DateTime(2026, 7, 7),
                nextPayment: DashboardNextPaymentSchedule(
                  id: 's1',
                  weddingCostId: 'c1',
                  title: 'قاعة سبأ',
                  amount: '500000',
                  status: 'PENDING',
                  dueDate: DateTime(2026, 7, 6),
                ),
              ),
              userName: 'رشاد',
              bottomPadding: 24,
              now: DateTime(2026, 7, 4, 10),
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

    expect(find.byKey(const ValueKey('aarast-home-today')), findsNothing);
    expect(find.textContaining('قاعة سبأ'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('aarast-dashboard-money-card')),
      findsOneWidget,
    );
  });

  testWidgets('on the wedding day «أسبوع العرس» is the day\'s programme '
      '(b05, D65), and the home greets', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 1400);
    addTearDown(tester.view.reset);
    var opens = 0;
    final events = PlanEventsView(
      weddingPlanId: 'plan-1',
      canEdit: true,
      suggestions: const [],
      items: [
        PlanEvent(
          id: 'lunch',
          type: PlanEventType.lunch,
          date: DateTime(2026, 7, 7),
          slot: PlanEventSlot.dhuhr,
          placeLabel: 'بيت الوالد',
        ),
        PlanEvent(
          id: 'wedding',
          type: PlanEventType.wedding,
          date: DateTime(2026, 7, 7),
          slot: PlanEventSlot.afterAsr,
          placeLabel: 'قاعة سبأ',
        ),
        PlanEvent(
          id: 'samra',
          type: PlanEventType.samra,
          date: DateTime(2026, 7, 5),
          slot: PlanEventSlot.afterIsha,
        ),
      ],
    );

    // The home on the day: its own layout, and the day's greeting.
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: AarastDashboardView(
              summary: _summary(weddingDate: DateTime(2026, 7, 7)),
              userName: 'رشاد',
              bottomPadding: 24,
              now: DateTime(2026, 7, 7, 13),
              events: events,
              onOpenEvents: () {},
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
    );
    expect(find.text('مبروك يا عريس'), findsOneWidget);
    expect(find.text('برنامج اليوم'), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('aarast-dashboard-week-card')),
        matching: find.text('اليوم'),
      ),
      findsOneWidget,
    );

    // «أسبوع العرس» on the day.
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: SingleChildScrollView(
              child: WeddingWeekView(
                weddingDate: DateTime(2026, 7, 7),
                summary: _summary(weddingDate: DateTime(2026, 7, 7)),
                now: DateTime(2026, 7, 7, 13),
                events: events,
                onOpenEvents: () => opens += 1,
                onOpenPlan: () {},
                onOpenTasks: () {},
              ),
            ),
          ),
        ),
      ),
    );

    expect(
      find.byKey(const ValueKey('aarast-dashboard-day-hero')),
      findsOneWidget,
    );
    expect(find.text('برنامج اليوم'), findsOneWidget);
    // Only the day's events, by their time; the lunch has started.
    expect(find.text('الغداء'), findsOneWidget);
    expect(find.text('الزفاف'), findsOneWidget);
    expect(find.text('السمرة'), findsNothing);
    expect(find.text('الآن'), findsOneWidget);
    await tester.tap(find.text('تعديل'));
    expect(opens, 1);
    expect(tester.takeException(), isNull);
  });
}

// D112 (Q-20), the owner's word: in the wedding's week and on its day, a
// payment or a task whose day is today shows in one line each. D134: on
// «أسبوع العرس», the week's own page; the home keeps its money and tasks.
Future<({int Function() payments, int Function() tasks})> _pumpWeddingDays(
  WidgetTester tester, {
  required DateTime now,
  required DashboardSummary summary,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 1600);
  addTearDown(tester.view.reset);
  var payments = 0;
  var tasks = 0;
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: SingleChildScrollView(
            child: WeddingWeekView(
              weddingDate: summary.weddingDate!,
              events: const PlanEventsView(
                weddingPlanId: 'plan-1',
                canEdit: true,
                suggestions: [],
                items: [],
              ),
              summary: summary,
              now: now,
              onOpenPlan: () {},
              onOpenTasks: () => tasks += 1,
              onOpenPayment: (_) => payments += 1,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (payments: () => payments, tasks: () => tasks);
}

DashboardSummary _summary({
  DateTime? weddingDate,
  int participantCount = 4,
  int pendingInvites = 2,
  int todayTasks = 0,
  DashboardNextPaymentSchedule? nextPayment,
  List<DashboardImportantItem> importantItems = const [],
}) {
  return DashboardSummary(
    planId: 'plan-1',
    title: 'خطة الزفاف',
    status: 'PLANNING',
    progressPercentage: 45,
    weddingDate: weddingDate ?? DateTime(2026, 12, 20),
    daysRemaining: 166,
    city: 'صنعاء',
    budgetTotal: '1000000',
    confirmedCostTotal: '250000',
    paidTotal: '100000',
    outstandingTotal: '150000',
    remainingBudget: '750000',
    totalTasks: 3,
    completedTasks: 1,
    overdueTasks: 0,
    todayTasks: todayTasks,
    nextPaymentScheduleDue: nextPayment,
    guestCount: 25,
    // A running plan: its first steps are done (b01).
    venueSecured: true,
    confirmedGuests: 10,
    providerCount: 1,
    quoteRequestsCount: 1,
    participantCount: participantCount,
    pendingInvites: pendingInvites,
    currentUserRole: 'OWNER',
    unreadNotificationsCount: 0,
    importantItems: importantItems,
    planProviders: const [],
    importantNotifications: const [],
    permissions: const DashboardPermissionSummary(
      isOwner: true,
      canViewMoney: true,
      canManageTasks: true,
      canManageGuests: true,
      canManageProviders: true,
      canManageMembers: true,
      canManageMoney: true,
      canManagePlan: true,
      role: 'OWNER',
    ),
  );
}
