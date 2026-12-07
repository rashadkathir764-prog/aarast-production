import 'dart:async';
import 'dart:io';

import 'package:aarast_mobile/core/experience_v3/aarast_v3_foundations.dart';
import 'package:aarast_mobile/core/utils/app_clock.dart';
import 'package:aarast_mobile/features/catalogs/data/reference_catalog_api.dart';
import 'package:aarast_mobile/features/catalogs/models/reference_catalog.dart';
import 'package:aarast_mobile/features/catalogs/providers/reference_catalog_provider.dart';
import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/core/utils/money_formatters.dart';
import 'package:aarast_mobile/features/finance/data/finance_api.dart';
import 'package:aarast_mobile/features/finance/providers/funding_provider.dart';
import 'package:aarast_mobile/features/finance/models/funding_source.dart';
import 'package:aarast_mobile/features/finance/data/funding_api.dart';
import 'package:aarast_mobile/features/finance/models/money_summary.dart';
import 'package:aarast_mobile/features/finance/models/wedding_cost.dart';
import 'package:aarast_mobile/features/finance/providers/finance_provider.dart';
import 'package:aarast_mobile/features/finance/screens/money_overview_screen.dart';
import 'package:aarast_mobile/features/sharing/models/shared_member.dart';
import 'package:aarast_mobile/core/utils/keep_currency_on_line.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import '../../support/app_text_scale.dart';

