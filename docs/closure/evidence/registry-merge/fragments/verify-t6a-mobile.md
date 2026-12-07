# تحقق t6a-mobile

- القاعدة: 05b3ca83c، والإنتاج a3e6fe82d، والتاريخ 2026-11-30

### MOB-01: A queued change left in `sent` is never sent again, never refused and can't be dropped
- الجزء: الجوال
- الخطورة: حرجة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/mob.txt (السطر 13)
- الملفات: `mobile/lib/core/offline/local_database_mobile.dart:553-564`, `mobile/lib/core/offline/offline_sync_service.dart:599-610`, `mobile/test/offline/sent_change_follow_up_test.dart`
- السبب الجذري: حالة الإرسال `sent` ليس لها استرجاع: لا شيء يعيد الصف إلى `failed` إن قُتل التطبيق أثناء الطلب أو تغيرت الجلسة.
- الحل الجذري: `recoverInterruptedSyncItems` تحوّل كل صف `sent` إلى `failed` قبل أن يقرأ المرور الطابور، فيُعاد بنفس `X-Client-Request-Id` دون استهلاك محاولة. الحفظ e565fd2d2 (ليس سلفًا لـa3e6fe82d، أي غير منشور).
- الدليل: أُعيد التشغيل في 2026-11-30 على 05b3ca83c: `flutter test test/offline/sent_change_follow_up_test.dart` من `mobile/`، النتيجة `00:00 +10: All tests passed!`، ومنها «killed before the add left: sent once on the next start» و«killed after the server kept the add: still one guest». الحفظ المصلح e565fd2d2. الكود على 05b3ca83c يحتوي الاستدعاء قبل `pendingSyncItems`. النقطة 2 (المسار ب): عند `e565fd2d2^` مع الاختبار من e565fd2d2 فشل `00:00 +8 -2: Some tests failed.` والفاشلان «killed before the add left: sent once on the next start» و«killed after the server kept the add: still one guest» (فشل تشغيل لا تجميع). النقطة 3: الفاشلان هما حالة العيب نفسها (صف `sent` بعد قتل التطبيق). لم يُجرَّب على SQLCipher حقيقي (المحاكي خارج هذه المرحلة). التفاصيل في evidence/MOB-01/ (command.txt وbase.txt وresult.txt).
- إثبات الإغلاق: الاختبار أعلاه أخضر، وعلى جهاز: دفعة بلا شبكة ثم إيقاف التطبيق قسرًا أثناء الطلب ثم إعادة الفتح، فتُرسل مرة واحدة (يُجرى في مرحلة الجوال).
- المرحلة: P-MOB
- معيار القبول: صف `sent` بعد إعادة التشغيل يعود `failed` ويُرسل مرة واحدة بنفس معرّف الطلب، والاختباران أخضران على الحفظ الذي سيُنشر.
- حالة الوكيل: broken
- خطورة الوكيل: critical

### MOB-02: Lost SQLCipher key = app dead on that phone, no way out in the app
- الجزء: الجوال
- الخطورة: عالية
- الحالة: أُصلحت ولم يكتمل التحقق
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/mob.txt (السطر 14)
- الملفات: `mobile/lib/core/offline/local_database_mobile.dart:52-143`, `mobile/lib/core/offline/offline_store_recovery.dart`, `mobile/lib/core/offline/offline_database_key_vault.dart:19`, `mobile/lib/main.dart:215-237`
- السبب الجذري: مفتاح فُقد والملف باقٍ: يُنشأ مفتاح جديد لا يفتح الملف القديم، فيفشل كل تشغيل.
- الحل الجذري: الحفظ d433b4998 (غير منشور): إن لم يكن للمفتاح وجود والملف موجود، أو فشل الفتح بـ«file is not a database»، يُحذف الملف ويُنشأ من جديد مع تسجيل `OFFLINE_STORE_RESET`. لا يوجد سؤال للمستخدم ولا عدّ للتغييرات غير المرسلة (انظر NEW-201). وخطأ قراءة المخزن نفسه (`resetOnError: false`) ما زال يذهب إلى شاشة «أغلق التطبيق».
- الدليل: أُعيد التشغيل في 2026-11-30 على 05b3ca83c: `flutter test test/core/offline/offline_store_recovery_test.dart test/core/offline/offline_database_key_vault_test.dart` (ضمن تشغيل واحد) النتيجة `00:07 +146: All tests passed!`. هذه اختبارات منطق القرار فقط. الحفظ يذكر إثباتًا على المحاكي في `integration_test/offline_queue_sqlite_android_test.dart` ولم يُعد هنا (المحاكي خارج المرحلة). evidence/MOB-03/result.txt.
- إثبات الإغلاق: على المحاكي: حذف مدخل المفتاح وحده بـadb ثم تشغيل التطبيق فيصل إلى الدخول.
- المرحلة: P-MOB
- معيار القبول: فقدان المفتاح لا يوقف التطبيق على أي مسار، واختبار الجهاز يمر على الحفظ الذي سيُنشر.
- حالة الوكيل: broken
- خطورة الوكيل: high

### MOB-03: Custom build-error screen is switched off after the first sign-in or sign-out
- الجزء: الجوال
- الخطورة: متوسطة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/mob.txt (السطر 15)
- الملفات: `mobile/lib/app.dart`, `mobile/test/core/routing/router_error_boundary_test.dart:54`
- السبب الجذري: `dispose` للحدّ القديم يعيد `ErrorWidget.builder` الافتراضي بعد أن ضبطه الحدّ الجديد.
- الحل الجذري: الحفظ c15095df4 (غير منشور): يُعاد الضبط لدى آخر حدّ يزول فقط.
- الدليل: أُعيد التشغيل في 2026-11-30 على 05b3ca83c ضمن `flutter test test/core/routing/router_error_boundary_test.dart ...` (14 ملفًا) النتيجة `00:07 +146: All tests passed!`، ومنها «the build-error screen survives a session switch». والملف وحده على 05b3ca83c: `00:00 +5: All tests passed!`. النقطة 2 (المسار ب): عند `c15095df4^` مع الاختبار من c15095df4 فشل `00:00 +4 -1: Some tests failed.` والفاشل «the build-error screen survives a session switch» (فشل تشغيل لا تجميع). النقطة 3: الفاشل هو حالة العيب نفسها (شاشة خطأ البناء بعد تبديل الجلسة). الحفظ c15095df4. evidence/MOB-03/ (command.txt وbase.txt وresult.txt؛ والتشغيل الدفعي الواحد للأربعة عشر ملفًا مذكور بأمره الحقيقي).
- إثبات الإغلاق: اختبار الودجت أعلاه أخضر، ويفشل على الشيفرة القديمة (النقطة 2 أعلاه، جُرّب في هذه الجولة). لم يُجرَّب خطأ بناء حقيقي على جهاز.
- المرحلة: P-MOB
- معيار القبول: بعد تسجيل خروج ثم خطأ بناء تظهر شاشة `app-build-error-boundary`.
- حالة الوكيل: broken
- خطورة الوكيل: medium

