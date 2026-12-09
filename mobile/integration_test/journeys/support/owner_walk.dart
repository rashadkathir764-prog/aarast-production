// The plan owner's walk (groom محمد, bride سلمى): home and its mahr card →
// money (the mahr beside the wedding, its section, who paid what) → items,
// payment, funding and the loan → tasks and the late one → guests →
// providers (explore, a provider's page, the quote request, compare offers,
// a booked service, chats) → account (plans, postpone, lock, help, notices)
// → logout. Numbers are the demo seed's (docs/qa/DEMO_DATA.md,
// backend/prisma/demo-seed/plan-data.ts).
//
// Nothing is submitted: sheets and forms are opened, photographed and left,
// so the seed stays as it was and the walk can be rerun.
import 'package:aarast_mobile/core/utils/arabic_date_formatter.dart';
import 'package:aarast_mobile/core/utils/plan_day.dart';
import 'package:flutter/foundation.dart' show ValueKey;
import 'package:flutter_test/flutter_test.dart';

import 'journey_harness.dart';

/// The seed puts the rest of the mahr three weeks after the day it ran, and
/// counts that day in Sana'a (`demo-seed/support.ts` `today()`): the phone's
/// own calendar is a day behind it from 21:00 UTC on a machine set to UTC.
String get mahrRestDay =>
    formatArabicDayMonth(sanaaToday().add(const Duration(days: 21)));

class OwnerPersona {
  const OwnerPersona({
    required this.journey,
    required this.phone,
    required this.firstName,
    required this.planName,
    required this.guestsTab,
    required this.hallItem,
    required this.hallProvider,
    required this.itemNames,
    required this.otherPlanName,
    required this.fundingNames,
    required this.loanSource,
    required this.lateTask,
    required this.guestFamily,
    required this.otherPlanRole,
    required this.agreed,
    required this.paid,
    required this.left,
    required this.wholeLeft,
    required this.inHand,
    required this.promised,
    required this.fundingAmounts,
    required this.familyPayer,
    required this.mahr,
  });

  final String journey;
  final String phone;
  final String firstName;
  final String planName;

  /// «الضيوف» for him, «الضيفات» for her (JourneySection.guests).
  final String guestsTab;

  /// The hall's item and its provider in this plan's words.
  final String hallItem;
  final String hallProvider;

  /// The items as the design names them (c02): the item, not the provider.
  final List<String> itemNames;

  /// The other plan this account sees on «اختر المسار» and in «خططك», and
  /// the words that must describe this person's place in it.
  final String otherPlanName;
  final String otherPlanRole;

  final List<String> fundingNames;
  final String loanSource;
  final String lateTask;
  final String guestFamily;

  /// The money as the seed leaves it (DEMO_DATA.md): the wedding items'
  /// agreements (the mahr apart), what the owner's own money paid (his
  /// mahr included), in hand and promised (her mahr received and its rest
  /// included), the sources' amounts, and the family payer of the hall and
  /// the lunch. [inHand] and [promised] are millions.
  final String agreed;
  final String paid;

  /// What is left on the owner (D59: the family's share apart), and on
  /// every agreement, the family's share included.
  final String left;
  final String wholeLeft;
  final String inHand;
  final String promised;
  final List<String> fundingAmounts;
  final String familyPayer;

  /// The mahr's words on each screen of his or her side (B5, D55).
  final MahrWalkWords mahr;

  /// Her plan speaks to her (D-profile words): picks his or her phrase.
  bool get bride => journey == 'bride';
  String say(String his, String hers) => bride ? hers : his;
}

/// The mahr as each side reads it: the groom hands it to the bride's
/// family, the bride receives it from the groom.
class MahrWalkWords {
  const MahrWalkWords({
    required this.homeCard,
    required this.homeLine,
    required this.moneyTitle,
    required this.moneyCard,
    required this.itemsSection,
  });

  /// b02's agreement card and its line.
  final String homeCard;
  final String homeLine;

  /// c01's title over the mahr and the wedding, and the mahr card.
  final String moneyTitle;
  final String moneyCard;

  /// c02's mahr section.
  final String itemsSection;
}

const groomPersona = OwnerPersona(
  journey: 'groom',
  phone: '777000101',
  firstName: 'محمد',
  planName: 'عرس محمد',
  guestsTab: 'الضيوف',
  hallItem: 'القاعة',
  hallProvider: 'قاعة سبأ',
  itemNames: [
    'القاعة',
    'الضيافة والعشاء',
    'القات',
    'الغداء',
    'التصوير',
    'الفنان والفرقة',
    'بدلة العريس',
  ],
  otherPlanName: 'عرس سلمى',
  // He is the groom in her plan (SharedMemberRole.GROOM), a man.
  otherPlanRole: 'تساعد فيها',
  fundingNames: ['مدخراتي', 'الوالد', 'خالي أحمد', 'صاحبي عادل'],
  loanSource: 'خالي أحمد',
  lateTask: 'حدد موعد عقد القران',
  guestFamily: 'آل الحمدي',
  // D173: every figure whole, as the seed holds it (demo-seed/plan-data.ts).
  agreed: '4,900,000',
  // D59: of the 4,600,000 paid, his father paid 1,300,000 (the hall and the
  // lunch): «صرفت منها 3,300,000»، and «معك» is 7,500,000 received less his
  // 3,300,000.
  paid: '3,300,000',
  // 7,900,000 agreed with the mahr, 3,000,000 of it on his father:
  // 4,900,000 his, 3,300,000 paid.
  left: '1,600,000',
  // 7,900,000 agreed, 4,600,000 paid (3,300,000 his, 1,300,000 his
  // father's).
  wholeLeft: '3,300,000',
  inHand: '4,200,000',
  promised: '1,200,000',
  fundingAmounts: ['4,500,000', '2,400,000', '600,000'],
  familyPayer: 'الوالد',
  mahr: MahrWalkWords(
    homeCard: 'الاتفاق مع أهل العروس',
    homeLine: 'سلّمت 2,000,000 من 3,000,000 · المتبقي في',
    moneyTitle: 'فين تروح الفلوس',
    moneyCard: 'الاتفاق مع أهل العروس',
    itemsSection: 'الاتفاق مع أهل العروس',
  ),
);

