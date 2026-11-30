# تجربة الترحيلات الثلاثة بأدوار الإنتاج

خطوة الاحتواء 2 في [LIVE_RISKS.md](../../LIVE_RISKS.md) (خ1، الشرط 5). أُجريت يوم 2026-11-30 على جهاز التطوير، في Docker معزول، ببيانات مصطنعة كلها. لم تلمس الخادم ولا بيانات الإنتاج ولا كود المنتج.

## الحكم

- **الترحيلات الثلاثة نفسها: لا مانع.** نجحت بأدوار الإنتاج، وحذفت ما يجب حذفه فقط، وأعادت الحارس، وأعطت دور التشغيل حق دالة المحو.
- **خطوة 3 لا تُجرى الآن بـ`restore-drill.sh` كما هو.** السكربت لا يشغّل الترحيل، ويمحو القاعدة المؤقتة عند خروجه. تحتاج الخطوة إجراءً مكتوبًا يراجعه مراجع ثم يوافق عليه رشاد. مسودته في القسم «مسودة إجراء خطوة 3»، **ولم تُشغَّل.**
- **الشرط الخامس في LIVE_RISKS.md مستوفى جزئيًا فقط** (القسم «الشرط الخامس»): ثلاثة بنود تمت، وثلاثة لم تتم أو تمت بديلًا. لا يُعدّ مستوفى إلا بقرار رشاد.
- قبل النشر يقرأ رشاد الأقسام «قبل النشر» و«فحوص إضافية قبل انطلق» و«إذا فشل الترحيل على الخادم».
- **ثلاثة أمور وُجدت في القراءة، وليست من نتائج التجربة نفسها:**
  - **`deploy.sh` يمحو شجرة الإصدار الذي يرجع إليه `rollback.sh` وصوره بعد كل نشر ناجح** (`NEW-513`، خطورتها عالية). ثابت بإعادة الإنتاج المحلية في `docs/closure/evidence/NEW-513/` وبالكود، والمنطق نفسه في الإصدار الحي `a3e6fe82d`. **لم يُقرأ من الخادم.** فحصه على الخادم قراءة فقط، في القسم «فحوص إضافية». فـ`rollback.sh` معطّل بعد أي نشر ناجح حتى يُصلَح، والبديل اليدوي في القسم «إذا فشل الترحيل على الخادم».
  - كل نشر يوقف الخادم مدة الترحيل (`NEW-509`).
  - سبب فشل الترحيل لا يظهر في مخرجات Prisma (`NEW-514`).

## ما جُرّب

1. **الإصدار الحي:** worktree مؤقت عند `a3e6fe82d`، بلا فرع.
2. **قاعدة PostgreSQL 16 معزولة:** مشروع Docker خاص بهذه التجربة (`aarast-migreh-fe62c9`) على منفذ محلي.
   - الصورة نفسها بالبصمة نفسها، وإعدادات `postgres` نفسها كما في `deploy/aws/compose.yml`: الذاكرة 384 ميغا، و`shared_buffers=64MB`، وأرشفة WAL.
3. **فصل الأدوار كما في الإنتاج، بالترتيب نفسه:**
   - المستخدم الخارق يُنشئ القاعدة.
   - ثم `least-privilege.sql` كما يشغّله `postgres-roles`.
   - ثم `prisma migrate deploy` باسم `aarast_migrator`، بعد فحص `assert-database-identity.cjs` كما في خدمة `migrate`.
   - أسماء الأدوار والقاعدة هي التي يكتبها `prepare-env.sh`. كلمات السر عشوائية لهذه التجربة فقط.
4. **بيانات مصطنعة بدور التشغيل** (`aarast_runtime`)، في [seed.sql](seed.sql):
   - 6000 مستخدم، و2012 خطة، و30180 عضوًا، و100600 مهمة (40240 منها بتذكير)، و33620 حدثًا في السجل.
   - **40 خطة ممحوّة قبل النشر، بالأوامر نفسها التي يمحو بها الإصدار الحي وبترتيبها** (`erasure-graph.ts` و`collaboration-erasure.service.ts` عند `a3e6fe82d`). سجلها `DELETED`، وصفّ الخطة محذوف، وأحداثها باقية:
     - 30 خطة محاها أصحابها بعد الثلاثين يومًا.
     - 10 خطط محيت مع حساب صاحبها.
   - 5 أعضاء ممحوّة حساباتهم في خطط حية. أحداثهم تبقى في سجل الخطة.
   - 5 خطط في مهلة الثلاثين يومًا. وخطتان انتهت مهلتهما ولم يمر عليهما المحو بعد.
   - خطة حان يوم حذف حساب صاحبها، وأخرى بقي لحساب صاحبها 10 أيام.
   - 3 خطط سجلها مؤرشف.
5. **قبل الترحيل:** العدّ الذي سيشغّله رشاد على الإنتاج، قراءة فقط ([production-count.sql](production-count.sql)).
6. **ترحيلات `main` عند `05b3ca83c`:** نُسخ الثلاثة وحدها إلى worktree، بايتًا ببايت (بصماتها في [base.txt](base.txt)).
   - ثم `postgres-roles` من جديد، ثم `migrate deploy` باسم المُرحِّل، كما سيجري في النشر.
7. **فحوص بعد الترحيل، وحالات الفشل، وفحص الرجوع.** الأوامر كلها في [command.txt](command.txt)، والمخرجات في [result.txt](result.txt)، وملفات الإعادة في `repro/`.

## النتائج

| الترحيل | النتيجة | المدة في `_prisma_migrations` |
|---|---|---|
| `20261129130000_contribution_history_erasure` | طُبّق | 57 ms |
| `20261129140000_shared_member_user_index` | طُبّق | 44 ms |
| `20261129150000_task_reminder_time_index` | طُبّق | 61 ms |

- `migrate deploy` كله: 1.2 ثانية. والإعادة على القاعدة الثانية بعد الإصلاح: 101 و159 و174 ms.
- **أحداث السجلات الممحوّة (`DELETED`):** 3250 قبل، و**0** بعد.
- **أحداث بقية السجلات:** 30370 قبل و30370 بعد، لم يتغير منها شيء. ومنها:
  - أحداث الخطط التي في المهلة، والتي انتهت مهلتها ولم تُمحَ بعد، والسجلات المؤرشفة.
  - وأحداث الأعضاء الممحوّة حساباتهم في خطط حية (10).
- **ما يبقى من الخطط الممحوّة:** السجلات الأربعون نفسها، وفترات أعضائها (130). الترحيل يحذف الأحداث وحدها.
- **الحارس** `ContributionEvent_append_only` يعمل من جديد بعد الترحيل.
- **الترحيلات الثلاثة مسجلة** منتهية بلا خطأ: 156 من 156.
- **الفهرسان موجودان وصالحان:** `SharedMember_userId_idx` و`WeddingTask_reminderAt_idx`.
- **كل الجداول ما زالت ملك المُرحِّل.**
- **دالة المحو** `aarast_erase_contribution_scope`:
  - تعمل بصلاحية مالكها (المُرحِّل).
  - لا يملك حق تشغيلها إلا مالكها ودور التشغيل (والمستخدم الخارق كعادته). وحق دور التشغيل جاء من الصلاحيات الافتراضية، لأن `postgres-roles` شُغّل قبل أن تُنشأ الدالة.