### MOB-04: Dropping a refused "create" leaves its dependent changes and ghost rows behind
- الجزء: الجوال
- الخطورة: متوسطة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/mob.txt (السطر 16)
- الملفات: `mobile/lib/core/offline/offline_sync_service.dart:360-400`, `mobile/test/offline/money_offline_truth_test.dart`
- السبب الجذري: `discardLocalEntity` حذفت الصف وعناصره فقط، وبقي ما بُني عليه.
- الحل الجذري: `_dropChange` تحذف التغييرات التابعة التي تذكر المعرّف المحلي في المسار أو الحمولة، وتترك صف التعديل المُسقَط نظيفًا. الحفظ c15095df4.
- الدليل: أُعيد التشغيل في 2026-11-30 على 05b3ca83c ضمن التشغيل نفسه (`+146 All tests passed`) ومنه «a dropped create takes the changes made on it with it»؛ والملف وحده على 05b3ca83c: `00:00 +6: All tests passed!`. النقطة 2 (المسار ب): عند `c15095df4^` مع الاختبار من c15095df4 فشل الملف وحده `00:00 +5 -1: Some tests failed.` والفاشل «a dropped create takes the changes made on it with it» (فشل تشغيل لا تجميع). النقطة 3: الفاشل هو حالة العيب نفسها (إسقاط إنشاء مرفوض يأخذ تابعيه معه). الحفظ c15095df4. evidence/MOB-04/ (command.txt وbase.txt وresult.txt).
- إثبات الإغلاق: دون شبكة: إضافة بند ودفعة عليه، رفض البند، إسقاطه، فلا رفض جديد ولا صف دفعة.
- المرحلة: P-MOB
- معيار القبول: الاختبار أخضر، وإسقاط إنشاء مرفوض لا يترك تغييرًا تابعًا.
- حالة الوكيل: broken
- خطورة الوكيل: medium

### MOB-05: Chat messages and provider offers written offline sit in plaintext SharedPreferences
- الجزء: الجوال
- الخطورة: متوسطة
- الحالة: أُصلحت ولم يكتمل التحقق
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/mob.txt (السطر 17)
- الملفات: `mobile/lib/core/storage/sealed_queue_store.dart`, `mobile/lib/features/chat/data/chat_outbox.dart`, `mobile/lib/features/provider_portal/data/provider_offer_queue.dart`, `mobile/lib/main.dart:215-226`
- السبب الجذري: الطابوران كانا يكتبان JSON خامًا في SharedPreferences.
- الحل الجذري: الحفظ f0fab894b (غير منشور): الطابوران في المخزن الآمن، وما تركه الإصدار القديم يُختم عند أول تشغيل ثم يُزال.
- الدليل: أُعيد التشغيل في 2026-11-30 على 05b3ca83c: `flutter test test/features/more/side_outboxes_test.dart test/features/provider_portal/provider_offline_test.dart test/features/chat/chat_provider_reliability_test.dart` ضمن التشغيل (`+146 All tests passed`) ومنها «MOB-05: a waiting message is sealed, never in plain preferences» و«what an older version left in plain preferences is sealed». لم تُجرَّب ترقية حقيقية على جهاز (انظر NEW-05). evidence/MOB-03/result.txt.
- إثبات الإغلاق: على جهاز بعد إرسال دون شبكة: لا مفتاح `aarast_chat_outbox:` في `shared_prefs/*.xml`، وترقية من نسخة قديمة تحمل رسائل منتظرة تنتقل ولا تضيع.
- المرحلة: P-MOB
- معيار القبول: لا نص رسالة ولا سعر عرض في ملفات `shared_prefs` بعد إرسال دون شبكة ولا بعد ترقية.
- حالة الوكيل: works-proven (privacy gap)
- خطورة الوكيل: medium

### MOB-06: Image upload has no send timeout or cancel
- الجزء: الجوال
- الخطورة: متوسطة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/mob.txt (السطر 18)
- الملفات: `mobile/lib/core/network/api_client.dart:772-800`, `mobile/test/core/network/upload_send_timeout_test.dart`
- السبب الجذري: `putBytes` بلا `sendTimeout` ولا إلغاء.
- الحل الجذري: الحفظ c15095df4: مهلة إرسال تتبع الحجم (`uploadSendTimeout(bytes.length)`، السطر 792) وقد أُثبتت. ما بقي: زر الإلغاء. `putBytes` يقبل `cancelToken` لكن مستعمليه `media_upload_api.dart:72` و`auth_repository.dart:711` لا يمرّرونه، ولا زر في الواجهة.
- الدليل: أُعيد التشغيل في 2026-11-30 على 05b3ca83c: `flutter test test/core/network/upload_send_timeout_test.dart` ضمن التشغيل (`+146 All tests passed`). بحث عن `cancelToken:` في `lib` لم يجد مرورًا له من الرفع. الحفظ c15095df4.
- إثبات الإغلاق: قطع الشبكة أثناء رفع: خطأ ضمن الحد، ولو أُضيف زر إلغاء يُختبر.
- المرحلة: P-MOB
- معيار القبول: رفع عالق ينتهي بخطأ ضمن مهلة محسوبة بالحجم، وللمستخدم إلغاؤه (أو يُقرر صراحة أن الإلغاء غير مطلوب).
- حالة الوكيل: broken
- خطورة الوكيل: medium

### MOB-07: Provider opening the app from a push lands in the couple's inbox
- الجزء: الجوال
- الخطورة: متوسطة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/mob.txt (السطر 19)
- الملفات: `mobile/lib/core/push/push_lifecycle_bridge.dart`, `mobile/test/core/push/push_lifecycle_bridge_test.dart:166,203`
- السبب الجذري: النقر على الإشعار يُحسم قبل قراءة سياقات الحساب، فتُحسب الجهة «زوجين».
- الحل الجذري: الحفظ c15095df4: ينتظر النقر السياقات (خمس ثوانٍ كحد أقصى) ثم يفتح صندوق المزوّد.
- الدليل: أُعيد التشغيل في 2026-11-30 على 05b3ca83c ضمن التشغيل نفسه (`+146 All tests passed`) ومنه «a provider tap waits for the account's contexts» و«a tap whose contexts never come opens the inbox in the end». والملف وحده بعد التراجع: `00:01 +14: All tests passed!`. النقطة 2 (المسار أ، لأن الاختبار لا يُجمَّع عند `c15095df4^` وهذا لا يُحتسب): زُرع السلوك القديم في `push_lifecycle_bridge.dart` (`!_accountWaitOver && false`، أي لا انتظار للسياقات؛ `change.patch`) فشل `00:01 +12 -2: Some tests failed.` والفاشلان «a provider tap waits for the account's contexts» (الفعلي `['/notifications']`) و«a tap whose contexts never come opens the inbox in the end»، وبعد التراجع نجح. النقطة 3: الأول هو حالة العيب نفسها (مزوّد ينقر فيصل إلى صندوق الأزواج). لم يُجرَّب إشعار حقيقي على جهاز. الحفظ c15095df4. evidence/MOB-07/ (change.patch وcommand.txt وbase.txt وresult.txt).
- إثبات الإغلاق: على جهاز بحساب مزوّد والتطبيق مقتول: نقر إشعار يفتح `/provider/notifications`.
- المرحلة: P-MOB
- معيار القبول: الاختباران أخضران، ونقر حقيقي على جهاز يصل إلى صندوق المزوّد.
- حالة الوكيل: unverified
- خطورة الوكيل: medium

