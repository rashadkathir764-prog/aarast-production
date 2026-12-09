import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/routing/app_router.dart';
import 'package:aarast_mobile/features/finance/data/finance_api.dart';
import 'package:aarast_mobile/features/finance/finance_api.dart' show mahrWords;
import 'package:aarast_mobile/features/finance/data/funding_api.dart';
import 'package:aarast_mobile/features/finance/models/budget_category.dart';
import 'package:aarast_mobile/features/finance/models/funding_source.dart';
import 'package:aarast_mobile/features/finance/models/money_payer_words.dart'
    show payerAvatarLetter, payerPaidLine, restOnWhom;
import 'package:aarast_mobile/features/finance/models/money_summary.dart';
import 'package:aarast_mobile/features/finance/models/wedding_cost.dart';
import 'package:aarast_mobile/features/finance/providers/finance_provider.dart';
import 'package:aarast_mobile/features/finance/providers/funding_provider.dart';
import 'package:aarast_mobile/features/finance/screens/money_overview_screen.dart';
import 'package:aarast_mobile/features/finance/screens/payer_payments_screen.dart';
import 'package:aarast_mobile/features/onboarding/onboarding_api.dart'
    show GuestOnboardingStorage;
import 'package:aarast_mobile/features/wedding_plans/screens/mahr_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/facts.dart';

// B5, the mahr (a06, C1): the groom's agreement with the bride's family and
// the bride's mahr coming in, beside the wedding (c01), in its own section
// (c02) and, for her, among her money in (c05); then a06 for a saved plan
// and w20 «مين دفع ايش» (G14). Every number is the server's.

const _groomMahr = MoneyMahrSummary(
  side: MahrSide.pays,
  total: '3000000',
  settled: '2000000',
  remaining: '1000000',
);

final _brideMahr = MoneyMahrSummary(
  side: MahrSide.receives,
  total: '3000000',
  settled: '2000000',
  remaining: '1000000',
  nextDueAt: DateTime(2026, 11, 15),
);

/// All the summary's hero says, as one line.
String _heroSaid(WidgetTester tester) => [
  for (final text in tester.widgetList<RichText>(
    find.descendant(
      of: find.byKey(const ValueKey('money-summary-hero')),
      matching: find.byType(RichText),
    ),
  ))
    text.text.toPlainText(),
].join(' ');