const bridePersona = OwnerPersona(
  journey: 'bride',
  phone: '777000102',
  firstName: 'سلمى',
  planName: 'عرس سلمى',
  guestsTab: 'الضيفات',
  hallItem: 'الصالة',
  hallProvider: 'صالة الياسمين',
  itemNames: [
    'الصالة',
    'الضيافة والعشاء',
    'البخور',
    'الغداء',
    'التصوير',
    'المزينة والنقاشة',
    'فستان الزفة',
  ],
  otherPlanName: 'عرس محمد',
  otherPlanRole: 'تساعدين فيها',
  fundingNames: ['مدخراتي', 'الوالدة', 'خالي أحمد', 'صاحبتي عبلة'],
  loanSource: 'خالي أحمد',
  lateTask: 'حددي موعد عقد القران',
  guestFamily: 'آل السقاف',
  agreed: '4,900,000',
  // D59: her father paid 1,300,000 of the 2,600,000: «صرفتِ منها
  // 1,300,000»، «معك» 4,500,000 − 1,300,000.
  paid: '1,300,000',
  // 4,900,000 agreed, 3,000,000 of it on her father: 1,900,000 hers,
  // 1,300,000 paid.
  left: '600,000',
  // 4,900,000 agreed, 2,600,000 paid (1,300,000 hers, 1,300,000 her
  // father's).
  wholeLeft: '2,300,000',
  inHand: '3,200,000',
  promised: '2,200,000',
  fundingAmounts: ['900,000', '600,000'],
  familyPayer: 'أبوي',
  mahr: MahrWalkWords(
    homeCard: 'الاتفاق مع العريس',
    homeLine: 'استلمتِ 2,000,000 من 3,000,000 · المتبقي في',
    moneyTitle: 'المهر وعرسك',
    moneyCard: 'المهر يوصلك',
    itemsSection: 'المهر يصلك من العريس',
  ),
);

/// The seeded groom plan's id, as route_sweep gets it (AARAST_SWEEP_IDS);
/// null when the run gave none.
String? _sweepPlanId() {
  const ids = String.fromEnvironment('AARAST_SWEEP_IDS');
  for (final pair in ids.split(',')) {
    final parts = pair.split('=');
    if (parts.length == 2 && parts[0].trim() == 'planId') {
      final id = parts[1].trim();
      if (id.isNotEmpty) return id;
    }
  }
  return null;
}

