import 'package:aarast_mobile/app.dart' show planJourneyProfile;
import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/features/account_contexts/models/account_context.dart';
import 'package:aarast_mobile/features/shell/widgets/aarast_plan_chrome.dart';
import 'package:aarast_mobile/features/wedding_plans/models/dashboard_summary.dart';
import 'package:aarast_mobile/features/wedding_plans/widgets/dashboard/aarast_dashboard_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../account_contexts/account_context_test_data.dart';

// The bride's home (bride_profile/out b01, b02): the groom's home in her
// rose, her feminine address and her words (JOURNEY_PROFILE.md), all read
// from the plan's one profile.

DashboardSummary _summary({
  String? budget,
  bool venueSecured = false,
  int guests = 0,
  int confirmed = 0,
  int pending = 0,
  String dataScope = 'ACCOUNT',
  String? persona,
  Map<String, String> costs = const {},
  // D59: whose money paid, beside `moneySummary` as the server sends it.
  Map<String, String> paidBy = const {},
  Map<String, int>? providerItems,
}) {
  return DashboardSummary.fromJson({
    ...paidBy,
    'providerItems': ?providerItems,
    'planId': 'plan-1',
    'title': 'عرس سلمى',
    'city': 'صنعاء',
    'currency': 'YER',
    'status': 'PLANNING',
    'dataScope': dataScope,
    'accountBacked': dataScope != 'LOCAL',
    'persona': persona,
    'weddingDate': '2027-01-21',
    'daysRemaining': 96,
    'progressPercentage': 0,
    'totalTasks': 20,
    'completedTasks': 12,
    'overdueTasks': 0,
    'todayTasks': 0,
    'guestCount': guests,
    'confirmedGuests': confirmed,
    'pendingGuests': pending,
    'providerCount': 0,
    'quoteRequestsCount': 0,
    'unreadNotificationsCount': 0,
    'nextBestActions': const [],
    'venueSecured': venueSecured,
    'moneySummary': {'totalBudget': budget, ...costs},
    'permissions': {
      'isOwner': true,
      'canViewMoney': true,
      'canManageMoney': true,
      'canManageGuests': true,
      'canManageProviders': true,
      'canManagePlan': true,
    },
  });
}