Future<_Api> _pumpMoney(
  WidgetTester tester, {
  required JourneyProfile profile,
  required String persona,
  MoneyMahrSummary? mahr,
  List<FundingSource> sources = const [],
}) async {
  tester.view.physicalSize = const Size(390, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final api = _Api(mahr: mahr, groomItem: mahr?.side == MahrSide.pays);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<FinanceProvider>(
          create: (_) => FinanceProvider(api),
        ),
        ChangeNotifierProvider<FundingProvider>(
          create: (_) => FundingProvider(_FundingApi(sources)),
        ),
      ],
      child: MaterialApp(
        home: JourneyProfileScope(
          profile: profile,
          child: MoneyOverviewScreen(
            weddingPlanId: 'plan-1',
            personaCode: persona,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return api;
}

void main() {
  test('mahrWords says amounts the one way (D173: whole)', () {
    expect(mahrWords(1000000), '1,000,000');
    expect(mahrWords(2000000), '2,000,000');
    expect(mahrWords(3000000), '3,000,000');
    expect(mahrWords(15000000), '15,000,000');
    expect(mahrWords(1500000), '1,500,000');
    expect(mahrWords(1250000), '1,250,000');
  });

  group('c01 the mahr beside the wedding', () {
    // D102 (Rashad, 2026-11-09): what is on the owner leads, the groom's
    // mahr inside it as its own part (D79); the whole wedding's cost, the
    // mahr with it, is its own row; no mahr card.
    testWidgets('the groom: the mahr is part of what is on him', (
      tester,
    ) async {
      await _pumpMoney(
        tester,
        profile: JourneyProfile.groom,
        persona: 'GROOM',
        mahr: _groomMahr,
      );

      expect(find.byKey(const ValueKey('money-mahr-card')), findsNothing);
      // D114: his share holds the mahr, never called the wedding's. Changed
      // on purpose (D184 (5)): the hero's title is «عليك حتى العرس», and
      // its parts («كله للمهر») are not in the approved card (D176).
      expect(find.text('عليك حتى العرس'), findsOneWidget);
      expect(find.text(facts('كله للمهر')), findsNothing);
      // The prep budget, never with the mahr (D170), in the hero.
      expect(_heroSaid(tester), contains('الميزانية 7,000,000'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('the bride: her mahr comes in, and the hall is her father\'s', (
      tester,
    ) async {
      await _pumpMoney(
        tester,
        profile: JourneyProfile.bride,
        persona: 'BRIDE',
        mahr: _brideMahr,
      );

      expect(find.byKey(const ValueKey('money-mahr-card')), findsNothing);
      expect(find.text('عليكِ حتى العرس'), findsOneWidget);
      // Her mahr is money coming in: not a part of what is on her.
      expect(find.textContaining('للمهر'), findsNothing);
      // D59: what is left on the hall is her father's, said as his: the
      // summary's «على غيركِ» line (EXPERIENCE §3.1).
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('money-line-others')),
          matching: find.textContaining('الوالد'),
        ),
        findsOneWidget,
      );
      expect(find.text('الاتفاق مع أهل العروس'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('D59: the groom reads what is on him apart from his father', (
      tester,
    ) async {
      await _pumpMoney(
        tester,
        profile: JourneyProfile.groom,
        persona: 'GROOM',
        mahr: _groomMahr,
      );

      // On him: the mahr's 1 million, not the father's 1.2 on the hall,
      // whole (D173), with its unit (D176's compact hero).
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('money-hero-figure')))
            .data,
        '1,000,000\u{00a0}ر.ي',
      );
      // Changed on purpose (EXPERIENCE §3.1): «المتبقي على الاتفاقات كلها»
      // (2,200,000) is gone; what is on the father is its own line.
      expect(find.textContaining('2,200,000\u{00a0}ر.ي'), findsNothing);
      final others = find.byKey(const ValueKey('money-line-others'));
      // NEW-983: who on one line, the next payment of theirs on another.
      expect(
        find.descendant(of: others, matching: find.text('الوالد')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: others,
          matching: find.textContaining('1,200,000'),
        ),
        findsOneWidget,
      );
      // His mahr is recorded: no way to record it again.
      expect(find.byKey(const ValueKey('money-record-mahr')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('D59: someone helping in his plan reads the groom named, never '
        'as if they owed it', (tester) async {
      await _pumpMoney(
        tester,
        profile: JourneyProfile.of(
          planPersona: 'GROOM',
          readerFeminine: true,
          readerIsOwner: false,
        ),
        persona: 'GROOM',
        mahr: _groomMahr,
      );

      // D114: the groom's, the mahr with it: not «العرس». Changed on
      // purpose (EXPERIENCE §3.1 roles): «على العريس حتى العرس» leads.
      expect(find.text('على العريس حتى العرس'), findsOneWidget);
      // The groom is named by the hero's own title (D176), in a line of
      // its own, not a « · » line.
      expect(find.textContaining('على العريس'), findsWidgets);
      expect(find.textContaining('على الوالد'), findsWidgets);
      expect(find.text('المتبقي عليكِ'), findsNothing);
      expect(find.textContaining('دفعتِ'), findsNothing);
      // Only the owner records the mahr.
      expect(find.byKey(const ValueKey('money-record-mahr')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('D59: a groom\'s or a bride\'s plan without its mahr always '
        'has the way back to record it, in c01 and c02', (tester) async {
      await _pumpMoney(tester, profile: JourneyProfile.bride, persona: 'BRIDE');

      expect(find.byKey(const ValueKey('money-record-mahr')), findsOneWidget);
      expect(find.text('سجّلي المهر'), findsOneWidget);
      await tester.tap(find.text('البنود'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('money-record-mahr')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('D59: a helper\'s plan has no mahr to record', (tester) async {
      await _pumpMoney(
        tester,
        profile: JourneyProfile.groom,
        persona: 'HELPER',
      );

      expect(find.byKey(const ValueKey('money-record-mahr')), findsNothing);
    });

    // D79, D105: the whole wedding's cost has the groom's mahr in it.
    // Changed on purpose (Rashad 2026-11-17): with no estimate the cost is
    // what was agreed, said once by the budget box in «الصورة كاملة»; the
    // «التكلفة المتوقعة» row comes only with estimates.
    testWidgets('D79: the groom\'s whole cost has the mahr in it', (
      tester,
    ) async {
      await _pumpMoney(
        tester,
        profile: JourneyProfile.groom,
        persona: 'GROOM',
        mahr: _groomMahr,
      );

      // Changed on purpose (D170, D176): the summary's hero holds the prep
      // budget and its items, never the mahr; the marriage's whole cost
      // (5,400,000) is not a summary figure any more, and the mahr is its own
      // row in «البنود».
      expect(find.textContaining('5,400,000'), findsNothing);
      expect(_heroSaid(tester), contains('متاح منها 4,600,000'));
      expect(find.textContaining('للمهر'), findsNothing);
    });

    testWidgets(
      'D79: someone helping reads the groom\'s whole cost with the mahr',
      (tester) async {
        await _pumpMoney(
          tester,
          profile: JourneyProfile.of(
            planPersona: 'GROOM',
            readerFeminine: true,
            readerIsOwner: false,
          ),
          persona: 'GROOM',
          mahr: _groomMahr,
        );

        // Changed on purpose (D170, D176): as for the groom himself.
        expect(find.textContaining('5,400,000'), findsNothing);
        expect(_heroSaid(tester), contains('متاح منها 4,600,000'));
        expect(find.textContaining('على العريس'), findsWidgets);
      },
    );

    testWidgets('D79: the groom before his mahr: no mahr in what is on him', (
      tester,
    ) async {
      await _pumpMoney(tester, profile: JourneyProfile.groom, persona: 'GROOM');
      // Changed on purpose (D176): the hero's free part, 7,000,000 less the
      // 2,400,000 agreed on the items.
      expect(_heroSaid(tester), contains('متاح منها 4,600,000'));
      expect(find.textContaining('للمهر'), findsNothing);
    });

    testWidgets('D79: the bride\'s mahr comes in, so it is not in her cost', (
      tester,
    ) async {
      await _pumpMoney(
        tester,
        profile: JourneyProfile.bride,
        persona: 'BRIDE',
        mahr: _brideMahr,
      );
      // Changed on purpose (D176): her mahr is not in the prep cost.
      expect(_heroSaid(tester), contains('متاح منها 4,600,000'));
      expect(find.textContaining('للمهر'), findsNothing);
    });

    testWidgets('no mahr from the server, no mahr cards', (tester) async {
      await _pumpMoney(tester, profile: JourneyProfile.groom, persona: 'GROOM');

      expect(
        find.byKey(const ValueKey('money-mahr-and-wedding')),
        findsNothing,
      );
      expect(find.text('فين تروح الفلوس'), findsNothing);
    });
  });

  group('c02 the mahr is its own section, outside the budget', () {
    testWidgets('the groom: his agreement, what he handed over, the rest\'s '
        'day', (tester) async {
      await _pumpMoney(
        tester,
        profile: JourneyProfile.groom,
        persona: 'GROOM',
        mahr: _groomMahr,
      );
      await tester.tap(find.text('البنود'));
      await tester.pumpAndSettle();

      final section = find.byKey(const ValueKey('money-mahr-section'));
      expect(section, findsOneWidget);
      expect(find.text('الاتفاق مع أهل العروس'), findsOneWidget);
      expect(
        find.descendant(of: section, matching: find.text('المهر')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: section, matching: find.textContaining('سلّمت ')),
        findsOneWidget,
      );
      // The rest is due on its schedule's day, from the plan's schedules.
      expect(
        find.descendant(
          of: section,
          matching: find.textContaining('المتبقي 15 نوفمبر'),
        ),
        findsOneWidget,
      );
      expect(find.text('خارج الميزانية'), findsOneWidget);
      // The mahr item is not one of the wedding's rows, which come first.
      expect(
        find.descendant(of: section, matching: find.text('القاعة')),
        findsNothing,
      );
      expect(find.text('القاعة'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('القاعة')).dy,
        lessThan(tester.getTopLeft(section).dy),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('the bride: the mahr reaching her from the groom', (
      tester,
    ) async {
      await _pumpMoney(
        tester,
        profile: JourneyProfile.bride,
        persona: 'BRIDE',
        mahr: _brideMahr,
      );
      await tester.tap(find.text('البنود'));
      await tester.pumpAndSettle();

      expect(find.text('المهر يصلك من العريس'), findsOneWidget);
      final row = find.byKey(const ValueKey('money-item-mahr-received'));
      expect(row, findsOneWidget);
      expect(
        find.descendant(of: row, matching: find.textContaining('وصلك ')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: row,
          matching: find.textContaining('المتبقي 15 نوفمبر'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('c05: her mahr is among her money in, the rest with its day', (
    tester,
  ) async {
    await _pumpMoney(
      tester,
      profile: JourneyProfile.bride,
      persona: 'BRIDE',
      mahr: _brideMahr,
      sources: [
        _source('mahr-in', 'المهر من العريس', '2000000', received: true),
        _source(
          'mahr-rest',
          'باقي المهر',
          '1000000',
          received: false,
          expectedAt: '2026-11-15',
        ),
      ],
    );
    await tester.tap(find.text('من أين'));
    await tester.pumpAndSettle();

    expect(find.text('المهر من العريس'), findsOneWidget);
    expect(find.text('باقي المهر'), findsOneWidget);
    // Promised, with its day.
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('money-source-mahr-rest')),
        matching: find.textContaining('15 نوفمبر'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('D59 D104 c05: «معك» and how, what came first with the mahr '
      'leading it, then what is promised, a late one said late', (
    tester,
  ) async {
    FundingSource source(
      String id,
      String kind,
      String name, {
      required bool received,
      bool overdue = false,
    }) => FundingSource.fromJson({
      'id': id,
      'weddingPlanId': 'plan-1',
      'kind': kind,
      'sourceName': name,
      'amount': '1000000',
      'status': received ? 'RECEIVED' : 'PLEDGED',
      'isOverdue': overdue,
    });
    await _pumpMoney(
      tester,
      profile: JourneyProfile.bride,
      persona: 'BRIDE',
      mahr: _brideMahr,
      // In the order recorded: the mahr came last.
      sources: [
        source('savings', 'SAVINGS', 'مدخراتي', received: true),
        source(
          'friend',
          'OTHER',
          'صاحبتي عبلة',
          received: false,
          overdue: true,
        ),
        source('mahr-in', 'MAHR', 'المهر من العريس', received: true),
        source('mahr-rest', 'MAHR', 'باقي المهر', received: false),
      ],
    );
    await tester.tap(find.text('من أين'));
    await tester.pumpAndSettle();

    // Her voice: what she spent of what reached her.
    // Changed on purpose (EXPERIENCE §3.4, MODEL R1): «وصلكِ − دفعتِ أنتِ».
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('money-cash-how'))).data,
      contains('دفعتِ أنتِ 1,200,000\u{00a0}ر.ي'),
    );
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('money-cash-figure'))).data,
      contains('800,000'),
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
    await tester.pumpAndSettle();
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('المهر من العريس'), lessThan(top('مدخراتي')));
    expect(top('مدخراتي'), lessThan(top('صاحبتي عبلة')));
    expect(top('صاحبتي عبلة'), lessThan(top('باقي المهر')));
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('money-source-friend')),
        matching: find.text('تأخر عن موعده'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  group('a06 for a saved plan', () {
    testWidgets('the groom records what he handed over and the rest\'s day', (
      tester,
    ) async {
      final api = await _pumpMahr(tester, JourneyProfile.groom);

      expect(find.text('هل اتفقتم على المهر؟'), findsOneWidget);
      expect(find.textContaining('ما تسلّمه لأهل العروس'), findsOneWidget);
      expect(find.text('سلّمت منه'), findsOneWidget);

      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('mahr-total')),
          matching: find.byType(EditableText),
        ),
        '3000000',
      );
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('mahr-settled')),
          matching: find.byType(EditableText),
        ),
        '2000000',
      );
      await tester.pumpAndSettle();
      // D75: the amount in words and the rest share one row.
      expect(find.text('المتبقي 1,000,000'), findsOneWidget);
      expect(find.text('موعد تسليم المتبقي'), findsOneWidget);

      await tester.tap(find.text('حفظ المهر'));
      await tester.pumpAndSettle();

      expect(api.recorded, [(total: '3000000', settled: '2000000')]);
      expect(api.deferredSent.single.amount, isNull);
      expect(find.text('الرئيسية'), findsOneWidget);
    });

    Future<void> type(WidgetTester tester, String key, String value) async {
      final field = find.byKey(ValueKey(key));
      await tester.ensureVisible(field);
      await tester.enterText(
        find.descendant(of: field, matching: find.byType(EditableText)),
        value,
      );
      await tester.pumpAndSettle();
    }

    // BUILD_PLAN B5 (D171, D174-2): «منه مؤخّر» with no day.
    testWidgets('mahr form saves the deferred part', (tester) async {
      final api = await _pumpMahr(tester, JourneyProfile.groom);
      await type(tester, 'mahr-total', '2500000');
      await type(tester, 'mahr-settled', '1100000');
      await type(tester, 'mahr-deferred', '1000000');
      // The rest of the advance, the deferred part apart.
      expect(find.text('باقي المقدّم 400,000'), findsOneWidget);
      expect(find.text('موعد تسليم باقي المقدّم'), findsOneWidget);
      expect(find.text('موعد المؤخّر'), findsOneWidget);
      expect(find.text('بلا موعد، أو اختر اليوم'), findsOneWidget);

      await tester.tap(find.text('حفظ المهر'));
      await tester.pumpAndSettle();
      expect(api.recorded, [(total: '2500000', settled: '1100000')]);
      expect(api.deferredSent.single.amount, '1000000');
      expect(api.deferredSent.single.dueDate, isNull);
    });

    testWidgets('a deferred part over what is left is refused before sending', (
      tester,
    ) async {
      final api = await _pumpMahr(tester, JourneyProfile.groom);
      await type(tester, 'mahr-total', '2500000');
      await type(tester, 'mahr-settled', '1100000');
      await type(tester, 'mahr-deferred', '2000000');
      await tester.tap(find.text('حفظ المهر'));
      await tester.pumpAndSettle();
      expect(find.text('أكثر من الباقي من المهر'), findsOneWidget);
      expect(api.recorded, isEmpty);
    });

    // B5 (D85): without a connection the mahr waits on the phone, said so.
    testWidgets('mahr saves offline', (tester) async {
      final api = _Api()..keptOnPhone = true;
      await _pumpMahr(tester, JourneyProfile.groom, withApi: api);
      await type(tester, 'mahr-total', '2500000');
      await tester.tap(find.text('حفظ المهر'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.text('حُفظ على الجوال، ويُرسل حين يعود الاتصال.'),
        findsOneWidget,
      );
      await tester.pumpAndSettle(const Duration(seconds: 5));
      expect(api.recorded, [(total: '2500000', settled: '0')]);
      expect(find.text('الرئيسية'), findsOneWidget);
    });

    testWidgets('mahr form at 320 / 1.3', (tester) async {
      await _pumpMahr(tester, JourneyProfile.bride, width: 320, textScale: 1.3);
      await type(tester, 'mahr-total', '2500000');
      await type(tester, 'mahr-settled', '1100000');
      await type(tester, 'mahr-deferred', '1000000');
      expect(find.text('موعد استلام باقي المقدّم'), findsOneWidget);
      expect(find.text('بلا موعد، أو اختاري اليوم'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    // RA-MO-334: the field's suffix says «ر.ي» and the words under it said
    // «ريال»; every other amount field spells the currency as its suffix.
    testWidgets('the amount in words ends with the field\'s own currency', (
      tester,
    ) async {
      await _pumpMahr(tester, JourneyProfile.groom);

      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('mahr-total')),
          matching: find.byType(EditableText),
        ),
        '3000000',
      );
      await tester.pumpAndSettle();

      expect(find.text('ثلاثة ملايين ر.ي'), findsOneWidget);
      expect(find.textContaining('ريال'), findsNothing);
    });

    // D112 (Q-27): a mahr typed while the plan's own «المهر» item holds an
    // agreement was dropped without a word, the form closing as if saved.
    testWidgets('a mahr the plan did not record is said so, and the money is '
        'read again', (tester) async {
      final api = _KeptItemApi();
      await _pumpMahr(tester, JourneyProfile.groom, withApi: api);

      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('mahr-total')),
          matching: find.byType(EditableText),
        ),
        '3500000',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('حفظ المهر'));
      await tester.pumpAndSettle();

      // The form stays, with the server's reason.
      expect(find.text('حفظ المهر'), findsOneWidget);
      expect(find.textContaining('ما انسجّل المبلغ المكتوب'), findsOneWidget);
      expect(find.text('الرئيسية'), findsNothing);
      // The item became the mahr on the server: the phone reads it.
      expect(api.readsAtRefusal, isNotNull);
      expect(api.summaryReads, greaterThan(api.readsAtRefusal!));
    });

    testWidgets('no mahr typed, nothing is sent', (tester) async {
      final api = await _pumpMahr(tester, JourneyProfile.groom);

      await tester.tap(find.text('حفظ المهر'));
      await tester.pumpAndSettle();

      expect(find.text('اكتب مبلغ المهر'), findsOneWidget);
      expect(api.recorded, isEmpty);
    });

    // D114: where the groom counts it, in the home step's own words.
    testWidgets('the groom\'s mahr on its own is said so', (tester) async {
      await _pumpMahr(tester, JourneyProfile.groom);

      expect(
        find.text(
          'ما تسلّمه لأهل العروس. نحسبه وحده، خارج ميزانية العرس. '
          'ونذكّرك بموعد تسليمه.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('the groom\'s budget holding the mahr is said so', (
      tester,
    ) async {
      await _pumpMahr(
        tester,
        JourneyProfile.groom,
        withApi: _Api(budgetIncludesMahr: true),
      );

      expect(
        find.text(
          'ما تسلّمه لأهل العروس. نحسبه من ميزانيتك، كما اخترت. '
          'ونذكّرك بموعد تسليمه.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('وحده'), findsNothing);
    });

    // From the second review of the field-notes branch: on a plan kept on
    // the phone this page read the answer from the welcome's draft alone,
    // while the money (and the home) read the money tab's own save first.
    // An answer changed in the money tab was said one way there and the
    // old way here.
    testWidgets('a plan kept on the phone reads the answer the money reads', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await _pumpMahr(
        tester,
        JourneyProfile.groom,
        withApi: _Api(budgetIncludesMahr: true),
        planId: 'local-guest-plan',
        // The draft never named the answer (the welcome's mahr question was
        // skipped); the money tab's save did.
        draft: GuestOnboardingStorage(await SharedPreferences.getInstance()),
      );

      expect(
        find.text(
          'ما تسلّمه لأهل العروس. نحسبه من ميزانيتك، كما اخترت. '
          'ونذكّرك بموعد تسليمه.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('the bride receives it, in her words', (tester) async {
      await _pumpMahr(tester, JourneyProfile.bride);

      expect(find.textContaining('ما تستلمينه من العريس'), findsOneWidget);
      expect(find.text('استلمتِ منه'), findsOneWidget);
      // D75: she receives the rest, so its day is «استلام», never «تسليم».
      expect(find.text('موعد استلام المتبقي'), findsOneWidget);
      expect(find.text('موعد تسليم المتبقي'), findsNothing);
      // The «whose wedding» note left the mahr fields.
      expect(find.textContaining('عرس النساء'), findsNothing);
    });

    testWidgets('a groom reading a bride\'s plan: her side, his words', (
      tester,
    ) async {
      await _pumpMahr(tester, JourneyProfile.bride.readBy(feminine: false));

      expect(find.textContaining('ما تستلمه من العريس'), findsOneWidget);
      expect(find.text('استلمت منه'), findsOneWidget);
    });
  });

  group('w20 who paid what', () {
    testWidgets('each payer\'s total and only their payments', (tester) async {
      await _pumpPayers(tester);

      expect(find.text('من دفع ماذا'), findsOneWidget);
      expect(find.text('الكل'), findsOneWidget);
      expect(find.text('الوالد'), findsWidgets);
      expect(find.text('العريس'), findsWidgets);
      // Changed on purpose (Rashad 2026-11-17): «اللي انحسب دفعه» was hard
      // to read, beside a «ك» that meant nothing.
      // Changed on purpose (2026-12-08): the list holds the mahr he paid,
      // which the money hero's «دُفع» (the wedding's items) does not, so
      // the total says so.
      expect(find.text('المدفوع كله، مع المهر'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('payer-payment-hall-paid')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('payer-payment-mahr-paid')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('payer-FAMILY|الوالد')));
      await tester.pumpAndSettle();

      expect(find.text('الوالد دفع'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('payer-payment-hall-paid')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('payer-payment-mahr-paid')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('«أخفِ المبالغ» hides every payer figure', (tester) async {
      await _pumpPayers(tester, hideAmounts: true);

      expect(find.text('من دفع ماذا'), findsOneWidget);
      expect(find.textContaining('••••'), findsWidgets);
      expect(find.textContaining('ر.ي'), findsNothing);
    });

    test('the payer as the plan\'s owner says it', () {
      expect(payerLabel('GROOM', null, bridePlan: false, owner: true), 'أنا');
      expect(
        payerLabel('GROOM', null, bridePlan: false, owner: false),
        'العريس',
      );
      expect(payerLabel('BRIDE', null, bridePlan: true, owner: true), 'أنا');
      expect(
        payerLabel('FAMILY', 'خالي أحمد', bridePlan: false, owner: true),
        'خالي أحمد',
      );
      expect(payerLabel('FAMILY', ' ', bridePlan: false, owner: true), 'الأهل');
      expect(
        payerLabel(null, null, bridePlan: false, owner: true),
        'لم يُحدَّد',
      );
    });

    // J1-17, D59 (backend `paidFromOwnerMoney`): the rest of an agreement
    // is on whoever pays it, said to the reader.
    test('the rest is on whoever pays the agreement', () {
      const groom = JourneyProfile.groom;
      final helper = JourneyProfile.of(
        planPersona: 'BRIDE',
        readerFeminine: true,
        readerIsOwner: false,
      );
      expect(restOnWhom(null, null, groom), 'عليك');
      expect(restOnWhom('SHARED', null, groom), 'عليك');
      expect(restOnWhom('GROOM', null, groom), 'عليك');
      expect(restOnWhom('FAMILY', 'الوالد', groom), 'على الوالد');
      expect(restOnWhom('BRIDE', null, groom), 'على العروس');
      expect(restOnWhom('BRIDE', null, helper), 'عليها');
      expect(restOnWhom('FAMILY', '', helper), 'على الأهل');
    });

    test(
      'D59: the verb agrees with who paid; the avatar drops the article',
      () {
        const groom = JourneyProfile.groom;
        expect(payerPaidLine('BRIDE', 'العروس', groom), 'العروس دفعت');
        expect(payerPaidLine('FAMILY', 'الأهل', groom), 'الأهل دفعوا');
        expect(payerPaidLine('FAMILY', 'الوالد', groom), 'الوالد دفع');
        expect(payerPaidLine('GROOM', 'العريس', groom), 'العريس دفع');
        expect(payerPaidLine('SHARED', 'المشترك', groom), 'المدفوع المشترك');
        expect(payerPaidLine('GROOM', 'أنا', groom), 'دفعت أنا');
        expect(
          payerPaidLine('BRIDE', 'أنا', JourneyProfile.bride),
          'دفعتِ أنا',
        );
        expect(
          payerLabel('SHARED', null, bridePlan: false, owner: true),
          'المشترك',
        );
        expect(payerAvatarLetter('الوالد'), 'و');
        expect(payerAvatarLetter('العروس'), 'ع');
        expect(payerAvatarLetter('خالي أحمد'), 'خ');
        expect(payerAvatarLetter('أنا'), 'أ');
      },
    );

    testWidgets('D59: the groom reads his own payments as his, his father\'s '
        'as his father\'s', (tester) async {
      await _pumpPayers(tester, profile: JourneyProfile.groom);

      // The owner reads his own payments as his.
      expect(find.text('أنا'), findsWidgets);
      await tester.tap(find.byKey(const ValueKey('payer-FAMILY|الوالد')));
      await tester.pumpAndSettle();
      final total = find.byKey(const ValueKey('payer-total'));
      expect(
        find.descendant(of: total, matching: find.text('الوالد دفع')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: total, matching: find.text('و')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });
}

/// D112 (Q-27): the server kept the plan's own «المهر» item as the mahr and
/// refused the amounts typed.
class _KeptItemApi extends _Api {
  int summaryReads = 0;

  /// How many reads had happened when the mahr was refused.
  int? readsAtRefusal;

  @override
  Future<MoneySummary> getMoneySummary(String planId) {
    summaryReads += 1;
    return super.getMoneySummary(planId);
  }

  @override
  Future<MoneySummary?> recordMahr(
    String planId, {
    required String total,
    required String settled,
    DateTime? remainingDueDate,
    String? deferredAmount,
    DateTime? deferredDueDate,
  }) async {
    readsAtRefusal = summaryReads;
    throw const ApiException(
      'في الخطة بند «المهر» وعليه اتفاق من قبل، فانحسب هو المهر وما انسجّل المبلغ المكتوب.',
      statusCode: 409,
      serverCode: 'MAHR_ITEM_HAS_AGREEMENTS',
    );
  }
}

Future<_Api> _pumpMahr(
  WidgetTester tester,
  JourneyProfile profile, {
  _Api? withApi,
  String planId = 'plan-1',
  GuestOnboardingStorage? draft,
  double width = 390,
  double textScale = 1,
}) async {
  tester.view.physicalSize = Size(width, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final api = withApi ?? _Api();
  final router = GoRouter(
    initialLocation: '/mahr',
    routes: [
      GoRoute(
        path: AppRouter.home,
        builder: (_, _) => const Scaffold(body: Text('الرئيسية')),
      ),
      GoRoute(
        path: '/mahr',
        builder: (_, _) => MahrScreen(weddingPlanId: planId),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<FinanceProvider>(
          create: (_) => FinanceProvider(api),
        ),
        if (draft != null) Provider<GuestOnboardingStorage>.value(value: draft),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: JourneyProfileScope(profile: profile, child: child!),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return api;
}

/// w20 as someone helping in the groom's plan reads it (the parties by
/// their words), or as [profile] reads it.
Future<void> _pumpPayers(
  WidgetTester tester, {
  JourneyProfile? profile,
  bool hideAmounts = false,
}) async {
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ChangeNotifierProvider<FinanceProvider>(
      create: (_) {
        final finance = FinanceProvider(
          _Api(mahr: _groomMahr, groomItem: true),
        );
        if (hideAmounts) finance.toggleAmountsVisibility();
        return finance;
      },
      child: MaterialApp(
        home: JourneyProfileScope(
          profile:
              profile ??
              JourneyProfile.of(
                planPersona: 'GROOM',
                readerFeminine: false,
                readerIsOwner: false,
              ),
          child: const PayerPaymentsScreen(weddingPlanId: 'plan-1'),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

FundingSource _source(
  String id,
  String name,
  String amount, {
  required bool received,
  String? expectedAt,
}) => FundingSource.fromJson({
  'id': id,
  'weddingPlanId': 'plan-1',
  'kind': 'MAHR',
  'sourceName': name,
  'amount': amount,
  'status': received ? 'RECEIVED' : 'PLEDGED',
  'expectedAt': ?expectedAt,
});

class _Api extends FinanceApi {
  _Api({this.mahr, this.groomItem = false, this.budgetIncludesMahr = false})
    : super(ApiClient(tokenProvider: () async => null));

  final MoneyMahrSummary? mahr;

  /// D114: the groom's budget holds his mahr.
  final bool budgetIncludesMahr;

  /// The groom's mahr is an item of its own (outside the budget) with its
  /// agreement and its rest's schedule; the bride's is her money in.
  final bool groomItem;
  final recorded = <({String total, String settled})>[];

  @override
  Future<MoneySummary> getMoneySummary(String planId) async => MoneySummary(
    planId: planId,
    currency: 'YER',
    // The hall is the father's (D59): its payments are not the owner's.
    budget: MoneyBudgetSummary(
      includesMahr: budgetIncludesMahr,
      total: '7000000',
      confirmedCost: '2400000',
      paid: '1200000',
      paidByOthers: '1200000',
      outstanding: '1200000',
      count: 1,
      remaining: '4600000',
    ),
    costs: MoneyCostsSummary(
      total: groomItem ? '5400000' : '2400000',
      paid: groomItem ? '3200000' : '1200000',
      paidByOwner: groomItem ? '2000000' : '0',
      paidByOthers: '1200000',
      outstanding: '2200000',
      count: groomItem ? 2 : 1,
    ),
    categories: [
      if (groomItem)
        const MoneyCategorySummary(
          categoryId: 'mahr',
          name: 'المهر',
          confirmedCost: '3000000',
          paid: '2000000',
          isMahr: true,
          costsCount: 1,
        ),
      const MoneyCategorySummary(
        categoryId: 'hall',
        name: 'القاعة',
        allocatedAmount: '2400000',
        confirmedCost: '2400000',
        paid: '1200000',
        costsCount: 1,
      ),
    ],
    funding: const MoneyFundingSummary(
      received: '2000000',
      pledged: '1000000',
      spent: '1200000',
      availableCash: '800000',
      sourcesCount: 2,
    ),
    mahr: mahr,
    // D102: what is left, on whom; the groom's mahr is on him (D79), the
    // hall the father's (D59).
    outstanding: MoneyOutstanding(
      total: '2200000',
      owner: groomItem ? '1000000' : '0',
      ownerMahr: groomItem ? '1000000' : '0',
      others: '1200000',
    ),
    // D105: the whole wedding, the groom's mahr with it.
    expected: MoneyExpected(
      wedding: const MoneyExpectedTotals(
        agreed: '2400000',
        expected: '2400000',
      ),
      mahr: groomItem
          ? const MoneyExpectedTotals(agreed: '3000000', expected: '3000000')
          : const MoneyExpectedTotals(),
      total: groomItem ? '5400000' : '2400000',
      budgetLeft: '4600000',
    ),
    payers: [
      if (groomItem)
        const MoneyPayerSummary(
          payer: 'GROOM',
          agreed: '3000000',
          paid: '2000000',
          outstanding: '1000000',
          costsCount: 1,
        ),
      const MoneyPayerSummary(
        payer: 'FAMILY',
        payerName: 'الوالد',
        ownerMoney: false,
        agreed: '2400000',
        paid: '1200000',
        outstanding: '1200000',
        costsCount: 1,
      ),
    ],
  );

  @override
  Future<MoneySummary?> recordMahr(
    String planId, {
    required String total,
    required String settled,
    DateTime? remainingDueDate,
    String? deferredAmount,
    DateTime? deferredDueDate,
  }) async {
    recorded.add((total: total, settled: settled));
    deferredSent.add((amount: deferredAmount, dueDate: deferredDueDate));
    if (keptOnPhone) return null;
    return getMoneySummary(planId);
  }

  /// B5: the deferred part each record sent.
  final deferredSent = <({String? amount, DateTime? dueDate})>[];

  /// B5: the record waits on the phone (no connection).
  bool keptOnPhone = false;

  @override
  Future<List<BudgetCategory>> getBudgetCategories(String planId) async => [
    if (groomItem)
      BudgetCategory.fromJson({
        'id': 'mahr',
        'weddingPlanId': planId,
        'name': 'المهر',
        'kind': 'MAHR',
      }),
    BudgetCategory(
      id: 'hall',
      weddingPlanId: planId,
      name: 'القاعة',
      allocatedAmount: '2400000',
    ),
  ];

  @override
  Future<FinancePage<WeddingCost>> getCosts(
    String planId, {
    int page = 1,
    int limit = 30,
    String? status,
    String? categoryId,
    String? search,
    String? payer,
  }) async {
    final items = [
      if (groomItem)
        WeddingCost.fromJson({
          'id': 'mahr-cost',
          'weddingPlanId': planId,
          'budgetCategoryId': 'mahr',
          'title': 'المهر',
          'totalAmount': '3000000',
          'paidAmount': '2000000',
          'remainingAmount': '1000000',
          'status': 'OPEN',
          'payer': 'GROOM',
        }),
      WeddingCost.fromJson({
        'id': 'hall-cost',
        'weddingPlanId': planId,
        'budgetCategoryId': 'hall',
        'title': 'القاعة',
        'totalAmount': '2400000',
        'paidAmount': '1200000',
        'remainingAmount': '1200000',
        'status': 'OPEN',
        'payer': 'FAMILY',
        'payerName': 'الوالد',
      }),
    ];
    return FinancePage(
      items: items,
      page: 1,
      pageSize: 30,
      total: items.length,
      totalPages: 1,
    );
  }

  @override
  Future<FinancePage<CostPayment>> getPlanPayments(
    String planId, {
    int page = 1,
    int limit = 30,
  }) async {
    final items = [
      if (groomItem)
        CostPayment.fromJson({
          'id': 'mahr-paid',
          'costId': 'mahr-cost',
          'amount': '2000000',
          'paidAt': '2026-08-01T09:00:00.000Z',
          'entryType': 'PAYMENT',
          'costTitle': 'المهر',
        }),
      CostPayment.fromJson({
        'id': 'hall-paid',
        'costId': 'hall-cost',
        'amount': '1200000',
        'paidAt': '2026-09-10T09:00:00.000Z',
        'entryType': 'PAYMENT',
        'costTitle': 'القاعة',
      }),
    ];
    return FinancePage(
      items: items,
      page: 1,
      pageSize: 30,
      total: items.length,
      totalPages: 1,
    );
  }

  @override
  Future<List<PaymentSchedule>> getDuePaymentSchedules(String planId) async => [
    if (groomItem)
      PaymentSchedule.fromJson({
        'id': 'mahr-rest',
        'costId': 'mahr-cost',
        'amount': '1000000',
        'dueDate': '2026-11-15',
        'status': 'PENDING',
        'costTitle': 'المهر',
      }),
  ];
}

class _FundingApi extends FundingApi {
  _FundingApi(this.sources) : super(ApiClient(tokenProvider: () async => null));

  final List<FundingSource> sources;

  @override
  Future<List<FundingSource>> getFundingSources(String weddingPlanId) async =>
      sources;
}
