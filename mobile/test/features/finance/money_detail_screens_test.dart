import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/offline/offline_contract.dart';
import 'package:aarast_mobile/core/routing/app_router.dart';
import 'package:aarast_mobile/features/finance/data/cost_receipts_api.dart';
import 'package:aarast_mobile/features/finance/data/finance_api.dart';
import 'package:aarast_mobile/features/finance/models/cost_receipt.dart';
import 'package:aarast_mobile/features/finance/models/funding_source.dart';
import 'package:aarast_mobile/features/finance/models/money_summary.dart';
import 'package:aarast_mobile/features/finance/models/wedding_cost.dart';
import 'package:aarast_mobile/features/finance/providers/finance_provider.dart';
import 'package:aarast_mobile/features/finance/screens/cost_details_screen.dart';
import 'package:aarast_mobile/features/finance/screens/cost_payment_screens.dart';
import 'package:aarast_mobile/features/finance/screens/money_budget_screen.dart';
import 'package:aarast_mobile/features/finance/screens/money_receipts_screen.dart';
import 'package:aarast_mobile/features/finance/widgets/funding_sheets.dart';
import 'package:aarast_mobile/features/finance/models/budget_category.dart';
import 'package:aarast_mobile/features/finance/screens/budget_category_form_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../support/app_route_table.dart';
import '../../support/app_text_scale.dart';
import '../../support/facts.dart';