- **ما رُفض بدور التشغيل، كما يجب:**
  - الحذف المباشر لحدث، والتعديل المباشر له، حتى لخطة انتهت مهلتها.
  - تعطيل الحارس.
  - إنشاء دالة شبيهة بدالة المحو في `pg_temp` أو في `public`.
  - استدعاء دالة الحارس مباشرة.
- **ورُفض أيضًا:** حذف مباشر بدور المُرحِّل نفسه خارج دالة المحو.
- **دالة المحو بدور التشغيل:**
  - تعمل لخطة انتهت مهلتها (حذفت 30)، ولخطة حان يوم حذف حساب صاحبها (حذفت 30).
  - وتعمل في تسلسل المحو الذي يكتبه `main`: الدالة أولًا، ثم إغلاق الفترات، ثم حذف صفوف الخطة. **هذا تسلسل SQL كتبتُه بيدي من الكود، لا كود الخادم نفسه.**
  - وترفض: الخطة الحية، والخطة في المهلة، وحساب صاحبها في المهلة، والسجل المؤرشف، والسجل الممحو الذي حُذف صفّ خطته، والمعرّف غير الموجود.

## حالات الفشل

1. **إعادة `migrate deploy`:** «No pending migrations to apply»، والسجل 156 صفًا لـ156 اسمًا.
2. **فشل `20261129130000` في منتصفه** (قاعدة ثانية مؤقتة، جُعل فيها جدول `ContributionEvent` ملك المستخدم الخارق، فيفشل تعطيل الحارس):
   - `migrate deploy` خرج بالرمز 1. **البيانات لم تتغير:** الأحداث 33620 كما هي، ودالة المحو غير موجودة، ودالة الحارس هي القديمة، والحارس يعمل، والفهرسان لم يُنشآ.
   - **صفّه في `_prisma_migrations`:** بدأ ولم ينتهِ، ولم يُعلَّم راجعًا، وخطواته 0، و**عمود الخطأ فارغ**.
   - **السبب الحقيقي لا يظهر في مخرجات Prisma ولا في ذلك العمود.** يظهر في سجل Postgres وحده («must be owner of table ContributionEvent»). وتقول مخرجات Prisma فقط «current transaction is aborted»، لأن Prisma يكتب الخطأ على الاتصال نفسه داخل المعاملة الفاشلة، فتفشل كتابته أيضًا (`NEW-514`).
   - بعدها يرفض `migrate deploy` الخاص بـ`main` (P3009)، ويرفض **الخاص بـ`a3e6fe82d` أيضًا** (P3009). فلا يعود الإصدار القديم ما دام الصف الفاشل قائمًا.
   - **المستودع لا يكتب طريق إصلاح.** لا شيء في `docs/handover/OPERATIONS.md`. القراءة الوحيدة في LIVE_RISKS.md، وقد ثبتت هنا محليًا كما وصفها:
     1. `prisma migrate resolve --rolled-back 20261129130000_contribution_history_erasure` باسم المُرحِّل. نجح.
     2. بعده يقبل `migrate deploy` الخاص بـ`a3e6fe82d` («No pending migrations»).
     3. وبعد إصلاح السبب (أعاد `postgres-roles` الجدول إلى المُرحِّل) طُبّقت الثلاثة كلها. وصار للترحيل صفّان: الأول مُعلَّم راجعًا، والثاني منتهٍ.
   - كيف يُفعل هذا على الخادم: القسم «إذا فشل الترحيل على الخادم».
3. **هل يبقى خادم `a3e6fe82d` يعمل إذا فشل الترحيل؟ لا، في التجربة:**
   - شكل `deploy/aws/compose.yml` نفسه: الخادم ينتظر نجاح `migrate`، ووسم الصورة يتغير مع الإصدار، والأمر نفسه الذي يشغّله `deploy.sh`.
   - Docker Compose v5.7.1 أوقف حاوي الخادم القديم وحذفه **قبل** أن يبدأ `migrate` الجديد.
   - فلما فشل `migrate`، بقي الخادم الجديد «Created» لا يعمل، ولا شيء يخدم.
   - هذا يغلق السؤال المفتوح في خ1 (الشرط 3)، **على نسخة Compose المحلية**. نسخة الخادم غير مثبتة (`server.yaml` يثبّت آخر نسخة يوم التجهيز).
   - ومعناه أيضًا أن **كل نشر يوقف الخادم مدة الترحيل وبدء الخادم الجديد**، حتى حين ينجح. `docs/handover/OPERATIONS.md:49` يقول «ثم يشغّل `migrate` ثم الخادم» ولا يذكر الانقطاع (`NEW-509` في [rehearsal.md](../../fragments/rehearsal.md)).

## فحص الرجوع

- **الحارس `migration-breaks-older-code.py`** هو نفسه في الحفظين.
  - شُغّل بمنطق `release_rollback_check` ومدخلاته: قائمة الترحيلات المطبقة بالاستعلام نفسه في `rollback.sh`، وقائمة ترحيلات `a3e6fe82d`، وملفات الثلاثة من `05b3ca83c`.
  - **النتيجة: الرمز 0، بلا سبب.** «all of them only add»، فيقبل `rollback.sh` الرجوع إلى `a3e6fe82d` بعد نشر ناجح، **في فحص الترحيلات وحده** (`rollback.sh:43`).
  - **وقبل ذلك الفحص** يتحقق `rollback.sh` من وجود شجرة الهدف وصوره (`:27` و`:28-31`). ونشر `main` يمحوهما بنفسه (`deploy.sh:62-67`، `NEW-513`)، فبعد أي نشر ناجح يرفض `rollback.sh` الرجوع إلى `a3e6fe82d`. الطريق اليدوي: استعادة الشجرة من الحاوية ثم `deploy.sh` بإصدار `a3e6fe82d` كما في القسم «إذا فشل الترحيل». **وهذا الطريق يتجاوز فحص الترحيلات** (`rollback.sh:43`) ويدخل في كلفة `NEW-511`، **وينتهي بانتهاء نسخ الحاوية بعد 30 يومًا من رفعها** (`deploy/aws/server.yaml:117-120`، قاعدة `ExpireOldReleases` على `releases/`).
- **ما لا يراه الحارس، وقد جُرّب:** بعد الرجوع، يمحو كود `a3e6fe82d` الخطة بطريقته القديمة، بلا دالة المحو. وهذا نجح على القاعدة المرحَّلة.
  - لكن أحداث تلك الخطة تبقى (15 في التجربة).
  - ولا تستطيع دالة المحو تنظيفها بعد ذلك، لأنها تحتاج صفّ الخطة، وقد حُذف.
  - ولا يعيد `migrate deploy` الترحيل، لأنه مطبّق مرة واحدة.
  - ولا يلمس `reapply-erasures.sql` أحداث السجل.
  - فكل خطة تُمحى أثناء الرجوع تعود إلى حال `SEC-02` (`NEW-511`).

### كلفة الرجوع: كيف تُكشف وما علاجها (`NEW-511`)

**الكلفة:** ما دام كود `a3e6fe82d` يعمل على القاعدة المرحَّلة، فكل خطة تُمحى تترك أحداثها في سجل `DELETED` (15 في التجربة). هذه هي حالة SEC-02 التي أغلقها الترحيل، تعود لهذه الخطط وحدها. الخطط الأخرى لا تتأثر.

