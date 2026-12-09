// A new groom from the first screen, and this walk SAVES: a plan, an account,
// an agreement, a payment, a guest and a task, then checks each one reached
// the screens that should know about it. These are the tasks real people get
// in stage 4 (D67), so a step that stops here would stop them too.
// Run: see docs/qa/JOURNEY_WALKS.md («إعادة التشغيل»).
import 'package:aarast_mobile/core/utils/arabic_date_formatter.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'support/journey_harness.dart';

/// The new account's password (D194): a throwaway account on the walks'
/// own local database, made fresh by each run.
const _walkPassword = 'walk-groom-2026';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'fresh groom: first screen to a plan with money, guests and tasks',
    (tester) async {
      final walk = JourneyWalk(tester, 'fresh_groom');
      final stamp = DateTime.now().millisecondsSinceEpoch % 10000000;
      final phone = '77${stamp.toString().padLeft(7, '0')}';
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

      await walk.step('a01_start', 'أول شاشة: أبدأ خطة عرسي', () async {
        await walk.tapKey('door-plan');
      });

      await walk.step('a02_whose', 'العريس', () async {
        await walk.tapKey('persona-groom');
      });

      // The screen shows this month and the five after it, so the walk
      // picks the month after next and the 15th in it, whatever today is.
      final now = DateTime.now();
      final weddingMonth = DateTime(now.year, now.month + 2);
      final weddingDay = DateTime(weddingMonth.year, weddingMonth.month, 15);

      await walk.step('a03_name_date', 'الاسم والشهر', () async {
        await fillNth(0, 'سامي');
        walk.expectSee('اسم خطتك', why: 'الاسم يرسم عنوان الخطة');
        await walk.tapText(arabicMonthName(weddingMonth.month));
        // The month opens its calendar; a person picks the day. Each day
        // names itself for the screen reader, so the Hijri captions are
        // never mistaken for it.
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
        walk.expectSee(
          formatArabicDayMonth(weddingDay),
          why: 'اليوم المختار يظهر قبل «التالي»',
        );
        await walk.tapText('التالي');
        walk.expectSee('أين العرس', why: 'الاسم والموعد وصّلا للسؤال الثاني');
      });

      await walk.step('a05_place_budget', 'المدينة والميزانية', () async {
        await walk.tapText('صنعاء');
        await fillNth(0, '5000000');
        await walk.tapText('التالي');
        walk.expectSee(
          'هل اتفقتم على المهر؟',
          why: 'المدينة والميزانية وصّلتا للمهر',
        );
      });

      await walk.step('a06_mahr', 'المهر', () async {
        walk.note(walk.visibleTexts().take(12).join(' · '));
        await fillNth(0, '2000000');
        // D114: the mahr screen asks whether the budget holds the mahr, and
        // «التالي» waits for the answer. This plan keeps them apart.
        await walk.tapText('لا، المهر وحده', wait: 1);
        await walk.tapText('التالي');
        walk.expectSee('خطتك جاهزة', why: 'المهر وصّل لشاشة «جاهزة»');
        // D173: the amounts as typed, whole.
        walk.expectSee('الميزانية 5,000,000', why: 'الميزانية التي كُتبت تظهر');
        walk.expectSee('المهر 2,000,000', why: 'المهر الذي كُتب يظهر');
      });

      await walk.step('a08_ready', 'خطتك جاهزة', () async {
        // The button speaks to him, as the home's «احفظ خطتك…» does.
        walk.expectSee('احفظ خطتك');
        await walk.tapText('احفظ خطتك', wait: 3);
      });

      await walk.step('a08b_register', 'إنشاء الحساب', () async {
        // D75: the name comes from the plan; the number and, since D194, a
        // password are asked. The number comes first, the password under it.
        final fields = find.byType(EditableText).evaluate().length;
        walk.note('حقول التسجيل: $fields');
        await fillNth(0, phone);
        await tester.enterText(
          find.byKey(const ValueKey('register-password')),
          _walkPassword,
        );
        await tester.pump(const Duration(milliseconds: 200));
        await walk.tapKey('register-submit', wait: 5);
      });

      await walk.step(
        'a09_code_burned',
        'رمز غلط خمس مرات ثم الصحيح',
        () async {
          if (!walk.sees('لم يصلني الرمز')) {
            walk.fail('ما طلب رمز واتساب');
            return;
          }
          // Five wrong codes use the code up on the server; the right one
          // then fails too, and the screen must say so, not «غلط» (J1-03).
          // The field is disabled while a code is being checked, and a code
          // typed then is dropped: a slow answer once let the fifth wrong
          // code fall, so the right one passed after only four. Each code
          // waits for the field to take input again.
          final codeFieldReady = find.byWidgetPredicate(
            (widget) => widget is EditableText && !widget.readOnly,
          );
          for (var attempt = 0; attempt < 5; attempt++) {
            await walk.waitFor(codeFieldReady, seconds: 15);
            await tester.enterText(
              find.byType(EditableText).first,
              '00000$attempt',
            );
            await walk.settle(seconds: 2.5);
          }
          await walk.waitFor(codeFieldReady, seconds: 15);
          await tester.enterText(find.byType(EditableText).first, devOtpCode);
          await walk.settle(seconds: 3);
          walk.note(walk.visibleTexts().take(12).join(' · '));
          walk.expectSee(
            'انتهى',
            why: 'الرمز المستنفد يُقال إنه انتهى، لا إنه غلط فقط',
          );
        },
      );

      await walk.step('a09_resend', 'أرسله مجددًا بعد العدّاد', () async {
        final resend = find.text('أرسله مجددًا');
        if (!await walk.waitFor(resend, seconds: 75)) {
          walk.fail('زر «أرسله مجددًا» ما ظهر بعد انتهاء العدّاد');
          return;
        }
        await tester.tap(resend.first, warnIfMissed: false);
        await walk.settle(seconds: 4);
        walk.expectNotSee('انتهى', why: 'رمز جديد يمسح رسالة الرمز القديم');
      });

      await walk.step('a09_otp', 'رمز التحقق', () async {
        if (!walk.sees('لم يصلني الرمز')) {
          walk.fail('ما طلب رمز واتساب');
          return;
        }
        // Six digits sign in and save the plan on their own (D75). The
        // field was cleared by the resend, so it is focused first.
        final field = find.byKey(const Key('otp-code-field'));
        await tester.tap(field, warnIfMissed: false);
        await walk.settle(seconds: 1);
        await tester.enterText(field, devOtpCode);
        // The plan saves into the account under «نحفظ … في حسابك», then the
        // home opens. A cold server took 17 s where a warm one takes 6, so
        // the walk waits for the home itself, not a fixed time.
        await walk.waitFor(find.textContaining('أهلًا'), seconds: 40);
      });

      await walk.step('b01_home', 'الرئيسية بعد الحفظ', () async {
        walk.expectSee('أهلًا');
        walk.expectSee('سامي');
      });

      await walk.step('c01_money', 'المال قبل أي شيء', () async {
        await walk.tab('المال');
        walk.expectSee('2,000,000', why: 'المهر وصل الخادم');
        // D109: the budget heads «البنود»; on «الملخص» it is in the whole
        // picture at the bottom, out of the list's built rows.
        await walk.tapText('البنود', wait: 2.5);
        walk.expectSee('5,000,000', why: 'الميزانية وصلت الخادم (C2)');
      });

      await walk.step('c10_add_cost', 'سجّل اتفاقًا: القاعة', () async {
        // The floating button (it names its four choices since 2026-11-17),
        // then the agreement on the sheet it opens.
        // By its key: the button folds its words away once the list runs
        // under it (PlanShellChrome), as on the items list here.
        await walk.tapKey('aarast-quick-action', wait: 2);
        await walk.tapText('إضافة اتفاق', last: true, wait: 3);
        walk.note(walk.visibleTexts().take(20).join(' · '));
      });

      await walk.step('c10_save_cost', 'احفظ الاتفاق', () async {
        final title = find.byKey(const ValueKey('cost-title'));
        // At 320 and text 1.3 the name lies under the item's chips.
        if (title.evaluate().isEmpty) await walk.scrollTo(title);
        if (title.evaluate().isEmpty) {
          walk.fail('ما فيه حقل اسم الاتفاق');
          return;
        }
        await walk.tapText('قاعة أو مخدرة الرجال', wait: 1);
        // Each field by its own label: at 320 and text 1.3 the first field
        // built is not always «بكم اتفقت؟».
        await walk.enterField('بكم اتفقت؟', '1000000');
        // The name by its key: its label is copy, and copy changes.
        final name = find
            .descendant(of: title, matching: find.byType(EditableText))
            .first;
        await tester.ensureVisible(name);
        await tester.pump(const Duration(milliseconds: 150));
        await tester.enterText(name, 'قاعة التجربة');
        await tester.pump(const Duration(milliseconds: 200));
        await walk.tapKey('cost-save', wait: 5);
        walk.note(walk.visibleTexts().take(20).join(' · '));
      });

      await walk.step('c02_items', 'الاتفاق ظهر في البنود', () async {
        await walk.tab('المال');
        await walk.tapText('البنود', required: false);
        // The row carries the item's name, and opens the item's page.
        walk.expectSee('قاعة أو مخدرة الرجال');
        walk.expectSee(
          '1,000,000',
          why: 'الاتفاق الجديد ظهر بمبلغه، لا اسم البند فقط',
        );
      });

      await walk.step('c07_item', 'افتح البند', () async {
        await walk.tapText('قاعة أو مخدرة الرجال', wait: 3);
        // The item's page lists its agreement by the name it was saved with.
        walk.expectSee('قاعة التجربة');
        walk.note(walk.visibleTexts().take(24).join(' · '));
      });

      await walk.step('c06_pay', 'سجّل دفعة', () async {
        await walk.tapText('سجّل دفعة', required: false, wait: 3) ||
            await walk.tapText('سجّل الدفعة', wait: 3);
        final amount = find.byType(EditableText);
        if (amount.evaluate().isNotEmpty) await fillNth(0, '250000');
        walk.note(walk.visibleTexts().take(20).join(' · '));
        await walk.tapText('حفظ الدفعة', wait: 5);
      });

      await walk.step('c07_after_pay', 'الباقي نزل في الاتفاق', () async {
        walk.expectSee('750,000');
      });

      await walk.step('c01_after_pay', 'الملخص يعرف الدفعة', () async {
        await walk.back();
        await walk.tab('المال');
        await walk.tapText('الملخص', required: false);
        walk.note(walk.visibleTexts().take(24).join(' · '));
        // D59: what is left on him is the agreement less what he paid; the
        // approved card names it «عليك حتى العرس» (D176, D184 (5)).
        walk.expectSee('عليك حتى العرس');
        walk.expectSee('2,750,000', why: 'مهر 2,000,000 وباقي القاعة 750,000');
        walk.expectSee('750,000', why: 'الباقي عليه نزل بالدفعة كاملة');
      });

      await walk.step('e06_add_guest', 'أضف ضيفًا', () async {
        await walk.tab('الضيوف');
        await walk.tapText('ضيف واحد', wait: 3);
        walk.note(walk.visibleTexts().take(16).join(' · '));
      });

      await walk.step('e06_save_guest', 'احفظ الضيف', () async {
        await fillNth(0, 'ضيف التجربة');
        await walk.tapKey('guest-form-save', wait: 4);
        walk.note(walk.visibleTexts().take(16).join(' · '));
      });

      await walk.step('e01_guest_seen', 'الضيف ظهر', () async {
        await walk.tab('الضيوف');
        walk.note(walk.visibleTexts().take(16).join(' · '));
      });

      await walk.step('d02_add_task', 'أضف مهمة', () async {
        await walk.tab('المهام');
        walk.note(walk.visibleTexts().take(16).join(' · '));
        await walk.tapText('أضف مهمة', required: false, wait: 3) ||
            await walk.tapText('إضافة مهمة', wait: 3);
        final title = find.byKey(const ValueKey('task-title'));
        if (title.evaluate().isEmpty) {
          walk.fail('ما فتحت شاشة إضافة المهمة');
          return;
        }
        await tester.enterText(
          find.descendant(of: title, matching: find.byType(EditableText)).first,
          'مهمة التجربة',
        );
        await tester.pump(const Duration(milliseconds: 200));
        await walk.tapText('حفظ', required: false, last: true, wait: 4) ||
            await walk.tapText('أضف', last: true, wait: 4);
      });

      await walk.step('d01_task_seen', 'المهمة ظهرت', () async {
        await walk.tab('المهام');
        walk.expectSee('مهمة التجربة');
      });

      await walk.step('b02_home_after', 'الرئيسية تعرف كل هذا', () async {
        await walk.tab('الرئيسية');
        walk.note(walk.visibleTexts().take(30).join(' · '));
        // D135: the card is one height, so «اتفقت على» and «دفعت» live in
        // the money tab. The home knows the payment by what is left on him:
        // the mahr's 2,000,000 and the hall's 750,000 after the 250,000.
        walk.expectSee(
          '2,750,000',
          why:
              'الرئيسية تعرف الاتفاق والدفعة: مهر 2,000,000 وباقي القاعة 750,000',
        );
        walk.expectColumn(
          'متاح منها',
          '4',
          why: 'الاتفاق نزل من الميزانية (R1)',
        );
        // The home's card is the money summary's hero (D176, D184 (5)); its
        // «منها المهر» line belonged to the card before it, and is kept only
        // where the money tab cannot be read.
        walk.expectSee('عليك حتى العرس', why: 'كرت المال المعتمد في الرئيسية');
        walk.expectNotSee('ابدأ قائمة الضيوف', why: 'أضفنا ضيفًا (R1)');
        // D116: the guest got no invitation, so nobody is waited on.
        walk.expectSee('1 بلا دعوة', why: 'الضيف لم تصله دعوة، كما في الضيوف');
        walk.expectNotSee('لم يردّوا', why: 'لا أحد وصلته دعوة لينتظر ردّه');
      });

      await walk.finish();
    },
    timeout: const Timeout(Duration(minutes: 15)),
  );
}