### MOB-08: A direct edit can be overwritten by an older queued edit of the same row
- الجزء: الجوال
- الخطورة: متوسطة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/mob.txt (السطر 20)
- الملفات: `mobile/lib/core/offline/offline_contract.dart`, `mobile/test/offline/shared_write_route_test.dart:228`
- السبب الجذري: التعديل المباشر يُرسل أولًا وقت وجود تعديل أقدم معلّق لنفس الصف، فيعيد الأقدم الكتابة لاحقًا.
- الحل الجذري: الحفظ c15095df4: التعديل الجديد ينضم إلى المعلّق في موضعه.
- الدليل: أُعيد التشغيل في 2026-11-30 على 05b3ca83c ضمن التشغيل نفسه (`+146 All tests passed`) ومنه «a change of a row whose older change waits goes after it» و«a change answered with a 5xx waits on the phone under its request»؛ والملف وحده على 05b3ca83c: `00:00 +5: All tests passed!`. النقطة 2 (المسار ب): عند `c15095df4^` مع الاختبار من c15095df4 فشل الملف وحده `00:00 +4 -1: Some tests failed.` والفاشل «a change of a row whose older change waits goes after it» (فشل تشغيل لا تجميع). النقطة 3: الفاشل هو حالة العيب نفسها (تعديل أحدث لا يُكتب فوقه تعديل أقدم معلّق). الحفظ c15095df4. evidence/MOB-08/ (command.txt وbase.txt وresult.txt).
- إثبات الإغلاق: تعديل مصدر تمويل يعيد 503 ثم تعديله ثانية متصلًا: تبقى القيمة الثانية.
- المرحلة: P-MOB
- معيار القبول: الاختبار أخضر ولا تعدّل قيمة قديمة قيمة أحدث على أي من الأنواع الثلاثة.
- حالة الوكيل: partial
- خطورة الوكيل: medium

### MOB-09: The route tree is re-described in 5 places with hand-written strings
- الجزء: الجوال
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/mob.txt (السطر 21)
- الملفات: `mobile/lib/core/routing/app_router*.dart`, `mobile/lib/core/experience_v3/aarast_v3_adaptive.dart:359`, `mobile/lib/core/routing/aarast_back_button_dispatcher.dart`
- السبب الجذري: لا جدول مسارات واحد، بل خمسة أوصاف يدوية.
- الحل الجذري: جدول مسارات واحد يحمل الصلاحية والعقد والأب، تقرؤه المواضع الخمسة.
- الدليل: على 05b3ca83c ما زال `aarast_v3_adaptive.dart:359` يطابق `'/guest-onboarding-preview'`، وهو ليس مسارًا حقيقيًا (الحقيقي `/dev/guest-onboarding`). الملف لم يتغير بين a3e6fe82d و05b3ca83c (`git diff --stat`).
- إثبات الإغلاق: اختبار يقارن شجرة GoRouter بكل جدول فرعي ويفشل عند مسار ناقص.
- المرحلة: P-MOB
- معيار القبول: مصدر واحد للمسارات تقرؤه الخريطة والرجوع والكتالوج، واختبار يفشل لمسار غير مسجل.
- حالة الوكيل: wrong-logic
- خطورة الوكيل: medium

### MOB-10: Composition root repeats every provider's constructor in create and update
- الجزء: الجوال
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/mob.txt (السطر 22)
- الملفات: `mobile/lib/main.dart:593-860`
- السبب الجذري: لا مصنع واحد لكل مزوّد.
- الحل الجذري: مصنع واحد لكل مزوّد يمرَّر إلى `create` و`update`.
- الدليل: على 05b3ca83c عدّ `update:` في `main.dart` يعطي 14 و`create:` 21. و`marketplace.configureCatalogAudience(` ما زال يُستدعى بعد البناء في `main.dart:858`.
- إثبات الإغلاق: عدّ `update:` الذي يعيد بناء المزوّد يساوي صفرًا، ولا `configure...` بعد البناء.
- المرحلة: P-MOB
- معيار القبول: كل مزوّد يُبنى في مكان واحد.
- حالة الوكيل: partial
- خطورة الوكيل: medium

### MOB-11: `ProviderDashboardProvider` holds the whole provider portal
- الجزء: الجوال
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/mob.txt (السطر 23)
- الملفات: `mobile/lib/features/provider_portal/providers/provider_dashboard_provider.dart`
- السبب الجذري: صنف واحد لكل بوابة المزوّد.
- الحل الجذري: تقسيمه بحسب المجال خلف الواجهة نفسها.
- الدليل: على 05b3ca83c الملف 1781 سطرًا (`wc -l`)، ولم يتغير منذ a3e6fe82d.
- إثبات الإغلاق: لا ملف مزوّد في البوابة فوق حد متفق عليه (يحدده قرار المعمارية).
- المرحلة: P-MOB
- معيار القبول: كل مجال له مزوّد، وإشعار واحد لا يعيد بناء كل الشاشات.
- حالة الوكيل: wrong-logic
- خطورة الوكيل: medium

### MOB-12: Money sums, parsing and loading done inside widgets
- الجزء: الجوال
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/mob.txt (السطر 24)
- الملفات: `mobile/lib/features/wedding_plans/screens/wedding_plan_dashboard_screen.dart:44`, `mobile/lib/features/home/data/dashboard_summary_sources.dart:901`, `mobile/lib/features/marketplace/models/provider_budget_match_intent.dart:57`
- السبب الجذري: الحساب والتحليل في الشاشات.
- الحل الجذري: المزوّد يعرض الأرقام المشتقة، ومحلل واحد.
- الدليل: على 05b3ca83c `afterWeddingFrom` ما زالت في ملف الشاشة (`:44`)، وللدالة `_moneyValue` نسختان (`dashboard_summary_sources.dart:901` و`provider_budget_match_intent.dart:57`)، وفي `lib` ثمانٍ وستون موضع `num.tryParse` أو `double.tryParse` (`grep -rn`).
- إثبات الإغلاق: لا `tryParse` على مال خارج المحلل الواحد.
- المرحلة: P-MONEY
- معيار القبول: الرئيسية وتبويب المال يقرآن رقمًا واحدًا من مصدر واحد.
- حالة الوكيل: wrong-logic
- خطورة الوكيل: medium