**الكشف (قراءة فقط، على الخادم):**

- **الأمر د:** يُشغَّل مرة عند الرجوع، ثم يوميًا ما دام الكود القديم حيًّا، ثم عند العودة إلى `main`.

```bash
cd /opt/aarast/current/deploy/aws
export AARAST_RELEASE=$(basename "$(readlink -f /opt/aarast/current)")
docker compose --env-file /opt/aarast/app/.env exec -T postgres \
  sh -c 'psql -X -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB"' <<'SQL'
BEGIN TRANSACTION READ ONLY;
SELECT count(*) AS deleted_scopes_with_events,
       count(*) FILTER (WHERE plan."id" IS NULL) AS of_them_plan_row_gone
FROM "ContributorHistoryScope" AS scope
LEFT JOIN "WeddingPlan" AS plan ON plan."id" = scope."weddingPlanId"
WHERE scope."status" = 'DELETED'::"ContributionScopeStatus"
  AND EXISTS (SELECT 1 FROM "ContributionEvent" AS event WHERE event."historyScopeId" = scope."id");
COMMIT;
SQL
```

- المتوقع بعد الترحيل: `0` و`0`، كما في فحص «بعد النشر». **أي رقم أكبر من 0 أثناء الرجوع أو بعده معناه أن خطة مُحيت وبقيت أحداثها.**
- هذا الأمر لم يُشغَّل بصيغته هذه على الخادم ولا محليًا. العدّ الأول في الأمر أ جُرّب محليًا بالمعنى نفسه (أحداث السجلات `DELETED`)، وهو يكشف الحالة نفسها.

**العلاج:**

- **دالة المحو لا تنفع:** تحتاج صفّ الخطة (`aarast_erase_contribution_scope`، الشرط في `migration.sql` عند `JOIN "WeddingPlan"`)، وكود الرجوع حذفه.
- **`migrate deploy` لا يعيد الترحيل،** لأنه مسجَّل منتهيًا.
- **العلاج الوحيد المجرَّب منطقه: ترحيل جديد** يكرر عبارة الحذف نفسها، بين تعطيل الحارس وتفعيله، في معاملة واحدة (الأسطر الأخيرة من `20261129130000_contribution_history_erasure/migration.sql`، من `ALTER TABLE ... DISABLE TRIGGER` إلى `ENABLE TRIGGER`). هذا **كود يُكتب ويُراجَع ويُجرَّب كما جُرّب هذا الترحيل،** ولم يُكتب، وهو خارج هذه الجولة.
- **ممنوع** علاجًا ارتجاليًا بحذف يدوي بصلاحية المستخدم الخارق: يعطّل حارس السجل ويكتب في بيانات الإنتاج بلا مراجعة. القرار لرشاد.
- **ما يُفعل في الأثناء:** لا شيء يُنزَّل من القاعدة. يُسجَّل في STATUS.md أن هذه الخطط مكشوفة حتى يصل الترحيل الجديد. المدة هي مدة بقاء الكود القديم حيًّا، فكلما قصرت قلّت الخطط.

## الشرط الخامس في LIVE_RISKS.md

**الحكم: الشرط 5 متحقق جزئيًا.** نص الشرط في `LIVE_RISKS.md`، قسم «خ1»، شروط الأمان، البند 5. وفيه ست فقرات:

| فقرة الشرط | الحال | الدليل / ما يُستثنى |
|---|---|---|
| أدوار الإنتاج نفسها: `postgres` ثم `postgres-roles` ثم `migrate` باسم المُرحِّل | **تمت** | القسم «ما جُرّب»، الفقرة 3. محليًا على Docker Desktop بالصورة نفسها (بصمتها)، لا على الخادم |
| على مخطط `a3e6fe82d` ببيانات مصطنعة، فيها خطة ممحوّة وعضو ممحو | **تمت** | الفقرة 4 والنتائج. البيانات مصطنعة، وحجم الإنتاج مجهول |
| ثم `prisma migrate deploy` من `main` | **تمت** | جدول النتائج. نسخة Prisma Windows من 6.19.3، لا نسخة صورة Linux |
| ثم `smoke:account-deletion` و`smoke:booking` | **لم تتم** | `run-isolated-smoke.js` يلمس Postgres وMinIO وRedis الخاصة بجهاز التطوير، وهذه التجربة ممنوعة من لمسها، ويشغّل كود الحفظ الحالي لا `05b3ca83c` |
| ثم فحص `rollback.sh` على الثلاثة | **تمت بديلًا** | منطق `release_rollback_check` ومدخلاته (الرمز 0 بلا سبب)، لا `rollback.sh` نفسه على الخادم. ولا فحص وجود الشجرة والصور (`rollback.sh:27-31`) الذي يرفض الرجوع قبله بعد أي نشر ناجح (`NEW-513`)؛ ولا تشغيل `migrate deploy` الخاص بـ`a3e6fe82d` على القاعدة المرحَّلة كاملة (`rollback.sh` يشغّله عبر `dc up`، والتجربة شغّلته على قاعدة الفشل بعد `migrate resolve` وحدها؛ وثائق Prisma تقول إنه لا يعترض على ترحيل مطبّق غائب عن المجلد، لكن لم يُجرَّب هنا على القاعدة المرحَّلة الناجحة) |
| «وبموافقة رشاد: `restore-drill.sh` يحمّل آخر نسخة في قاعدة مؤقتة على الخادم نفسه ثم يُشغَّل ترحيل `main` عليها» | **لم تتم** | تحتاج موافقة رشاد وخطوة يدوية، لأن السكربت لا يشغّل الترحيل (`NEW-512`). مسودتها في القسم «مسودة إجراء خطوة 3» ولم تُشغَّل ولم تُراجَع |

- **المتحقق:** ثلاث فقرات كاملة (1 و2 و3)، وواحدة بديلًا ناقصًا (5)، واثنتان لم تتما (4 و6).
- **ما أُضيف ولا يطلبه الشرط، وثبت:** سلوك الترتيب (يوقف `compose` الخادم القديم قبل الترحيل)، وفشل منتصف الترحيل وطريق `migrate resolve`، وكلفة الرجوع (`NEW-509` و`NEW-511`).
- **ما يلزم تعديله في `LIVE_RISKS.md` (لم أعدّله):** انظر ردّي إلى المنسّق وملحق «جولة التصحيح 1» في `rehearsal-report.md`.

- **لماذا لم تُشغَّل الفحوص الحية:** تنشئ قاعدتها ومخزن ملفاتها ومفاتيحها على Postgres وMinIO وRedis الخاصة بجهاز التطوير، وهذه التجربة ممنوعة من لمسها. وتشغّل كود المستودع الحالي لا `05b3ca83c`، بدور قاعدة واحد.
- **ما يقاربها هنا:** تسلسل المحو في `main` أُعيد بأوامر SQL كتبتُها بيدي. هذا لا يجرّب كود الخادم الذي يحذف الحساب ويحجز.
- **فالشرط غير مستوفى كاملًا (متحقق جزئيًا).** يقرر رشاد: تُشغَّل الفحوص الحية بطريقة يوافق عليها، أو يقبل هذا النقص كتابةً.