void main() {
  group('money detail routes', () {
    test('all detail actions have canonical real routes', () {
      expect(
        AppRouter.moneyCostDetails('plan-1', 'cost-1'),
        '/wedding-plans/plan-1/money/costs/cost-1',
      );
      expect(
        AppRouter.moneyPaymentCreate('plan-1', 'cost-1'),
        '/wedding-plans/plan-1/money/costs/cost-1/payments/create',
      );
      expect(
        AppRouter.moneyPaymentDetails('plan-1', 'payment-1', costId: 'cost-1'),
        '/wedding-plans/plan-1/money/payments/payment-1?costId=cost-1',
      );
      expect(
        AppRouter.moneySchedulePay('plan-1', 'cost-1', 'schedule-1'),
        '/wedding-plans/plan-1/money/costs/cost-1/schedules/schedule-1/pay',
      );
    });
  });

  group('money detail screens at narrow Arabic layout', () {
    testWidgets(
      'detail routes show one retryable load error instead of fake missing data',
      (tester) async {
        final cases =
            <({Widget screen, String errorTitle, String absentTitle})>[
              (
                screen: const CostDetailsScreen(
                  weddingPlanId: 'plan-1',
                  costId: 'cost-1',
                ),
                errorTitle: 'لم نتمكن من التحميل',
                absentTitle: 'هذا الاتفاق لم يعد موجودًا',
              ),
              (
                screen: const RecordCostPaymentScreen(
                  weddingPlanId: 'plan-1',
                  costId: 'cost-1',
                ),
                errorTitle: 'لم نتمكن من التحميل',
                absentTitle: 'هذا الاتفاق لم يعد موجودًا',
              ),
              (
                screen: const CostPaymentDetailsScreen(
                  weddingPlanId: 'plan-1',
                  paymentId: 'payment-1',
                  costId: 'cost-1',
                ),
                errorTitle: 'لم نتمكن من التحميل',
                absentTitle: 'هذه الدفعة لم تعد موجودة',
              ),
              (
                screen: const PayPaymentScheduleScreen(
                  weddingPlanId: 'plan-1',
                  costId: 'cost-1',
                  scheduleId: 'schedule-1',
                ),
                errorTitle: 'لم نتمكن من التحميل',
                absentTitle: 'هذا الموعد لم يعد موجودًا',
              ),
            ];

        for (final item in cases) {
          await _pumpMoneyScreen(
            tester,
            item.screen,
            api: _FailingMoneyDetailsApi(),
          );
          expect(find.text(item.errorTitle), findsOneWidget, reason: '$item');
          expect(find.text(item.absentTitle), findsNothing, reason: '$item');
          expect(find.text('أعد المحاولة'), findsOneWidget, reason: '$item');
          expect(tester.takeException(), isNull, reason: '$item');
        }
      },
    );

    testWidgets(
      'cost details exposes the complete hierarchy without overflow',
      (tester) async {
        await _pumpMoneyScreen(
          tester,
          const CostDetailsScreen(weddingPlanId: 'plan-1', costId: 'cost-1'),
        );

        // c07: the agreement, its payment timeline, receipts and facts.
        expect(find.text('قاعة الحفل'), findsWidgets);
        expect(find.text('الاتفاق'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('money-cost-primary-action')),
          findsOneWidget,
        );

        await tester.tap(find.byTooltip('المزيد'));
        await tester.pumpAndSettle();
        expect(find.text('تعديل الاتفاق'), findsOneWidget);
        expect(find.text('أزل الاتفاق'), findsOneWidget);
        await tester.tapAt(const Offset(8, 8));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(find.text('جدول الدفعات'), 240);
        expect(find.text('جدول الدفعات'), findsOneWidget);
        expect(find.text('أضف موعدًا'), findsOneWidget);

        await tester.scrollUntilVisible(find.text('التفاصيل'), 240);
        expect(find.text('التفاصيل'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('an agreement with payments points to reversing (w23)', (
      tester,
    ) async {
      await _pumpMoneyScreen(
        tester,
        const CostDetailsScreen(weddingPlanId: 'plan-1', costId: 'cost-1'),
      );

      await tester.tap(find.byTooltip('المزيد'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('cost-remove')));
      await tester.pumpAndSettle();

      expect(find.text('لا يمكنك إزالة قاعة الحفل'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('cost-remove-reverseFirst')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('cost-remove-delete')), findsNothing);
      expect(find.byKey(const ValueKey('cost-remove-cancel')), findsNothing);
      // The button names the chosen action, not «متابعة».
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('cost-remove-confirm')),
          matching: find.text('اعكس الدفعة أولًا'),
        ),
        findsOneWidget,
      );
      expect(find.text('متابعة'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    // RA-MO-38 (D85): the dates are the phone's copy; the page says so, as
    // every money screen does, instead of showing them as the server's.
    testWidgets('an agreement read from the phone\'s copy says it is old', (
      tester,
    ) async {
      await _pumpMoneyScreen(
        tester,
        const CostDetailsScreen(weddingPlanId: 'plan-1', costId: 'cost-1'),
        api: _CopyOfDatesApi(),
      );

      expect(find.byType(JourneyListNotice), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('an agreement with no dates offers to add one', (tester) async {
      await _pumpMoneyScreen(
        tester,
        const CostDetailsScreen(weddingPlanId: 'plan-1', costId: 'cost-1'),
        api: _NoEntriesApi(),
      );

      final empty = find.byKey(const ValueKey('cost-schedules-empty'));
      await tester.ensureVisible(empty);
      expect(
        find.descendant(of: empty, matching: find.text('أضف موعدًا')),
        findsOneWidget,
      );
      // Once: the header does not say it again over the empty state.
      expect(find.text('أضف موعدًا'), findsOneWidget);
    });

    testWidgets('payment details stay usable at 320px and 1.3 text scale', (
      tester,
    ) async {
      await _pumpMoneyScreen(
        tester,
        const CostPaymentDetailsScreen(
          weddingPlanId: 'plan-1',
          paymentId: 'payment-1',
          costId: 'cost-1',
        ),
      );

      // c11: the amount, who it went to and when, then «اعكس الدفعة».
      expect(find.text('دفعة قاعة الحفل'), findsOneWidget);
      expect(find.text('الدفعة الأولى'), findsOneWidget);
      expect(find.byKey(const ValueKey('payment-amount-card')), findsOneWidget);
      // UX critique m16: the amount once, not again in words under it.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('payment-amount-card')),
          matching: find.text('دُفعت'),
        ),
        findsOneWidget,
      );
      expect(find.text('لمن'), findsOneWidget);
      expect(find.text('تحويل'), findsOneWidget);

      final reverse = find.byKey(const ValueKey('payment-reverse'));
      await tester.ensureVisible(reverse);
      await tester.pumpAndSettle();
      await tester.tap(reverse);
      await tester.pumpAndSettle();

      // x14 asks in a journey sheet; the reason is required before anything
      // is reversed.
      expect(
        find.byKey(const ValueKey('journey-sheet-handle')),
        findsOneWidget,
      );
      expect(find.text('تعكس الدفعة؟'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('payment-reverse-confirm')));
      await tester.pumpAndSettle();
      expect(find.text('اكتب سبب عكسها'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a reversed payment stays struck through with its reason', (
      tester,
    ) async {
      await _pumpMoneyScreen(
        tester,
        const CostPaymentDetailsScreen(
          weddingPlanId: 'plan-1',
          paymentId: 'payment-1',
          costId: 'cost-1',
        ),
        api: _ReversedPaymentApi(),
      );

      // x14: struck through, why, and nothing left to reverse.
      expect(find.text('عُكست'), findsWidgets);
      expect(find.text('لا تُحسب في أي رقم'), findsOneWidget);
      expect(find.text('سجلتها على الاتفاق الغلط'), findsOneWidget);
      expect(find.byKey(const ValueKey('payment-reverse')), findsNothing);
      expect(
        find.byKey(const ValueKey('payment-record-elsewhere')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('receipts count the payments that have one (w22)', (
      tester,
    ) async {
      final receipts = _ReceiptsFake([]);
      await _pumpMoneyScreen(
        tester,
        MoneyReceiptsScreen(weddingPlanId: 'plan-1', api: receipts),
      );

      expect(find.text('الإيصالات'), findsOneWidget);
      expect(find.text('0 من 1 دفعة لها إيصال'), findsOneWidget);
      expect(
        find.byKey(const Key('receipts-payment-payment-1')),
        findsOneWidget,
      );
      expect(find.textContaining('بدون إيصال'), findsOneWidget);
      expect(tester.takeException(), isNull);

      receipts.items = [
        CostReceipt.fromJson({
          'id': 'r1',
          'weddingCostId': 'cost-1',
          'costPaymentId': 'payment-1',
          'downloadUrl': 'https://media.invalid/r1.png',
          'createdAt': '2026-07-09T09:00:00Z',
        }),
        CostReceipt.fromJson({
          'id': 'r2',
          'weddingCostId': 'cost-1',
          'downloadUrl': 'https://media.invalid/r2.png',
          'createdAt': '2026-07-09T09:00:00Z',
        }),
      ];
      await tester.drag(find.byType(ListView), const Offset(0, 300));
      await tester.pumpAndSettle();

      expect(find.text('1 من 1 دفعة لها إيصال'), findsOneWidget);
      expect(find.textContaining('بدون إيصال'), findsNothing);
      // A receipt kept for the whole agreement shows on its own.
      expect(find.text('للاتفاق كله'), findsOneWidget);
      expect(find.byKey(const Key('receipts-cost-r2')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    // The old payment-dates page is gone: an agreement's dates are listed
    // on its page (c07) and each one changes in its own sheet.
    testWidgets('a pending date opens its sheet on the agreement (c07)', (
      tester,
    ) async {
      final api = _ScheduleRecordingApi();
      await _pumpMoneyScreen(
        tester,
        const CostDetailsScreen(weddingPlanId: 'plan-1', costId: 'cost-1'),
        api: api,
      );

      final row = find.text('الدفعة الثانية');
      await tester.scrollUntilVisible(row, 240);
      await tester.tap(row);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('journey-sheet-handle')),
        findsOneWidget,
      );
      expect(find.text('موعد الدفعة'), findsOneWidget);
      expect(find.text('400'), findsOneWidget);
      expect(find.text('ر.ي'), findsOneWidget);
      expect(find.text('YER'), findsNothing);
      expect(
        find.byKey(const ValueKey('payment-schedule-remove')),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const ValueKey('payment-schedule-amount')),
        '500',
      );
      await tester.tap(find.byKey(const ValueKey('schedule-save')));
      await tester.pumpAndSettle();

      expect(api.updated, ['schedule-1:500']);
      expect(find.text('موعد الدفعة'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    // RA-MO-170: the date read its stored amount on the agreement while its
    // reminder and its pay page asked what the agreement still owes.
    testWidgets('a date reads what it asks now on the agreement', (
      tester,
    ) async {
      await _pumpMoneyScreen(
        tester,
        const CostDetailsScreen(weddingPlanId: 'plan-1', costId: 'cost-1'),
        api: _MoneyDetailsApi(scheduleAmount: '700', scheduleAmountDue: '300'),
      );

      final row = find.text('الدفعة الثانية');
      await tester.scrollUntilVisible(row, 240);
      final entry = find.ancestor(of: row, matching: find.byType(Row)).first;
      expect(
        find.descendant(of: entry, matching: find.textContaining('300')),
        findsWidgets,
      );
      expect(
        find.descendant(of: entry, matching: find.textContaining('700')),
        findsNothing,
      );
    });

    // Walk local_plan_money 2026-12-10: dates of 600,000 and 400,000, with
    // 300,000 paid off the first, read 300,000 and 400,000 = the 700,000
    // left, yet the note said they asked 300,000 more: it summed the dates'
    // own amounts, not what each still asks (D174).
    testWidgets('the dates are over the rest by what they still ask', (
      tester,
    ) async {
      await _pumpMoneyScreen(
        tester,
        const CostDetailsScreen(weddingPlanId: 'plan-1', costId: 'cost-1'),
        api: _MoneyDetailsApi(scheduleAmount: '900', scheduleAmountDue: '300'),
      );
      expect(
        find.byKey(const ValueKey('cost-schedules-over-remaining')),
        findsNothing,
      );
    });

    testWidgets('dates asking more than the rest still say by how much', (
      tester,
    ) async {
      await _pumpMoneyScreen(
        tester,
        const CostDetailsScreen(weddingPlanId: 'plan-1', costId: 'cost-1'),
        api: _MoneyDetailsApi(scheduleAmount: '900'),
      );
      final note = find.byKey(const ValueKey('cost-schedules-over-remaining'));
      await tester.scrollUntilVisible(note, 240);
      expect(
        find.descendant(of: note, matching: find.textContaining('100')),
        findsWidgets,
      );
    });

    testWidgets('removing a date asks once more, then deletes it', (
      tester,
    ) async {
      final api = _ScheduleRecordingApi();
      await _pumpMoneyScreen(
        tester,
        const CostDetailsScreen(weddingPlanId: 'plan-1', costId: 'cost-1'),
        api: api,
      );

      final row = find.text('الدفعة الثانية');
      await tester.scrollUntilVisible(row, 240);
      await tester.tap(row);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('payment-schedule-remove')));
      await tester.pumpAndSettle();

      expect(find.textContaining('تحذف موعد'), findsOneWidget);
      expect(api.deleted, isEmpty);
      await tester.tap(
        find.byKey(const ValueKey('payment-schedule-remove-confirm')),
      );
      await tester.pumpAndSettle();

      expect(api.deleted, ['schedule-1']);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a viewer sees the dates without opening them', (tester) async {
      final viewer = FinanceProvider(_MoneyDetailsApi());
      await viewer.loadMoney('plan-1', canManageMoney: false);
      await _pumpMoneyScreen(
        tester,
        const CostDetailsScreen(weddingPlanId: 'plan-1', costId: 'cost-1'),
        provider: viewer,
      );

      final row = find.text('الدفعة الثانية');
      await tester.scrollUntilVisible(row, 240);
      await tester.tap(row, warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('journey-sheet-handle')), findsNothing);
      expect(find.text('أضف موعدًا'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('linked provider opens its real marketplace profile', (
      tester,
    ) async {
      final router = GoRouter(
        initialLocation: '/cost',
        routes: [
          GoRoute(
            path: '/cost',
            builder: (_, _) => const CostDetailsScreen(
              weddingPlanId: 'plan-1',
              costId: 'cost-1',
            ),
          ),
          GoRoute(
            path: appRoute('/providers/:id'),
            builder: (_, state) => Scaffold(
              body: Text('provider-profile-${state.pathParameters['id']}'),
            ),
          ),
        ],
      );
      await _pumpMoneyRouter(tester, router);

      // The provider's row under «التفاصيل» opens their profile; their
      // name also heads the screen.
      final providerName = find.text('قاعة السعادة').last;
      await tester.ensureVisible(providerName);
      await tester.pumpAndSettle();
      await tester.tap(providerName);
      await tester.pumpAndSettle();

      expect(find.text('provider-profile-provider-1'), findsOneWidget);
      expect(router.state.uri.path, AppRouter.providerDetails('provider-1'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('an agreement from an accepted offer reaches its booking', (
      tester,
    ) async {
      final router = GoRouter(
        initialLocation: '/cost',
        routes: [
          GoRoute(
            path: '/cost',
            builder: (_, _) => const CostDetailsScreen(
              weddingPlanId: 'plan-1',
              costId: 'cost-1',
            ),
          ),
          GoRoute(
            path: appRoute('/wedding-plans/:id/providers/requests'),
            builder: (_, _) => const Scaffold(body: Text('booking-page')),
          ),
        ],
      );
      await _pumpMoneyRouter(
        tester,
        router,
        api: _MoneyDetailsApi(quoteOfferId: 'offer-1'),
      );

      final link = find.byKey(const ValueKey('cost-booking-link'));
      await tester.ensureVisible(link);
      await tester.pumpAndSettle();
      expect(find.text('الحجز والمحادثة'), findsOneWidget);
      await tester.tap(link);
      await tester.pumpAndSettle();

      expect(find.text('booking-page'), findsOneWidget);
      expect(
        router.state.uri.toString(),
        AppRouter.providerRequests('plan-1', itemKey: 'category-1'),
      );
    });

    testWidgets('«أخفِ المبالغ» hides what is left on the payment screen', (
      tester,
    ) async {
      final finance = FinanceProvider(_MoneyDetailsApi())
        ..toggleAmountsVisibility();

      await _pumpMoneyScreen(
        tester,
        const RecordCostPaymentScreen(
          weddingPlanId: 'plan-1',
          costId: 'cost-1',
        ),
        provider: finance,
      );

      expect(find.textContaining(facts('المتبقي عليك ••••')), findsOneWidget);
    });

    // J1-17: the payment screen says whose the rest is, as «الملخص» does.
    testWidgets('someone helping reads the rest as the groom\'s or the '
        'bride\'s on the payment screen', (tester) async {
      await _pumpMoneyScreen(
        tester,
        const RecordCostPaymentScreen(
          weddingPlanId: 'plan-1',
          costId: 'cost-1',
        ),
        profile: JourneyProfile.of(
          planPersona: 'GROOM',
          readerFeminine: true,
          readerIsOwner: false,
        ),
      );
      // The rest and its figure are one fact: its label held together, a
      // break allowed only before the figure (2026-12-09). The space after
      // «عليه» is part of what tells it from «عليها».
      expect(find.textContaining('${facts('المتبقي عليه')} '), findsOneWidget);
      expect(find.textContaining('المتبقي عليك'), findsNothing);
      expect(find.textContaining(facts('المتبقي عليك')), findsNothing);
    });

    testWidgets('a helper who pays too much is told it is more than the '
        'groom\'s rest', (tester) async {
      await _pumpMoneyScreen(
        tester,
        const RecordCostPaymentScreen(
          weddingPlanId: 'plan-1',
          costId: 'cost-1',
        ),
        profile: JourneyProfile.of(
          planPersona: 'GROOM',
          readerFeminine: false,
          readerIsOwner: false,
        ),
      );
      await tester.enterText(find.byType(TextField).first, '999999999');
      await tester.ensureVisible(find.byKey(const ValueKey('payment-save')));
      await tester.tap(find.byKey(const ValueKey('payment-save')));
      await tester.pumpAndSettle();
      expect(find.textContaining('أكثر من المتبقي عليه'), findsOneWidget);
      expect(find.textContaining('المتبقي عليك'), findsNothing);
      expect(find.textContaining(facts('المتبقي عليك')), findsNothing);
    });

    // The design critique's blocker م1 (2026-11-14): the form said «باقي 1.3
    // مليون», refused the 1,300,000 typed from it, and called it more than
    // «1.3 مليون». The amount it checks against is said whole.
    testWidgets('the rest a payment is checked against is said whole', (
      tester,
    ) async {
      await _pumpMoneyScreen(
        tester,
        const RecordCostPaymentScreen(
          weddingPlanId: 'plan-1',
          costId: 'cost-1',
        ),
        api: _BigRestApi(),
      );
      expect(find.textContaining('1,250,000'), findsWidgets);
      expect(find.textContaining('1.3'), findsNothing);

      await tester.enterText(find.byType(TextField).first, '1300000');
      await tester.ensureVisible(find.byKey(const ValueKey('payment-save')));
      await tester.tap(find.byKey(const ValueKey('payment-save')));
      await tester.pumpAndSettle();
      expect(find.textContaining('أكثر من المتبقي'), findsOneWidget);
      expect(find.textContaining('(1,250,000'), findsOneWidget);
      expect(find.textContaining('1.3'), findsNothing);
    });

    testWidgets('a helper in the bride\'s plan reads «المتبقي عليها»', (
      tester,
    ) async {
      await _pumpMoneyScreen(
        tester,
        const RecordCostPaymentScreen(
          weddingPlanId: 'plan-1',
          costId: 'cost-1',
        ),
        profile: JourneyProfile.of(
          planPersona: 'BRIDE',
          readerFeminine: false,
          readerIsOwner: false,
        ),
      );
      expect(find.textContaining('${facts('المتبقي عليها')} '), findsOneWidget);
    });

    // D59: an agreement the family pays is not the owner's to owe.
    testWidgets('the owner reads the family\'s rest as theirs on the '
        'payment screen', (tester) async {
      await _pumpMoneyScreen(
        tester,
        const RecordCostPaymentScreen(
          weddingPlanId: 'plan-1',
          costId: 'cost-1',
        ),
        api: _MoneyDetailsApi(payer: 'FAMILY', payerName: 'الوالد'),
        profile: JourneyProfile.of(
          planPersona: 'GROOM',
          readerFeminine: false,
          readerIsOwner: true,
        ),
      );
      expect(
        find.textContaining('${facts('المتبقي على الوالد')} '),
        findsOneWidget,
      );
      expect(find.textContaining('المتبقي عليك'), findsNothing);
      expect(find.textContaining(facts('المتبقي عليك')), findsNothing);
    });

    testWidgets('the owner reads «المتبقي عليك» on the payment screen', (
      tester,
    ) async {
      await _pumpMoneyScreen(
        tester,
        const RecordCostPaymentScreen(
          weddingPlanId: 'plan-1',
          costId: 'cost-1',
        ),
        profile: JourneyProfile.bride,
      );
      expect(find.textContaining('${facts('المتبقي عليكِ')} '), findsOneWidget);
    });

    testWidgets('«أخفِ المبالغ» hides what the payment form offers', (
      tester,
    ) async {
      final finance = FinanceProvider(_MoneyDetailsApi())
        ..toggleAmountsVisibility();

      await _pumpMoneyScreen(
        tester,
        const RecordCostPaymentScreen(
          weddingPlanId: 'plan-1',
          costId: 'cost-1',
        ),
        provider: finance,
      );

      // Changed on purpose (EXPERIENCE §4, B12): the one mark «•••••••».
      expect(find.text('المتبقي كاملًا · •••••••'), findsOneWidget);
      // No figure is spelled; only the typed field keeps its currency label.
      expect(
        find.textContaining(RegExp(r'\d[\d,.]* *(ألف|مليون)? *ر\.ي')),
        findsNothing,
      );
    });

    testWidgets('«أخفِ المبالغ» hides a scheduled amount and its words', (
      tester,
    ) async {
      final finance = FinanceProvider(_MoneyDetailsApi())
        ..toggleAmountsVisibility();

      await _pumpMoneyScreen(
        tester,
        const PayPaymentScheduleScreen(
          weddingPlanId: 'plan-1',
          costId: 'cost-1',
          scheduleId: 'schedule-1',
        ),
        provider: finance,
      );

      // The field is not filled with the hidden figure; its chip fills it
      // when tapped, on purpose.
      final field = tester.widget<EditableText>(
        find.descendant(
          of: find.byKey(const Key('cost-payment-amount')),
          matching: find.byType(EditableText),
        ),
      );
      expect(field.controller.text, isEmpty);
      // Changed on purpose (EXPERIENCE §4, B12): the one mark «•••••••».
      expect(find.text('المتفق · •••••••'), findsOneWidget);
      expect(find.textContaining('400'), findsNothing);
      expect(find.textContaining('ريال'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('payment-amount-due')));
      await tester.pump();
      expect(field.controller.text, '400');
    });

    testWidgets('«أخفِ المبالغ» hides the budget screen\'s own totals', (
      tester,
    ) async {
      final finance = FinanceProvider(_MoneyDetailsApi())
        ..toggleAmountsVisibility();

      await _pumpMoneyScreen(
        tester,
        const MoneyBudgetScreen(weddingPlanId: 'plan-1'),
        provider: finance,
      );

      expect(find.textContaining('•••• لعرسك'), findsOneWidget);
    });

    // RA-BE-23: the phone opened the currency when no agreement was counted,
    // so a bride with her mahr in (funding, no agreement) could relabel it.
    // The server says when money fixes the currency; the phone reads that.
    for (final locked in [true, false]) {
      testWidgets(
        'the currency follows the server\'s lock (${locked ? 'money recorded' : 'none yet'}), not an agreement count',
        (tester) async {
          final finance = FinanceProvider(
            _NoAgreementApi(currencyLocked: locked),
          );

          await _pumpMoneyScreen(
            tester,
            const MoneyBudgetScreen(weddingPlanId: 'plan-1'),
            provider: finance,
          );
          await tester.tap(find.byKey(const ValueKey('money-budget-reserve')));
          await tester.pumpAndSettle();

          expect(
            find.byKey(const ValueKey('money-budget-currency-locked')),
            locked ? findsOneWidget : findsNothing,
          );
        },
      );
    }

    testWidgets('«أخفِ المبالغ» hides a promise and the cash it changes', (
      tester,
    ) async {
      final finance = FinanceProvider(_MoneyDetailsApi())
        ..toggleAmountsVisibility();

      await _pumpMoneyScreen(
        tester,
        Scaffold(
          body: PledgeCheckSheet(
            source: FundingSource.fromJson(const {
              'id': 'pledge-1',
              'weddingPlanId': 'plan-1',
              'kind': 'GIFT',
              'status': 'PLEDGED',
              'amount': '50000',
              'sourceName': 'العم',
            }),
            currency: 'YER',
            availableCash: '100000',
          ),
        ),
        provider: finance,
      );

      expect(find.textContaining('وعدك بـ ••••'), findsOneWidget);
      expect(find.textContaining('50'), findsNothing);
    });

    testWidgets('an agreement recorded by hand has no booking to reach', (
      tester,
    ) async {
      await _pumpMoneyScreen(
        tester,
        const CostDetailsScreen(weddingPlanId: 'plan-1', costId: 'cost-1'),
      );

      expect(find.byKey(const ValueKey('cost-booking-link')), findsNothing);
    });

    testWidgets(
      'direct payment ignores pending reminders and validates real remainder',
      (tester) async {
        await _pumpMoneyScreen(
          tester,
          const RecordCostPaymentScreen(
            weddingPlanId: 'plan-1',
            costId: 'cost-1',
          ),
        );

        // c06: the header says what is left; the amount is checked
        // against the real remainder only (the 400 reminder holds none).
        expect(find.text('دفعة قاعة الحفل'), findsOneWidget);
        final amount = find.byKey(const Key('cost-payment-amount'));
        expect(amount, findsOneWidget);
        expect(find.text('ر.ي'), findsOneWidget);
        expect(find.text('YER'), findsNothing);
        final save = find.byKey(const ValueKey('payment-save'));

        await tester.enterText(find.byType(EditableText).first, '0');
        await tester.tap(save);
        await tester.pump();
        expect(find.text('اكتب كم دفعت'), findsOneWidget);

        await tester.enterText(find.byType(EditableText).first, '900');
        await tester.tap(save);
        await tester.pump();
        expect(find.textContaining('أكثر من المتبقي عليك'), findsOneWidget);

        await tester.enterText(find.byType(EditableText).first, '500');
        await tester.pump();
        expect(find.textContaining('خمسمئة'), findsOneWidget);
        expect(find.textContaining('أكثر من المتبقي'), findsNothing);

        // «المتبقي كاملًا» fills the whole remainder.
        await tester.tap(
          find.byKey(const ValueKey('payment-amount-remaining')),
        );
        await tester.pump();
        expect(find.text('800'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    // RA-MO-52: the field holds whole riyals; left as it is, the date is
    // paid exactly, fractions and all.
    testWidgets('a date that asks for fractions is paid exactly', (
      tester,
    ) async {
      final api = _FractionDateApi();
      final router = GoRouter(
        initialLocation: '/money',
        routes: [
          GoRoute(
            path: '/money',
            builder: (_, _) => const Scaffold(body: Text('money-page')),
            routes: [
              GoRoute(
                path: 'pay',
                builder: (_, _) => const PayPaymentScheduleScreen(
                  weddingPlanId: 'plan-1',
                  costId: 'cost-1',
                  scheduleId: 'schedule-1',
                ),
              ),
            ],
          ),
        ],
      );
      await _pumpMoneyRouter(tester, router, api: api);
      router.push('/money/pay');
      await tester.pumpAndSettle();
      expect(find.text('يُدفع الموعد كاملًا'), findsOneWidget);
      final save = find.byKey(const ValueKey('payment-save'));
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(api.sent, ['400.50']);
      expect(tester.takeException(), isNull);
    });

    // D106: a date's payment starts at what it asks; less is part of it,
    // more pays it with the rest on the agreement; and its own actions.
    testWidgets(
      'paying a schedule starts at what the date asks, and may differ',
      (tester) async {
        await _pumpMoneyScreen(
          tester,
          const PayPaymentScheduleScreen(
            weddingPlanId: 'plan-1',
            costId: 'cost-1',
            scheduleId: 'schedule-1',
          ),
        );

        final amount = find.byKey(const Key('cost-payment-amount'));
        expect(amount, findsOneWidget);
        expect(find.text('400'), findsOneWidget);
        expect(find.textContaining('المتفق في موعد'), findsOneWidget);
        expect(find.text('يُدفع الموعد كاملًا'), findsOneWidget);
        for (final key in [
          'payment-move',
          'payment-remind',
          'payment-open-cost',
        ]) {
          expect(find.byKey(ValueKey(key)), findsOneWidget, reason: key);
        }

        // Less: part of the date, the rest on the same day.
        await tester.enterText(amount, '100');
        await tester.pump();
        expect(
          find.textContaining('تُسجَّل جزءًا من الموعد، ويبقى عليه 300'),
          findsOneWidget,
        );
        // More (within the 800 left): the date, and 200 off the rest.
        await tester.enterText(amount, '600');
        await tester.pump();
        expect(
          find.textContaining('يُدفع الموعد كاملًا، و200'),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('payment-save')), findsOneWidget);

        // «اتفقتم على موعد آخر؟» opens the new-day sheet over it.
        await tester.ensureVisible(find.byKey(const ValueKey('payment-move')));
        await tester.tap(find.byKey(const ValueKey('payment-move')));
        await tester.pumpAndSettle();
        expect(find.text('اتفقتم على موعد آخر؟'), findsWidgets);
        expect(find.byKey(const ValueKey('money-move-save')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'schedule reminders do not reserve each other and use real remainder',
      (tester) async {
        final api = _ScheduleRecordingApi();
        await _pumpMoneyScreen(
          tester,
          const CostDetailsScreen(weddingPlanId: 'plan-1', costId: 'cost-1'),
          api: api,
        );
        await tester.scrollUntilVisible(find.text('أضف موعدًا'), 240);
        await tester.tap(find.text('أضف موعدًا'));
        await tester.pumpAndSettle();

        final amount = find.byKey(const ValueKey('payment-schedule-amount'));
        final save = find.byKey(const ValueKey('schedule-save'));
        expect(find.text('موعد دفع جديد'), findsOneWidget);
        expect(find.text('ر.ي'), findsOneWidget);
        expect(find.text('YER'), findsNothing);
        // The sheet says what is left on the agreement.
        expect(find.textContaining(facts('المتبقي عليك')), findsOneWidget);

        // 900 is more than the 800 left.
        await tester.enterText(amount, '900');
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(find.textContaining('أكثر من المتبقي عليك'), findsOneWidget);
        expect(find.text('اختر يوم الدفعة'), findsOneWidget);
        expect(api.created, isEmpty);

        // 700 plus the existing 400 reminder may pass the 800 left, because
        // reminders do not reserve money: only the day is missing.
        await tester.enterText(amount, '700');
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(find.textContaining('أكثر من المتبقي عليك'), findsNothing);
        expect(find.text('اختر يوم الدفعة'), findsOneWidget);
        expect(api.created, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('a reversal that fails keeps the sheet and the reason', (
      tester,
    ) async {
      await _pumpMoneyScreen(
        tester,
        const CostPaymentDetailsScreen(
          weddingPlanId: 'plan-1',
          paymentId: 'payment-1',
          costId: 'cost-1',
        ),
        api: _RefusedReversalApi(),
      );
      final reverse = find.byKey(const ValueKey('payment-reverse'));
      await tester.ensureVisible(reverse);
      await tester.pumpAndSettle();
      await tester.tap(reverse);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('payment-reverse-reason')),
          matching: find.byType(EditableText),
        ),
        'على الاتفاق الغلط',
      );
      await tester.tap(find.byKey(const ValueKey('payment-reverse-confirm')));
      await tester.pumpAndSettle();

      expect(find.text(_RefusedReversalApi.refusal), findsOneWidget);
      expect(find.text('تعكس الدفعة؟'), findsOneWidget);
      expect(find.text('على الاتفاق الغلط'), findsOneWidget);
    });

    testWidgets('receipts that could not read money are not «no payments»', (
      tester,
    ) async {
      await _pumpMoneyScreen(
        tester,
        MoneyReceiptsScreen(weddingPlanId: 'plan-1', api: _ReceiptsFake([])),
        api: _FailingMoneyDetailsApi(),
      );

      expect(find.text('لم تسجّل دفعات بعد'), findsNothing);
      expect(find.textContaining('أعد المحاولة'), findsWidgets);
    });

    testWidgets('an item that fails to save says why and keeps the form', (
      tester,
    ) async {
      await _pumpMoneyScreen(
        tester,
        const BudgetCategoryFormScreen(weddingPlanId: 'plan-1'),
        api: _RefusedCategoryApi(),
      );
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('money-category-form-name')),
          matching: find.byType(EditableText),
        ),
        'الذهب',
      );
      await tester.tap(find.byKey(const ValueKey('category-save')));
      await tester.pumpAndSettle();

      expect(find.text(_RefusedCategoryApi.refusal), findsOneWidget);
      expect(find.text('الذهب'), findsOneWidget);
      // A refused save is not a page that failed to refresh.
      expect(find.text('لم نتمكن من تحديثها، وهذه آخر نسخة'), findsNothing);
      await tester.pump(const Duration(seconds: 5));
    });

    // R18: a failed save left the form silent, as if nothing had happened.
    testWidgets('a payment that fails to save says so and keeps the amount', (
      tester,
    ) async {
      await _pumpMoneyScreen(
        tester,
        const RecordCostPaymentScreen(
          weddingPlanId: 'plan-1',
          costId: 'cost-1',
        ),
        api: _RefusedPaymentApi(),
      );
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('cost-payment-amount')),
          matching: find.byType(EditableText),
        ),
        '500',
      );
      await tester.tap(find.byKey(const ValueKey('payment-save')));
      await tester.pumpAndSettle();

      expect(find.text(_RefusedPaymentApi.refusal), findsOneWidget);
      expect(find.byKey(const ValueKey('payment-save')), findsOneWidget);
      expect(find.text('500'), findsOneWidget);
    });
  });
}

Future<void> _pumpMoneyScreen(
  WidgetTester tester,
  Widget screen, {
  FinanceApi? api,
  FinanceProvider? provider,
  JourneyProfile? profile,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 1100);
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ChangeNotifierProvider<FinanceProvider>(
      create: (_) => provider ?? FinanceProvider(api ?? _MoneyDetailsApi()),
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: appTextScaler(1.3)),
          child: child!,
        ),
        home: profile == null
            ? screen
            : JourneyProfileScope(profile: profile, child: screen),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _FailingMoneyDetailsApi extends _MoneyDetailsApi {
  @override
  Future<MoneySummary> getMoneySummary(String planId) async {
    throw const ApiException(
      'تعذر الاتصال بالخادم الحين. تحقق من الاتصال وحاول مرة أخرى.',
      isNetworkFailure: true,
    );
  }
}

/// RA-MO-52: a date that asks for fractions (an older or imported
/// agreement), and what its payment sends.
class _FractionDateApi extends _MoneyDetailsApi {
  _FractionDateApi() : super(scheduleAmount: '400.50');

  final sent = <String?>[];

  @override
  Future<CostPayment> paySchedule({
    required PaymentSchedule schedule,
    required WeddingCost cost,
    DateTime? paidAt,
    String? method,
    String? note,
    String? amount,
  }) async {
    sent.add(amount);
    return CostPayment(
      id: 'payment-fraction',
      costId: cost.id,
      amount: amount ?? schedule.amount,
      paidAt: paidAt ?? DateTime(2026, 7, 14),
    );
  }
}

class _RefusedPaymentApi extends _MoneyDetailsApi {
  static const refusal = 'ما انحفظت الدفعة عند الخادم.';

  @override
  Future<CostPayment> createPayment({
    required WeddingCost cost,
    required String amount,
    DateTime? paidAt,
    String? method,
    String? note,
  }) async {
    throw const ApiException(refusal);
  }
}

/// The server is out of reach: the agreement's dates come from the phone's
/// copy, served without an error (D87), as `FinanceApi` does.
class _CopyOfDatesApi extends _MoneyDetailsApi {
  @override
  Future<List<PaymentSchedule>> getCostSchedules(
    String costId, {
    String? planId,
  }) async {
    OfflineReads.noteCopyServed();
    return super.getCostSchedules(costId, planId: planId);
  }
}

class _NoEntriesApi extends _MoneyDetailsApi {
  @override
  Future<List<CostPayment>> getCostPayments(
    String costId, {
    String? planId,
  }) async => const [];

  @override
  Future<List<PaymentSchedule>> getCostSchedules(
    String costId, {
    String? planId,
  }) async => const [];
}

class _RefusedCategoryApi extends _MoneyDetailsApi {
  static const refusal = 'فيه بند بنفس الاسم.';

  // A new item is saved by replacing the whole budget with it added.
  @override
  Future<MoneyBudgetReplaceResult> replaceMoneyBudget({
    required String planId,
    required String? totalBudget,
    required String currency,
    required List<({String? id, String name, String? allocatedAmount})>
    categories,
    String? expectedBudgetVersion,
    bool? budgetIncludesMahr,
  }) async {
    throw const ApiException(refusal);
  }
}

class _RefusedReversalApi extends _MoneyDetailsApi {
  static const refusal = 'ما انعكست الدفعة عند الخادم.';

  @override
  Future<CostPayment> reversePayment({
    required CostPayment payment,
    required WeddingCost cost,
    required String reason,
  }) async {
    throw const ApiException(refusal);
  }
}

Future<void> _pumpMoneyRouter(
  WidgetTester tester,
  GoRouter router, {
  FinanceApi? api,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(320, 1100);
  addTearDown(tester.view.reset);
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ChangeNotifierProvider<FinanceProvider>(
      create: (_) => FinanceProvider(api ?? _MoneyDetailsApi()),
      child: MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: appTextScaler(1.3)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// An agreement whose rest the tenth of a million would round (critique م1).
class _BigRestApi extends _MoneyDetailsApi {
  @override
  WeddingCost get cost => _bigCost;

  late final WeddingCost _bigCost = WeddingCost(
    id: 'cost-1',
    weddingPlanId: 'plan-1',
    budgetCategoryId: 'category-1',
    title: 'قاعة الحفل',
    totalAmount: '2000000',
    paidAmount: '750000',
    remainingAmount: '1250000',
    status: 'PARTIALLY_PAID',
    agreementDate: DateTime(2026, 6, 24),
    paymentsCount: 1,
  );
}

/// A plan with no agreement; its money is a funding source (the mahr).
class _NoAgreementApi extends _MoneyDetailsApi {
  _NoAgreementApi({required this.currencyLocked});

  final bool currencyLocked;

  @override
  Future<MoneySummary> getMoneySummary(String planId) async {
    return MoneySummary(
      planId: planId,
      currency: 'YER',
      currencyLocked: currencyLocked,
      budget: const MoneyBudgetSummary(total: '5000'),
      permissions: const MoneyPermissions(
        canViewMoney: true,
        canManageMoney: true,
      ),
    );
  }
}

class _MoneyDetailsApi extends FinanceApi {
  _MoneyDetailsApi({
    this.quoteOfferId,
    this.payer,
    this.payerName,
    this.scheduleAmount = '400',
    this.scheduleAmountDue,
  }) : super(ApiClient(tokenProvider: () async => null));

  /// What the date asks now, when the server sends less than its amount.
  final String? scheduleAmountDue;

  static final _now = DateTime(2026, 7, 14, 12);

  final String? quoteOfferId;
  final String? payer;
  final String? payerName;
  final String scheduleAmount;

  late final WeddingCost cost = WeddingCost(
    id: 'cost-1',
    weddingPlanId: 'plan-1',
    budgetCategoryId: 'category-1',
    title: 'قاعة الحفل',
    totalAmount: '1000',
    paidAmount: '200',
    remainingAmount: '800',
    status: 'PARTIALLY_PAID',
    providerId: 'provider-1',
    providerName: 'قاعة السعادة',
    quoteOfferId: quoteOfferId,
    payer: payer,
    payerName: payerName,
    agreementDate: _now.subtract(const Duration(days: 20)),
    note: 'الاتفاق يشمل تجهيز القاعة.',
    paymentsCount: 1,
  );

  final CostPayment payment = CostPayment(
    id: 'payment-1',
    costId: 'cost-1',
    weddingPlanId: 'plan-1',
    amount: '200',
    paidAt: _now.subtract(const Duration(days: 5)),
    method: 'تحويل',
    reversible: true,
    costTitle: 'قاعة الحفل',
  );

  late final PaymentSchedule schedule = PaymentSchedule(
    id: 'schedule-1',
    costId: 'cost-1',
    weddingPlanId: 'plan-1',
    amount: scheduleAmount,
    amountDue: scheduleAmountDue,
    dueDate: _now.add(const Duration(days: 30)),
    status: 'PENDING',
    costTitle: 'قاعة الحفل',
    note: 'الدفعة الثانية',
  );

  @override
  Future<MoneySummary> getMoneySummary(String planId) async {
    return MoneySummary(
      planId: planId,
      currency: 'YER',
      budget: const MoneyBudgetSummary(total: '5000'),
      costs: const MoneyCostsSummary(
        total: '1000',
        paid: '200',
        outstanding: '800',
        count: 1,
      ),
      permissions: const MoneyPermissions(
        canViewMoney: true,
        canManageMoney: true,
      ),
    );
  }

  @override
  Future<List<BudgetCategory>> getBudgetCategories(String planId) async {
    return [
      BudgetCategory(
        id: 'category-1',
        weddingPlanId: planId,
        name: 'القاعات',
        allocatedAmount: '2000',
      ),
    ];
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
  }) async {
    return FinancePage(
      items: [cost],
      page: 1,
      pageSize: 30,
      total: 1,
      totalPages: 1,
    );
  }

  @override
  Future<FinancePage<CostPayment>> getPlanPayments(
    String planId, {
    int page = 1,
    int limit = 30,
  }) async {
    return FinancePage(
      items: [payment],
      page: 1,
      pageSize: 30,
      total: 1,
      totalPages: 1,
    );
  }

  @override
  Future<List<PaymentSchedule>> getDuePaymentSchedules(String planId) async {
    return [schedule];
  }

  @override
  Future<List<CostPayment>> getCostPayments(
    String costId, {
    String? planId,
  }) async {
    return [payment];
  }

  @override
  Future<List<PaymentSchedule>> getCostSchedules(
    String costId, {
    String? planId,
  }) async {
    return [schedule];
  }
}

/// Records what the payment-date sheet sends.
class _ScheduleRecordingApi extends _MoneyDetailsApi {
  final created = <String>[];
  final updated = <String>[];
  final deleted = <String>[];

  @override
  Future<PaymentSchedule> createSchedule({
    required WeddingCost cost,
    required String amount,
    required DateTime dueDate,
    String? note,
  }) async {
    created.add('${cost.id}:$amount');
    return schedule;
  }

  @override
  Future<PaymentSchedule> updateSchedule({
    required PaymentSchedule schedule,
    required WeddingCost cost,
    required String amount,
    required DateTime dueDate,
    String? note,
    Object? remindAt,
  }) async {
    updated.add('${schedule.id}:$amount');
    return schedule;
  }

  @override
  Future<void> deleteSchedule(PaymentSchedule schedule) async {
    deleted.add(schedule.id);
  }
}

/// x14: payment-1 was reversed; its reversal entry keeps the reason.
class _ReversedPaymentApi extends _MoneyDetailsApi {
  @override
  CostPayment get payment => CostPayment(
    id: 'payment-1',
    costId: 'cost-1',
    weddingPlanId: 'plan-1',
    amount: '200',
    paidAt: DateTime(2026, 7, 9, 12),
    method: 'تحويل',
    reversedById: 'reversal-1',
    costTitle: 'قاعة الحفل',
  );

  CostPayment get reversal => CostPayment(
    id: 'reversal-1',
    costId: 'cost-1',
    weddingPlanId: 'plan-1',
    amount: '-200',
    paidAt: DateTime(2026, 7, 10, 12),
    entryType: 'REVERSAL',
    reversalOfId: 'payment-1',
    note: 'سجلتها على الاتفاق الغلط',
    costTitle: 'قاعة الحفل',
  );

  @override
  Future<FinancePage<CostPayment>> getPlanPayments(
    String planId, {
    int page = 1,
    int limit = 30,
  }) async {
    return FinancePage(
      items: [payment, reversal],
      page: 1,
      pageSize: 30,
      total: 2,
      totalPages: 1,
    );
  }

  @override
  Future<List<CostPayment>> getCostPayments(
    String costId, {
    String? planId,
  }) async {
    return [payment, reversal];
  }
}

class _ReceiptsFake extends CostReceiptsApi {
  _ReceiptsFake(this.items) : super(ApiClient(tokenProvider: () async => null));

  List<CostReceipt> items;

  @override
  Future<List<CostReceipt>> list(String costId) async =>
      items.where((receipt) => receipt.weddingCostId == costId).toList();
}