### MOB-13: "One source of words" (D129) is mostly not true
- الجزء: الجوال
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/mob.txt (السطر 25)
- الملفات: `mobile/lib/core/l10n/aarast_text.dart`, `mobile/lib/**`
- السبب الجذري: نصوص عربية حرفية في الكود.
- الحل الجذري: نقل النص المتبقي بحسب الميزة وإفشال الفحص عند أي نص جديد.
- الدليل: على 05b3ca83c: 466 ملفًا في `lib` خارج `l10n/` فيها حروف عربية (يشمل التعليقات)، و41 ملفًا فقط يستعمل `context.text` أو `aarastText`، و1147 سطرًا فيه `say(` (`grep -rlE "[ء-ي]"`). الأرقام تقريبية لأن العدّ يشمل التعليقات.
- إثبات الإغلاق: الفحص يفشل عند أي نص عربي حرفي جديد في `lib` خارج `l10n`.
- المرحلة: P-UX
- معيار القبول: نزول عدّاد النصوص الحرفية إلى حد متفق عليه والفحص لا يقبل زيادة.
- حالة الوكيل: partial
- خطورة الوكيل: medium

### MOB-14: Switching plan during a sync marks an accepted write as failed
- الجزء: الجوال
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/mob.txt (السطر 26)
- الملفات: `mobile/lib/core/network/api_client.dart:537-551`, `mobile/lib/core/offline/offline_sync_service.dart`
- السبب الجذري: فحص جيل السياق يرفض ردًا قديمًا ولو قبله الخادم.
- الحل الجذري: استثناء طلبات الطابور من فحص السياق.
- الدليل: على 05b3ca83c `_requestUsesAStaleScope` (`api_client.dart:537`) تقارن جيل السياق لكل الطلبات ولا تستثني طلبات المزامنة؛ الاستثناء الوحيد `_isAccountSessionRestoreRequest`.
- إثبات الإغلاق: اختبار: تبديل خطة أثناء مزامنة لا يستهلك محاولة ولا يضع `syncError`.
- المرحلة: P-MOB
- معيار القبول: الاختبار أخضر.
- حالة الوكيل: partial
- خطورة الوكيل: low

### MOB-15: Strings joined with « · » outside `factsLine`
- الجزء: الجوال
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/mob.txt (السطر 27)
- الملفات: `mobile/lib/features/finance/widgets/funding_sheets.dart` وغيره (36 ملفًا)
- السبب الجذري: تركيب النص يدويًا بدل `factsLine`.
- الحل الجذري: استبدالها بـ`factsLine`.
- الدليل: على 05b3ca83c: `grep` على النمط `x · $y` في `lib` يعطي 40 موضعًا في 36 ملفًا، وفي `join(' · ')` موضعان، و`factsLine(` له 94 موضع استدعاء. العدد المصدري (49 في 37 ملفًا) أعلى لأن نمط العدّ هنا أضيق.
- إثبات الإغلاق: لا `' · '` مركّبة في `lib` خارج `factsLine`.
- المرحلة: P-UX
- معيار القبول: الفحص يفشل عند تركيب جديد.
- حالة الوكيل: partial
- خطورة الوكيل: low

### MOB-16: Pending-changes titles: decimal point dropped, 9 of 16 change types unnamed
- الجزء: الجوال
- الخطورة: منخفضة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/mob.txt (السطر 28)
- الملفات: `mobile/lib/core/offline/offline_sync_service.dart`, `mobile/test/offline/pending_change_titles_test.dart:41,52`
- السبب الجذري: حذف كل غير الأرقام من المبلغ، وغياب أسماء لتسعة أنواع.
- الحل الجذري: الحفظ c15095df4: كاتب الأرقام الواحد للمال، وأسماء كل الأنواع في `lib/l10n`. وهذا ما أُثبت. بقي ما يذكره نص المصدر «Separately»: `loadBlockedIssues` و`SyncIssueSummary` غير مستعملتين في أي شاشة.
- الدليل: أُعيد التشغيل في 2026-11-30 على 05b3ca83c ضمن التشغيل نفسه (`+146 All tests passed`) ومنه «an amount is written by the money's one number writer» و«every kind of change the queue carries says what it is»؛ والملف وحده: `00:00 +2: All tests passed!`. النقطة 2 (المسار ب): عند `c15095df4^` مع الاختبار من c15095df4 فشل الملف وحده `00:00 +0 -2: Some tests failed.` والفاشلان هما الاختباران المذكوران (فشل تشغيل لا تجميع). النقطة 3: هما حالتا العيب نفسه (النقطة العشرية والأسماء الناقصة). الحفظ c15095df4. البقية (القاعدة D) ما زالت قائمة على 05b3ca83c: `loadBlockedIssues` معرَّفة في `offline_sync_service.dart:168` و`SyncIssueSummary` في `sync_status.dart:61`، ولا قارئ لهما في `lib` خارج تعريفهما، ومستدعيهما الوحيد الاختبار `offline_sync_error_handling_test.dart:214,251`. evidence/MOB-16/ (command.txt وbase.txt وresult.txt).
- إثبات الإغلاق: الاختبار أخضر (تحقق)؛ والبقية: إما شاشة تقرأ `loadBlockedIssues` أو حذفهما مع اختبارهما، ويُتحقق بـ`grep` في `lib`.
- المرحلة: P-MOB
- معيار القبول: «1500.50» يظهر كما هو وكل نوع له اسم.
- حالة الوكيل: wrong-logic
- خطورة الوكيل: low

### MOB-17: Extra reads: sheet re-queries the DB on every rebuild; every money screen re-downloads all money
- الجزء: الجوال
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/mob.txt (السطر 29)
- الملفات: `mobile/lib/core/offline/offline_status_widgets.dart:333-346`, `mobile/lib/features/finance/providers/finance_provider.dart:202`
- السبب الجذري: `FutureBuilder(future: _load())` داخل `StatelessWidget.build`.
- الحل الجذري: حفظ المستقبل في الحالة وتحديث المال عند قِدَمه فقط.
- الدليل: على 05b3ca83c `_PendingChangesSheet` ما زال `StatelessWidget` ويستدعي `_load()` داخل `build` (`:345`). الملف لم يتغير منذ a3e6fe82d. لم يُفحص `loadMoney` بالعدّ.
- إثبات الإغلاق: اختبار عدّ استعلامات عند إعادة بناء الورقة.
- المرحلة: P-MOB
- معيار القبول: إعادة البناء لا تُعيد الاستعلام.
- حالة الوكيل: partial
- خطورة الوكيل: low