## قبل النشر (قراءة فقط، يشغّلها رشاد على الخادم)

كل الأوامر هنا **لم تُشغَّل على الخادم.** تُشغَّل بصلاحية root كما تعمل سكربتات النشر. ملف `production-count.sql` ليس على الخادم، لأن النشر يرسل مجلد `deploy/` وحده، فالأمر أ يحمل نصه كاملًا.

**ما يعمل على الخادم بالأدوات الموجودة (F3):**

- كل أوامر هذا القسم والذي بعده تستعمل `docker` و`bash` على المضيف، و`psql` **داخل** حاوية `postgres`. الأوامر لا تستدعي `psql` ولا `python` ولا `node` على المضيف نفسه.
- الأمر أ عباراته عبارات `production-count.sql` نفسها (بلا التعليقات والأسطر الفارغة)، داخل `BEGIN TRANSACTION READ ONLY` ... `COMMIT`، فلا يكتب شيئًا.
- مدخلات `docker compose` كلها من `/opt/aarast/app/.env` (`--env-file`) ومن `AARAST_RELEASE`، وهي المتغيرات الوحيدة المطلوبة بلا قيمة افتراضية (`deploy/aws/compose.yml`، المواضع `${...:?}`). اسم المشروع `aarast` مكتوب في أول `compose.yml` (السطر 1)، فلا يتغير باسم المجلد.
- `-X` يمنع قراءة ملف `~/.psqlrc`. و`-U "$POSTGRES_USER"` يقرأ المتغير من داخل الحاوية (المالك)، وهو الأسلوب نفسه في `restore-drill.sh:23`.
- **إذا لم يوجد رابط `/opt/aarast/current` أو كانت وجهته محذوفة** (انظر `NEW-513`، وهي تحدث بعد كل نشر ناجح لشجرة الإصدار السابق لا للحي)، لا ينفع `cd`. الصيغة البديلة بلا `compose`، وهي ما يستعمله `restore-drill.sh:12` و`:23`:

```bash
docker exec -i aarast-postgres-1 sh -c 'psql -X -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB"' <<'SQL'
-- نص الأمر أ أو ب أو د من هنا
SQL
```

- لم يُشغَّل شيء من هذا على الخادم. **نص الاستعلام** جُرّب محليًا بملفه `production-count.sql` (المخرجات في `result.txt`)، أما غلاف `docker compose exec` فلم يُجرَّب بصيغته هذه محليًا ولا على الخادم؛ هو مستند إلى `restore-drill.sh:23` و`release-lib.sh:213`.

**الأمر أ، العدّ** (نص [production-count.sql](production-count.sql) نفسه):

```bash
cd /opt/aarast/current/deploy/aws
export AARAST_RELEASE=$(basename "$(readlink -f /opt/aarast/current)")
docker compose --env-file /opt/aarast/app/.env exec -T postgres \
  sh -c 'psql -X -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB"' <<'SQL'
BEGIN TRANSACTION READ ONLY;
SELECT count(*) AS events_in_deleted_scopes
FROM "ContributionEvent" AS event
JOIN "ContributorHistoryScope" AS scope ON scope."id" = event."historyScopeId"
WHERE scope."status" = 'DELETED'::"ContributionScopeStatus";
SELECT count(*) AS events_in_other_scopes
FROM "ContributionEvent" AS event
JOIN "ContributorHistoryScope" AS scope ON scope."id" = event."historyScopeId"
WHERE scope."status" <> 'DELETED'::"ContributionScopeStatus";
SELECT count(*) AS deleted_scopes_with_events
FROM "ContributorHistoryScope" AS scope
WHERE scope."status" = 'DELETED'::"ContributionScopeStatus"
  AND EXISTS (SELECT 1 FROM "ContributionEvent" AS event WHERE event."historyScopeId" = scope."id");
SELECT count(*) AS deleted_scopes_whose_plan_still_exists
FROM "ContributorHistoryScope" AS scope
JOIN "WeddingPlan" AS plan ON plan."id" = scope."weddingPlanId"
WHERE scope."status" = 'DELETED'::"ContributionScopeStatus";
COMMIT;
SQL
```

- `events_in_deleted_scopes`: ما سيحذفه الترحيل نهائيًا.
- **`deleted_scopes_whose_plan_still_exists` يجب أن يكون 0.** إذا كان أكبر، يتوقف النشر ويُسأل عنه: معناه سجل خطة عُلّم ممحوًا وخطته ما زالت موجودة، فيحذف الترحيل سجل خطة لم يكتمل محوها.
- في التجربة: 3250 و30370 و40 و0 قبل الترحيل، و0 و30370 و0 و0 بعده.

**الأمر ب، الأحجام** (لتقدير مدة الحذف وبناء الفهرسين، وهي مدة الانقطاع):

```bash
cd /opt/aarast/current/deploy/aws
export AARAST_RELEASE=$(basename "$(readlink -f /opt/aarast/current)")
docker compose --env-file /opt/aarast/app/.env exec -T postgres \
  sh -c 'psql -X -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB"' <<'SQL'
BEGIN TRANSACTION READ ONLY;
SELECT 'SharedMember' AS table_name, count(*) AS row_count, pg_size_pretty(pg_total_relation_size('"SharedMember"')) AS size FROM "SharedMember"
UNION ALL SELECT 'WeddingTask', count(*), pg_size_pretty(pg_total_relation_size('"WeddingTask"')) FROM "WeddingTask"
UNION ALL SELECT 'ContributionEvent', count(*), pg_size_pretty(pg_total_relation_size('"ContributionEvent"')) FROM "ContributionEvent";
SELECT pg_size_pretty(pg_database_size(current_database())) AS database_size;
SELECT migration_name FROM _prisma_migrations
WHERE finished_at IS NOT NULL AND rolled_back_at IS NULL ORDER BY finished_at DESC LIMIT 3;
COMMIT;
SQL
```

- آخر ترحيل مطبّق يجب أن يكون `20261129120000_account_method_proof`. التجربة كانت 30180 عضوًا و100600 مهمة و33620 حدثًا، والترحيلات الثلاثة أخذت أقل من ربع ثانية.

**الأمر ج، الخادم والقرص وصور الرجوع:**

```bash
readlink -f /opt/aarast/current
docker compose version
df -h / /var/lib/docker
docker image ls aarast-backend
ls -1dt /opt/aarast/releases/*/
cat /opt/aarast/previous-release
aws s3 ls "s3://<ops-bucket>/releases/a3e6fe82da7f20f54b38192b12210c52e412132f/"
aws s3 ls "s3://<ops-bucket>/releases/a3e6fe82da7f20f54b38192b12210c52e412132f/images/"
```

