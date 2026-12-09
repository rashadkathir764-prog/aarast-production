// A groom who starts his plan on the phone and does not save it to an
// account yet («لاحقًا، سأتصفح أولًا»): his money lives on the phone only.
// He records a hall of 1,000,000, pays 300,000 on it, then writes two
// payment dates, 600,000 and then 400,000. The dates must read
// as the account reads them (D174, MODEL R2): the payment comes off the
// earliest date, so it asks for 300,000 and the next for its 400,000, not
// 600,000 and 400,000 for the 700,000 still owed (review 2026-12-09).
// Run: see docs/qa/JOURNEY_WALKS.md («إعادة التشغيل»). It writes nothing on
// the server.
import 'package:aarast_mobile/core/utils/arabic_date_formatter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'support/journey_harness.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'a plan kept on the phone reads its payment dates as the account does',
    (tester) async {
      final walk = JourneyWalk(tester, 'local_plan_money');
      await walk.boot();

      Future<void> fillNth(int index, String value) async {
        final fields = find.byType(EditableText);
        if (fields.evaluate().length <= index) {
          walk.fail('ما فيه حقل رقم ${index + 1}');
          return;
        }
        await tester.enterText(fields.at(index), value);
        await tester.pump(const Duration(milliseconds: 200));
      }

      final now = DateTime.now();
      final weddingMonth = DateTime(now.year, now.month + 2);
      final weddingDay = DateTime(weddingMonth.year, weddingMonth.month, 15);

      await walk.step('a01_plan', 'خطة على الجوال بلا حساب', () async {
        await walk.tapKey('door-plan');
        await walk.tapKey('persona-groom');
        await fillNth(0, 'ماجد');
        await walk.tapText(arabicMonthName(weddingMonth.month));
        final day = find.bySemanticsLabel(
          RegExp(RegExp.escape(formatArabicWeekdayDayMonth(weddingDay))),
        );
        if (day.evaluate().isEmpty) {
          walk.fail(
            'ما فيه يوم ${formatArabicDayMonth(weddingDay)} في التقويم',
          );
          return;
        }
        await tester.tap(day.first, warnIfMissed: false);
        await walk.settle(seconds: 1.5);
        await walk.tapText('التالي');
        await walk.tapText('صنعاء');
        await fillNth(0, '5000000');
        await walk.tapText('التالي');
        await fillNth(0, '2000000');
        await walk.tapText('لا، المهر وحده', wait: 1);
        await walk.tapText('التالي');
        walk.expectSee('خطتك جاهزة');
        await walk.tapKey('ready-later', wait: 4);
        walk.expectSee('ماجد', why: 'الخطة فتحت على الجوال بلا حساب');
      });

      await walk.step('b01_hall', 'اتفاق القاعة بمليون', () async {
        await walk.tab('المال');
        await walk.tapText('البنود', required: false, wait: 2);
        await walk.tapKey('aarast-quick-action', wait: 2);
        await walk.tapText('إضافة اتفاق', last: true, wait: 3);
        final title = find.byKey(const ValueKey('cost-title'));
        if (title.evaluate().isEmpty) await walk.scrollTo(title);
        if (title.evaluate().isEmpty) {
          walk.fail('ما فيه حقل اسم الاتفاق');
          return;
        }
        await walk.tapText('قاعة أو مخدرة الرجال', wait: 1);
        await walk.enterField('بكم اتفقت؟', '1000000');
        final name = find
            .descendant(of: title, matching: find.byType(EditableText))
            .first;
        await tester.ensureVisible(name);
        await tester.pump(const Duration(milliseconds: 150));
        await tester.enterText(name, 'قاعة الجوال');
        await tester.pump(const Duration(milliseconds: 200));
        await walk.tapKey('cost-save', wait: 4);
      });

      await walk.step('b02_open', 'افتح الاتفاق', () async {
        await walk.tab('المال');
        await walk.tapText('البنود', required: false, wait: 2);
        await walk.tapText('قاعة أو مخدرة الرجال', wait: 3);
        await walk.tapText('قاعة الجوال', wait: 3);
        walk.note(walk.visibleTexts().take(24).join(' · '));
      });

      Future<void> addDate(String amount) async {
        final add = find.textContaining('أضف موعدًا');
        if (add.evaluate().isEmpty) await walk.scrollTo(add);
        await walk.tapText('أضف موعدًا', last: true, wait: 2);
        final field = find.descendant(
          of: find.byKey(const ValueKey('payment-schedule-amount')),
          matching: find.byType(EditableText),
        );
        if (field.evaluate().isEmpty) {
          walk.fail('ما فتحت ورقة الموعد');
          return;
        }
        await tester.enterText(field.first, amount);
        await tester.pump(const Duration(milliseconds: 200));
        await walk.tapKey('payment-schedule-date', wait: 2);
        // The calendar opens on today; today is the date.
        await walk.tapText('حسنًا', last: true, wait: 1.5) ||
            await walk.tapText('موافق', last: true, wait: 1.5);
        await walk.tapKey('schedule-save', wait: 3);
      }

      await walk.step('d01_pay', 'دفعة 300,000 على الاتفاق', () async {
        final pay = find.textContaining('سجّل دفعة');
        if (pay.evaluate().isEmpty) await walk.scrollTo(pay);
        await walk.tapText('سجّل دفعة', required: false, wait: 3) ||
            await walk.tapText('سجّل الدفعة', wait: 3);
        walk.note(walk.visibleTexts().take(20).join(' · '));
        // The sheet may offer the earliest date; the payment is straight on
        // the agreement.
        await walk.tapText('دفعة على الاتفاق', required: false, wait: 1);
        await fillNth(0, '300000');
        await walk.tapText('حفظ الدفعة', wait: 4);
      });

      await walk.step('c01_dates', 'موعدان: 600,000 ثم 400,000', () async {
        await addDate('600000');
        await addDate('400000');
      });

      await walk.step('d02_dates_after', 'الموعدان بعد الدفعة', () async {
        walk.note(walk.visibleTexts().take(30).join(' · '));
        walk.expectSee('700,000', why: 'الباقي على الاتفاق بعد 300,000');
        walk.expectSee('300,000', why: 'أقدم موعد يطلب ما بقي عليه بعد الدفعة');
        walk.expectSee('400,000', why: 'الموعد الثاني بمبلغه كما هو');
        if (walk.sees('600,000')) {
          walk.fail(
            'أقدم موعد ما زال يطلب 600,000 والباقي على الاتفاق 700,000',
          );
        }
        // 300,000 + 400,000 is exactly the 700,000 left: no «over» note
        // (it once summed the dates' own 600,000 + 400,000).
        if (walk.sees('أكثر من المتبقي')) {
          walk.fail('تحذير «أكثر من المتبقي» والمواعيد تساوي المتبقي');
        }
      });

      await walk.finish();
    },
    timeout: const Timeout(Duration(minutes: 10)),
  );
}
