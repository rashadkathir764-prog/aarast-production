// The provider side: «استوديو ضوء صنعاء» (active, verified) through its
// home, every request state, one request, the offer and decline sheets (left
// unsent), the calendar, a booking, messages, profile, services, settings and
// logout; then the three accounts under review (PENDING, NEEDS_CHANGES,
// REJECTED) one after the other in the same app, signing out between them.
import 'package:flutter/foundation.dart' show Key, ValueKey;
import 'package:flutter_test/flutter_test.dart';

import 'journey_harness.dart';

Future<void> runStudioWalk(WidgetTester tester) async {
  final walk = JourneyWalk(tester, 'provider_studio');
  await walk.boot();
  await walk.signIn('777000201');

  await walk.step('p13_home', 'رئيسية المزود', () async {
    if (!await walk.waitFor(walk.text('استوديو ضوء صنعاء'), seconds: 12)) {
      walk.fail('ما ظهرت رئيسية الاستوديو');
      return;
    }
    walk.expectSee('ردك');
    // Critique ب3: the portal names the action, for any provider.
    walk.expectSee('الرد الآن');
  });

  // p42 (B-19, B-38, B-09): his notices in the app's words, each opening its
  // own screen; «تقييم جديد» opens p27 with his one reply.
  await walk.step('p42_notifications', 'التنبيهات', () async {
    if (!await walk.tapKey('provider-home-notifications', wait: 3)) return;
    walk.expectSee('كل إشعار يفتح طلبه');
    walk.expectSee('طلب جديد من سلمى');
    walk.expectSee('تقييم جديد');
    walk.expectSee('4 نجوم من خالد');
    for (final line in walk.visibleTexts()) {
      if (RegExp(r'\d{4,}\b').hasMatch(line.replaceAll(',', '§')) ||
          RegExp(r'\d{1,2}/\d{1,2}/\d{4}').hasMatch(line) ||
          RegExp(r'\d{4}-\d{2}-\d{2}').hasMatch(line) ||
          RegExp(r'[A-Za-z]').hasMatch(line)) {
        walk.fail('تنبيه بنص خام: «$line»');
        break;
      }
    }
    for (final word in ['مورد', 'بوابة', 'المزوّد']) {
      walk.expectNotSee(word, why: 'كلمات التنبيهات كلمات التطبيق (B-38)');
    }
  });

  await walk.step('p42_open_each', 'كل تنبيه يفتح شاشته', () async {
    final home = walk.currentLocation();
    if (home == null) {
      walk.fail('ما عرفنا مكان شاشة التنبيهات');
      return;
    }
    await walk.openEachNotice(keyPrefix: 'provider-notice-', home: home);
  });

  await walk.step('p27_review', 'تقييم خالد ورد الاستوديو', () async {
    if (!await walk.tapText('تقييم جديد', wait: 3)) return;
    walk.expectSee('خالد');
    walk.expectSee('الفيلم وصل بعد أسبوعين بالضبط');
    walk.expectSee('ردك · يراه الجميع تحت التقييم');
    walk.expectSee('شكرًا يا خالد');
  });
  await walk.leaveTo('/provider/dashboard');

  await walk.step('p15_requests_new', 'الطلبات: جديد', () async {
    await walk.tab('الطلبات');
    walk.expectSee('ردك');
    // RA-BE-168: a provider reads a customer as first name and family
    // initial («سلمى س.»), never the whole surname.
    walk.expectSee('سلمى س.', why: 'طلب سلمى الجديد');
  });

  Future<void> requestState(String id, String chip, String customer) async {
    await walk.step(id, 'الطلبات: $chip', () async {
      await walk.tapText(chip, wait: 2.5);
      walk.expectSee(customer);
    });
  }

  await requestState('p19_requests_replied', 'رددت', 'محمد ح.');
  await requestState('p22_requests_booked', 'محجوز', 'فهد ع.');
  await requestState('p20_requests_ended', 'انتهى', 'عادل ر.');

  await walk.step('p16_request', 'طلب سلمى', () async {
    await walk.tapText('جديد', wait: 2.5);
    // Her wedding-night request (the seed also holds a henna-night one).
    if (!await walk.tapText('الخميس 21 يناير', wait: 3.5)) return;
    walk.expectSee('سلمى س.');
    walk.expectSee('صور وفيديو');
    walk.expectSee('21 يناير');
    walk.expectSee('إرسال عرض');
    walk.expectSee('اعتذار');
  });

  await walk.step('p17_offer', 'شاشة العرض (بدون إرسال)', () async {
    if (!await walk.tapKey('provider-request-offer', wait: 3.5)) return;
    walk.expectSee('سلمى');
    walk.expectSee('ما يشمله السعر');
    await walk.capture('p17_offer_entry');
    final price = find.byKey(const ValueKey('provider-offer-amount'));
    final message = find.byKey(const ValueKey('provider-offer-message'));
    await tester.enterText(price, '500000');
    await tester.enterText(message, 'تصوير ليلة الزفاف');
    if (!await walk.tapKey('provider-offer-line-kind-EXTRA')) return;
    final extra = find.byKey(const ValueKey('provider-offer-line-amount'));
    expect(extra, findsOneWidget);
    await tester.enterText(extra, '90000');
    if (!await walk.tapKey('provider-offer-line-kind-INCLUDED')) return;
    expect(extra, findsNothing);
    if (!await walk.tapKey('provider-offer-preview')) return;
    expect(find.byKey(const ValueKey('provider-offer-submit')), findsOneWidget);
    walk.expectSee('500,000');
    walk.expectNotSee('90,000');
    await walk.capture('p17_offer_preview');
    await walk.back();
  });
  await walk.back();

  await walk.step('p18_decline', 'نافذة الاعتذار (بدون تأكيد)', () async {
    if (!await walk.tapText('اعتذار', last: true, wait: 3)) return;
    walk.expectSee('اعتذار من');
  });
  await walk.back();
  await walk.back();

  await walk.step('p22_booking', 'حجز فهد', () async {
    await walk.tab('الطلبات');
    await walk.tapText('محجوز', wait: 2.5);
    if (!await walk.tapText('فهد ع.', wait: 3.5)) return;
    walk.expectSee('4 فبراير');
  });
  await walk.back();

  await walk.step('p28_month', 'التقويم', () async {
    await walk.tab('التقويم');
    walk.expectSee('محجوز');
    walk.expectSee('مغلق');
  });

  // D189 (2, 9): a wedding he took last month, recorded on its past day,
  // then cancelled: it leaves the calendar and stays in his ledger with the
  // money he received on it.
  await walk.step('p28_own_past', 'حجز من الخارج على يوم مضى', () async {
    if (!await walk.tapKey('provider-calendar-previous')) return;
    if (!await walk.tapKey('provider-calendar-day-3', wait: 2.5)) return;
    if (!await walk.tapKey('provider-day-record', wait: 3)) return;
    await walk.enterField('اسم العميل', 'أبو سالم الماضي');
    await walk.enterField('السعر المتفق', '900000');
    await walk.enterField('العربون المستلم', '100000');
    if (!await walk.tapKey('own-booking-save', wait: 4)) return;
    walk.expectSee('أبو سالم الماضي');
    walk.expectSee('100,000');
  });
  await walk.step('p28_own_cancel', 'إلغاء الحجز من الخارج', () async {
    if (!await walk.tapKey('own-booking-cancel')) return;
    if (!await walk.tapKey('own-booking-cancel-confirm', wait: 3)) return;
    walk.expectNotSee('أبو سالم الماضي');
  });
  await walk.back();
  await walk.step('p47_own_cancelled', 'الملغى باقٍ في حساباتك', () async {
    await walk.tab('ملفي');
    if (!await walk.tapText('ما سجّله العرسان لك', wait: 3)) return;
    if (!await walk.tapKey('provider-ledger-previous', wait: 3)) return;
    walk.expectSee('ملغى');
    walk.expectSee('100,000');
    if (!await walk.tapText('أبو سالم الماضي', wait: 3)) return;
    walk.expectSee('ألغيت هذا الحجز. يبقى في سجلك بإيصالاته، ويومه متاح.');
  });
  await walk.back();
  await walk.back();

  await walk.step('p33_chats', 'الرسائل', () async {
    await walk.tab('الرسائل');
    walk.expectSee('فهد ع.');
    walk.expectSee('خالد ق.');
    walk.expectSee('سلمى س.');
  });

  await walk.step('p35_me', 'ملفي', () async {
    await walk.tab('ملفي');
    walk.expectSee('موثّق');
    walk.expectSee('4.0');
    walk.expectSee('خدمتان');
  });

  await walk.step('p36_services', 'خدماتي وباقاتي', () async {
    if (!await walk.tapText('خدماتك وباقاتك', wait: 3)) return;
    walk.expectSee('صور وفيديو');
    walk.expectSee('صور فقط');
    walk.expectSee('550,000');
  });
  await walk.back();

  // D189 (8, 11): he chooses two periods in «ملفي»; a booking from outside
  // then asks its period, takes the morning and leaves the evening his, and
  // the form asks the day the deposit came.
  await walk.step('p35_by_period', 'يعمل بفترتين في اليوم', () async {
    await walk.tab('ملفي');
    walk.expectSee('تعمل بفترتين في اليوم');
    walk.expectSee('اليوم كله فترة واحدة');
    if (!await walk.tapKey('provider-me-by-period-switch', wait: 3)) return;
    walk.expectSee('صباحية وليلية، ولكل فترة عددها');
  });
  await walk.step('p28_own_morning', 'حجز صباحي يترك المساء', () async {
    await walk.tab('التقويم');
    if (!await walk.tapKey('provider-calendar-next', wait: 2)) return;
    if (!await walk.tapKey('provider-calendar-day-15', wait: 2.5)) return;
    if (!await walk.tapKey('provider-day-record', wait: 3)) return;
    walk.expectNotSee('عصرية');
    await walk.enterField('اسم العميل', 'أبو فهد الصباحي');
    await walk.enterField('السعر المتفق', '800000');
    await walk.enterField('العربون المستلم', '200000');
    // The amounts read grouped as typed, as the couple's fields do.
    walk.expectSee('800,000');
    walk.expectSee('200,000');
    await walk.capture('p28_own_form');
    walk.expectSee('يوم استلام العربون');
    if (!await walk.tapKey('own-booking-save', wait: 2)) return;
    walk.expectSee('اختر الفترة: صباحية أو ليلية.');
    if (!await walk.tapKey('own-period-morning')) return;
    if (!await walk.tapKey('own-booking-save', wait: 4)) return;
    walk.expectSee('أبو فهد الصباحي');
    walk.expectSee('الصباح محجوز، والمساء متاح');
    walk.expectSee('سجّل حجزًا', why: 'المساء ما زال له');
  });
  await walk.back();

  await walk.step('p39_performance', 'أداؤك', () async {
    await walk.tab('ملفي');
    if (!await walk.tapText('أداؤك', wait: 3)) return;
    walk.expectSee('مشاهدات ملفك');
    final views = walk.visibleTexts().map(int.tryParse).whereType<int>();
    if (!views.any((v) => v >= 412)) {
      walk.fail('عدد المشاهدات أقل من 412 المزروعة في البيانات');
    }
  });
  await walk.back();

  await walk.step('p40_settings', 'الإعدادات', () async {
    await walk.tab('ملفي');
    if (!await walk.tapText('الإعدادات', wait: 3)) return;
    walk.expectSee('تسجيل الخروج');
  });

  await walk.step('p40_support', 'المساعدة من إعدادات المزوّد', () async {
    if (!await walk.tapKey('provider-settings-support', wait: 2)) return;
    walk.expectSee('كيف أرد على طلب عرض سعر؟');
    walk.expectNotSee('ماذا يحدث إن أجّلت العرس؟');
    walk.expectSee('الخصوصية');
    walk.expectSee('الشروط');
  });
  await walk.step('p40_support_back', 'الرجوع إلى إعدادات المزوّد', () async {
    await walk.back();
    walk.expectSee('الإعدادات');
    walk.expectSee('تسجيل الخروج');
  });

  await walk.step('p40_logout', 'الخروج', () async {
    if (!await walk.tapKey('provider-logout-action', wait: 2.5)) return;
    if (!await walk.tapKey('provider-logout-confirm', wait: 5)) return;
    if (!await walk.waitSignedOut()) return;
    walk.expectNotSee(
      'خطتك بانتظارك',
      why: 'المزود ما عنده خطة عرس، الجملة غير صحيحة له',
    );
  });

  await walk.finish();
}

