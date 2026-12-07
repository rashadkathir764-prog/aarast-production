# جوانب database

- القاعدة: 05b3ca83c، والإنتاج a3e6fe82d، والتاريخ 2026-11-30

### NEW-810: «المدفوع» في الاتفاق رقم محفوظ لا يُقارَن بدفتر دفعاته، والقاعدة تقبل أن يختلفا
- الجزء: قاعدة البيانات وسلامة البيانات
- الخطورة: منخفضة
- الحالة: ثبت عدم صحتها
- حالة الإنتاج: لا تنطبق
- المصدر: evidence/aspect-database/result-v2.txt
- الملفات: `backend/prisma/migrations/20260714190000_unify_money_domain/migration.sql:412-471`، `backend/prisma/schema/finance.prisma:118`، `backend/src/wedding-costs/wedding-costs.service.ts:911`، `backend/src/modules/finance/infrastructure/money-picture.ts:74-85`، `backend/test/financial-ledger.test.ts:22-33`
- السبب الجذري: الادعاء الأصلي خاطئ. القاعدة تقارن «المدفوع» بالدفتر فعلًا. الدالة `aarast_validate_wedding_cost_ledger` (`migration.sql:412-461`) تجمع الدفتر بإشارة العكس، وتحسم بخطأ «wedding cost % does not match its payment ledger» (`:454`) إن اختلف المجموع عن `paidAmount`، أو تجاوز الإجمالي، أو خالفت الحالة الدفتر. ويربطها مشغّلان `DEFERRABLE INITIALLY DEFERRED` (`:463-471`): `WeddingCost_ledger_integrity` على الاتفاق، و`CostPayment_ledger_integrity` على الدفتر. وتعليق الترحيلة نفسها يقول إن المسارات المباشرة تفشل «at COMMIT». المشغّلان المؤجلان يعملان عند الحفظ، والفحص الأول لم يحفظ.
- الحل الجذري: لا يلزم لتطابق العمود والدفتر، فهو محروس. الفجوة الباقية اختبارية: لا اختبار يشغّل هذين المشغّلين عند الحفظ (`financial-ledger.test.ts:22-33` يتأكد من وجود نص `CostPayment_ledger_integrity` في الترحيلة فقط، ولا يذكر `WeddingCost_ledger_integrity`). يقترح المنسّق إن رأى بندًا منفصلًا بخطورة منخفضة، ولم يُفتح هنا.
- الدليل: 2026-11-30 على 05b3ca83c. (1) أين المشغّلان: `backend/prisma/migrations/20260714190000_unify_money_domain/migration.sql:463` و`:468`، وهما في الإنتاج أيضًا (`git show a3e6fe82d:backend/prisma/migrations/20260714190000_unify_money_domain/migration.sql` يعطي السطرين 463 و468، ولا ترحيلة لاحقة تمسّهما). (2) لماذا أخطأ الفحص الأول: `db-probe.js:168-195` جرّب كل كتابة بين `SAVEPOINT` و`RELEASE SAVEPOINT` داخل معاملة تنتهي بـ`ROLLBACK`. المشغّل المؤجل لا يعمل عند إطلاق نقطة الحفظ ولا عند الإرجاع، بل عند الحفظ أو عند `SET CONSTRAINTS ... IMMEDIATE`. فسطرا «ACCEPTED» في `result.txt` لا يعنيان شيئًا. (3) إعادة الفحص بحفظ فعلي (`db-probe-v2.js`، والناتج `result-v2.txt`) على PostgreSQL 16.14 معزول، 156 ترحيلة: تعديل `paidAmount` إلى 100 والدفتر 400 ← رُفض عند الحفظ («wedding cost … does not match its payment ledger»)؛ ودفعة 900 تجعل الدفتر 1300 أكبر من الإجمالي والعمود باقٍ ← رُفض عند الحفظ بالرسالة نفسها؛ ودفعة 100 والعمود باقٍ 400 ← رُفض عند الحفظ؛ وضابط: دفعة 100 مع جعل العمود 500 في المعاملة نفسها ← قُبل وحُفظ. وطريقة الفحص الأول وحدها (تعديل ثم `RELEASE SAVEPOINT`) لا تخطئ فيها القاعدة بل لا ترى شيئًا، و`SET CONSTRAINTS ALL IMMEDIATE` بعدها يعطي الخطأ نفسه. (4) كتابة المدفوع في الكود (`wedding-costs.service.ts:911`) تعدّل العمود والدفتر في معاملة واحدة، فيمرّان عند الحفظ. ولا طريق في المنتج يُفرّق الرقمين، لأن أي طريق كهذا يُرفض عند الحفظ في التطوير وفي الإنتاج. حالة الإنتاج: المشغّلان في a3e6fe82d، فالعيب المزعوم غير قائم.
- إثبات الإغلاق: `docs/closure/evidence/aspect-database/result-v2.txt`: السطور الثلاثة «refused at COMMIT (a deferred trigger)» والضابط «ACCEPTED and committed». ويُفتح بند منفصل عن غياب اختبار يشغّل المشغّلين عند الحفظ إن أراد المنسّق.
- المرحلة: P-REG
- معيار القبول: لا عيب مفتوح باسم هذا المعرّف. تطابق «المدفوع» والدفتر محروس في القاعدة بمشغّلين مؤجلين، ومثبت بحفظ فعلي في `result-v2.txt`.

