import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/features/wedding_plans/models/dashboard_summary.dart';
import 'package:aarast_mobile/features/wedding_plans/screens/wedding_plan_dashboard_screen.dart'
    show afterWeddingFrom;
import 'package:aarast_mobile/features/wedding_plans/widgets/dashboard/aarast_dashboard_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/facts.dart';

// b07: the home once the wedding day has passed.

final _now = DateTime(2027, 2, 1, 9);

Future<int Function()> _pump(
  WidgetTester tester, {
  DateTime? weddingDate,
  DashboardAfterWedding? debt,
  bool showHijri = true,
  bool moneyReadFailed = false,
  DashboardSummary? summary,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(420, 1100);
  addTearDown(tester.view.reset);
  var reviews = 0;
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: AarastDashboardView(
            summary: summary ?? _summary(weddingDate ?? DateTime(2027, 1, 21)),
            userName: 'رشاد',
            bottomPadding: 24,
            now: _now,
            afterWedding: debt,
            showHijri: showHijri,
            moneyReadFailed: moneyReadFailed,
            onRetryMoney: () {},
            onOpenReviews: () => reviews += 1,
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
  return () => reviews;
}

void main() {
  // RA-MO-92 (D59, D102): after the day «باقي عليك» counted every
  // agreement's remainder, the family's share with it.
  test('after the day the debt is the owner\'s, not the family\'s', () {
    // Agreements: 4 million, 2.5 unpaid, of which 1.5 the father pays.
    final debt = afterWeddingFrom(
      ownerOutstanding: '1000000',
      costsTotal: '4000000',
      costsOutstanding: '2500000',
      spent: '1200000',
      loanTotal: '500000',
      loanRepaid: '300000',
      loanOutstanding: '200000',
    );
    expect(debt.left, 1200000);
    expect(debt.loansLeft, 200000);
    expect(debt.paid, 1500000);
    expect(debt.total, 2700000);

    // A server before D102 (no owner figure): every remainder, as before.
    final before = afterWeddingFrom(
      ownerOutstanding: null,
      costsTotal: '4000000',
      costsOutstanding: '2500000',
      spent: null,
      loanTotal: '500000',
      loanRepaid: null,
      loanOutstanding: '200000',
    );
    expect(before.left, 2700000);
  });

  testWidgets('after the day: the debt, the providers to rate, nothing else', (
    tester,
  ) async {
    final reviews = await _pump(
      tester,
      debt: const DashboardAfterWedding(
        left: 1900000,
        paid: 2300000,
        total: 4200000,
      ),
    );

    expect(find.text('ألف مبروك يا رشاد'), findsOneWidget);
    // D173: every amount whole, never «1.9 مليون».
    expect(find.text('1,900,000'), findsOneWidget);
    expect(find.text('ر.ي ما زال عليك'), findsOneWidget);
    expect(find.text('بعد العرس'), findsOneWidget);
    expect(
      find.text('سدّدت 2,300,000\u{00a0}ر.ي من 4,200,000\u{00a0}ر.ي'),
      findsOneWidget,
    );
    expect(
      find.text('سدّدت 2.3\u00a0مليون\u00a0ر.ي من 4.2\u00a0مليون\u00a0ر.ي'),
      findsNothing,
    );
    // No payoff date is planned anywhere, so none is promised.
    expect(find.textContaining('تخلص منها'), findsNothing);
    // The rafd cards and «كتاب عرسك» have nothing behind them.
    expect(find.textContaining('رفد'), findsNothing);
    expect(find.text('كتاب عرسك'), findsNothing);
    // The planning cards are done with.
    expect(
      find.byKey(const ValueKey('aarast-dashboard-money-card')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('aarast-dashboard-tile-tasks')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('aarast-dashboard-sharing')),
      findsNothing,
    );

    await tester.tap(find.text('قيّم'));
    expect(reviews(), 1);
  });

  // After the wedding the debt is the home's figure. A money read that
  // failed showed no hero and no word, so a plan still owing read settled.
  testWidgets('after the day, money that could not be read is said so', (
    tester,
  ) async {
    await _pump(tester, moneyReadFailed: true);

    expect(
      find.byKey(const ValueKey('aarast-dashboard-after-hero')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('aarast-home-money-unread-married')),
      findsOneWidget,
    );
    expect(find.text('أعد المحاولة'), findsOneWidget);
  });

  testWidgets('after the day with nothing owed, the hero congratulates', (
    tester,
  ) async {
    await _pump(
      tester,
      debt: const DashboardAfterWedding(left: 0, paid: 900000, total: 900000),
    );

    expect(
      find.byKey(const ValueKey('aarast-dashboard-after-hero')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('aarast-dashboard-plan-moment')),
      findsOneWidget,
    );
    expect(find.text('قيّم مزوّديك'), findsOneWidget);
    // RA-MO-132: and it says the debt is done, where the home used to be
    // the date strip over an empty page.
    expect(
      find.text('لم يعد عليك شيء من العرس. كل ما اتفقت عليه مدفوع.'),
      findsOneWidget,
    );
  });

  // RA-MO-137: before the wedding a due payment steps aside when the
  // server names a step of its own, because that step is drawn. After the
  // wedding no step is drawn, and the server nearly always names one (a
  // provider of the plan), so the payment still owed was shown nowhere.
  testWidgets('after the day the payment still owed is shown whatever step '
      'the server names', (tester) async {
    await _pump(
      tester,
      debt: const DashboardAfterWedding(
        left: 500000,
        paid: 3700000,
        total: 4200000,
      ),
      summary: _summary(
        DateTime(2027, 1, 21),
        importantItems: const [
          DashboardImportantItem(
            id: 'provider-1',
            type: 'PLAN_PROVIDER',
            title: 'مزود في خطتك',
            subtitle: 'قاعة سبأ',
            icon: 'store',
            tone: 'neutral',
            actionLabel: 'عرض الملف',
            data: {},
          ),
        ],
        nextPayment: DashboardNextPaymentSchedule(
          id: 'schedule-1',
          weddingCostId: 'cost-1',
          title: 'قاعة سبأ',
          amount: '500000',
          status: 'PENDING',
          dueDate: DateTime(2027, 1, 25),
        ),
      ),
    );

    expect(find.textContaining('قاعة سبأ'), findsWidgets);
    // Changed on purpose (Rashad's phone 2026-11-17): the next step's
    // action is heard in its label; the row shows an arrow.
    expect(find.bySemanticsLabel(RegExp('سجّل الدفعة')), findsOneWidget);
    // The server's step is still not a card of this home.
    expect(find.text('مزود في خطتك'), findsNothing);
  });

  testWidgets('nothing was ever agreed: the home claims nothing settled', (
    tester,
  ) async {
    await _pump(
      tester,
      debt: const DashboardAfterWedding(left: 0, paid: 0, total: 0),
    );

    expect(
      find.byKey(const ValueKey('aarast-home-after-settled')),
      findsNothing,
    );
  });

  testWidgets('money not read yet: the home claims nothing settled', (
    tester,
  ) async {
    await _pump(tester);

    expect(
      find.byKey(const ValueKey('aarast-home-after-settled')),
      findsNothing,
    );
  });

  testWidgets('g02 turns the Hijri date off on the home', (tester) async {
    await _pump(tester, weddingDate: DateTime(2027, 3, 1));
    expect(find.text(facts('الاثنين 1 مارس · 22 رمضان')), findsOneWidget);

    await _pump(tester, weddingDate: DateTime(2027, 3, 1), showHijri: false);
    expect(find.text(facts('الاثنين 1 مارس')), findsOneWidget);
  });

  testWidgets('before the day the home stays the planning home', (
    tester,
  ) async {
    await _pump(tester, weddingDate: DateTime(2027, 3, 1));

    expect(find.text('أهلًا رشاد'), findsOneWidget);
    expect(find.text('قيّم مزوّديك'), findsNothing);
    expect(
      find.byKey(const ValueKey('aarast-dashboard-money-card')),
      findsOneWidget,
    );
  });
}

DashboardSummary _summary(
  DateTime weddingDate, {
  List<DashboardImportantItem> importantItems = const [],
  DashboardNextPaymentSchedule? nextPayment,
}) {
  return DashboardSummary(
    planId: 'plan-1',
    title: 'عرس رشاد',
    status: 'PLANNING',
    progressPercentage: 45,
    weddingDate: weddingDate,
    daysRemaining: weddingDate.difference(_now).inDays,
    city: 'صنعاء',
    budgetTotal: '1000000',
    confirmedCostTotal: '250000',
    paidTotal: '100000',
    outstandingTotal: '150000',
    remainingBudget: '750000',
    totalTasks: 3,
    completedTasks: 1,
    overdueTasks: 0,
    todayTasks: 0,
    guestCount: 25,
    venueSecured: true,
    confirmedGuests: 10,
    providerCount: 1,
    quoteRequestsCount: 1,
    participantCount: 4,
    pendingInvites: 2,
    currentUserRole: 'OWNER',
    unreadNotificationsCount: 0,
    importantItems: importantItems,
    nextPaymentScheduleDue: nextPayment,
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