- `ls -1dt /opt/aarast/releases/*/`: شجرة `a3e6fe82d` يجب أن تكون هنا. **ويسجَّل ما يظهر بحروفه:** `deploy.sh:62` ينظّف بهذا الأمر نفسه ويحتفظ بأحدث اثنين فقط، ويدخل في العدّ مجلد `<sha>-images` المؤقت الذي أنشأه `deploy.sh:18-21` قبل ذلك بدقائق، فتذهب شجرة الإصدار السابق بعد كل نشر ناجح (`NEW-513`، ثابتة بإعادة الإنتاج في `docs/closure/evidence/NEW-513/`). فالمتوقع بعد نشر `main` أن لا يبقى إلا مجلد `05b3ca83c`. بعد النشر يُعاد الأمر: إن اختفت شجرة `a3e6fe82d` وصورها، فالنشر نفسه محاها، و`rollback.sh` سيرد «the tree ... is gone» (`rollback.sh:27`) أو «image ... is gone» (`:28-31`).
- ملف `source.tar.gz` في الحاوية هو ما يُستعاد منه الشجرة (`release.ps1:75` و`:83-86`).
- **مهلة الرجوع:** قاعدة `ExpireOldReleases` تمحو ما تحت `releases/` في الحاوية بعد 30 يومًا (`deploy/aws/server.yaml:117-120`). وبعد نشر `main` تكون نسخ الحاوية المصدر الوحيد لشجرة `a3e6fe82d` وصوره، فمهلة الرجوع نحو 30 يومًا من يوم رفعها. ما لم يكن ظاهرًا في `aws s3 ls` يوم القرار، لا رجوع.

- `<ops-bucket>` هو حاوية التشغيل نفسها التي يستعملها `release.ps1`.
- `docker compose version`: التجربة كانت على v5.7.1. إذا اختلفت نسخة الخادم، فسلوك «يوقف الخادم قبل الترحيل» لم يُثبت عليها.
- **صور `a3e6fe82d` يجب أن تكون في الحاوية** (ملف `release-images.json` وأربعة ملفات `.tar`)، لأن طريق الرجوع أدناه يعيد تحميلها منها.
- `df -h` قبل خطوة 3، وقبل النشر. النشر يأخذ نسخة من القاعدة قبل أن يلمسها.

**أثناء النشر:** لا شرط نسخ إضافي. `deploy.sh` ينسخ القاعدة ويرفع النسخة إلى الحاوية، ويتوقف إن فشل ذلك. يكفي أن يرى رشاد في المخرجات سطر `pre-deploy backup:`.

## فحوص إضافية قبل «انطلق» (قراءة فقط)

كل واحد يمنع فشلًا عُرف له سبب في هذه التجربة أو في سكربت النشر. **لم يُشغَّل منها شيء على الخادم.** تُشغَّل بصلاحية root، وأوامر قاعدة البيانات بغلاف الأمر أ نفسه.

**أ. من المضيف:**

```bash
free -m
cat /opt/aarast/previous-release; readlink -f /opt/aarast/current
ls -1t /opt/aarast/backups/pre-deploy | head -5
ls -1t /var/lib/docker/volumes/aarast_postgres_backups/_data/last | head -3
```

**أ2. من جهاز رشاد، لا من المضيف** (بعد `aws login`؛ دور المضيف لا يملك إلا `ssm:GetParameter` على `/aarast/*`، `server.yaml:158-163`، فيُرفض `describe-parameters` منه):

```bash
aws ssm describe-parameters --region <region> --parameter-filters "Key=Name,Option=BeginsWith,Values=/aarast/" --query 'Parameters[].Name' --output text
```

| الفحص | يمنع ماذا | سنده |
|---|---|---|
| `free -m`: ذاكرة وتبديل خاليان | `migrate` بلا `mem_limit` على جهاز 2 غيغا، وPostgres محدود بـ384 ميغا | `compose.yml:137-153` (لا `mem_limit` في `migrate`)، `:52` |
| `previous-release` و`current` | نشر فوق حالة غير معروفة | `deploy.sh:34-38`، `rollback.sh:22-25` |
| ملفات `pre-deploy` الأخيرة | عدم معرفة آخر نسخة قبل النشر؛ النشر يأخذ نسخة جديدة على أي حال ويتوقف إن فشلت | `release-lib.sh:223-241`، `deploy.sh:35` |
| آخر نسخة يومية حديثة | غياب نسخة مستقلة عن النشر | `restore-drill.sh:13-19` |
| أ2: أسماء `/aarast/firebase-service-account` و`/aarast/sign-in/*` في SSM (أسماء فقط، بلا قيم) | توقف النشر قبل أن يلمس شيئًا، أو بدء الخادم بلا إشعارات. `deploy.sh` يتوقف بنفسه قبل أي تغيير إن نقص شيء، فهذا الفحص يوفّر المفاجأة لا الحماية | `release-lib.sh:36-45`، `:59-109`، `deploy.sh:26-27` |

- `<region>` هي منطقة المضيف في `deploy/aws/` (`eu-central-1` افتراضي `rollback.ps1`). **لا تُطبع قيمة أي متغير من `/opt/aarast/app/.env`.**
- المتوقع في SSM: اسم `firebase-service-account`، والأسماء التي بقيت مضبوطة يوم نُشر `a3e6fe82d` تحت `sign-in/` (لا يُغيَّر منها شيء قبل هذا النشر، `LIVE_RISKS.md` شرط 6).

**ب. من قاعدة البيانات** (غلاف الأمر أ، `-d "$POSTGRES_DB"`):

```sql
BEGIN TRANSACTION READ ONLY;
SELECT count(*) AS unfinished_not_rolled_back FROM _prisma_migrations
WHERE finished_at IS NULL AND rolled_back_at IS NULL;
SELECT tableowner, count(*) AS tables FROM pg_tables WHERE schemaname = 'public' GROUP BY tableowner;
SELECT tgname, tgenabled FROM pg_trigger WHERE tgrelid = '"ContributionEvent"'::regclass AND NOT tgisinternal;
SELECT rolname, rolsuper FROM pg_roles WHERE rolname IN ('aarast_owner', 'aarast_migrator', 'aarast_runtime');
SELECT count(*) AS long_transactions FROM pg_stat_activity
WHERE xact_start < now() - interval '1 minute' AND pid <> pg_backend_pid();
SELECT archived_count, failed_count, last_archived_time, last_failed_time FROM pg_stat_archiver;
COMMIT;
```

| الفحص | المتوقع | يمنع ماذا | سنده |
|---|---|---|---|
| `unfinished_not_rolled_back` | 0 | صف فاشل قائم يجعل `migrate deploy` يرفض (P3009) قبل أي ترحيل | `result.txt` (حالة الفشل ب) |
| ملكية الجداول | كلها `aarast_migrator` | فشل `DISABLE TRIGGER` ("must be owner") وهو سبب فشل التجربة | `least-privilege.sql:55-102` (LIVE_RISKS.md يذكر المدى نفسه)، حالة الفشل ب |
| الحارس `ContributionEvent_append_only` | `O` | حال غير معروفة قبل أن يعطّله الترحيل ويعيده | `migration.sql` (`DISABLE`/`ENABLE TRIGGER`) |
| الأدوار | `aarast_owner` فقط هو `rolsuper` | دور تشغيل أو مُرحِّل بصلاحية زائدة يخفي أخطاء الصلاحيات التي جُرّبت هنا | `compose.yml:60-82`، `prepare-env.sh:56-58` |
| `long_transactions` | 0 | `CREATE INDEX` بلا `CONCURRENTLY` ينتظر معاملة مفتوحة ويقفل الكتابة حتى تنتهي | `LIVE_RISKS.md` شرط 4 |
| `pg_stat_archiver`: `failed_count` | 0 | الترحيل يكتب WAL؛ لو فشلت الأرشفة امتلأ القرص | `compose.yml:32-36` |