Future<void> _pump(
  WidgetTester tester,
  DashboardSummary summary,
  JourneyProfile profile, {
  DashboardHomeFunding? funding,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(384, 1600);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: JourneyProfileScope(
        profile: profile,
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: AarastDashboardView(
              summary: summary,
              funding: funding,
              userName: 'سلمى',
              bottomPadding: 24,
              now: DateTime(2026, 10, 17, 9),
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

Color? _heroColor(WidgetTester tester) => tester
    .widget<JourneyBox>(
      find.descendant(
        of: find.byKey(const ValueKey('aarast-dashboard-plan-moment')),
        matching: find.byType(JourneyBox),
      ),
    )
    .color;

void main() {
  group('the plan profile comes from the open plan', () {
    AccountContext context(
      AccountContextRole role,
      AccountContextPersona p, {
      String? readerForm,
    }) => AccountContext.fromJson(
      accountContextJson(role: role, persona: p, readerForm: readerForm),
    );

    test('her own plan is the bride\'s; a helped plan keeps its owner\'s '
        'colours and speaks to the reader as who they are (q09, q17)', () {
      expect(
        planJourneyProfile(
          selected: context(
            AccountContextRole.owner,
            AccountContextPersona.bride,
          ),
        ),
        JourneyProfile.bride,
      );
      expect(
        planJourneyProfile(
          selected: context(
            AccountContextRole.owner,
            AccountContextPersona.groom,
          ),
        ),
        JourneyProfile.groom,
      );
      // B5: nothing known of the reader: the bride's plan is the women's
      // wedding, so her rose and the feminine (q17, نورة); a participant
      // reads the owner's money with the owner named (D59).
      final helperReading = planJourneyProfile(
        selected: context(
          AccountContextRole.contributor,
          AccountContextPersona.bride,
        ),
      );
      expect(helperReading.isBride, isTrue);
      expect(helperReading.feminine, isTrue);
      expect(helperReading.readerIsOwner, isFalse);
      expect(
        helperReading.ownerDid(
          'دفعت',
          'دفعتِ',
          groom: 'العريس دفع',
          bride: 'العروسة دفعت',
        ),
        'العروسة دفعت',
      );
      // محمد (a groom's account) helping in سلمى's plan: her rose, his voice,
      // as the server resolved it.
      final groomReading = planJourneyProfile(
        selected: context(
          AccountContextRole.contributor,
          AccountContextPersona.bride,
          readerForm: 'MASCULINE',
        ),
        accountPersona: 'GROOM',
      );
      expect(groomReading.isBride, isTrue);
      expect(groomReading.feminine, isFalse);
      expect(groomReading.say('تساعد', 'تساعدين'), 'تساعد');
      expect(groomReading.plan('القاعة', 'الصالة'), 'الصالة');
      // سلمى (a bride's account) helping in محمد's plan: his teal, her voice
      // (q09 «هذي خطة محمد بألوانها»).
      final brideReading = planJourneyProfile(
        selected: context(
          AccountContextRole.contributor,
          AccountContextPersona.groom,
          readerForm: 'FEMININE',
        ),
        accountPersona: 'BRIDE',
      );
      expect(brideReading.accent, JourneyAccent.groom);
      expect(brideReading.feminine, isTrue);
      // D59: an invited bride with no persona of her own (the review's
      // case): the phone used to read the plan's side and spoke to her as a
      // man; the server's form (her partner role) is the one rule now.
      final invitedBride = planJourneyProfile(
        selected: context(
          AccountContextRole.contributor,
          AccountContextPersona.groom,
          readerForm: 'FEMININE',
        ),
      );
      expect(invitedBride.feminine, isTrue);
      expect(invitedBride.isBride, isFalse);
      // Outside any plan, the account's own voice.
      expect(planJourneyProfile(accountPersona: 'BRIDE').feminine, isTrue);
      expect(planJourneyProfile(accountPersona: 'BRIDE').isBride, isFalse);
    });

    test('a bride\'s plan kept on the phone is hers, before any account', () {
      expect(
        planJourneyProfile(
          summary: _summary(dataScope: 'LOCAL', persona: 'BRIDE'),
        ),
        JourneyProfile.bride,
      );
      // With no plan open the app keeps the groom's look and speaks in the
      // masculine. It is not a groom's plan, though: nobody here pays a
      // mahr, so nothing asks whether the budget holds one (D114).
      final none = planJourneyProfile();
      expect(none.isBride, isFalse);
      expect(none.feminine, isFalse);
      expect(none.accent, JourneyProfile.groom.accent);
      expect(none.paysMahr, isFalse);
      expect(
        planJourneyProfile(
          summary: _summary(dataScope: 'LOCAL', persona: 'GROOM'),
        ),
        JourneyProfile.groom,
      );
    });
  });

  testWidgets('D72: her next step in rose and in her words', (tester) async {
    // D78 (RA-MO-147): the phone words a step itself only for a plan kept
    // on it; an account plan's steps are the server's, in her form.
    await _pump(
      tester,
      _summary(
        budget: '7000000',
        dataScope: 'LOCAL',
        costs: const {'confirmedCost': '900000'},
      ),
      JourneyProfile.bride,
    );

    expect(_heroColor(tester), AarastV3Color.rose);
    // No fixed steps: the one missing basic, spoken to her.
    expect(find.text('أضيفي أول ضيفة'), findsOneWidget);
    // Changed on purpose (Rashad's phone 2026-11-17): the action is heard.
    expect(
      find.bySemanticsLabel(RegExp('اختاري من جهات الاتصال')),
      findsOneWidget,
    );
    expect(find.text('أضف أول ضيف'), findsNothing);
    expect(find.text('ثلاث خطوات وعرسك منظم'), findsNothing);
  });

  testWidgets('b02: her tiles speak of her guests in the feminine', (
    tester,
  ) async {
    await _pump(
      tester,
      _summary(
        budget: '7000000',
        venueSecured: true,
        guests: 124,
        confirmed: 86,
        pending: 20,
      ),
      JourneyProfile.bride,
    );

    expect(_heroColor(tester), AarastV3Color.rose);
    expect(find.text('الضيفات'), findsOneWidget);
    expect(find.text('أكّدن من 124'), findsOneWidget);
    expect(find.text('20 لم يرددن'), findsOneWidget);
  });

  // D205 (NEW-981, Rashad: «الخدمة بند مال يأخذ مزوّدًا فقط»): the tile
  // said «4 محجوز» over an empty arc; it says booked of the items that take
  // a provider, its arc filled as the tasks' and the guests'.
  testWidgets('NEW-981: the providers tile says booked of the services', (
    tester,
  ) async {
    await _pump(
      tester,
      _summary(
        budget: '7000000',
        providerItems: const {'booked': 4, 'total': 7},
      ),
      JourneyProfile.groom,
    );
    final tile = find.byKey(const ValueKey('aarast-dashboard-tile-providers'));
    expect(
      find.descendant(of: tile, matching: find.text('محجوز من 7')),
      findsOneWidget,
    );
    expect(find.descendant(of: tile, matching: find.text('4')), findsOneWidget);
    final arch = tester.widget<CustomPaint>(
      find.descendant(of: tile, matching: find.byType(CustomPaint)).first,
    );
    expect((arch.painter as dynamic).value, closeTo(4 / 7, 1e-9));
  });

  testWidgets('NEW-981: from an older server the tile keeps its count', (
    tester,
  ) async {
    await _pump(tester, _summary(budget: '7000000'), JourneyProfile.groom);
    final tile = find.byKey(const ValueKey('aarast-dashboard-tile-providers'));
    expect(
      find.descendant(of: tile, matching: find.textContaining('من 7')),
      findsNothing,
    );
  });

  testWidgets('the groom keeps his teal and his words', (tester) async {
    await _pump(
      tester,
      _summary(
        budget: '7000000',
        venueSecured: true,
        guests: 124,
        confirmed: 86,
      ),
      JourneyProfile.groom,
    );

    expect(_heroColor(tester), AarastV3Color.primary);
    expect(find.text('الضيوف'), findsOneWidget);
    expect(find.text('أكّدوا من 124'), findsOneWidget);
  });

  Color? barColor(WidgetTester tester, String key) =>
      (tester.widget<Container>(find.byKey(ValueKey(key))).decoration!
              as BoxDecoration)
          .color;

  testWidgets('b01: the countdown is «البداية» with the first moment lit', (
    tester,
  ) async {
    await _pump(tester, _summary(budget: '7000000'), JourneyProfile.bride);

    expect(find.text('البداية'), findsOneWidget);
    expect(find.text('التخطيط'), findsNothing);
    expect(
      barColor(tester, 'aarast-dashboard-moment-0'),
      AarastV3Color.saffron,
    );
    for (var index = 1; index < 5; index++) {
      expect(
        barColor(tester, 'aarast-dashboard-moment-$index'),
        AarastV3Color.onPrimary.withValues(alpha: 0.22),
      );
    }
    // The qamariya window and the frieze are painted on the countdown.
    final painter = tester
        .widgetList<CustomPaint>(
          find.descendant(
            of: find.byKey(const ValueKey('aarast-dashboard-countdown')),
            matching: find.byType(CustomPaint),
          ),
        )
        .map((paint) => paint.painter)
        .whereType<JourneyQamariyaPainter>()
        .single;
    expect(painter.frieze, isTrue);
    expect(painter.centreX, 0.12);
  });

  testWidgets('b02: after the first steps the countdown is «التجهيز»', (
    tester,
  ) async {
    await _pump(
      tester,
      _summary(budget: '7000000', venueSecured: true, guests: 124),
      JourneyProfile.bride,
    );

    expect(find.text('التجهيز'), findsOneWidget);
    expect(
      barColor(tester, 'aarast-dashboard-moment-0'),
      AarastV3Color.onPrimary,
    );
    expect(
      barColor(tester, 'aarast-dashboard-moment-1'),
      AarastV3Color.saffron,
    );
  });

  // RA-MO-53 (D102, D103): her card says what «الملخص» says: what is on
  // her, the money tab's own verdict, in hand and promised.
  testWidgets('b02: her money card says the money tab\'s verdict when short', (
    tester,
  ) async {
    await _pump(
      tester,
      _summary(
        budget: '7000000',
        venueSecured: true,
        guests: 124,
        costs: const {
          'confirmedCost': '4500000',
          'paid': '2600000',
          'outstanding': '1900000',
        },
      ),
      JourneyProfile.bride,
      funding: const DashboardHomeFunding(
        inHand: 1900000,
        pledged: 2200000,
        shortfall: 300000,
        sourcesCount: 3,
        ownerLeft: 600000,
        // D113: the short tag; the day it falls short is the money tab's.
        verdict: (
          ok: false,
          conditional: false,
          words: 'ينقصك 300,000\u{00a0}ر.ي',
        ),
      ),
    );

    // D114: «المتبقي عليكِ», no longer «من العرس».
    expect(find.text('المتبقي عليكِ'), findsOneWidget);
    expect(find.text('ينقصك 300,000\u{00a0}ر.ي'), findsOneWidget);
    expect(find.text('ومع الموعود ناقصك'), findsNothing);
    // V-01, D173: every far-side figure whole, with its currency.
    expect(find.text('معك 1,900,000\u{00a0}ر.ي'), findsOneWidget);
    expect(find.text('موعود 2,200,000\u{00a0}ر.ي'), findsOneWidget);
    expect(find.text('معك 1.9 مليون'), findsNothing);
    expect(find.text('موعود 2.2 مليون'), findsNothing);
    expect(find.textContaining('باقي تدفعين'), findsNothing);
    expect(find.byKey(const ValueKey('dashboard-money-bar')), findsOneWidget);
    // The design's «حطي 100 ألف كل شهر» is not built (b02 row).
    expect(find.textContaining('كل شهر'), findsNothing);
  });

  testWidgets('D59: someone helping in her plan reads her money as hers, '
      'and what her father paid as his', (tester) async {
    await _pump(
      tester,
      _summary(
        budget: '7000000',
        venueSecured: true,
        guests: 124,
        costs: const {
          'confirmedCost': '4500000',
          'paid': '2600000',
          'outstanding': '1900000',
        },
        paidBy: const {'paidByOwner': '1300000', 'paidByOthers': '1300000'},
      ),
      JourneyProfile.of(
        planPersona: 'BRIDE',
        readerFeminine: false,
        readerIsOwner: false,
      ),
    );

    // Changed on purpose (D127, Q-53): the lead is only what is left on her
    // (the money tab's read, the owner's); every agreement left, her
    // father's share in it, no longer stands in as «المتبقي على العروس».
    expect(find.textContaining('المتبقي على العروس'), findsNothing);
    // Changed on purpose (D113, Rashad 2026-11-27): the home's card is one
    // height and keeps one row of two figures, here the budget and what she
    // agreed (this plan's summary names no free part); what she paid and
    // what her father paid for her (D59) are said on the money tab, in the
    // same words (money_budget_words), not on the home.
    expect(find.textContaining('الميزانية'), findsOneWidget);
    expect(find.textContaining('اتفقت العروس على 4,500,000'), findsOneWidget);
    expect(find.textContaining('العروسة دفعت'), findsNothing);
    expect(find.textContaining('دفع عنها'), findsNothing);
    expect(find.textContaining('باقي تدفع'), findsNothing);
    expect(find.textContaining('دفعت 2,600,000'), findsNothing);
  });

  testWidgets('b02: when her money covers it, the card says so in the '
      'money tab\'s words', (tester) async {
    await _pump(
      tester,
      _summary(budget: '7000000', venueSecured: true, guests: 124),
      JourneyProfile.bride,
      funding: const DashboardHomeFunding(
        inHand: 5000000,
        pledged: 0,
        shortfall: null,
        sourcesCount: 2,
        ownerLeft: 600000,
        verdict: (ok: true, conditional: false, words: 'تكفي'),
      ),
    );

    expect(
      find.byKey(const ValueKey('dashboard-money-verdict')),
      findsOneWidget,
    );
    expect(find.text('تكفي'), findsOneWidget);
    expect(find.text('ومع الموعود ناقصك'), findsNothing);
    // Nothing promised: no «موعود» line on the far side.
    expect(find.textContaining(RegExp('^موعود ')), findsNothing);
    // D173: the shared money tool writes every amount whole.
    expect(find.text('معك 5,000,000\u{00a0}ر.ي'), findsOneWidget);
    expect(find.text('معك 5 ملايين'), findsNothing);
  });

  testWidgets('a failed load asks her «أعيدي المحاولة»', (tester) async {
    for (final (profile, words) in [
      (JourneyProfile.bride, 'أعيدي المحاولة'),
      (JourneyProfile.groom, 'أعد المحاولة'),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: JourneyProfileScope(
            profile: profile,
            child: Scaffold(
              body: ListView(
                children: [
                  JourneyListState(
                    phase: JourneyListPhase.error,
                    section: JourneySection.guests,
                    onRetry: () {},
                  ),
                  JourneyListNotice(offline: false, onRetry: () {}),
                ],
              ),
            ),
          ),
        ),
      );
      expect(find.text(words), findsNWidgets(2));
    }
  });

  testWidgets('her tab bar names «الضيفات» and her home tab is rose', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: JourneyProfileScope(
          profile: JourneyProfile.bride,
          child: Scaffold(
            bottomNavigationBar: AarastPlanNavigationBar.plan(
              activeIndex: 0,
              onSelected: (_) {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('الضيفات'), findsOneWidget);
    expect(find.text('الضيوف'), findsNothing);
    final pill = tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.byKey(const ValueKey('الرئيسية-true')),
        matching: find.byKey(const Key('plan-nav-active-pill')),
      ),
    );
    // D187: the chosen tab's icon sits on her soft rose, its name in her
    // rose (4.8:1 on the bar's white).
    expect((pill.decoration! as BoxDecoration).color, AarastV3Color.roseSoft);
    expect(
      tester.widget<Text>(find.text('الرئيسية')).style!.color,
      AarastV3Color.rose,
    );
  });
}