### MOB-18: Dates and times read on three different clocks
- الجزء: الجوال
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/mob.txt (السطر 30)
- الملفات: `mobile/lib/features/finance/models/funding_source.dart:135-136`, `mobile/lib/core/utils/plan_day.dart:17`, `mobile/lib/features/notifications/screens/notifications_screen.dart:629`
- السبب الجذري: قارئ واحد للأيام وآخر للّحظات لم يُعمَّم.
- الحل الجذري: قارئ لكل نوع قيمة.
- الدليل: على 05b3ca83c `LoanRepayment.fromJson` يقرأ `dueDate` و`paidAt` بـ`DateTime.tryParse` الخام (`funding_source.dart:135-136`) بينما أيام الخطة تمر بـ`planDayFromJson`، والإشعارات `toLocal()`. تقصير الأثر (دفعة بين 00:00 و03:00 تظهر باليوم السابق) غير مثبت: يتوقف على نوع حقل الخادم ولم يُفحص.
- إثبات الإغلاق: اختبار بدفعة عند 00:30 بتوقيت صنعاء يظهر يومها الصحيح.
- المرحلة: P-MOB
- معيار القبول: قارئ واحد لكل نوع وفحص يمنع `DateTime.tryParse` الخام على حقل مال.
- حالة الوكيل: unverified
- خطورة الوكيل: low

### MOB-19: Architecture docs contradict the code
- الجزء: الجوال
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/mob.txt (السطر 31)
- الملفات: `docs/frontend/MOBILE_ARCHITECTURE.md:89`, `docs/frontend/OFFLINE_SQLITE.md:169-172`
- السبب الجذري: الوثيقتان لم تُحدَّثا بعد الكود.
- الحل الجذري: تصحيح الوثيقتين.
- الدليل: على 05b3ca83c `MOBILE_ARCHITECTURE.md:89` ما زال يقول إن إرسال الرسائل متصل فقط، و`OFFLINE_SQLITE.md:169-172` ما زال يقول إن شاشة العمل المحجوب لا تعرض إسقاطًا، والكود فيه الإسقاط (`_dropChange`) وصندوق المحادثة `ChatOutbox`.
- إثبات الإغلاق: `rg` لا يجد العبارتين القديمتين.
- المرحلة: P-HANDOVER
- معيار القبول: الوثيقتان تطابقان الكود.
- حالة الوكيل: wrong-logic
- خطورة الوكيل: low

### TEST-01: The on-screen money verdict for `COVERED_IF_PLEDGES` is asserted nowhere. The test that claims to cover it tests a model no screen uses for that.
- الجزء: الفحوص
- الخطورة: حرجة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/test.txt (السطر 31)
- الملفات: `mobile/lib/features/finance/widgets/money_cover_words.dart:75-76`, `mobile/test/features/finance/money_cover_tag_test.dart`, `mobile/test/features/finance/money_terms_test.dart`
- السبب الجذري: اختبار كُتب لنموذج مشترك لم تعتمده الشاشات.
- الحل الجذري: الحفظ cb11c1ac2 (غير منشور) أضاف `money_cover_tag_test.dart` يفحص `moneyCoverTag` للأحكام الأربعة. لم يُحذف الحقل الميت في `moneyHeadline` ولم يُصحَّح بيان MONEY_TERMS، وهما قائمان (انظر الدليل).
- الدليل: أُعيد التشغيل في 2026-11-30 على 05b3ca83c: `flutter test test/features/finance/money_cover_tag_test.dart` ضمن التشغيل (`+146 All tests passed`). الحفظ cb11c1ac2. العطب 28 زُرع في 2026-11-30 في شجرة مؤقتة على 05b3ca83c («يكفي إن وصل الموعود» إلى «يكفي»): `flutter test test/features/finance/money_cover_tag_test.dart` فشل (`+2 -2: Some tests failed`)، وبعد التراجع `+4: All tests passed!`. النقطة 3: `moneyCoverTag` تستعملها الرئيسية (`wedding_plan_dashboard_screen.dart:427`) وتبويب المال (`money_overview_screen.answer.dart:250`). البقايا (القاعدة D) فُحصت على 05b3ca83c وكلتاهما قائمة: (1) الحقول الميتة: `money_headline.dart` ما زال يعرّف `leadIsOwners` (`:62`) و`shortBy` (`:77`) و`committedInBudget` (`:93`) وغيرها، والشاشة `money_overview_screen.answer.dart:196-290` لا تقرأ إلا `lead` و`mahrPart` و`agreementsPart` و`agreed` و`paid` و`paidShare`؛ (2) `docs/project/MONEY_TERMS.md:62-63,66` ما زال يقول إن الرئيسية وتبويب المال يأخذان كل رقم من `moneyHeadline` ويستشهد بـ`home_final_test.dart` وهو غير موجود في المستودع (`git ls-files` لا يجده). لذلك الحالة جزئية. evidence/TEST-01/ وevidence/MOB-03/result.txt.
- إثبات الإغلاق: زرع العطب 28 فيفشل `money_cover_tag_test` (أُعيد وثبت، تحقق). والبقية: حذف الحقول الميتة من `moneyHeadline` وتصحيح MONEY_TERMS:62-66 (يُتحقق بـ`grep` للحقول وبغياب `home_final_test.dart` من الوثيقة).
- المرحلة: P-TEST
- معيار القبول: العطب 28 يُحمّر اختبارًا، وقول «يكفي» المجرد ممنوع حين يكون الحكم COVERED_IF_PLEDGES.
- حالة الوكيل: broken
- خطورة الوكيل: critical

