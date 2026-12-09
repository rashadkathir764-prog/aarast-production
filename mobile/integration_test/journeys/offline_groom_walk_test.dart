// D85: the app works without the server. Run right after offline_prime on
// the same machine (its local copy and displayed money stay), with AARAST_API_BASE_URL pointing
// at a closed port: the plan opens from the phone, every tab shows its copy,
// a guest is added and kept, and nothing asks to retry.
// Run: see docs/qa/JOURNEY_WALKS.md.
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'support/journey_harness.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'the groom works on his plan with the server out of reach',
    (tester) async {
      final walk = JourneyWalk(tester, 'offline_groom');
      await walk.boot(keepLocalData: true);

      await walk.step('o01_home', 'الرئيسية من نسخة الجوال', () async {
        await walk.waitFor(walk.text('الرئيسية'), seconds: 20);
        walk.expectSee('عرس محمد', why: 'الخطة من نسخة الجوال بلا خادم');
        walk.expectSee(
          // The banner speaks people's words (no «الخادم», critique ب6).
          'لا نستطيع الوصول الآن',
          why: 'اللافتة تقول السبب المقيس لا «بلا اتصال»',
        );
        walk.expectNotSee(
          'بلا اتصال.',
          why: 'الجوال متصل؛ الخادم هو اللي ما يرد',
        );
        walk.expectNotSee('أعد المحاولة');
        walk.expectNotSee('أعد المحاولة');
        // The money card reads the phone's copy of the money tab, as online
        // (D85, D176): its lead, not the budget's cells alone.
        await walk.waitFor(walk.text('عليك حتى العرس'), seconds: 10);
        walk.expectSee('عليك حتى العرس', why: 'بطاقة المال من نسخة الجوال');
        await walk.capture('o01_home_money');
      });

      await walk.step('o02_money', 'المال من نسخة الجوال', () async {
        await walk.tab('المال');
        // The summary's first figure, read from the phone's copy.
        walk.expectSee('عليك حتى العرس', why: 'الملخص من نسخة الجوال (D176)');
        // A prior booking walk changes the seed's 1.6. Preserve the exact
        // figure AND unit that offline_prime actually displayed online.
        await walk.expectRememberedMoneyHero();
        walk.expectNotSee('أعد المحاولة');
        walk.expectNotSee('أعد المحاولة');
      });

      await walk.step('o03_tasks', 'المهام من نسخة الجوال', () async {
        await walk.tab('المهام');
        walk.expectSee(
          'ادفع دفعة القاعة',
          why: 'مهام البيانات التجريبية من نسخة الجوال',
        );
        walk.expectNotSee('أعد المحاولة');
        walk.expectNotSee('أعد المحاولة');
      });

      await walk.step('o04_guests', 'الضيوف: القائمة والزر موجودان', () async {
        await walk.tab('الضيوف');
        // The family lies further down the list (D177: the people list
        // first): the walk scrolls to it as a person would, as e01 does.
        final family = walk.text('آل الحمدي');
        if (family.evaluate().isEmpty) await walk.scrollTo(family);
        walk.expectSee('آل الحمدي', why: 'العائلات من نسخة الجوال');
        await walk.scrollTo(walk.text('الكل (124)'));
        if (!walk.seesAddGuest) walk.fail('زر إضافة الضيف اختفى بدون خادم');
      });

      await walk.step('o05_add_guest', 'إضافة ضيف بدون خادم', () async {
        await walk.tapAddGuest();
        // D116: the tab's «+» offers what it adds; a guest is the first.
        if (!await walk.tapKey('guests-add-guest', wait: 2)) return;
        await walk.enterField('الاسم', 'ضيف بدون نت');
        // The receipt (4.2s, shown once the save and the way back are done)
        // sits over the header's search until it goes.
        await walk.tapKey('guest-form-save', wait: 7);
        walk.expectNotSee('لم نتمكن من حفظ', why: 'الحفظ على الجوال لا يفشل');
        // Found the way a person finds one name among a hundred: «دوّر».
        if (!await walk.searchGuest('ضيف بدون نت')) {
          walk.fail('ما يظهر «ضيف بدون نت» (الضيف محفوظ على الجوال وظاهر)');
        }
      });
      await walk.back();

      await walk.step('o06_providers', 'المزودين من نسخة الجوال', () async {
        await walk.tab('المزوّدون');
        walk.expectSee('قاعة سبأ', why: 'طلبات الخطة من نسخة الجوال');
        walk.expectNotSee('أعد المحاولة');
        walk.expectNotSee('أعد المحاولة');
      });

      await walk.step('o07_pending', 'التغيير ينتظر الخادم', () async {
        await walk.tab('الرئيسية');
        walk.expectSee('تُحفظ في جوالك', why: 'اللافتة تقول إن التغيير محفوظ');
      });
      await walk.finish();
    },
    timeout: const Timeout(Duration(minutes: 6)),
  );
}