Future<void> runOwnerWalk(WidgetTester tester, OwnerPersona p) async {
  final walk = JourneyWalk(tester, p.journey);
  await walk.boot();

  await walk.step('a02b_whose', 'فين تدخل: خطتين', () async {
    // Signs in and stops on the chooser to judge it before picking.
    await walk.signInOnly(p.phone);
    // The chooser speaks to her as a woman (RA-MO-322..325).
    final chooser = p.say('أين تدخل؟', 'أين تدخلين؟');
    if (!await walk.waitFor(walk.text(chooser), seconds: 10)) {
      walk.fail('ما ظهرت شاشة «$chooser» والحساب له خطتين');
      return;
    }
    walk.expectSee(p.planName);
    walk.expectSee(p.otherPlanName);
    walk.expectSee(
      p.otherPlanRole,
      why: 'وصف مكانه في الخطة الثانية بجنسه الصحيح',
    );
  });
  await walk.step('auth-pick', 'يختار خطته', () async {
    await walk.tapText(p.planName, wait: 5);
  }, screenshot: false);

  // ------------------------------------------------------------- home
  var homeBooked = '';
  await walk.step('b02_home', 'الرئيسية: العدّاد والمال والأقسام', () async {
    // D134 (2026-11-27): the approved home, in its own words.
    // The counted word changes with the count («يومًا», «أيام», «يوم»); the
    // line's own end does not.
    if (!await walk.waitFor(walk.text('على عرسك'), seconds: 12)) {
      walk.fail('ما ظهر عدّاد الأيام على الرئيسية');
    }
    walk.expectSee('أهلًا ${p.firstName}');
    walk.expectSee(p.planName);
    walk.expectSee('21 يناير', why: 'موعد العرس في البيانات');
    // D176 (B6-B11): the home's money card is the summary's compact hero:
    // what is on the owner up to the wedding, the verdict, the budget.
    walk.expectSee(p.say('عليك حتى العرس', 'عليكِ حتى العرس'));
    walk.expectSee(
      '${p.left} ر.ي',
      why: 'نصيبه حتى العرس، الرقم نفسه في الملخص',
    );
    walk.expectSee('يكفي', why: 'حكم المال نفسه في الرئيسية');
    walk.expectColumn(
      'الميزانية',
      '7,000,000 ر.ي',
      why: 'ميزانية التجهيزات في البيانات',
    );
    // D199: the saffron part is named: agreed 2,300,000 not paid and
    // estimates 2,100,000 left, of the budget's 7,000,000.
    walk.expectColumn(
      'لم يُدفع',
      '4,400,000 ر.ي',
      why: 'الجزء الزعفراني مسمّى تحت الشريط',
    );
    walk.expectNotSee('فلوسك والموعود', why: 'كلام ما يقوله تبويب المال');
    walk.expectSee('من 20 مهمة');
    // D188: the home tile writes the shadda and the plan's gender.
    walk.expectSee(p.say('أكّدوا من 124', 'أكّدن من 124'));
    walk.expectSee('86');
    walk.expectSee(p.say('20 لم يردّوا', '20 لم يرددن'));
    // The providers' tile: its number, then «محجوز». An essential's line
    // above it also says «محجوز», after the essential's name.
    final texts = walk.visibleTexts();
    final tile = texts.indexOf('المزودين');
    if (tile >= 0 && tile + 2 < texts.length && texts[tile + 2] == 'محجوز') {
      homeBooked = texts[tile + 1];
    }
  });
  // D134: the wedding week is one card under the next step, from the day
  // the date is set, and it opens its own page.
  await walk.step('b04_week_card', 'الرئيسية: بطاقة أسبوع العرس', () async {
    walk.expectSee('أسبوع العرس', why: 'البطاقة تحت الخطوة الجاية');
    if (!await walk.tapText('أسبوع العرس', wait: 3)) return;
    walk.expectSee('برنامج الأسبوع', why: 'شاشة أسبوع العرس وبرنامجه');
    walk.expectSee('الأسبوع يبدأ بعد', why: 'العرس بعد أكثر من أسبوع');
  });
  await walk.back();
  await walk.step('b02_home_mahr', 'الرئيسية: كرت المهر', () async {
    // B5: the mahr agreement stays on the home until it is complete.
    if (!walk.sees(p.mahr.homeCard)) await walk.scroll(pixels: 300);
    walk.expectSee(p.mahr.homeCard, why: 'كرت المهر في b02');
    // RA-MO-130: one line where it fits; on a narrow phone each half takes
    // its own line, without the «·».
    final whole = '${p.mahr.homeLine} $mahrRestDay';
    if (!walk.sees(whole)) {
      for (final half in whole.split(' · ')) {
        walk.expectSee(half, why: 'سلّم 2 من 3 والباقي يوم العقد');
      }
    }
  });
  await walk.scroll(pixels: 600);
  await walk.step('b02_home_more', 'الرئيسية تحت: بعدها وفريق الخطة', () async {
    walk.expectSee('بعدها');
    walk.expectSee('فريق الخطة');
    walk.expectNotSee('2 عرض', why: 'العدد اثنين يُكتب «عرضين»');
  });

  await walk.step('b08_notifications', 'التنبيهات من الجرس', () async {
    await walk.scroll(pixels: -1200);
    // D134: the approved home's bell, in its own word.
    if (!await walk.tapTooltip('الإشعارات', wait: 3)) return;
    walk.expectSee('الإشعارات');
    // B-38: a notice reads as the app speaks: no raw amount, no numeric or
    // ISO date, no English; an amount is the app's («500,000 ر.ي»).
    for (final line in walk.visibleTexts()) {
      if (RegExp(r'\d{4,}\b').hasMatch(line.replaceAll(',', '§')) ||
          RegExp(r'\d{1,2}/\d{1,2}/\d{4}').hasMatch(line) ||
          RegExp(r'\d{4}-\d{2}-\d{2}').hasMatch(line) ||
          RegExp(r'[A-Za-z]').hasMatch(line)) {
        walk.fail('تنبيه بنص خام: «$line»');
        break;
      }
    }
    for (final word in ['مورد', 'بوابة', 'لديك', 'المزوّد']) {
      walk.expectNotSee(word, why: 'كلمات التنبيهات كلمات التطبيق (B-38)');
    }
  });

  // B-19: every notice opens the screen it is about.
  await walk.step('b08_open_each', 'كل تنبيه يفتح شاشته', () async {
    final home = walk.currentLocation();
    if (home == null) {
      walk.fail('ما عرفنا مكان شاشة التنبيهات');
      return;
    }
    await walk.openEachNotice(keyPrefix: 'notification-', home: home);
  });
  await walk.leaveTo('/home');

  // ------------------------------------------------------------ money
  await walk.step('c01_money_summary', 'المال: الملخص', () async {
    await walk.tab('المال');
    // D103-D105: the owner's own share first, then whether the money in
    // hand covers each due on its day, then the promise left out of it.
    // D176 (B6): the hero says what is on the owner up to the wedding (the
    // mahr's rest in it), whole (D173), with the verdict beside it.
    walk.expectSee(p.say('عليك حتى العرس', 'عليكِ حتى العرس'));
    walk.expectSee('${p.left} ر.ي', why: 'نصيب صاحب الخطة رقم واحد أول الملخص');
    walk.expectSee('يكفي', why: 'الحكم بجانب الرقم');
    // D104: «معك الآن» is what reached the owner less what the owner paid.
    walk.expectSee(p.say('معك الآن', 'معكِ الآن'));
    walk.expectSee('${p.inHand} ر.ي', why: 'معك = وصلك − صرفت');
    // The hero opens how it counted: from what is in hand, due by due.
    if (!await walk.tapKey('money-hero-figure', wait: 2)) return;
    walk.expectSee('كيف حسبناها؟');
    walk.expectSee(
      'بدأنا مما معك الآن، ثم مررنا على ما عليك بمواعيده.',
      why: 'التغطية بالمواعيد (D103)',
    );
    await walk.back();
  });

  await walk.step('c01_money_whole', 'المال: الصورة كاملة', () async {
    // The summary's last part is under the fold on a short window (the
    // Windows walk's; the Linux box's taller one drew it without a scroll).
    if (!walk.sees(p.say('سُلف تردّها', 'سُلف تردّينها'))) {
      await walk.scroll(pixels: 1500);
    }
    // D59: what the family pays is theirs, not the owner's, on its own line.
    walk.expectSee(p.say('على غيرك', 'على غيركِ'));
    walk.expectSee('1,700,000 ر.ي', why: 'باقي الأهل على القاعة والغداء');
    walk.expectSee(p.familyPayer, why: 'من عليه الباقي بالاسم');
    // RA-MO-71: the loans in the owner's words.
    walk.expectSee(p.say('سُلف تردّها', 'سُلف تردّينها'));
    walk.expectSee('600,000 ر.ي', why: 'السلفة دين عليه');
    await walk.scroll(pixels: -1500);
  });

  await walk.step('c02_money_items', 'المال: البنود والميزانية', () async {
    await walk.tapText('البنود', wait: 2.5);
    // D105, D109: the budget against the items' agreements and estimates.
    // D176 (B8): the items hero, the prep budget against the expected cost.
    walk.expectSee('ميزانية التجهيزات');
    walk.expectSee('7,000,000 ر.ي', why: 'ميزانية التجهيزات في البيانات');
    walk.expectSee('بقدر الميزانية', why: 'الاتفاقات والتقديرات = 7,000,000');
    // Agreed 4,900,000 (without the mahr), paid 2,600,000 of it.
    walk.expectColumn(
      'لم يُدفع بعد',
      '2,300,000 ر.ي',
      why: 'اتفاقات ${p.agreed} − دُفع',
    );
    walk.expectColumn(
      'تقديرات باقية',
      '2,100,000 ر.ي',
      why: 'التكلفة المتوقعة',
    );
    // B5: the mahr is its own section, outside the budget.
    if (!walk.sees(p.mahr.itemsSection)) await walk.scroll(pixels: 1200);
    walk.expectSee(p.mahr.itemsSection, why: 'قسم المهر في c02');
    walk.expectSee('المهر');
    await walk.scroll(pixels: -1500);
    for (final name in p.itemNames) {
      if (!walk.sees(name)) await walk.scroll(pixels: 300);
      walk.expectSee(name, why: 'اسم البند كما في التصميم c02');
    }
    await walk.scroll(pixels: -1500);
  });

  await walk.step('c07_item_detail', 'صفحة بند ${p.hallItem}', () async {
    if (!await walk.tapText(p.hallItem, required: false, wait: 3)) {
      walk.fail('البند ما اسمه «${p.hallItem}» في قائمة البنود');
      if (!await walk.tapText(p.hallProvider, wait: 3)) return;
    }
    walk.expectSee(p.hallProvider);
    walk.expectSee('المخصص له');
    walk.expectSee('500,000', why: 'المدفوع للقاعة 500,000');
    // A record page writes its amounts whole (critique م1).
    walk.expectSee('1,500,000', why: 'باقي القاعة 1,500,000');
    walk.expectSee('المستحق عليه', why: 'دفعات البند الجاية في صفحته');
  });
  await walk.back();

  await walk.step('c03_money_payments', 'المال: الدفعات', () async {
    await walk.tapText('الدفعات', wait: 2.5);
    // D176 (B7): the payments hero, his up to the wedding, what he paid and
    // what is on others; the filter chips under it (by payer).
    walk.expectSee(p.say('عليك حتى العرس', 'عليكِ حتى العرس'));
    walk.expectSee('${p.left} ر.ي', why: 'الرقم نفسه في الملخص والرئيسية');
    walk.expectColumn(
      p.say('على غيرك', 'على غيركِ'),
      '1,700,000 ر.ي',
      why: 'باقي الأهل، والكل ${p.wholeLeft} = ${p.left} + 1,700,000',
    );
    walk.expectSee('الكل');
    walk.expectSee('على ${p.familyPayer}', why: 'فرز الدفعات: عليه وعلى أهله');
    walk.expectSee('500,000', why: 'دفعة القاعة الجاية');
    // The summary shows only the first three dues. Check the actual
    // outstanding mahr schedule in the full list, regardless of its rank.
    if (p.bride) {
      expect(find.text('المهر'), findsNothing, reason: 'المهر مصدر للعروس');
    } else {
      final mahr = find.byKey(
        const ValueKey('money-due-demo_sched_groom-mahr-rest'),
      );
      if (mahr.evaluate().isEmpty) await walk.scroll(pixels: 480);
      expect(mahr, findsOneWidget, reason: 'باقي المهر من دفعات العريس');
      expect(
        find.descendant(of: mahr, matching: find.text('المهر')),
        findsOneWidget,
      );
      // The payments list shows the day as a badge: the day and the month
      // are two texts («28» over «ديسمبر»), not one «28 ديسمبر».
      final dayMonth = mahrRestDay.split(' ');
      for (final part in dayMonth) {
        expect(
          find.descendant(of: mahr, matching: find.text(part)),
          findsOneWidget,
          reason: 'موعد باقي المهر $mahrRestDay',
        );
      }
      expect(
        find.descendant(of: mahr, matching: find.textContaining('1,000,000')),
        findsOneWidget,
      );
    }
    // D104: the loan is paid back apart from the wedding's dues.
    if (!walk.sees('سداد السلف')) await walk.scroll(pixels: 1500);
    walk.expectSee('سداد السلف');
    walk.expectSee(p.loanSource);
    walk.expectSee('وليس من تكاليف العرس', why: 'السلفة مش من دفعات العرس');
    await walk.scroll(pixels: -3000);
  });

  await walk.step('w20_payers', 'مين دفع ايش', () async {
    // G14: each payer's agreements and payments, from the server. D176: its
    // door is the family's row in «من أين» (the chip «مين دفع» is gone).
    await walk.tapText('من أين', wait: 2.5);
    if (!walk.sees('مساهمات الأهل')) await walk.scroll(pixels: 900);
    if (!await walk.tapKey('money-family-0', wait: 3)) return;
    walk.expectSee('الكل');
    walk.expectSee('أنا', why: 'صاحب الخطة يقرأ نفسه «أنا»');
    walk.expectSee(p.familyPayer);
    // The chip, not a payment's line that names the same payer.
    if (!await walk.tapKey('payer-FAMILY|${p.familyPayer}', wait: 2)) return;
    walk.expectSee('${p.familyPayer} دفع');
    walk.expectSee('1,300,000', why: 'دفع الأهل للصالة والغداء');
  });
  await walk.back();

  await walk.step('c06_pay_sheet', 'فتح «سجّل» على دفعة (بدون حفظ)', () async {
    // The first due by its date is the rest of the outfit, 100 thousand
    // (1 December). D176: the due's row in «الدفعات» opens its pay sheet.
    await walk.tab('المال');
    await walk.tapText('الدفعات', wait: 2.5);
    if (!await walk.tapText(p.say('بدلة العريس', 'فستان الزفة'), wait: 3)) {
      return;
    }
    walk.expectSee(p.say('دفعة بدلة العريس', 'دفعة فستان الزفة'));
    walk.expectSee('100,000', why: 'الدفعة المستحقة بمبلغها');
    walk.expectSee('حفظ الدفعة');
  });
  await walk.back();

  await walk.step('c05_money_funding', 'المال: من فين (المصادر)', () async {
    await walk.tab('المال');
    await walk.tapText('من أين', wait: 2.5);
    // D104: «معك» is what reached the owner less what the owner paid.
    walk.expectSee(p.say('معك الآن', 'معكِ الآن'));
    walk.expectSee(
      // The amount only: the currency sits after a no-break space.
      '${p.say('دفعت أنت', 'دفعتِ أنتِ')} ${p.paid}',
      why: 'معك = وصلك − دفعت أنت',
    );
    for (final name in p.fundingNames) {
      if (!walk.sees(name)) await walk.scroll(pixels: 300);
      walk.expectSee(name);
    }
    await walk.scroll(pixels: -1500);
    for (final amount in p.fundingAmounts) {
      walk.expectSee(amount);
    }
    if (p.bride) {
      // B5 (c05): her mahr is money coming in, the rest on its day.
      if (!walk.sees('باقي المهر')) await walk.scroll(pixels: 400);
      walk.expectSee('المهر من العريس');
      walk.expectSee('باقي المهر');
      walk.expectSee('موعده $mahrRestDay', why: 'موعد باقي المهر');
    } else {
      walk.expectNotSee('المهر من العريس', why: 'مهر العريس اتفاق، مش مصدر');
    }
    // D108: the family by person: what reached the owner and what the
    // family paid the shops, each under the person who gave it.
    if (!walk.sees('مساهمات الأهل')) await walk.scroll(pixels: 600);
    walk.expectSee('مساهمات الأهل');
    walk.expectSee('مدفوع للمحلات 1,300,000', why: 'دفع الأهل للمحلات');
    await walk.scroll(pixels: -2000);
  });

  await walk.step('c13_loan', 'السلفة: السداد', () async {
    if (!await walk.tapText(p.loanSource, wait: 3)) return;
    // The summary's row opens «من أين» (the sources list); the loan is one
    // more tap from there.
    if (walk.sees('بمال عرسك')) {
      await walk.tapText(p.loanSource, last: true, wait: 3);
    }
    if (!walk.expectSee('سُلفة ${p.loanSource}', why: 'شاشة السلفة c13')) {
      return;
    }
    walk.expectSee('150,000', why: 'قسط السداد 150,000');
    walk.expectSee('1 فبراير', why: 'السداد يبدأ فبراير');
    walk.expectSee('مايو', why: 'أربع أقساط تخلص في مايو');
  });
  await walk.back();
  if (walk.sees('بمال عرسك')) await walk.back();

  // ------------------------------------------------------------ tasks
  await walk.step('d01_tasks', 'المهام: القائمة', () async {
    await walk.tab('المهام');
    // Critique مه1: no bare «12 من 20» beside the chips. Rashad
    // 2026-11-17: the hero says it once, with its name.
    walk.expectSee('أُنجز 12 من 20 مهمة', why: 'الهيرو يسمّي العدد');
    walk.expectSee('متأخرة');
    walk.expectSee(p.lateTask);
  });

  await walk.step('w26_overdue_task', 'فتح المهمة المتأخرة', () async {
    if (!await walk.tapText(p.lateTask, wait: 3)) return;
    walk.expectSee(p.lateTask);
    walk.expectSee('متأخرة 7 أيام', why: 'موعدها قبل أسبوع في البيانات');
    walk.expectSee('1 من 3');
  });
  await walk.back();

  await walk.step('w24_timeline', 'المهام: عرض «الوقت»', () async {
    await walk.tapText('الوقت', wait: 2.5);
    walk.expectSee('أكتوبر');
  });

  // ----------------------------------------------------------- guests
  await walk.step('e01_guests', '${p.guestsTab}: القائمة والأرقام', () async {
    await walk.tab(p.guestsTab);
    await walk.waitFor(
      find.byKey(const ValueKey('guests-summary')),
      seconds: 12,
    );
    walk.expectSee('124');
    walk.expectSee('86');
    walk.expectSee(p.say('20 لم يردّوا', '20 لم يرددن'));
    // At 320 and text 1.3 the family lies further down the list: the walk
    // scrolls to it as a person would, then back to the list's chips.
    final family = walk.text(p.guestFamily);
    if (family.evaluate().isEmpty) await walk.scrollTo(family);
    walk.expectSee(p.guestFamily);
    await walk.scrollTo(walk.text('الكل (124)'));
    walk.expectSee('الكل (124)', why: 'رجعت الرحلة إلى رقاقات القائمة');
  });

  // D177: «الأشخاص» is the tab's own list, with a chip per answer; the
  // «كل الضيوف» door is gone.
  await walk.step('e01_guests_all', 'كل ${p.guestsTab}', () async {
    walk.expectSee('الكل (124)');
    walk.expectSee(p.say('أكدوا الحضور (86)', 'أكدن الحضور (86)'));
    walk.expectSee(p.say('اعتذروا (18)', 'اعتذرن (18)'));
  });

  // D83: the lunch is one of the plan's events (b12); a guest is invited
  // to it from the guest form, and their reply to it reads in their
  // details. The seeded ids name his plan only.
  final planId = _sweepPlanId();
  if (!p.bride && planId != null) {
    await walk.step('e06_lunch_event', 'أضف الغداء لمناسبات العرس', () async {
      // NEW-971: the way a person comes to the occasions, the guests tab's
      // «المناسبات» card (D116, D177), not a typed address.
      await walk.goTo('/wedding-plans/$planId/guests');
      if (!await walk.tapKey('guests-occasions-door', wait: 3)) return;
      if (await walk.tapKey(
        'plan-event-suggest-LUNCH',
        required: false,
        wait: 3,
      )) {
        await walk.tapKey('plan-event-save', wait: 4);
      }
      walk.expectSee('الغداء', why: 'الغداء صار من مناسبات الخطة');
    });

    await walk.step('e06_guest_lunch', 'ضيف يحضر الغداء أيضًا', () async {
      await walk.goTo('/wedding-plans/$planId/guests');
      await walk.tapAddGuest();
      // D116: the tab's «+» offers what it adds; a guest is the first.
      if (!await walk.tapKey('guests-add-guest', wait: 2)) return;
      await walk.enterField('الاسم', 'ضيف الغداء');
      walk.expectSee(
        p.say('يحضر أيضًا', 'تحضر أيضًا'),
        why: 'النموذج يعرض مناسبات الخطة (D83)',
      );
      // The sheet is the last «الغداء» on screen; an earlier match (the
      // screen under it) takes the tap and selects nothing.
      await walk.tapText('الغداء', last: true, wait: 1.5);
      // The receipt (4.2s, shown once the save and the way back are done)
      // sits over the header's search until it goes.
      await walk.tapKey('guest-form-save', wait: 7);
      // One name among a hundred is found the way a person finds it: «دوّر».
      if (!await walk.openGuest('ضيف الغداء', wait: 3.5)) return;
      // D116: each occasion is a card on the guest's page with where the
      // guest stands; a new guest was told of nothing yet.
      walk.expectSee('الغداء', why: 'مناسبة الضيف في تفاصيله');
      walk.expectSee('لم تصله بعد', why: 'فين الضيف من الغداء');
      // The seed goes back as it was (124 guests) for the walks after this
      // one and for a rerun, the way a person takes a guest off the list.
      if (!await walk.tapKey('guest-menu', wait: 1)) return;
      if (!await walk.tapKey('guest-menu-delete', wait: 1.5)) return;
      if (!await walk.tapKey('guest-delete-confirm', wait: 4)) return;
      if (await walk.searchGuest('ضيف الغداء')) {
        walk.fail('«ضيف الغداء» باقي في القائمة بعد ما انشال');
      }
    });
    // The direct routes left the plan shell's own history; the provider
    // steps count their backs from the home shell, as before these steps.
    await walk.leaveTo('/home');
  } else if (!p.bride) {
    // RA-TS-24: a walk without the plan's id used to note it and pass with
    // the two D83 steps never run. It fails, and says what to pass.
    await walk.step(
      'e06_lunch_plan_id',
      'رقم الخطة لخطوتي الغداء (D83)',
      () async {
        walk.fail(
          'ما وصلنا planId في AARAST_SWEEP_IDS، فخطوتا الغداء ما اتشغّلتا',
        );
      },
    );
  }

  // -------------------------------------------------------- providers
  await walk.step('f01_prov_requests', 'المزودين: طلباتي', () async {
    await walk.tab('المزوّدون');
    walk.expectSee(p.hallProvider);
    walk.expectSee('ضيافة الأصالة');
    walk.expectSee('التصوير');
    final header = walk.visibleTexts().firstWhere(
      (t) => t.startsWith('محجوز '),
      orElse: () => '',
    );
    final tabBooked = RegExp(r'محجوز (\d+)').firstMatch(header)?.group(1);
    if (homeBooked.isNotEmpty && tabBooked != null && tabBooked != homeBooked) {
      walk.fail(
        'الرئيسية تقول $homeBooked محجوز، وصفحة المزودين تقول $tabBooked',
      );
    }
    if (p.bride) {
      // The provider confirmed: «أكدوا», never «أكّدي» said to her.
      walk.expectSee('صالة الياسمين · أكدوا', why: 'البيانات: الصالة محجوزة');
      walk.expectNotSee('أكّدي', why: 'المزوّد هو الذي أكّد، لا العروسة');
      walk.expectNotSee('اطلب الحجز', why: 'كلام مذكّر للعروسة');
      walk.expectNotSee('اخترت ضيافة', why: 'البيانات: الضيافة محجوزة لها');
      // G40: her items are services too (the server lists their kinds).
      walk.expectSee('البخور', why: 'بند البخور له مزودين عطور');
      walk.expectSee('المزينة والنقاشة', why: 'بند النقاشة له مزودين نقش');
    }
  });

  if (!p.bride) {
    // Only his plan holds two photography offers (DEMO_DATA.md).
    await walk.step('f04_compare', 'قارن عرضين للتصوير', () async {
      walk.expectSee('وصلك عرضان');
      if (!await walk.tapText('قارن', wait: 3.5)) return;
      walk.expectSee('ضوء صنعاء');
      walk.expectSee('550,000');
      walk.expectSee('480,000', why: 'عرض عدسة سبأ 480,000');
    });
    await walk.back();
  }

  await walk.step('f05_booked', 'خدمة محجوزة: ${p.hallProvider}', () async {
    await walk.tab('المزوّدون');
    if (!await walk.tapText(p.hallProvider, wait: 3.5)) return;
    walk.expectSee('محجوز');
    walk.expectSee('21 يناير');
  });
  await walk.back();

  await walk.step('f02_prov_explore', 'المزوّدون: الدليل', () async {
    await walk.tab('المزوّدون');
    await walk.tapText('الدليل', wait: 3.5);
    // D179: a shelf of big cards per category, the next card peeking; the
    // photographers' shelf is under the halls'.
    walk.expectSee('قاعة سبأ', why: 'مزود نشط وموثّق في البيانات');
    if (!walk.sees('استوديو ضوء صنعاء')) await walk.scroll(pixels: 500);
    walk.expectSee('استوديو ضوء صنعاء');
    // The hall this plan booked itself fills its own day: its card says it
    // is theirs. It read «محجوز يوم عرسك», as if someone else had taken it.
    // A shelf scrolls sideways, so the way to every hall is the category's
    // chip, which lists them as full-width cards (D179-5).
    await walk.scroll(pixels: -500);
    await walk.tapText('${p.hallItem.substring(2)} (', wait: 3);
    if (!walk.sees(p.hallProvider)) await walk.scroll(pixels: 400);
    walk.expectSee(p.hallProvider);
    walk.expectSee(
      'محجوز لك يوم عرسك',
      why: 'المزوّد الذي حجزته الخطة نفسها يُقال إنه محجوز لها',
    );
    // The next step opens the studio: a person reaches it by the
    // photographers' chip, in the same row as the halls'.
    await walk.scroll(pixels: -800);
    await walk.tapText('تصوير (', wait: 2.5);
  });

  await walk.step('f03_prov_page', 'صفحة مزود: استوديو ضوء صنعاء', () async {
    if (!await walk.tapText('استوديو ضوء صنعاء', wait: 4)) return;
    walk.expectSee('الباقات');
    walk.expectSee('550,000');
  });

  await walk.step(
    'f03_prov_page_action',
    'زر صفحة المزود يكمل الطلب القائم',
    () async {
      // Both plans already asked this studio, so its page leads to that request
      // («افتح العرض» for him, «تابعي طلبك» for her), not to a new one.
      final follow = p.say('افتح العرض', 'تابعي طلبك');
      if (!await walk.tapText(follow, wait: 3.5)) return;
      if (walk.sees('الباقات')) walk.fail('الزر «$follow» ما فتح شي');
    },
  );
  await walk.back();
  await walk.back();

  // The demo's provider of that kind with an account (f02 draws them).
  final itemProvider = p.say('فرقة الأفراح', 'المزينة أم فهد');
  await walk.step('f02_item_search', 'ابحث من بند لم يبدأ', () async {
    await walk.tab('المزوّدون');
    await walk.tapText('طلباتي', wait: 2.5);
    // «الفنان والفرقة · ما بدأت · ابحث» (hers «المزينة والنقاشة»): the way
    // to a provider not asked yet. G40: it searches every kind the server
    // lists for the item, and the item's chip comes first.
    final searched = p.say('الفنان والفرقة', 'المزينة والنقاشة');
    if (!await walk.tapText(p.say('ابحث', 'ابحثي'), last: true, wait: 3.5)) {
      return;
    }
    if (walk.sees('لا مزوّدين')) {
      walk.fail('البحث عن «$searched» فاضي');
      return;
    }
    walk.expectSee(searched, why: 'شريحة البند المختار أول الشرائح');
    walk.expectSee(itemProvider, why: 'البحث من البند يلقى مزودينه');
  });

  await walk.step(
    'f07_quote',
    'طلب عرض سعر من مزود جديد (بدون إرسال)',
    () async {
      if (!await walk.tapText(itemProvider, wait: 3.5)) return;
      final asks = p.say('اطلب عرض سعر', 'اطلبي عرض سعر');
      if (!await walk.tapText(asks, wait: 3)) return;
      walk.expectSee(p.say('أرسل الطلب', 'أرسلي الطلب'));
      // Leave f07 unsent; the back below leaves the provider's page.
      await walk.back();
    },
  );
  await walk.back();

  await walk.step('f08_chats', 'المزودين: المحادثات', () async {
    await walk.tab('المزوّدون');
    await walk.tapText('المحادثات', wait: 3);
    walk.expectSee(p.hallProvider);
  });

  // ---------------------------------------------------------- account
  await walk.step('g02_account', 'حسابي', () async {
    await walk.tab('الرئيسية');
    await walk.scroll(pixels: -1500);
    if (!await walk.tapSemantics('حسابي', wait: 3)) return;
    walk.expectSee('حسابي');
    walk.expectSee('موعد العرس');
    walk.expectSee('تأجيل العرس');
    walk.expectSee('قفل التطبيق');
    await walk.scroll(pixels: 900);
    walk.expectSee('خططك');
    // Says what it does, and is not mistaken for leaving a plan.
    walk.expectSee(p.say('اخرج من حسابك', 'اخرجي من حسابك'));
    await walk.scroll(pixels: -900);
  });

  Future<void> accountRow(
    String id,
    String title,
    String key,
    List<String> mustSee,
  ) async {
    await walk.step(id, title, () async {
      if (!await walk.tapKey(key, wait: 3)) return;
      for (final value in mustSee) {
        walk.expectSee(value);
      }
    });
    await walk.back();
  }

  await accountRow('q10_account_plans', 'خططك', 'account-plans', [
    p.planName,
    p.otherPlanName,
    // NEW-963: the membership's exact role (he is Salma's partner, she is
    // family in Mohammed's plan), not «مشارك».
    p.say('أنت شريك', 'أنتِ من الأهل'),
  ]);
  await accountRow('g03_postpone', 'تأجيل العرس', 'account-postpone', [
    p.say('أجّل العرس', 'أجّلي العرس'),
  ]);
  await walk.step('g08_lock', 'قفل التطبيق', () async {
    if (!await walk.tapKey('account-app-lock', wait: 3)) return;
    walk.expectSee('رمزًا من 4 أرقام');
    walk.expectSee(p.say('لا تستخدم تاريخ', 'لا تستخدمي تاريخ'));
  });
  await walk.back();
  await accountRow(
    'g07_notif',
    'الإشعارات (الإعدادات)',
    'account-notifications',
    ['الدفعات'],
  );
  await accountRow('g10_support', 'المساعدة', 'account-help', ['أسئلة شائعة']);

  await walk.step('g11_logout', 'الخروج', () async {
    if (!await walk.tapKey('account-logout', wait: 2.5)) return;
    if (!await walk.tapText(
      p.say('اخرج من هذا الجوال', 'اخرجي من هذا الجوال'),
      required: false,
      wait: 5,
    )) {
      walk.fail(
        'زر الخروج في النافذة ما هو بكلامها (${p.say('اخرج', 'اخرجي')})',
      );
      if (!await walk.tapKey('account-logout-confirm', wait: 5)) return;
    }
    await walk.waitSignedOut();
  });

  await walk.finish();
}