- الجدول الأول يقول «لا `mem_limit`» عن خدمة `migrate`: هذا ما في `deploy/aws/compose.yml` الحالي (الخدمة بلا سطر `mem_limit` والحاويات الأخرى فيها). أثره على الذاكرة لم يُقس.
- **ما لا يكشفه أي فحص هنا:** حجم الإنتاج الفعلي (الأمر ب)، وزمن القفل الحقيقي، وسلوك `compose` على نسخة الخادم (الأمر ج).

## بعد النشر (قراءة فقط)

```bash
cd /opt/aarast/current/deploy/aws
export AARAST_RELEASE=$(basename "$(readlink -f /opt/aarast/current)")
docker compose --env-file /opt/aarast/app/.env exec -T postgres \
  sh -c 'psql -X -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB"' <<'SQL'
BEGIN TRANSACTION READ ONLY;
SELECT migration_name, finished_at IS NOT NULL AS finished, rolled_back_at IS NULL AS not_rolled_back
FROM _prisma_migrations WHERE migration_name LIKE '20261129%' ORDER BY started_at;
SELECT tgname, tgenabled FROM pg_trigger WHERE tgrelid = '"ContributionEvent"'::regclass AND NOT tgisinternal;
SELECT has_function_privilege('aarast_runtime', 'aarast_erase_contribution_scope(text)', 'EXECUTE') AS runtime_can_erase;
SELECT i.indexrelid::regclass AS index_name, i.indisvalid AS valid FROM pg_index i
WHERE i.indexrelid::regclass::text IN ('"SharedMember_userId_idx"', '"WeddingTask_reminderAt_idx"');
SELECT count(*) AS events_in_deleted_scopes
FROM "ContributionEvent" AS event
JOIN "ContributorHistoryScope" AS scope ON scope."id" = event."historyScopeId"
WHERE scope."status" = 'DELETED'::"ContributionScopeStatus";
COMMIT;
SQL
```

المتوقع: الترحيلات الأربعة التي تبدأ بـ`20261129` منتهية وغير مُعلّمة راجعة، والحارس `O`، و`runtime_can_erase` يساوي `t`، والفهرسان `valid` يساوي `t`، و`events_in_deleted_scopes` يساوي 0.

## إذا فشل الترحيل على الخادم

**لم يُجرَّب شيء من هذا على الخادم.** جُرّب منطقه محليًا فقط (القسم «حالات الفشل»).

**ما يكون الحال حينها:**

كل سطر من هذه الأسطر مستند إلى سطر في السكربت المذكور:

- **`deploy.sh` يتوقف عند `dc up -d` قبل أن يغيّر رابط الإصدار الحي.** `set -euo pipefail` في `deploy.sh:6`، و`dc up -d` في `:39`، و`ln -sfn` في `:40`. فيبقى `current` على `a3e6fe82d`.
- **`previous-release` يحمل `a3e6fe82d` أيضًا:** `previous=$(release_current)` في `deploy.sh:34` يقرأ الحي (`release-lib.sh:216-219`)، وسطر الكتابة `deploy.sh:36-38`.
- **الخادم القديم متوقف والجديد لم يبدأ:** `migrate` شرط لبدء `backend` (`compose.yml:166-167`)، و`migrate` يفشل (`:137-153`). وترتيب الإيقاف قبل الترحيل ثبت محليًا فقط (حالات الفشل، الثالثة).
- **`rollback.ps1` و`rollback.sh` لا ينفعان هنا.** `rollback.sh:22` يأخذ الهدف من `previous-release`، و`:24-25` يرفض إذا كان الهدف هو الحي («already live»). و`rollback.ps1` يشغّل `rollback.sh` نفسه. و`docs/handover/OPERATIONS.md` يرسل إلى `rollback.ps1` أولًا، وهذا لا ينطبق على هذه الحالة.
- **لا يُشغَّل `docker compose up -d` وحده.** سبب ذلك في الملفات:
  - قيم الإشعارات ووسائل الدخول تُصدَّر بمتغيرات في جلسة `deploy.sh` وحدها: `release_push_env` (`release-lib.sh:17-46`) و`release_sign_in_env` (`:59-109`)، وتُستدعيان في `deploy.sh:26-27`.
  - `compose.yml` يعطي الخادم قيمًا افتراضية فارغة لها: `PUSH_NOTIFICATIONS_ENABLED:-false` (`:195`)، و`AUTH_GOOGLE_CLIENT_IDS` (`:209`)، و`AUTH_EMAIL_*` (`:216-217`)، و`AUTH_APPLE_*` (`:218-222`).
  - `prepare-env.sh:48-69` (الكتلة التي تكتب `.env`) لا تكتب شيئًا منها. فبدونها يبدأ الخادم والإشعارات مطفأة ووسائل الدخول الثلاث مخفية، **بلا خطأ في المخرجات.**
  - و`dc` ليس أمرًا على المضيف: هو دالة داخل `release-lib.sh:213`. فالأوامر أدناه تكتب `docker compose --env-file /opt/aarast/app/.env` كما تعرّفها.
- **ما يبقى من الإصدار الجديد على المضيف:** صوره محمّلة (`deploy.sh:23`)، وشجرته في `/opt/aarast/releases/<sha>` (من `release.ps1:83-86`). لا يلزم ولا يكفي ذلك لتشغيله: انظر الخطوة 4.

**الخطوات:**

```bash
new=05b3ca83c971e92d7b63d78769df9ad6a2433d62
old=a3e6fe82da7f20f54b38192b12210c52e412132f
cd /opt/aarast/releases/$new/deploy/aws
export AARAST_RELEASE=$new

# 0. الشجرتان والصور موجودتان (إن غابت شجرة a3e6fe82d: القسم «إذا غابت الشجرة» أدناه)
ls -1dt /opt/aarast/releases/*/
docker image ls aarast-backend

# 1. السبب: من سجل Postgres، لا من مخرجات migrate وحدها
docker compose --env-file /opt/aarast/app/.env logs --no-log-prefix migrate
docker compose --env-file /opt/aarast/app/.env logs --no-log-prefix --since 2h postgres | grep -E 'ERROR|STATEMENT'

# 2. حال الترحيل (قراءة فقط)
docker compose --env-file /opt/aarast/app/.env exec -T postgres \
  sh -c 'psql -X -U "$POSTGRES_USER" -d "$POSTGRES_DB"' <<'SQL'
SELECT migration_name, started_at, finished_at, rolled_back_at FROM _prisma_migrations
WHERE migration_name LIKE '20261129%' ORDER BY started_at;
SQL

# 3. تعليم الترحيل الفاشل «راجعًا» باسم المُرحِّل (خدمة migrate تتصل به)
#    الاسم هو الصف الذي في الخطوة 2 له finished_at فارغ وrolled_back_at فارغ.
#    يُستبدل <الاسم> به. في هذه التجربة كان 20261129130000_contribution_history_erasure
docker compose --env-file /opt/aarast/app/.env run --rm --no-deps -T migrate \
  ./node_modules/.bin/prisma migrate resolve --rolled-back <الاسم>

# 4أ. إعادة الخدمة بالإصدار القديم: deploy.sh نفسه، بإصدار a3e6fe82d
touch /opt/aarast/releases/$old
bash /opt/aarast/releases/$old/deploy/aws/host/deploy.sh $old <ops-bucket>

# 4ب. أو، بعد إصلاح السبب، التقدم إلى main من جديد
touch /opt/aarast/releases/$new
bash /opt/aarast/releases/$new/deploy/aws/host/deploy.sh $new <ops-bucket>
```