### TEST-04: Home money card tests inject the verdict and then find the string they injected.
- الجزء: الفحوص
- الخطورة: عالية
- الحالة: أُصلحت ولم يكتمل التحقق
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/test.txt (السطر 34)
- الملفات: `mobile/lib/features/wedding_plans/screens/wedding_plan_dashboard_screen.dart:415-437`, `mobile/test/features/finance/money_cover_tag_test.dart`, `mobile/test/features/wedding_plans/dashboard_money_card_figures_test.dart`
- السبب الجذري: الاختبارات أدنى من تركيب الشاشة نفسها.
- الحل الجذري: الحفظ cb11c1ac2: الرئيسية تستعمل `moneyCoverFigure` (دالة لوحة المال) وتُختبر مخفية ومعروضة. يبقى غير مختبر أن الرئيسية تمرّر مفتاح الإخفاء (اعتراف الحفظ نفسه). وما زال الاختبار القديم يحقن `words: 'تكفي'` (لم يُعاد فحصه).
- الدليل: أُعيد التشغيل في 2026-11-30 على 05b3ca83c: `flutter test test/features/finance/money_cover_tag_test.dart test/features/wedding_plans/dashboard_money_card_figures_test.dart` ضمن التشغيل (`+146 All tests passed`). الحفظ cb11c1ac2؛ `moneyCoverFigure` مستعملة في `wedding_plan_dashboard_screen.dart:423`. العطب 29 (`moneyCoverFigure` تتجاهل `hidden`) زُرع في 2026-11-30 في شجرة مؤقتة على 05b3ca83c: الأمر نفسه فشل (`+33 -1: Some tests failed`) في `money_cover_tag_test.dart` («أخفِ المبالغ» hides the tag's figure, and only then)، لا في `dashboard_money_card_figures_test.dart` الذي نجح (تصحيح لما كُتب سابقًا)؛ وبعد التراجع `+34: All tests passed!`. النقطة 3 تسقط: عيب البند هو أن بطاقة الرئيسية لا تحترم «أخفِ المبالغ». زُرع هذا العيب نفسه على الشاشة (`wedding_plan_dashboard_screen.dart:423`، `hidden: hidden` إلى `hidden: false`؛ `screen-fault.patch`) فنجح الاختباران كاملين (`00:02 +34: All tests passed!`)، أي لا اختبار يرى عيب الرئيسية، والحفظ نفسه يعترف بذلك. النقطة 2 صحيحة للدالة المشتركة وحدها. evidence/TEST-04/.
- إثبات الإغلاق: اختبار على شاشة الرئيسية بتفضيل `hideAmounts` مفعّل يفشل تحت `screen-fault.patch` ويمر دونه. (زرع العطب 29 في الدالة المشتركة فقط أُعيد وثبت، لكنه لا يكفي.)
- المرحلة: P-TEST
- معيار القبول: العطب 29 يُحمّر اختبارًا، واختبار على الشاشة نفسها يمرّر الحكم من `MoneySummary`.
- حالة الوكيل: broken
- خطورة الوكيل: high

### TEST-06: The phone's production offline store (SQLCipher) runs in no automated suite, including the money wipe on lost permission.
- الجزء: الفحوص
- الخطورة: عالية
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: sources/agent-reports/test.txt (السطر 36)
- الملفات: `mobile/lib/core/offline/local_database_mobile.dart:432-451`, `mobile/integration_test/offline_queue_sqlite_android_test.dart`, `mobile/test/offline/plan_money_wipe_test.dart`
- السبب الجذري: تنفيذان لعقد واحد، يُختبر أحدهما.
- الحل الجذري: الحفظ d433b4998 أضاف إلى اختبار الجهاز حالتي فقدان المفتاح وعودة `sent`. لم يُشغَّل العقد على التنفيذين، ولا CI للمحاكي.
- الدليل: بتاريخ 2026-11-30 على 05b3ca83c (الحفظ المصلح جزئيًا d433b4998) `grep deletePlanMoney` في `mobile/integration_test` لا يجد شيئًا، وفي `mobile/test` يجده في `plan_money_wipe_test.dart:83,111` (على التنفيذ الـJSON). `sqflite_common_ffi` غير موجودة في `pubspec.yaml`. `ci.yml` لا يشغّل اختبار الجهاز. لم يُشغَّل اختبار الجهاز (خارج المرحلة).
- إثبات الإغلاق: العطب 22: تعطيل مسح جدول مال من `planMoneyCacheTables` على التنفيذ الحقيقي فيفشل اختبار.
- المرحلة: P-TEST
- معيار القبول: مسح المال عند فقدان الصلاحية مُختبر على SQLCipher لكل جدول، وآليًا.
- حالة الوكيل: unverified
- خطورة الوكيل: high (privacy, offline money)

### TEST-09: Golden images are regenerated in the same commit as the behaviour change, and CI never runs them.
- الجزء: الفحوص
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/test.txt (السطر 39)
- الملفات: `.github/workflows/ci.yml:178-179`, الحفظان `f1eb17602` و`a7e43372d`
- السبب الجذري: الصور المرجعية تُستعمل موافقةً لا انحدارًا.
- الحل الجذري: إعادة توليد الصور في حفظ مستقل يسمّي القرار، ووظيفة CI على ويندوز.
- الدليل: على 05b3ca83c `ci.yml:179` ما زال `flutter test --exclude-tags golden` والتعليق في `:178` يقول إن الصور تُشغّل محليًا فقط. الحفظان `f1eb17602` و`a7e43372d` من 2026-11-28 و2026-11-29 (`git log --format='%h %ad' -- mobile/test/goldens`).
- إثبات الإغلاق: وظيفة CI تشغّل الاختبارات الموسومة `golden`.
- المرحلة: P-TEST
- معيار القبول: CI يشغّل الصور المرجعية وتجديدها في حفظ منفصل.
- حالة الوكيل: partial
- خطورة الوكيل: medium

### TEST-10: The D85 offline contract test only catches typed dio calls.
- الجزء: الفحوص
- الخطورة: متوسطة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: لا تنطبق
- المصدر: sources/agent-reports/test.txt (السطر 40)
- الملفات: `mobile/test/core/offline/offline_contract_test.dart:14-16`
- السبب الجذري: مطابقة نمط بدل تحليل أنواع.
- الحل الجذري: الحفظ cb11c1ac2: النمط يطابق `.dio.(get|post|patch|put|delete|request|fetch|head|download)\s*[<(]` أي المطبوع وغير المطبوع.
- الدليل: أُعيد التشغيل في 2026-11-30 على 05b3ca83c: `flutter test test/core/offline/offline_contract_test.dart` ضمن التشغيل (`+146 All tests passed`) والنمط ظاهر في السطر 14-16 من الاختبار. العطب 27 (`apiClient.dio.get('/x')` بلا نوع في `finance_api.costs.dart`) زُرع في 2026-11-30 في شجرة مؤقتة على 05b3ca83c: `flutter test test/core/offline/offline_contract_test.dart` فشل (`+1 -1`، «finance_api.costs.dart: 3 raw API calls, baseline 2»)، وبعد التراجع `+2: All tests passed!`. الحفظ cb11c1ac2. evidence/TEST-10/.
- إثبات الإغلاق: إضافة `apiClient.dio.get('/x')` في ملف بيانات تفشل الاختبار (أُعيد وثبت).
- المرحلة: P-TEST
- معيار القبول: العطب 27 يُحمّر الاختبار.
- حالة الوكيل: partial
- خطورة الوكيل: medium

### UI-01: رأس المال يجمع «1 مليون» و«600,000» في سطر واحد
- الجزء: واجهة الجوال
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: docs/project/STATUS.md (STATUS.md: الخطوة التالية، فقرة جولة الواجهة (العيوب المعروفة))؛ sources/master-plan-draft-2026-11-30.txt (صف UI-01 إلى UI-06)
- الملفات: لم يُحدد: لا نص «رأس المال» في `mobile/lib` (بحث `رأس` في `.dart` و`.arb` لم يجد شيئًا)
- السبب الجذري: غير مُحدد: خلط شكل الأرقام (مختصر وكامل) في سطر مجمَّع، يلزم رؤية الشاشة بالبيانات.
- الحل الجذري: غير مذكور في المصدر
- الدليل: لم أجد الشاشة بالاسم في الكود؛ لا يُحسم إلا بجولة على الجهاز بالبيانات التي ظهر بها (خارج هذه المرحلة). `sumSafeMoneyFigure` (`compact_money_figure.dart`) هي القاعدة القائمة لأرقام تُقرأ معًا.
- إثبات الإغلاق: لقطة للشاشة بالبيانات نفسها لا تخلط الصيغتين.
- المرحلة: P-UX
- معيار القبول: كل الأرقام في السطر الواحد بصيغة واحدة.
- حالة المصدر: مفتوحة لجولة الواجهة

### UI-02: نسبة الضيوف تُكتب «86/124» وغيرها «86 من 124»
- الجزء: واجهة الجوال
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: docs/project/STATUS.md (STATUS.md: الخطوة التالية، فقرة جولة الواجهة (العيوب المعروفة))؛ sources/master-plan-draft-2026-11-30.txt (صف UI-01 إلى UI-06)
- الملفات: `mobile/lib/features/guests/screens/guest_list_screen_helpers.dart:208`, `mobile/lib/features/guests/screens/guest_attendance_screen.dart:292`, `mobile/lib/features/guests/widgets/occasion_invitees_sheet.dart:106`
- السبب الجذري: لا صياغة واحدة للنسبة.
- الحل الجذري: صياغة واحدة (من) في كل المواضع.
- الدليل: على 05b3ca83c `guest_list_screen_helpers.dart:208` يكتب `'$yes/$all'` بينما `guest_attendance_screen.dart:292` و`occasion_invitees_sheet.dart:106` يكتبان «من». لم تتغير الملفات منذ a3e6fe82d.
- إثبات الإغلاق: بحث `'\$a/\$b'` في الضيوف لا يجد شيئًا.
- المرحلة: P-UX
- معيار القبول: كل نسب الضيوف بصيغة واحدة.
- حالة المصدر: مفتوحة لجولة الواجهة

### UI-03: إجابة «ما أحتاجها/بعدين» في الرئيسية وإجابة «لا أحتاجه/لاحقًا» في شاشة البند: كلمتان لأمر واحد
- الجزء: واجهة الجوال
- الخطورة: منخفضة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: لم يُتحقق منها (لا سجل للحفظ الذي بُنيت منه نسخة التطبيق الموزعة؛ يُسأل رشاد. الحفظ f1eb17602 سلف لـa3e6fe82d)
- المصدر: docs/project/STATUS.md (STATUS.md: ما ثبت وما لم يثبت، «من مراجعة الكود ولم يُصلح»)؛ sources/master-plan-draft-2026-11-30.txt (صف UI-01 إلى UI-06)
- الملفات: `mobile/lib/features/wedding_plans/widgets/dashboard/aarast_dashboard_suggestions.dart:131,144`, `mobile/lib/l10n/app_ar.arb:31,39`
- السبب الجذري: STATUS.md سجّل العيب في الحفظ ec04b2b76 (2026-11-28 04:23)، ثم غيّر الحفظ f1eb17602 (2026-11-28 21:54) النصّين (`'ما أحتاجها'` إلى `'لا أحتاجه'`، و`'بعدين (أسبوع)'` إلى `'لاحقًا (أسبوع)'`)، وبقيت «ما أحتاجها» و«بعدين» في تعليقات الكود وحدها.
- الحل الجذري: الحفظ f1eb17602 وحّد الكلمتين؛ بقي تنظيف التعليقات فقط.
- الدليل: الحفظ المصلح f1eb17602 (سلف لـa3e6fe82d)، والتاريخ 2026-11-30. المسار (ب) للنقطة 2: عند f1eb17602^ مع الاختبار من f1eb17602 فشل `dashboard_guidance_test` (`00:03 +7 -3: Some tests failed`، والفاشل «a suggestion is answered «لا أحتاجه» or «لاحقًا»»، فشل تشغيل لا تجميع؛ الاختبار يتوقع تسمية «لا أحتاج التصوير» والشيفرة القديمة فيها «ما أحتاج التصوير»، وهذه حالة العيب نفسها في طرف الرئيسية؛ وطرف شاشة البند قبل f1eb17602 غير مغطى باختبار، وتطابق الكلمتين فحص نصي)؛ وعلى 05b3ca83c نجح (`+10`). evidence/UI-03/. على 05b3ca83c ورقة الرئيسية تعرض `label: 'لا أحتاجه'` (`:131`) و`'لاحقًا (أسبوع)'` (`:144`) وشاشة البند `budgetItemNotNeeded` «لا أحتاجه» و`budgetItemLater` «لاحقًا» (`app_ar.arb:39,31`). `git merge-base --is-ancestor f1eb17602 a3e6fe82d` ينجح. `flutter test test/features/wedding_plans/dashboard_guidance_test.dart` من `mobile/` في 2026-11-30: `00:01 +10: All tests passed!`. الفرق الباقي «(أسبوع)» مقصود: يفسّر المدة.
- إثبات الإغلاق: لا نص «ما أحتاجها» ولا «بعدين» على زر مرئي (`grep` خارج التعليقات لا يجدها).
- المرحلة: P-UX
- معيار القبول: الكلمتان متطابقتان بين الرئيسية وشاشة البند.
- حالة المصدر: مفتوحة لجولة الواجهة

### UI-04: priceAgeLine في provider_trust_signals.dart بلا مستعمل
- الجزء: واجهة الجوال
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: docs/project/STATUS.md (STATUS.md: ما ثبت وما لم يثبت، «من مراجعة الكود ولم يُصلح»)؛ sources/master-plan-draft-2026-11-30.txt (صف UI-01 إلى UI-06)
- الملفات: `mobile/lib/features/marketplace/widgets/provider_trust_signals.dart:42`, `mobile/test/features/marketplace/provider_trust_signals_test.dart:138`, `mobile/test/features/wedding_plans/bride_plan_more_test.dart:112`
- السبب الجذري: دالة بقيت بعد أن غادرها مستعملها في الشاشات.
- الحل الجذري: حذفها مع اختباراتها، أو إعادتها إلى شاشة بقرار (لا تُحذف قبل فحص المستدعين).
- الدليل: على 05b3ca83c `grep priceAgeLine` يجد تعريفها فقط في `lib` (`:42`) وأربعة استدعاءات في الاختبارات، فهي بلا مستعمل في الإنتاج.
- إثبات الإغلاق: `grep priceAgeLine` في `lib` لا يجد تعريفًا بلا مستعمل، أو يجد مستعملًا.
- المرحلة: P-UX
- معيار القبول: لا دالة ميتة في الودجات.
- حالة المصدر: مفتوحة لجولة الواجهة

### UI-05: رقم هيرو تبويب المال يُقرَّب لعُشر المليون («2.2 مليون» لمبلغ 2,150,000) والرئيسية تكتبه كاملًا
- الجزء: واجهة الجوال
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: docs/project/STATUS.md (STATUS.md: ما ثبت وما لم يثبت، «من مراجعة الكود ولم يُصلح»)؛ sources/master-plan-draft-2026-11-30.txt (صف UI-01 إلى UI-06)
- الملفات: `mobile/lib/features/finance/screens/money_overview_screen.answer.dart:226`, `mobile/lib/core/utils/money_formatters.dart:214-219`
- السبب الجذري: هيرو التبويب يستعمل `compactMoneyParts` وهي تقرّب لعُشر المليون (`compactTenths`) دون القاعدة الآمنة للجمع.
- الحل الجذري: استعمال `sumSafeMoneyParts` أو الصيغة الكاملة حين يضيع شيء بالاختصار.
- الدليل: على 05b3ca83c `money_overview_screen.answer.dart:226` يستدعي `compactMoneyParts(moneyValue(lead))`، و`compactTenths` تقرّب `(value / (unit/10)).round()` فيصير 2,150,000 إلى 2.2. لم أشغّل الشاشة؛ الاستنتاج من الكود. الملفان لم يتغيرا منذ a3e6fe82d.
- إثبات الإغلاق: اختبار بمبلغ 2,150,000 يقرأ الرقم الحقيقي في الهيرو.
- المرحلة: P-MONEY
- معيار القبول: الهيرو والرئيسية يكتبان المبلغ نفسه بلا ضياع.
- حالة المصدر: مفتوحة لجولة الواجهة

### UI-06: شريط فاتح فوق سماء شاشة الفتح تحت شريط الحالة (ملاحظة شكلية على محاكي أندرويد 16)
- الجزء: واجهة الجوال
- الخطورة: منخفضة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: docs/project/STATUS.md (STATUS.md: ما ثبت وما لم يثبت، محاكي أندرويد 16)؛ sources/master-plan-draft-2026-11-30.txt (صف UI-01 إلى UI-06)
- الملفات: غير مذكور في المصدر
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: غير مذكور في المصدر
- الدليل: ملاحظة بصرية على محاكي أندرويد 16 فقط، ولا يُثبت أو يُنفى إلا على المحاكي (خارج هذه المرحلة).
- إثبات الإغلاق: لقطة المحاكي لشاشة الفتح بلا الشريط.
- المرحلة: P-UX
- معيار القبول: لقطة محاكي أندرويد 16 تُظهر سماء الشاشة حتى شريط الحالة.
- حالة المصدر: مفتوحة لجولة الواجهة

### NEW-02: تعليق المرور على المسارات عند شاشة التقييمات (المسار 54) في التشغيل المتتالي
- الجزء: الفحوص
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لا تنطبق
- المصدر: sources/master-plan-draft-2026-11-30.txt (جدول «نتائج جديدة ظهرت أثناء المعالجة والتخطيط»)
- الملفات: `scripts/walks/out/route_sweep.log` (مجلد خارج Git: `.gitignore:63`)
- السبب الجذري: غير مُحدد
- الحل الجذري: غير مذكور في المصدر
- الدليل: السجل الموجود يخالف وصف التعليق: يحتوي `WALK route_sweep 54 /wedding-plans/:planId/providers/reviews PASS` ثم الخطوات 61 و62 و63 `PASS` وينتهي بـ`WALK route_sweep DONE 63/63 steps passed` و`All tests passed`، أي تشغيل كامل لم يعلق (التاريخ في السجل 2026-11-29). لا تشغيل جديد هنا (الجولات من اختصاص المهمة 15). وهذا لا ينفي التعليق في التشغيل المتتالي مع غيره.
- إثبات الإغلاق: ثلاث تشغيلات متتالية للمسح كاملة تمر بلا تعليق عند المسار 54، في المهمة 15.
- المرحلة: P-TEST
- معيار القبول: المسح يمر 63/63 ثلاث مرات متتالية.
- حالة المصدر: مفتوح، علته غير معروفة

### NEW-05: نقل الطابورين من التخزين المكشوف إلى المخزن الآمن لم يُجرَّب في ترقية حقيقية ولا في استرجاع نسخة احتياطية
- الجزء: الجوال
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: sources/master-plan-draft-2026-11-30.txt (جدول «نتائج جديدة ظهرت أثناء المعالجة والتخطيط»)
- الملفات: `mobile/lib/core/storage/sealed_queue_store.dart`, `mobile/lib/main.dart:215-226`, `mobile/android/app/src/main/AndroidManifest.xml:11`
- السبب الجذري: النقل (الحفظ f0fab894b) مُختبر بوحدات فقط.
- الحل الجذري: غير مذكور في المصدر
- الدليل: اختبارات الوحدة تغطي الختم والمنقول من النسخة القديمة وعدم قراءة المخزن (`side_outboxes_test.dart` الاختبارات الثلاثة `MOB-05`، ضمن التشغيل `+146 All tests passed`). `allowBackup="false"` في المانيفست فلا استرجاع من نسخة سحابية. الترقية الحقيقية من نسخة قديمة على جهاز لم تُجرَّ (خارج المرحلة).
- إثبات الإغلاق: على المحاكي: تثبيت النسخة القديمة وفيها رسالة منتظرة ثم ترقية، فالرسالة تُرسل ولا يبقى مفتاح خام.
- المرحلة: P-MOB
- معيار القبول: الترقية على جهاز تنقل الرسائل والعروض المنتظرة دون فقد ولا نسخة خام.
- حالة المصدر: مفتوح

### NEW-201: إعادة تهيئة المخزن عند فقدان المفتاح تحذف التغييرات غير المرسلة بصمت
- الجزء: الجوال
- الخطورة: متوسطة
- الحالة: قرار ينتظر الاعتماد
- حالة الإنتاج: لا تنطبق
- المصدر: تحقق t6a-mobile لـMOB-02 على 05b3ca83c
- الملفات: `mobile/lib/core/offline/local_database_mobile.dart:105-143`
- السبب الجذري: الحل المنفَّذ (d433b4998) يحذف الملف مباشرة ويكتفي بتسجيل `OFFLINE_STORE_RESET`، بخلاف الحل الجذري المقترح في MOB-02 (عدّ التغييرات غير المرسلة وعرض «ابدأ من جديد على هذا الجوال»). لا يعلم المستخدم أن دفعة أو تكلفة لم تُرسل بعد فُقدت.
- الحل الجذري: قرار المالك: إما إعلام المستخدم بعدد ما فُقد بعد إعادة التهيئة، أو الإبقاء على الصمت.
- الدليل: قراءة `local_database_mobile.dart` على 05b3ca83c: `deleteDatabase(fullPath)` في المسارين (`reason: key_missing` و`not_a_database`) ولا تعرض واجهة شيئًا. ولا يمكن استرجاع الملف دون المفتاح في الحالتين، فالفقد حتمي والإعلام فقط هو المتاح.
- إثبات الإغلاق: قرار مكتوب في DECISIONS، ثم اختبار يطابقه.
- المرحلة: P-DEC
- معيار القبول: قرار صريح من رشاد، وسلوك الجوال يطابقه.
- القرار: هل تُعلَم الجوال المستخدم حين تُحذف تغييراته غير المرسلة بسبب فقدان المفتاح، أم يبقى الصمت؟