### NEW-811: لا اختبار يشغّل مشغّلات سلامة الدفتر المؤجلة عند الحفظ، فحذفها في ترحيل لاحق لا يُفشل شيئًا
- الجزء: قاعدة البيانات وسلامة البيانات
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: evidence/aspect-database/result-v2.txt، ومراجعة هذا الجانب (`.superpowers/sdd/2026-11-30-phase-0/aspect-database-review.md`)
- الملفات: `backend/prisma/migrations/20260714190000_unify_money_domain/migration.sql:388` و`:463` و`:468`؛ `backend/test/financial-ledger.test.ts:20-33`؛ `backend/scripts/smoke/financial-ledger-concurrency-smoke.js:158`
- السبب الجذري: تطابق «المدفوع» مع الدفتر يحرسه مشغّلان مؤجلان إلى الحفظ (`WeddingCost_ledger_integrity` و`CostPayment_ledger_integrity`، `:463` و`:468`)، وبجانبهما `PaymentSchedule_ledger_integrity` (`:388`) يحرس مواعيد الدفع و`CostPayment_entry_integrity` (`:345`) يحرس صف الدفعة نفسه. والاختبار الموجود يقرأ نص الترحيل الأصلي ويتأكد أن فيه اسم `CostPayment_ledger_integrity` وحده (`financial-ledger.test.ts:27`)، ولا يذكر الاسمين الآخرين، ونص الترحيل المنشور لا يتغير أصلًا. وفحص التزامن يتحقق من «المدفوع» بعد دفعتين متزامنتين (`financial-ledger-concurrency-smoke.js:158`) لا من رفض اختلافه عند الحفظ. فترحيل لاحق يحذف أحد المشغّلات أو يجعله غير مؤجل يمر بكل الفحوص.
- الحل الجذري: فحص على قاعدة معزولة بعد كل الترحيلات يحاول، داخل معاملة تُحفظ فعلًا، أن يجعل «المدفوع» يخالف الدفتر، فيتوقع الرفض عند الحفظ؛ كما فعل مسبار `db-probe-v2.js`.
- الدليل: 2026-11-30 على 05b3ca83c: `grep -rln "ledger_integrity\|WeddingCost_ledger" backend/test backend/scripts` ← `backend/test/financial-ledger.test.ts` وحده، وفيه الاسم في قائمة نصوص يبحث عنها في ملف الترحيل (`:20-33`). ومسبار `db-probe-v2.js` أثبت أن المشغّلات تعمل اليوم (`result-v2.txt`)، لكنه في مجلد الأدلة لا في الاختبارات. الخطورة منخفضة: المشغّلات تعمل اليوم في الكود والإنتاج، والبند عن غياب حارس يمنع رجوع العيب لا عن عيب قائم.
- إثبات الإغلاق: الفحص المقترح في بوابة الخادم، ويفشل حين يُزرع ترحيل يحذف أحد هذه المشغّلات الأربعة.
- المرحلة: P-TEST
- معيار القبول: اختبار في البوابة يرفض حفظ «مدفوع» يخالف الدفتر على قاعدة حقيقية بعد كل الترحيلات، ويفشل عند حذف أي من المشغّلات الأربعة.