Future<void> runReviewStatesWalk(WidgetTester tester) async {
  final walk = JourneyWalk(tester, 'provider_review_states');
  await walk.boot();

  Future<void> signOutFromReview(String id) async {
    await walk.step(id, 'الخروج من شاشة المراجعة', () async {
      if (!await walk.tapTooltip('حسابي', wait: 3)) {
        walk.fail('ما فيه طريق لحسابي من شاشة المراجعة (ما يقدر يطلع)');
        return;
      }
      if (!await walk.tapKey('account-logout', wait: 2.5)) return;
      if (!await walk.tapKey('account-logout-confirm', wait: 5)) return;
      await walk.waitSignedOut();
    });
  }

  await walk.signIn('777000203');
  await walk.step('p08_pending', 'بانتظار المراجعة: فرقة الأمجاد', () async {
    if (!await walk.waitFor(walk.text('قيد المراجعة'), seconds: 12)) {
      walk.fail('ما ظهرت حالة «قيد المراجعة»');
    }
    walk.expectSee('فرقة الأمجاد للبرع');
    // Critique ب3: «تعديل طلبك», said to any provider.
    walk.expectSee('تعديل طلبك');
    walk.expectNotSee('الرد الآن', why: 'المزود غير المعتمد ما يستقبل طلبات');
  });
  // D189 (7): a provider waiting for review still records his outside
  // bookings; closing days stays the market's.
  await walk.step(
    'p08_own_records',
    'بانتظار المراجعة: يفتح حجوزاته',
    () async {
      if (!await walk.tapKey('provider-own-records-entry', wait: 4)) return;
      if (!await walk.waitFor(
        find.byKey(const Key('provider-calendar-back')),
      )) {
        walk.fail('ما فتح زر «حجوزاتي» التقويم');
        return;
      }
      if (find
          .byKey(const Key('provider-calendar-close-days'))
          .evaluate()
          .isNotEmpty) {
        walk.fail('إغلاق الأيام ظهر لمزود غير معتمد');
      }
      if (!await walk.tapKey('provider-calendar-back', wait: 3)) return;
      if (!await walk.waitFor(walk.text('قيد المراجعة'), seconds: 8)) {
        walk.fail('ما رجع لشاشة المراجعة');
      }
    },
  );
  await signOutFromReview('p08_logout');

  await walk.signIn('777000204');
  await walk.step('p09_needs_changes', 'يحتاج تعديل: محلات الأناقة', () async {
    if (!await walk.waitFor(walk.text('يحتاج إلى تعديل'), seconds: 12)) {
      walk.fail('ما ظهرت حالة «يحتاج تعديل»');
    }
    walk.expectSee('محلات الأناقة');
    walk.expectSee('بقي تعديل', why: 'ملاحظات المراجعة ظاهرة له');
    walk.expectSee('45,000', why: 'خدمة «ثوب أبيض» بسعرها');
    // Named for what it does, not a past act that has not happened.
    walk.expectSee('أرسل للمراجعة', why: 'زر إعادة الإرسال');
  });
  await signOutFromReview('p09_logout');

  await walk.signIn('777000205');
  await walk.step('p11_rejected', 'مرفوض: كوافيرة أم ريان', () async {
    if (!await walk.waitFor(walk.text('السبب'), seconds: 12)) {
      walk.fail('ما ظهر سبب الرفض');
    }
    walk.expectSee('كوافيرة أم ريان');
    walk.expectSee('وضّحتي', why: 'سبب الرفض المحفوظ لها');
    // No gender is kept for a provider, so the buttons address nobody.
    walk.expectSee('تعديل الملف وإعادة التقديم', why: 'زر إعادة الفتح محايد');
    walk.expectSee('التواصل مع الدعم', why: 'زر الدعم محايد');
    if (find
        .byKey(const Key('provider-own-records-entry'))
        .evaluate()
        .isNotEmpty) {
      walk.fail('المرفوض ما يسجّل حجوزات، والزر ظاهر له');
    }
  });
  await signOutFromReview('p11_logout');

  await walk.finish();
}