**لماذا كل خطوة، وسندها:**

| الخطوة | سندها في الملفات |
|---|---|
| `cd` إلى شجرة `$new` | الصور والشجرة بقيتا من `deploy.sh:23` و`release.ps1:83-86`. و`AARAST_RELEASE` مطلوب بلا قيمة افتراضية في `compose.yml:138` |
| 1 | `migrate` بلا `restart` (`compose.yml:140`)، فحاويته الفاشلة باقية وسجلها يُقرأ. سبب الفشل الحقيقي في سجل Postgres لا في مخرجات Prisma (`NEW-514`) |
| 2 | قراءة وحدها. الصف الفاشل: `finished_at` فارغ و`rolled_back_at` فارغ (حالة الفشل ب في `result.txt`) |
| 3 | خدمة `migrate` تتصل باسم المُرحِّل (`compose.yml:144-147`)، و`--no-deps` يمنع تشغيل `postgres-roles` وغيره (`:141-143`)، و`-T` احتياطًا لأن جلسة SSM لا طرفية فيها (`docker compose run` يطلب طرفية افتراضيًا؛ لم أجرّب غيابها). الأمر نفسه جُرّب محليًا بـ`prisma migrate resolve --rolled-back` باسم المُرحِّل، لا بغلاف `compose run` |
| 4أ | `deploy.sh` يحمّل صور الحاوية (`:22-24`)، ويضبط الإشعارات ووسائل الدخول (`:26-27`)، ويأخذ نسخة قبل أن يلمس القاعدة (`:35`)، ثم `up` (`:39`) ثم `ln` (`:40`)، وينتظر السلامة (`:70-74`). فيحفظ ما يضيع في `up -d` المجرد |
| `touch` قبل 4أ و4ب | `deploy.sh:62` يحتفظ بأحدث مجلدين، ويدخل في العدّ مجلد `<sha>-images` المؤقت (`:18-21`). شجرة الإصدار الذي ننشره أقدم من شجرة الجديد، فتُحذف هي (`NEW-513`). `touch` يجعل شجرته إحدى الأحدث. **ثبت بإعادة الإنتاج المحلية** (`docs/closure/evidence/NEW-513/result.txt`، الحالتان B وC: مع `touch` يبقى الإصدار المنشور، وبلا `touch` يُحذف وهو الحي) **ولم يُجرَّب على الخادم** |

**حالة لم تُجرَّب: نجح `20261129130000` (الحذف) ثم فشل أحد الفهرسين.** صفّ `20261129130000` منتهٍ والفاشل غيره (الخطوة 2 تُظهره). الخطوة 3 تعلّم الفاشل وحده. ثم 4أ تشغّل كود `a3e6fe82d` على قاعدة فيها الحذف وبلا دالة المحو في كوده، فتدخل كلفة `NEW-511` للخطط التي تُمحى حتى 4ب. وأي «رجوع» عن الحذف نفسه لا وجود له، فالأحداث المحذوفة لا تعود.

**ما يحدث في 4أ بعد الخطوة 3:**

- `migrate` القديم يشغّل `prisma migrate deploy` بترحيلات `a3e6fe82d` وحدها. قبل الخطوة 3 كان يرفض (P3009)، وبعدها قال «No pending migrations» في التجربة المحلية (حالات الفشل، 2).
- `deploy.sh:34-38` لا يكتب `previous-release` لأن الإصدار المنشور هو الحي نفسه (`$previous = $release`)، فيبقى فيه `a3e6fe82d`.
- بعد 4أ **لا تبقى شجرة `$new`** (بسبب `touch` و`deploy.sh:62`). فالتقدم لاحقًا إلى `main` يبدأ بإعادة `release.ps1` من جهاز رشاد: هو يفكّ الشجرة من جديد ويشغّل `prepare-env.sh` و`deploy.sh` (`release.ps1:83-89`)، أو تُستعاد الشجرة من الحاوية بالأسطر أدناه ثم تُشغَّل 4ب.

**إذا غابت شجرة `$old` أو صورها** (وهذا هو المتوقع بعد نشر ناجح، `NEW-513`)، تُستعاد من الحاوية بالأسطر نفسها التي ينفذها `release.ps1:83-86`، ثم تُعاد 4أ (صورها يحمّلها `deploy.sh:22-23` بنفسه):

```bash
tree=/opt/aarast/releases/$old
mkdir -p "$tree"
aws s3 cp "s3://<ops-bucket>/releases/$old/source.tar.gz" /tmp/aarast-$old.tar.gz --only-show-errors
tar -xzf /tmp/aarast-$old.tar.gz -C "$tree"
rm -f /tmp/aarast-$old.tar.gz
```

- `source.tar.gz` فيه مجلد `deploy` وحده (`release.ps1:72-75`)، وهذا يكفي `deploy.sh`.
- الخطوة 3 تكتب في جدول `_prisma_migrations` وحده. والخطوة 4 نشر كامل: يأخذ نسخة من القاعدة، ويضبط قيم SSM، وينتظر سلامة الخادم.
- لا تُشغَّل 4ب قبل أن يُفهم السبب ويُصلح. وإلا يفشل الترحيل مرة أخرى بالطريقة نفسها.
- طريق الإصلاح هذا غير مكتوب في المستودع، ولا سكربت له (`NEW-510`). **لم يُشغَّل شيء منه على الخادم،** ولا غلاف `compose run -T` محليًا. المجرَّب منطق `migrate resolve` وحده.

## مسودة إجراء خطوة 3 (لم تُشغَّل، وتحتاج مراجعة)

**لماذا لا يكفي `restore-drill.sh` كما هو (F2، `NEW-512`)، ولا يُعدَّل السكربت:**

- **لا يشغّل الترحيل أصلًا.** يقارن قائمة الترحيلات في النسخة بالحية فقط (`restore-drill.sh:45-52`)، ولا يشغّل `prisma` ولا يرسل ترحيلًا إلى القاعدة المؤقتة.
- **يمحو القاعدة المؤقتة عند خروجه** مهما كانت النتيجة: `trap cleanup EXIT` (`:24-25`) و`DROP DATABASE` في `cleanup`، واسمها ثابت `aarast_restore_drill` (`:14`).
- **ينشئها بالمستخدم الخارق** (`:23` و`:32`: `psql -U "$POSTGRES_USER"` وهو `aarast_owner`)، فجداولها ملك المالك لا المُرحِّل. و`least-privilege.sql` يعيد ملكية القاعدة التي يسمّيها `POSTGRES_DB` (`:55-60`) ولا يعرف `aarast_restore_drill`.
- **فحص الهوية يشترط** أن تطابق القاعدة في رابط المُرحِّل قيمة `POSTGRES_DB` (`assert-database-identity.cjs`، شرط اسم القاعدة).
- **صورة `aarast-backend` لـ`05b3ca83c` ليست على الخادم** قبل أن يحمّلها `deploy.sh:23`، و`release.ps1` يرفع الصور ثم ينشر في الخطوة نفسها (`:77` و`:89`). فلا بد من صورة `a3e6fe82d` الحية، مع تركيب مجلدات الترحيلات الثلاثة عليها.
- **ما يلزم ليجرّب الترحيلات:** قاعدة مؤقتة لا يمحوها السكربت، وأدوار الإنتاج عليها (`postgres-roles` بـ`POSTGRES_DB` المؤقتة)، وفحص الهوية بها، وترحيل باسم المُرحِّل، ثم فحوص ما بعد الترحيل، ثم محو يدوي. وهذا ما تكتبه المسودة التالية، وهي كلها أوامر على الخادم تحتاج مراجعة وموافقة قبل التشغيل.
- **الجزء الذي يصلح من السكربت:** السطور 17 إلى 36 (اختيار الملف واختبار `gzip` وإنشاء القاعدة والاسترجاع)، وتعاد كتابتها في الخطوة 2 بلا `trap`.