void main() {
  group('one money system cleanup', () {
    // Rule zero: the old budget starter is not in the prototype. A plan with
    // nothing in money opens on «البنود», where the first item goes.
    testWidgets('first money visit opens on «البنود» with no starter', (
      tester,
    ) async {
      _setTallView(tester);
      await tester.pumpWidget(_wrap(_FakeFinanceApi.noBudget()));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('money-starter-submit')), findsNothing);
      expect(find.byKey(const ValueKey('money-starter-manual')), findsNothing);
      expect(find.text('لا بنود بعد'), findsOneWidget);
      expect(find.text('أضف أول بند'), findsOneWidget);
      expect(find.byKey(const ValueKey('money-settings-menu')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    // RA-MO-14: the opening tab follows the money alone. Waiting for the
    // catalogs and the quote requests too showed «الملخص» first and jumped
    // to «البنود» when those slower reads came back.
    testWidgets('an empty plan opens on «البنود» before the catalogs answer', (
      tester,
    ) async {
      _setTallView(tester);
      final catalog = Completer<ReferenceCatalogBootstrap?>();
      await tester.pumpWidget(
        _wrap(
          _FakeFinanceApi.noBudget(),
          catalogs: ReferenceCatalogProvider(_HeldCatalogApi(catalog)),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('أضف أول بند'), findsOneWidget);

      catalog.complete(null);
      await tester.pumpAndSettle();
      expect(find.text('أضف أول بند'), findsOneWidget);
    });

    testWidgets('first load failure shows only a retryable error state', (
      tester,
    ) async {
      _setPhoneView(tester);
      await tester.pumpWidget(_wrap(_FakeFinanceApi.failing()));
      await tester.pumpAndSettle();

      expect(find.text('لم نتمكن من تحميل المال'), findsOneWidget);
      // The cause as measured, under the title (D88).
      expect(find.text('تعذر الاتصال بالخادم.'), findsOneWidget);
      expect(find.text('أعد المحاولة'), findsOneWidget);
      expect(find.text('ابدأ تنظيم مال الزفاف'), findsNothing);
      expect(find.text('مواعيد الدفع'), findsNothing);
      expect(find.text('التصنيفات'), findsNothing);
      expect(find.text('أحدث التكاليف'), findsNothing);
      expect(find.text('آخر الدفعات'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('hero and settings stay usable at 2.0 text scale', (
      tester,
    ) async {
      _setPhoneView(tester);
      await tester.pumpWidget(
        _wrap(_FakeFinanceApi.withCosts(), textScale: 2.0),
      );
      await tester.pumpAndSettle();

      // D102: what is left first, then the whole picture with the cost and
      // the budget.
      // Changed on purpose (D176): the summary's hero is the compact money
      // hero; «الصورة كاملة» and its budget box are gone (EXPERIENCE §3.1),
      // the hero carries the budget.
      expect(find.byKey(const ValueKey('money-summary-hero')), findsOneWidget);
      expect(find.byKey(const ValueKey('money-hero-figure')), findsOneWidget);
      expect(find.byKey(const ValueKey('money-whole-budget')), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 4000));
      await tester.pumpAndSettle();
      expect(find.text('إضافة تكلفة'), findsNothing);
      expect(
        find.byKey(const ValueKey('money-destination-budget')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('money-destination-costs')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('money-destination-schedules')),
        findsNothing,
      );
      expect(find.text('تنظيم إضافي'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('money-settings-menu')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('money-settings-budget')),
        findsOneWidget,
      );
      // c03 lists the payments due; every date of an agreement is on its
      // page (c07), so the menu has no separate payment calendar.
      expect(
        find.byKey(const ValueKey('money-settings-schedules')),
        findsNothing,
      );
      expect(find.text('الميزانية والبنود'), findsOneWidget);
      expect(find.text('مواعيد الدفع'), findsNothing);
      // w22: an account's plan keeps receipts, reached from here.
      expect(
        find.byKey(const ValueKey('money-settings-receipts')),
        findsOneWidget,
      );
      expect(find.byType(GridView), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('budget-only state guides without duplicating empty lists', (
      tester,
    ) async {
      _setPhoneView(tester);
      await tester.pumpWidget(
        _wrap(_FakeFinanceApi.budgetOnly(), textScale: 1.3),
      );
      await tester.pumpAndSettle();
      // c01: the costs live under «البنود», the third section (EXPERIENCE §1).
      await tester.tap(find.byKey(const ValueKey('journey-tab-2')));
      await tester.pumpAndSettle();

      // c02: a budget item with no agreement yet waits at its estimate,
      // with the way to add more under it, and no second empty list.
      expect(find.text('الصالة'), findsOneWidget);
      expect(find.text('لم تتفق عليها بعد'), findsOneWidget);
      // Changed on purpose (Rashad 2026-11-17): one line that asks for the
      // estimate, not «—» over «بدون تقدير».
      final item = find.byKey(const ValueKey('money-item-category-category-1'));
      expect(
        find.descendant(of: item, matching: find.text('قدّره')),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text('أضف بندًا'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('أضف بندًا'), findsOneWidget);
      expect(find.text('لا بنود بعد'), findsNothing);
      expect(find.text('مواعيد الدفع'), findsNothing);
      expect(find.byKey(const ValueKey('money-settings-menu')), findsOneWidget);
      expect(find.text('تنظيم إضافي'), findsNothing);
      expect(find.text('التصنيفات'), findsNothing);
      expect(find.text('أحدث التكاليف'), findsNothing);
      expect(find.text('آخر الدفعات'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('«البنود» shows an item once, with its agreements', (
      tester,
    ) async {
      _setTallView(tester);
      await tester.pumpWidget(_wrap(_FakeFinanceApi.withCosts()));
      await tester.pumpAndSettle();
      // c01: the costs live under «البنود», the third section (EXPERIENCE §1).
      await tester.tap(find.byKey(const ValueKey('journey-tab-2')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('money-destination-costs')),
        findsNothing,
      );
      expect(find.text('إضافة تكلفة'), findsNothing);
      // c02 (D102): the item once, with how many agreements and what is
      // left on them, never one row per agreement.
      final item = find.byKey(const ValueKey('money-item-category-1'));
      expect(item, findsOneWidget);
      String said() => tester
          .widgetList<RichText>(
            find.descendant(of: item, matching: find.byType(RichText)),
          )
          .map((text) => text.text.toPlainText())
          .join(' ');
      expect(said(), contains('4 اتفاقات'));
      expect(said(), contains('8,000'));
      for (var index = 1; index <= 4; index++) {
        expect(find.byKey(ValueKey('money-item-cost-$index')), findsNothing);
      }
    });

    testWidgets('past pending schedule is shown as an overdue payment', (
      tester,
    ) async {
      _setPhoneView(tester);
      final now = appNow();
      final today = DateTime(now.year, now.month, now.day);
      await tester.pumpWidget(
        _wrap(
          _FakeFinanceApi.withCosts(
            nextSchedule: PaymentSchedule(
              id: 'schedule-overdue',
              costId: 'cost-1',
              amount: '1000',
              dueDate: today.subtract(const Duration(days: 2)),
              status: 'PENDING',
              costTitle: 'تكلفة 1',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Changed on purpose (EXPERIENCE §3.1, B6): a late due is a row's
      // state at the head of «ادفع قريبًا», not a loud card.
      expect(find.byKey(const ValueKey('money-late-due')), findsNothing);
      final late = find.byKey(const ValueKey('money-due-schedule-overdue'));
      expect(late, findsOneWidget);
      expect(
        find.descendant(of: late, matching: find.textContaining('متأخرة منذ')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('future pending schedule is shown as the next payment', (
      tester,
    ) async {
      _setPhoneView(tester);
      final now = appNow();
      final today = DateTime(now.year, now.month, now.day);
      await tester.pumpWidget(
        _wrap(
          _FakeFinanceApi.withCosts(
            nextSchedule: PaymentSchedule(
              id: 'schedule-upcoming',
              costId: 'cost-1',
              amount: '1000',
              dueDate: today.add(const Duration(days: 2)),
              status: 'PENDING',
              costTitle: 'تكلفة 1',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('money-due-schedule-upcoming')),
        findsOneWidget,
      );
      // D114: the mahr's dates are among them. Changed on purpose
      // (EXPERIENCE §3.1): the list is «ادفع قريبًا».
      expect(find.text('ادفع قريبًا'), findsOneWidget);
      expect(find.byKey(const ValueKey('money-late-due')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    // c03: the payments tab totals what falls due, dates each row, and
    // offers «دفعتها» to screen readers as well as by swipe.
    testWidgets('«الدفعات» totals the due payments at 320px and 1.3', (
      tester,
    ) async {
      _setPhoneView(tester);
      final now = appNow();
      final today = DateTime(now.year, now.month, now.day);
      await tester.pumpWidget(
        _wrap(
          _FakeFinanceApi.withCosts(
            nextSchedule: PaymentSchedule(
              id: 'schedule-upcoming',
              costId: 'cost-1',
              amount: '1000',
              dueDate: today.add(const Duration(days: 2)),
              status: 'PENDING',
              costTitle: 'تكلفة 1',
            ),
          ),
          textScale: 1.3,
        ),
      );
      await tester.pumpAndSettle();
      // «الدفعات» is the second section (EXPERIENCE §1).
      await tester.tap(find.byKey(const ValueKey('journey-tab-1')));
      await tester.pumpAndSettle();

      // Changed on purpose (Rashad 2026-11-17): one coming payment, nothing
      // late: no total card saying the summary's figure again.
      expect(find.byKey(const ValueKey('money-due-total')), findsNothing);
      expect(find.text('تكلفة 1'), findsOneWidget);
      // Changed on purpose (EXPERIENCE §2): the whole row is the one
      // target that opens its payment; no swipe and no separate «سجّل».
      final row = find.byKey(const ValueKey('money-due-schedule-upcoming'));
      expect(row, findsOneWidget);
      expect(tester.getSize(row).height, greaterThanOrEqualTo(48));
      expect(
        find.byKey(const ValueKey('money-due-pay-schedule-upcoming')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });

    // RA-MO-10: the figure says what it adds up; the late ones are their
    // own section and their part of it is said, never called coming.
    testWidgets('the «الدفعات» total says how much of it is late', (
      tester,
    ) async {
      _setTallView(tester);
      final now = appNow();
      final today = DateTime(now.year, now.month, now.day);
      PaymentSchedule schedule(String id, int days) => PaymentSchedule(
        id: id,
        costId: 'cost-1',
        amount: '1000',
        dueDate: today.add(Duration(days: days)),
        status: 'PENDING',
        costTitle: 'تكلفة 1',
      );
      Future<void> openPayments(List<PaymentSchedule> due) async {
        // A fresh tree each time: the provider keeps its first instance.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          _wrap(_FakeFinanceApi.withCosts(dueSchedules: due)),
        );
        await tester.pumpAndSettle();
        // «الدفعات» is the second section (EXPERIENCE §1).
        await tester.tap(find.byKey(const ValueKey('journey-tab-1')));
        await tester.pumpAndSettle();
      }

      // Changed on purpose (D176, EXPERIENCE §3.2): the hero says what is
      // late beside what is on him; the late ones are their own group.
      String heroWords() => tester
          .widgetList<Text>(
            find.descendant(
              of: find.byKey(const ValueKey('money-payments-hero')),
              matching: find.byType(Text),
            ),
          )
          .map((text) => text.data ?? text.textSpan?.toPlainText() ?? '')
          .join(' ');
      await openPayments([schedule('is-late', -5), schedule('is-soon', 10)]);
      expect(heroWords(), contains('متأخر 1,000'));
      // The late one in its own section; the coming one under its month.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('money-due-late')),
          matching: find.byKey(const ValueKey('money-due-is-late')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('money-due-late')),
          matching: find.byKey(const ValueKey('money-due-is-soon')),
        ),
        findsNothing,
      );
      expect(find.text('المستحق عليك الحين'), findsNothing);

      await openPayments([schedule('is-late', -5)]);
      expect(heroWords(), contains('متأخر 1,000'));

      // With nothing late, no late group and nothing late in the hero.
      await openPayments([schedule('is-soon', 10)]);
      expect(find.byKey(const ValueKey('money-due-total')), findsNothing);
      expect(find.byKey(const ValueKey('money-due-late')), findsNothing);
      expect(heroWords(), isNot(contains('متأخر')));
      expect(tester.takeException(), isNull);
    });

    // RA-MO-11 and RA-MO-12: the money texts address no one wrongly.
    testWidgets('money copy is neutral where any reader may read it', (
      tester,
    ) async {
      _setTallView(tester);
      await tester.pumpWidget(
        _wrap(
          _FakeFinanceApi.withCosts(
            warnings: [
              for (var index = 0; index < 5; index++)
                MoneyWarning(
                  type: 'CATEGORY_EXCEEDED',
                  severity: 'warning',
                  categoryId: 'category-1',
                  amount: '100',
                ),
            ],
            payers: const [
              MoneyPayerSummary(
                payer: 'FATHER',
                ownerMoney: false,
                paid: '100',
              ),
              MoneyPayerSummary(
                payer: 'MOTHER',
                ownerMoney: false,
                paid: '100',
              ),
              MoneyPayerSummary(
                payer: 'BROTHER',
                ownerMoney: false,
                paid: '100',
              ),
              MoneyPayerSummary(
                payer: 'SISTER',
                ownerMoney: false,
                paid: '100',
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Changed on purpose (EXPERIENCE §3.1, §3.3): an item over its share
      // is said on its row in «البنود», not in a summary list with «الكل».
      expect(find.textContaining('فوق المخصص له'), findsNothing);
      expect(find.text('الكل (5)'), findsNothing);
      expect(find.textContaining('ثنتين'), findsNothing);
      // Changed on purpose (D176): every section's hero says the budget, so
      // the status line under «المال» is gone; nowhere is it said in the
      // owner's words to a participant.
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('money-tabs')),
          matching: find.text('البنود'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('في حدود ميزانيتك'), findsNothing);
      expect(find.text('ميزانية التجهيزات'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    // c05: the owner's «من وين» shows what reached them and what is
    // promised, then each source with its state.
    testWidgets('«من فين» shows the sources and their state at 320px', (
      tester,
    ) async {
      _setPhoneView(tester);
      await tester.pumpWidget(
        _wrap(
          _FakeFinanceApi.withCosts(
            funding: const MoneyFundingSummary(
              received: '6000',
              pledged: '1000',
              availableCash: '6000',
              shortfall: '1000',
              sourcesCount: 2,
            ),
            coverage: MoneyCoverage(
              verdict: MoneyCoverageVerdict.short,
              cash: '6000',
              total: '8000',
              withPledges: MoneyCoverageRun(
                firstShort: MoneyCoverageShort(
                  amount: '1000',
                  title: 'تكلفة 1',
                  id: 'cost-1',
                  date: DateTime(2026, 12, 1),
                ),
                deepest: MoneyCoverageShort(
                  amount: '1000',
                  title: 'تكلفة 1',
                  id: 'cost-1',
                  date: DateTime(2026, 12, 1),
                ),
                end: '-1000',
              ),
            ),
          ),
          textScale: 1.3,
        ),
      );
      await tester.pumpAndSettle();
      // D103: the summary says it falls short (the server's); D176: the
      // verdict beside the hero's figure.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('money-hero-verdict')),
          matching: find.textContaining('ينقصك'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('journey-tab-3')));
      await tester.pumpAndSettle();

      // D104: what he holds now, then each source under its state.
      expect(find.byKey(const ValueKey('money-cash-hero')), findsOneWidget);
      expect(find.text('معك الآن'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('money-sources-received')),
          matching: find.text('مدخراتي'),
        ),
        findsOneWidget,
      );
      final promised = find.byKey(const ValueKey('money-sources-pledged'));
      await tester.scrollUntilVisible(
        promised,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.descendant(of: promised, matching: find.text('سلفة خالي')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('money-pledge-arrived-source-2')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    // F02: hiding amounts must cover the next-payment card too.
    testWidgets('hiding amounts masks the next payment amount', (tester) async {
      _setPhoneView(tester);
      final now = appNow();
      final today = DateTime(now.year, now.month, now.day);
      await tester.pumpWidget(
        _wrap(
          _FakeFinanceApi.withCosts(
            nextSchedule: PaymentSchedule(
              id: 'schedule-upcoming',
              costId: 'cost-1',
              amount: '1000',
              dueDate: today.add(const Duration(days: 2)),
              status: 'PENDING',
              costTitle: 'تكلفة 1',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final strip = find.byKey(const ValueKey('money-due-schedule-upcoming'));
      // Inside Arabic text the amount is in its plain form.
      final amount = keepCurrencyOnLine(
        fullMoneyParts(1000, currencyCode: 'YER').plainText,
      );
      Finder amountInStrip() =>
          find.descendant(of: strip, matching: find.textContaining(amount));
      expect(amountInStrip(), findsOneWidget);

      // The eye beside «المال» hides it (c01).
      await tester.tap(find.byKey(const ValueKey('money-privacy-toggle')));
      await tester.pumpAndSettle();

      expect(amountInStrip(), findsNothing);
      expect(
        find.descendant(of: strip, matching: find.textContaining('••••')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('money root stays overflow-free at 320px RTL and scale 1.3', (
      tester,
    ) async {
      _setPhoneView(tester);
      await tester.pumpWidget(
        _wrap(_FakeFinanceApi.withCosts(), textScale: 1.3),
      );
      await tester.pumpAndSettle();

      // Changed on purpose (EXPERIENCE §3.1): the summary ends with its
      // lines (none here), not «الصورة كاملة»; every section on the way to
      // its end is drawn.
      expect(find.byKey(const ValueKey('money-summary-hero')), findsOneWidget);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -4000));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('money-whole-picture')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('embedded money root owns an opaque soft-white surface', (
      tester,
    ) async {
      _setPhoneView(tester);
      await tester.pumpWidget(
        _wrap(_FakeFinanceApi.withCosts(), embedded: true),
      );
      await tester.pumpAndSettle();

      final surface = tester.widget<ColoredBox>(
        find.byKey(const ValueKey('money-overview-surface')),
      );
      final list = tester.widget<ListView>(
        find.byKey(const PageStorageKey('money-overview-list')),
      );
      final padding = list.padding! as EdgeInsets;
      expect(surface.color, AppTheme.canvas);
      // The plan's «+» floats over money for whoever manages it (D33): the
      // last card must scroll fully clear of it.
      expect(padding.bottom, AarastV3Density.pageBottomWithQuickAction);
      expect(tester.takeException(), isNull);
    });

    // RA-TS-03: Android back in money undoes the tab the reader picked, then
    // leaves; it is the tab the screen opened on that counts as its root.
    testWidgets('android back returns money to its opening tab, then leaves', (
      tester,
    ) async {
      _setPhoneView(tester);
      await tester.pumpWidget(
        _wrap(_FakeFinanceApi.withCosts(), embedded: true),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('money-tabs')),
          matching: find.text('الدفعات'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('money-summary-hero')), findsNothing);

      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('money-summary-hero')),
        findsOneWidget,
        reason: 'back on «الملخص», the tab money opened on',
      );
      expect(await tester.binding.handlePopRoute(), isFalse);
    });

    testWidgets('an empty plan leaves money from «البنود» on the first back', (
      tester,
    ) async {
      _setTallView(tester);
      await tester.pumpWidget(
        _wrap(_FakeFinanceApi.noBudget(), embedded: true),
      );
      await tester.pumpAndSettle();
      expect(find.text('أضف أول بند'), findsOneWidget);

      expect(await tester.binding.handlePopRoute(), isFalse);
    });

    testWidgets('member without money access sees the private state only', (
      tester,
    ) async {
      _setPhoneView(tester);
      await tester.pumpWidget(
        _wrap(_FakeFinanceApi.withCosts(), sharedMember: _deniedMember()),
      );
      await tester.pumpAndSettle();

      expect(find.text('لم نتمكن من تحميل المال'), findsOneWidget);
      expect(
        find.text('ليس عندك صلاحية رؤية المال في هذه الخطة.'),
        findsOneWidget,
      );
      expect(find.text('تكلفة 4'), findsNothing);
      expect(find.text('إعداد الميزانية'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    test('removed finance implementations cannot return', () {
      for (final path in <String>[
        'lib/features/finance/data/budget_expense_api.dart',
        'lib/features/finance/models/expense.dart',
        'lib/features/finance/models/financial_commitment.dart',
        'lib/features/finance/screens/budget_expense_screen.dart',
        'lib/features/finance/screens/financial_payables_screen.dart',
        'lib/features/finance/widgets/finance_overview',
        // The groom cleanup: old pages the design replaced.
        'lib/features/finance/screens/costs_screen.dart',
        'lib/features/finance/screens/payment_schedule_screens.dart',
        'lib/features/finance/widgets/money_starter_setup.dart',
      ]) {
        expect(File(path).existsSync(), isFalse, reason: path);
      }

      final router = File(
        'lib/core/routing/app_router.dart',
      ).readAsStringSync();
      for (final removed in <String>[
        'BudgetExpenseScreen',
        'FinancialPayablesScreen',
        '/expenses',
        '/financial-commitments',
        'CostsScreen',
        'PaymentSchedulesScreen',
        'PaymentScheduleFormScreen',
        'PaymentScheduleDetailsScreen',
        '/money/schedules',
      ]) {
        expect(router, isNot(contains(removed)), reason: removed);
      }
    });

    test('live mobile copy cannot restore legacy money terminology', () {
      // D107 brings «المصروف» back with one meaning: money paid in full the
      // day it is recorded, an agreement of the one ledger (`entryKind`),
      // not the old expense screens and tables (removed above). «أقساط» is
      // banned in the UI, and «مستحقات» stays gone.
      const removedTerms = <String>['المستحقات', 'مستحقات', 'الأقساط', 'أقساط'];
      final offenders = <String>[];
      for (final entity in Directory('lib').listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final source = entity.readAsStringSync();
        for (final term in removedTerms) {
          if (source.contains(term)) offenders.add('${entity.path}: $term');
        }
      }
      expect(offenders, isEmpty, reason: offenders.join('\n'));
    });
  });
}

Widget _wrap(
  _FakeFinanceApi api, {
  SharedMember? sharedMember,
  double textScale = 1,
  bool embedded = false,
  ReferenceCatalogProvider? catalogs,
}) {
  const planId = 'plan-money-cleanup';
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<FinanceProvider>(
        create: (_) => FinanceProvider(api),
      ),
      ChangeNotifierProvider<FundingProvider>(
        create: (_) => FundingProvider(_FakeFundingApi()),
      ),
      if (catalogs != null)
        ChangeNotifierProvider<ReferenceCatalogProvider>.value(value: catalogs),
    ],
    child: MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: appTextScaler(textScale)),
        child: child!,
      ),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: MoneyOverviewScreen(
          weddingPlanId: planId,
          sharedMember: sharedMember,
          embedded: embedded,
          personaCode: 'groom',
        ),
      ),
    ),
  );
}

/// A catalog read that answers only when the test says so.
class _HeldCatalogApi implements ReferenceCatalogApi {
  _HeldCatalogApi(this._answer);

  final Completer<ReferenceCatalogBootstrap?> _answer;

  @override
  Future<ReferenceCatalogBootstrap?> load() => _answer.future;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeFinanceApi extends FinanceApi {
  _FakeFinanceApi._(
    this._costs, {
    this.fail = false,
    this.hasBudget = false,
    this.nextSchedule,
    this.funding,
    this.dueSchedules,
    this.warnings = const [],
    this.payers = const [],
    this.coverage,
  }) : super(ApiClient(tokenProvider: () async => null));

  factory _FakeFinanceApi.noBudget() => _FakeFinanceApi._(const []);

  factory _FakeFinanceApi.budgetOnly() =>
      _FakeFinanceApi._(const [], hasBudget: true);

  factory _FakeFinanceApi.failing() => _FakeFinanceApi._(const [], fail: true);

  factory _FakeFinanceApi.withCosts({
    PaymentSchedule? nextSchedule,
    MoneyFundingSummary? funding,
    List<PaymentSchedule>? dueSchedules,
    List<MoneyWarning> warnings = const [],
    List<MoneyPayerSummary> payers = const [],
    MoneyCoverage? coverage,
  }) => _FakeFinanceApi._(
    [
      for (var index = 1; index <= 4; index++)
        WeddingCost(
          id: 'cost-$index',
          weddingPlanId: 'plan-money-cleanup',
          budgetCategoryId: 'category-1',
          title: 'تكلفة $index',
          totalAmount: '2000',
          paidAmount: '0',
          remainingAmount: '2000',
          status: 'OPEN',
          createdAt: DateTime.utc(2026, 7, index),
          updatedAt: DateTime.utc(2026, 7, index),
        ),
    ],
    nextSchedule: nextSchedule,
    funding: funding,
    dueSchedules: dueSchedules,
    warnings: warnings,
    payers: payers,
    coverage: coverage,
  );

  final List<WeddingCost> _costs;
  final MoneyCoverage? coverage;
  final MoneyFundingSummary? funding;
  final bool fail;
  final bool hasBudget;
  final PaymentSchedule? nextSchedule;
  final List<PaymentSchedule>? dueSchedules;
  final List<MoneyWarning> warnings;
  final List<MoneyPayerSummary> payers;

  @override
  Future<MoneySummary> getMoneySummary(String planId) async {
    if (fail) throw const ApiException('تعذر الاتصال بالخادم.');
    if (_costs.isEmpty) {
      return hasBudget
          ? MoneySummary(
              planId: planId,
              currency: 'YER',
              budget: const MoneyBudgetSummary(
                total: '3000000',
                allocated: '0',
                unallocated: '3000000',
                confirmedCost: '0',
                remaining: '3000000',
              ),
              // A budget with no categories is offered the starter (Q02), so
              // the set-up-but-nothing-spent state has its categories.
              categories: const [
                MoneyCategorySummary(categoryId: 'category-1', name: 'الصالة'),
              ],
            )
          : MoneySummary.empty(planId);
    }
    return MoneySummary(
      planId: planId,
      currency: 'YER',
      budget: const MoneyBudgetSummary(
        total: '20000',
        allocated: '10000',
        unallocated: '10000',
        confirmedCost: '8000',
        remaining: '12000',
      ),
      costs: const MoneyCostsSummary(
        total: '8000',
        outstanding: '8000',
        count: 4,
      ),
      paymentSchedules: MoneySchedulesSummary(
        totalCount: nextSchedule == null ? 0 : 1,
        upcomingCount:
            nextSchedule != null && !_serverCallsOverdue(nextSchedule!) ? 1 : 0,
        overdueCount: nextSchedule != null && _serverCallsOverdue(nextSchedule!)
            ? 1
            : 0,
        next: nextSchedule,
      ),
      funding: funding,
      warnings: warnings,
      payers: payers,
      coverage: coverage,
      outstanding: const MoneyOutstanding(total: '8000', owner: '8000'),
      // D102: the server lists every date still to pay.
      obligations: [
        for (final schedule in [
          ...?dueSchedules,
          if (dueSchedules == null) ?nextSchedule,
        ])
          MoneyObligation(
            kind: MoneyObligationKind.due,
            id: schedule.id,
            weddingCostId: schedule.costId,
            title: schedule.costTitle ?? 'تكلفة',
            amount: schedule.amount,
            scheduledAmount: schedule.amount,
            dueDate: schedule.dueDate,
            isOverdue: _serverCallsOverdue(schedule),
          ),
      ],
      categories: const [
        MoneyCategorySummary(
          categoryId: 'category-1',
          name: 'الصالة',
          allocatedAmount: '10000',
          confirmedCost: '8000',
          outstanding: '8000',
          remainingAllocation: '2000',
          costsCount: 4,
        ),
      ],
    );
  }

  @override
  Future<FinancePage<WeddingCost>> getCosts(
    String planId, {
    int page = 1,
    int limit = 30,
    String? status,
    String? categoryId,
    String? search,
    String? payer,
  }) async => FinancePage(
    items: _costs,
    page: page,
    pageSize: limit,
    total: _costs.length,
    totalPages: 1,
  );

  @override
  Future<FinancePage<CostPayment>> getPlanPayments(
    String planId, {
    int page = 1,
    int limit = 30,
  }) async => FinancePage(
    items: const [],
    page: page,
    pageSize: limit,
    total: 0,
    totalPages: 1,
  );

  @override
  Future<List<PaymentSchedule>> getDuePaymentSchedules(String planId) async =>
      dueSchedules ?? (nextSchedule == null ? const [] : [nextSchedule!]);
}

/// The server's own rule, written out here and not asked of the app's
/// `isOverdueAt` (RA-TS-24: the fake used the code it was checking): a
/// pending date is late once it is before the start of today in Sana'a
/// (UTC+3).
bool _serverCallsOverdue(PaymentSchedule schedule) {
  if (schedule.status != 'PENDING') return false;
  final sanaaNow = appNow().toUtc().add(const Duration(hours: 3));
  final startOfSanaaDay = DateTime.utc(
    sanaaNow.year,
    sanaaNow.month,
    sanaaNow.day,
  ).subtract(const Duration(hours: 3));
  return schedule.dueDate.toUtc().isBefore(startOfSanaaDay);
}

SharedMember _deniedMember() {
  final now = DateTime.utc(2026, 7, 11);
  return SharedMember(
    id: 'member-denied',
    weddingPlanId: 'plan-money-cleanup',
    userId: 'user-denied',
    role: 'VIEWER',
    canViewMoney: false,
    canManageTasks: false,
    canManageMoney: false,
    createdAt: now,
    updatedAt: now,
  );
}

void _setTallView(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(1000, 1800);
  addTearDown(tester.view.reset);
}

void _setPhoneView(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 1200);
  addTearDown(tester.view.reset);
}

class _FakeFundingApi extends FundingApi {
  _FakeFundingApi() : super(ApiClient(tokenProvider: () async => null));

  @override
  Future<List<FundingSource>> getFundingSources(String weddingPlanId) async =>
      const [
        FundingSource(
          id: 'source-1',
          weddingPlanId: 'plan-money-cleanup',
          kind: FundingKind.savings,
          sourceName: 'مدخراتي',
          amount: '6000',
          status: FundingStatus.received,
        ),
        FundingSource(
          id: 'source-2',
          weddingPlanId: 'plan-money-cleanup',
          kind: FundingKind.loan,
          sourceName: 'سلفة خالي',
          amount: '1000',
          status: FundingStatus.pledged,
        ),
      ];
}