**المسودة:** نسخة الإنتاج في قاعدة مؤقتة على الخادم نفسه، ثم الترحيلات الثلاثة عليها بالطريقة التي جُرّبت هنا. أي صورة `a3e6fe82d` الحية، والملفات الثلاثة مضافة إلى ترحيلاتها.

0. **القرص والأحجام:** الأمر ب والأمر ج. القاعدة المؤقتة نسخة ثانية بحجم القاعدة. وأرشيف WAL يكبر بقدر ما يُكتب فيها.
1. **الملفات الثلاثة على الخادم:** ينسخها رشاد إلى `/opt/aarast/migration-drill/<اسم الترحيل>/migration.sql`، ثم يطابق `sha256sum` لكل ملف مع [base.txt](base.txt).
2. **قاعدة مؤقتة من آخر نسخة يومية،** بلا الخطوة التي تمحوها (مثل `restore-drill.sh` في سطوره 17 إلى 36):

   ```bash
   drill=aarast_migration_drill
   file=$(ls -1t /var/lib/docker/volumes/aarast_postgres_backups/_data/last/*.sql.gz | grep -v -- '-latest\.sql\.gz$' | head -1)
   docker exec aarast-postgres-1 sh -c 'psql -q -U "$POSTGRES_USER" -d postgres -c "CREATE DATABASE aarast_migration_drill"'
   gunzip -c "$file" | docker exec -i aarast-postgres-1 sh -c 'psql -q -U "$POSTGRES_USER" -d aarast_migration_drill' >/dev/null 2>/tmp/drill-restore.log
   grep -c ERROR /tmp/drill-restore.log
   ```

   - عدد الأخطاء يجب أن يكون 0.
   - وآخر ترحيل في النسخة يجب أن يكون `20261129120000_account_method_proof`. إن كانت أقدم، يُذكر ذلك، لأن الترحيل سيطبّق أكثر من الثلاثة.
3. **الأدوار على القاعدة المؤقتة،** كما يفعل `postgres-roles`:

   ```bash
   cd /opt/aarast/current/deploy/aws
   export AARAST_RELEASE=$(basename "$(readlink -f /opt/aarast/current)")
   owner=$(sed -n 's/^POSTGRES_OWNER_USER=//p' /opt/aarast/app/.env)
   docker compose --env-file /opt/aarast/app/.env run --rm --no-deps -T -e POSTGRES_DB=aarast_migration_drill postgres-roles \
     psql --host=postgres --username="$owner" --dbname=aarast_migration_drill --file=/opt/aarast/postgres/least-privilege.sql
   ```

   - هذا يعيد كتابة كلمتي سر الدورين بالقيم نفسها من ملف الإعدادات، فلا يتغير شيء في القاعدة الحية.
4. **العدّ قبل:** الأمر أ، مع `-d aarast_migration_drill` مكان `-d "$POSTGRES_DB"`.
5. **الترحيل باسم المُرحِّل،** على القاعدة المؤقتة وحدها:

   ```bash
   migurl=$(sed -n 's/^AARAST_DB_MIGRATOR_DATABASE_URL=//p' /opt/aarast/app/.env | sed 's#/aarast?schema=public$#/aarast_migration_drill?schema=public#')
   d=/opt/aarast/migration-drill
   docker run --rm --network aarast_internal \
     -e DATABASE_URL="$migurl" -e AARAST_DB_EXPECTED_ROLE=aarast_migrator -e POSTGRES_DB=aarast_migration_drill \
     -v $d/20261129130000_contribution_history_erasure:/app/prisma/migrations/20261129130000_contribution_history_erasure:ro \
     -v $d/20261129140000_shared_member_user_index:/app/prisma/migrations/20261129140000_shared_member_user_index:ro \
     -v $d/20261129150000_task_reminder_time_index:/app/prisma/migrations/20261129150000_task_reminder_time_index:ro \
     aarast-backend:$AARAST_RELEASE \
     sh -ec 'node scripts/prod/assert-database-identity.cjs; ./node_modules/.bin/prisma migrate deploy'
   ```

   - الرابط فيه كلمة سر المُرحِّل، فلا يُطبع.
   - يجب أن يقول فحص الهوية «passed»، وأن يطبّق الترحيلات الثلاثة وحدها.
6. **الفحوص بعد:** أمر «بعد النشر» والأمر أ، مع `-d aarast_migration_drill`. مدة كل ترحيل من `started_at` و`finished_at` في `_prisma_migrations`.
7. **التنظيف:**

   ```bash
   docker exec aarast-postgres-1 sh -c 'psql -q -U "$POSTGRES_USER" -d postgres -c "DROP DATABASE aarast_migration_drill"'
   rm -rf /opt/aarast/migration-drill /tmp/drill-restore.log
   df -h / /var/lib/docker
   ```

- **لم يُراجَع هذا الإجراء ولم يُشغَّل.** الخادم الحي يبقى يعمل أثناءه، لكن الاسترجاع يأخذ من ذاكرة Postgres (384 ميغا) وقرصه.
- القاعدة المؤقتة قاعدة ثانية فيها بيانات المستخدمين الحقيقية، داخل الخادم نفسه. تُمحى في الخطوة 7، ولا يخرج منها شيء.

## ما لا تثبته هذه التجربة

- **البيانات مصطنعة.** حجم الإنتاج وشكله لم يُقرآ. المدد أعلاه لحجم التجربة، والحذف يكبر مع عدد أحداث السجلات الممحوّة في الإنتاج.
- **Docker محلي على Windows، لا خادم الإنتاج.** طُبّقت إعدادات `postgres` المكتوبة في compose وحدها، لا قرص الخادم ولا معالجه ولا ذاكرته الكاملة.
- **Prisma 6.19.3 نسخة Windows،** والإنتاج يشغّل النسخة نفسها داخل صورة Linux. وفحص الهوية من الحفظ الحي، وهو نفسه في `main`.
- **سلوك Compose ثبت على v5.7.1 المحلية،** ونسخة الخادم غير معروفة.
- **لم تُشغَّل `smoke:account-deletion` ولا `smoke:booking`** (القسم «الشرط الخامس»).
- **لم يُجرَّب على الخادم شيء:** لا الأوامر أعلاه، ولا خطوة 3، ولا طريق الإصلاح، ولا الخادم القديم والجديد معًا تحت حمل.
