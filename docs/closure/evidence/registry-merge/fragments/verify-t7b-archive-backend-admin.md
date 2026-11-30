# تحقق t7b-archive-backend-admin
- القاعدة: 05b3ca83c، والإنتاج a3e6fe82d، والتاريخ 2026-11-30

### RA-AD-08: عدّاد «الصندوق» يجمع بلاغات إجابات المساعد والصندوق لا يعرضها (`useQueueCounts.ts:32-47`)
- الجزء: لوحة الإدارة
- الخطورة: متوسطة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 461)، evidence/archive-open-ids/result.txt
- الملفات: admin-web/src/layout/useQueueCounts.ts، admin-web/src/layout/useQueueCounts.test.ts
- السبب الجذري: أُدخل مع RA-ST-04 في هذه الجولة
- الحل الجذري: عدّاد «الصندوق» صار يعدّ ما تعرضه صفحة الصندوق فقط، و«البلاغات» يبقى يجمع النوعين (cf2a6fd82). ملاحظة: العبارة التي فتحت البند («يبقى يجمع النوعين») وصف للمقصود لا عيب باقٍ.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c (الإصلاح cf2a6fd82): `npx vitest run src/features/audit/AuditLogsPage.test.tsx src/features/auth/LoginPage.test.tsx src/features/dashboard/DashboardPage.test.tsx src/features/dashboard/ReportsPage.test.tsx src/features/moderation/ModerationPages.test.tsx src/features/providers/ProfileChangesPage.test.tsx src/features/users/UserDetailsPage.test.tsx src/layout/useQueueCounts.test.ts` من admin-web (الأمر كما شُغّل فعلًا؛ 8 ملفات نجحت و65 اختبارًا و0 فشل) حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على cf2a6fd82^ مع اختبارات cf2a6fd82، الأمر `TS_NODE_TRANSPILE_ONLY=true npx vitest run src/layout/useQueueCounts.test.ts src/features/dashboard/DashboardPage.test.tsx ` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط «counts the open chat reports…» و«hides the count it cannot read whole» و«holds every open item past a hundred» (expected 5 to be 2)؛ الحفظ docs/closure/evidence/RA-AD-08/parent-cf2a6fd82-web/. نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-AD-08/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: عدّاد الصندوق يساوي عدد ما تعرضه صفحته، وبلاغات المساعد لا تدخل فيه.
- آخر حالة في الأرشيف: اكتُشفت، أُصلحت `cf2a6fd82`: الصندوق يعدّ ما يعرضه، و«البلاغات» يبقى يجمع النوعين. اختبار RA-ST-04 كان يقول 5 للصندوق، وهو العيب نفسه؛ صار 2 وسببه مكتوب فيه
- درجة الأرشيف: 1

### RA-AD-09: سجل التدقيق بلا كلمات لثمانية مسارات كتابة (استلام الملف موافقة ورفضًا، الظهور المميز منحًا ...
- الجزء: لوحة الإدارة
- الخطورة: متوسطة
- الحالة: أُصلحت ولم يكتمل التحقق
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 462)، evidence/archive-open-ids/result.txt
- الملفات: admin-web/scripts/audit-words.contract.mjs، backend/src/admin/admin-audit.service.ts، admin-web/src/features/audit/AuditLogsPage.tsx
- السبب الجذري: جدول الكلمات لم يُحدَّث، والدمج داخل الصفحة
- الحل الجذري: كلمات كل مسارات الكتابة الإدارية في جدول واحد يفحصه عقد `audit-words`، والخادم يصفّح الإجراءات لا الصفوف فلا يتكرر إجراء بين صفحتين. ملاحظة: العبارة التي فتحت البند («أثر باقٍ: 7 صفوف تجريبية في قاعدة التطوير المحلية») أثر على جهاز التطوير وحده، لا في المنتج.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c (الإصلاح f1c964301): `node --test -r ts-node/register test/admin-rbac-audit.test.ts` من backend ← rc=0، نجح 7، فشل 0، متجاوز 0؛ `npx vitest run src/features/audit/AuditLogsPage.test.tsx src/features/auth/LoginPage.test.tsx src/features/dashboard/DashboardPage.test.tsx src/features/dashboard/ReportsPage.test.tsx src/features/moderation/ModerationPages.test.tsx src/features/providers/ProfileChangesPage.test.tsx src/features/users/UserDetailsPage.test.tsx src/layout/useQueueCounts.test.ts` من admin-web (الأمر كما شُغّل فعلًا؛ 8 ملفات نجحت و65 اختبارًا و0 فشل)؛ `node --test admin-web/scripts/audit-words.contract.mjs` ← نجح 2، فشل 0 حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على f639e1108^ مع اختبارات f639e1108، الأمر `TS_NODE_TRANSPILE_ONLY=true node --test -r ts-node/register test/admin-rbac-audit.test.ts test/backoffice-audit-repository.test.ts ` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط «audit read API is permission-gated and paginated» (لا نمط SELECT count)؛ الحفظ docs/closure/evidence/RA-AD-09/parent-f639e1108/. جزء الكلمات يحرسه عقد audit-words ولم يُجرَّب بدون إصلاحه. الناقص لإكمال القاعدة A: اختبار الأب الذي سقط (admin-rbac-audit) يغطي تصفح الإجراءات فقط؛ جزء الكلمات (عنوان البند) لم يُجرَّب بدون إصلاحه (عقد admin-web/scripts/audit-words.contract.mjs لم يُفشَل بحذف كلمة).
- إثبات الإغلاق: حذف كلمة مسار كتابة إداري من جدول الكلمات في worktree معزولة وفشل `node --test admin-web/scripts/audit-words.contract.mjs`، ثم رجوعه.
- المرحلة: P-REVIEW
- معيار القبول: عقد audit-words ينجح (يفشل على أي مسار كتابة إداري بلا كلمات)، واختبار صفحة السجل ينجح.
- آخر حالة في الأرشيف: الكلمات أُصلحت `f1c964301`، و`scripts/audit-words.contract.mjs` (في `test:architecture`) يقرأ جدول مسارات الخادم ويفشل على أي كتابة إدارية بلا كلمات: عدّ الثمانية أولًا ثم صفرًا. والثاني أُصلح في الخادم: القائمة تصفّح إجراءات لا صفوفًا، فالمحاولة تظهر فقط ما لم تأتِ نتيجتها (`NOT EXISTS` على `@@unique([eventId, phase])`، وفحص الخطة: مسح الفهرس وحده)، والفلاتر كلها معاملات، وحروف `%` و`_` المكتوبة في البحث حروف لا أنماط. ودمج اللوحة داخل الصفحة حُذف (القاعدة صارت في الخادم وحده)، وردّ الخادم ...
- درجة الأرشيف: 2

### RA-AD-22: البلاغ لا يقود لفعل: لا هوية للطرف المبلَّغ عنه حين يبلّغ المزود، المشرف يقرأ ولا يوقف والعمليات ...
- الجزء: لوحة الإدارة
- الخطورة: متوسطة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 791)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/admin/admin-owners.ts، backend/src/modules/messaging/infrastructure/conversations.repository.ts، backend/src/marketplace/quote-request-creation.ts، admin-web/src/features/moderation/ModerationPages.test.tsx
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: المبلَّغ عنه مسمّى، والإغلاق بسبب يصل المبلِّغ، والإيقاف والقراءة لمن معه الصلاحية. الباقي هو الحظر بين المستخدمين: طلب عرض جديد من عميل محظور ما زال يمر (انظر RA-BE-66).
- الدليل: تحقق 2026-11-30 على 05b3ca83c: أُعيد التشغيل: `node --test -r ts-node/register test/admin-owner-ports.test.ts` من backend ← rc=0، نجح 16، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/conversation-report-closing.test.ts` من backend ← rc=0، نجح 8، فشل 0، متجاوز 0؛ `npx vitest run src/features/audit/AuditLogsPage.test.tsx src/features/auth/LoginPage.test.tsx src/features/dashboard/DashboardPage.test.tsx src/features/dashboard/ReportsPage.test.tsx src/features/moderation/ModerationPages.test.tsx src/features/providers/ProfileChangesPage.test.tsx src/features/users/UserDetailsPage.test.tsx src/layout/useQueueCounts.test.ts` من admin-web (الأمر كما شُغّل فعلًا؛ 8 ملفات نجحت و65 اختبارًا و0 فشل). المبلَّغ عنه مسمّى، والإغلاق بسبب يصل المبلِّغ، والإيقاف والقراءة لمن معه الصلاحية. الباقي هو الحظر بين المستخدمين: طلب عرض جديد من عميل محظور ما زال يمر (انظر RA-BE-66). الجزء الباقي (ثغرة الحظر في إنشاء الطلب) قائم في الإنتاج: backend/src/marketplace/quote-request-creation.ts:173 لا يستدعي isConversationBlocked، والملف لم يتغير بين a3e6fe82d و05b3ca83c. حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). أساس الخطورة (القاعدة E): أُصلح نصف البند وبقي الحظر بين المستخدمين (RA-BE-66)؛ الأثر رسائل غير مرغوبة لا فقد بيانات.
- إثبات الإغلاق: اختبار يفشل على الكود الحالي ويمر بعد الإصلاح، ويُسجَّل أمره ونتيجته وحفظه.
- المرحلة: P-UX
- معيار القبول: طلب عرض جديد من عميل محظور (أو إلى مزود حاظر) يُرفض بـ409 برمز، ويثبته اختبار.
- آخر حالة في الأرشيف: أُصلح نصفه (`admin-web/src/features/moderation/ModerationPages.test.tsx`، `backend/test/admin-owner-ports.test.ts`): الخادم يسمّي المبلَّغ عنه (العميل باسمه ورقمه حين يبلّغ المزود)، والصفحة تعرض قرارات المزود (إيقاف…) لمن معه `PROVIDERS_WRITE` ورابط حساب العميل حيث التعطيل. وأُصلح الباقي بـQ-50 (أ) تحت D124 (`backend/test/conversation-report-closing.test.ts`، `admin-web/src/features/moderation/ModerationPages.test.tsx`، `admin-web/src/features/users/UserDetailsPage.test.tsx`): العمليات تقرأ ...
- درجة الأرشيف: عالية

### RA-AD-23: سجل التدقيق يسجّل المسار لا القرار: لا سبب ولا قبل/بعد (`backoffice.prisma:14-33`)، `disableUser` ...
- الجزء: لوحة الإدارة
- الخطورة: متوسطة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 792)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/admin/admin-audit.interceptor.ts:47، admin-web/src/features/audit/AuditLogsPage.tsx، admin-web/src/features/audit/api.ts:32-33
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: السبب وقبل/بعد يُسجَّلان (مثبت باختبارات). الباقي: المعترض يسجل الطرق المغيِّرة فقط (`mutatingMethods` في السطر 47) فلا تُسجَّل قراءة بيانات شخصية ولا رفض 403، وصفحة السجل بلا أي مدخل فلتر رغم أن الخادم يقبل `action` و`actorUserId`.
- الدليل: تحقق 2026-11-30 على 05b3ca83c: أُعيد التشغيل: `node --test -r ts-node/register test/admin-audit-interceptor.test.ts` من backend ← rc=0، نجح 8، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/backoffice-audit-repository.test.ts` من backend ← rc=0، نجح 3، فشل 0، متجاوز 0؛ `npx vitest run src/features/audit/AuditLogsPage.test.tsx src/features/auth/LoginPage.test.tsx src/features/dashboard/DashboardPage.test.tsx src/features/dashboard/ReportsPage.test.tsx src/features/moderation/ModerationPages.test.tsx src/features/providers/ProfileChangesPage.test.tsx src/features/users/UserDetailsPage.test.tsx src/layout/useQueueCounts.test.ts` من admin-web (الأمر كما شُغّل فعلًا؛ 8 ملفات نجحت و65 اختبارًا و0 فشل). السبب وقبل/بعد يُسجَّلان (مثبت باختبارات). الباقي: المعترض يسجل الطرق المغيِّرة فقط (`mutatingMethods` في السطر 47) فلا تُسجَّل قراءة بيانات شخصية ولا رفض 403، وصفحة السجل بلا أي مدخل فلتر رغم أن الخادم يقبل `action` و`actorUserId`. الباقي قائم: admin-audit.interceptor.ts وAuditLogsPage.tsx لم يتغيرا في نافذة الجولتين. أساس الخطورة (القاعدة E): الباقي تسجيل القراءات وفلاتر الصفحة، وهما ضعف مراجعة لا فقد بيانات؛ السجل يحفظ السبب وقبل/بعد.
- إثبات الإغلاق: اختبار يفشل على الكود الحالي ويمر بعد الإصلاح، ويُسجَّل أمره ونتيجته وحفظه.
- المرحلة: P-ADMIN
- معيار القبول: قراءة ملف مستخدم ورفض 403 على مسار إداري يظهران في السجل، وللصفحة فلاتر تصل الخادم، ويثبتها اختبار.
- آخر حالة في الأرشيف: أُصلح (`backend/test/admin-audit-interceptor.test.ts`، `backend/test/backoffice-audit-repository.test.ts`، `admin-web/src/features/audit/AuditLogsPage.test.tsx`): السجل يحفظ السبب (`reason` أو `note` من الطلب) وقبل/بعد يسجّلها التعديل نفسه، و`disableUser` يطلب سببًا (ترحيل `20261124235100_admin_audit_decision`). باقٍ: تسجيل قراءات البيانات الشخصية و403، وفلاتر الخادم في الصفحة
- درجة الأرشيف: عالية

### RA-AD-25: صفحة المستخدم هيكل: الاسم والهاتف والتاريخ وزر إيقاف؛ لا خطط ولا عضويات ولا جلسات ولا تسليم الرموز ...
- الجزء: لوحة الإدارة
- الخطورة: متوسطة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 794)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/admin/admin-user-details.ts، admin-web/src/features/users/UserDetailsPage.tsx
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: الخطط والمزود والبلاغات والجلسات وآخر دخول موجودة. الباقي: `admin-user-details.ts` بلا أي ذكر لحالة الحذف (`deletion`) ولا لتسليم رموز الدخول (`otp`/`delivery`) (grep: لا نتيجة).
- الدليل: تحقق 2026-11-30 على 05b3ca83c: أُعيد التشغيل: `node --test -r ts-node/register test/admin-user-details.test.ts` من backend ← rc=0، نجح 2، فشل 0، متجاوز 0؛ `npx vitest run src/features/audit/AuditLogsPage.test.tsx src/features/auth/LoginPage.test.tsx src/features/dashboard/DashboardPage.test.tsx src/features/dashboard/ReportsPage.test.tsx src/features/moderation/ModerationPages.test.tsx src/features/providers/ProfileChangesPage.test.tsx src/features/users/UserDetailsPage.test.tsx src/layout/useQueueCounts.test.ts` من admin-web (الأمر كما شُغّل فعلًا؛ 8 ملفات نجحت و65 اختبارًا و0 فشل). الخطط والمزود والبلاغات والجلسات وآخر دخول موجودة. الباقي: `admin-user-details.ts` بلا أي ذكر لحالة الحذف (`deletion`) ولا لتسليم رموز الدخول (`otp`/`delivery`) (grep: لا نتيجة). الباقي قائم: admin-user-details.ts لم يتغير في النافذة. أساس الخطورة (القاعدة E): الباقي تسليم الرموز وحالة الحذف، معلومتان إضافيتان لا تعطلان عملًا؛ الخطط والجلسات موجودة.
- إثبات الإغلاق: اختبار يفشل على الكود الحالي ويمر بعد الإصلاح، ويُسجَّل أمره ونتيجته وحفظه.
- المرحلة: P-ADMIN
- معيار القبول: صفحة المستخدم تعرض حالة طلب الحذف وموعده وآخر محاولة تسليم رمز، ويثبته اختبار.
- آخر حالة في الأرشيف: أُصلح (`backend/test/admin-user-details.test.ts`، `admin-web/src/features/users/UserDetailsPage.test.tsx`): الخطط (مالك أو مشارك، بلا مال ولا ضيوف)، والمزود، وآخر 20 بلاغًا منه أو عليه، والجلسات الحية وآخر دخول. باقٍ: تسليم الرموز وحالة الحذف
- درجة الأرشيف: عالية

### RA-AD-26: جلسة الإدارة: تجديد 30 يومًا يتمدد، جهاز موثوق لا يُخزن في الخادم، العامل الثاني والاستعادة واتساب ...
- الجزء: لوحة الإدارة
- الخطورة: متوسطة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 795)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/modules/identity/internal/auth/auth.service.ts:3121-3188
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: جلسة الإدارة 12 ساعة ثابتة والجهاز الموثوق في الخادم (مثبتان باختبارات). الباقي: استعادة الإدارة وعاملها الثاني على واتساب وحده (`requestAdminPasswordReset` سطر 3121، «proves and consumes the WhatsApp code» سطر 3188)، وقفل المحاولات لم يُراجع. جواب بقايا الأرشيف (القاعدة D): «قفل المحاولات»: يوجد قفل `lockedUntil` في backend/src/modules/identity/infrastructure/login-throttle.repository.ts:30؛ لم يُراجع إن كان يسمح بإبقاء مشرف مقفولًا (باقٍ).
- الدليل: تحقق 2026-11-30 على 05b3ca83c: أُعيد التشغيل: `node --test -r ts-node/register test/admin-session-window.test.ts` من backend ← rc=0، نجح 3، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/admin-trusted-device.test.ts` من backend ← rc=0، نجح 7، فشل 0، متجاوز 0. جلسة الإدارة 12 ساعة ثابتة والجهاز الموثوق في الخادم (مثبتان باختبارات). الباقي: استعادة الإدارة وعاملها الثاني على واتساب وحده (`requestAdminPasswordReset` سطر 3121، «proves and consumes the WhatsApp code» سطر 3188)، وقفل المحاولات لم يُراجع. الباقي قائم: مسار استعادة الإدارة على واتساب وحده في الكود.
- إثبات الإغلاق: اختبار يفشل على الكود الحالي ويمر بعد الإصلاح، ويُسجَّل أمره ونتيجته وحفظه.
- المرحلة: P-ADMIN
- معيار القبول: قرار مكتوب بطريقة ثانية للعامل الثاني والاستعادة، ثم اختبار لها وللقفل.
- آخر حالة في الأرشيف: أُصلح (`backend/test/admin-session-window.test.ts`، `backend/test/admin-trusted-device.test.ts`): جلسة الإدارة 12 ساعة ثابتة من الدخول، والتجديد لا يمدها؛ والجهاز الموثوق صف في الخادم (`AdminTrustedDevice`، ترحيل `20261124235000_admin_trusted_devices`) يُلغى بالتعطيل والتجهيز وتغيير كلمة السر. باقٍ: عامل ثانٍ واستعادة غير واتساب، وقفل المحاولات
- درجة الأرشيف: متوسطة

### RA-AD-27: الصندوق ناقص: الصور المعلقة وبلاغات المساعد والتقييمات وفشل الحذف خارجه، ولا إسناد
- الجزء: لوحة الإدارة
- الخطورة: منخفضة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 796)، evidence/archive-open-ids/result.txt
- الملفات: backend/prisma/schema/backoffice.prisma، admin-web/src/layout/useQueueCounts.ts
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: الصندوق صار يشمل الصور والبلاغات والتقييمات والحذف الفاشل وتعديلات الملفات. الباقي: الإسناد غير موجود (لا حقل مسؤول في backoffice.prisma، grep: لا نتيجة).
- الدليل: تحقق 2026-11-30 على 05b3ca83c: أُعيد التشغيل: `npx vitest run src/features/audit/AuditLogsPage.test.tsx src/features/auth/LoginPage.test.tsx src/features/dashboard/DashboardPage.test.tsx src/features/dashboard/ReportsPage.test.tsx src/features/moderation/ModerationPages.test.tsx src/features/providers/ProfileChangesPage.test.tsx src/features/users/UserDetailsPage.test.tsx src/layout/useQueueCounts.test.ts` من admin-web (الأمر كما شُغّل فعلًا؛ 8 ملفات نجحت و65 اختبارًا و0 فشل). الصندوق صار يشمل الصور والبلاغات والتقييمات والحذف الفاشل وتعديلات الملفات. الباقي: الإسناد غير موجود (لا حقل مسؤول في backoffice.prisma، grep: لا نتيجة). الباقي قائم: لا حقل إسناد في المخطط.
- إثبات الإغلاق: اختبار يفشل على الكود الحالي ويمر بعد الإصلاح، ويُسجَّل أمره ونتيجته وحفظه.
- المرحلة: P-ADMIN
- معيار القبول: قرار بالإسناد أو إسقاطه من النطاق مكتوب، وإن اعتُمد فحقل ومسار واختبار.
- آخر حالة في الأرشيف: أُصلح (`admin-web/src/features/dashboard/DashboardPage.test.tsx`، `admin-web/src/layout/useQueueCounts.test.ts`): الصندوق فيه الصور المعلقة (ساعتين، n07) وبلاغات المساعد والتقييمات (4 ساعات) والحذف الفاشل (متأخر من موعده)، لمن يقرر في كل نوع؛ وتعديلات ملفات المزودين المعلقة (يومين، كالانضمام) في الصندوق وبعدّاد جنب «تعديلات الملفات» لمن معه `PROVIDERS_WRITE` (`admin-web/src/layout/useQueueCounts.test.ts`، `admin-web/src/features/dashboard/DashboardPage.test.tsx`). باقٍ: الإسناد
- درجة الأرشيف: متوسطة

### RA-AD-28: التصدير لا يحيّد الخلايا `= + - @`؛ تقرير الإنفاق يعرض أقل وأعلى خطة (مبلغ عرس واحد) مع 15–20 ...
- الجزء: لوحة الإدارة
- الخطورة: متوسطة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 797)، evidence/archive-open-ids/result.txt
- الملفات: admin-web/src/features/dashboard/ReportsPage.tsx:62-75
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: تحييد الخلايا التي تبدأ بـ`= + - @` ثابت باختبار. الباقي: تقرير الإنفاق ما زال يعرض أقل وأعلى خطة (`row.min` و`row.max` في ReportsPage.tsx:62-75)، وسجل الاستيراد و«موثّق» بلا وثيقة لم يُفحصا. جواب بقايا الأرشيف (القاعدة D): «سجل الاستيراد» و«موثّق بلا وثيقة»: لم يُفحصا في هذه الجولة (باقيان بنص الأرشيف).
- الدليل: تحقق 2026-11-30 على 05b3ca83c: أُعيد التشغيل: `npx vitest run src/features/audit/AuditLogsPage.test.tsx src/features/auth/LoginPage.test.tsx src/features/dashboard/DashboardPage.test.tsx src/features/dashboard/ReportsPage.test.tsx src/features/moderation/ModerationPages.test.tsx src/features/providers/ProfileChangesPage.test.tsx src/features/users/UserDetailsPage.test.tsx src/layout/useQueueCounts.test.ts` من admin-web (الأمر كما شُغّل فعلًا؛ 8 ملفات نجحت و65 اختبارًا و0 فشل). تحييد الخلايا التي تبدأ بـ`= + - @` ثابت باختبار. الباقي: تقرير الإنفاق ما زال يعرض أقل وأعلى خطة (`row.min` و`row.max` في ReportsPage.tsx:62-75)، وسجل الاستيراد و«موثّق» بلا وثيقة لم يُفحصا. الباقي قائم: ReportsPage.tsx لم يتغير في النافذة.
- إثبات الإغلاق: اختبار يفشل على الكود الحالي ويمر بعد الإصلاح، ويُسجَّل أمره ونتيجته وحفظه.
- المرحلة: P-ADMIN
- معيار القبول: التقرير لا يعرض قيمة خطة واحدة كحد أدنى أو أعلى إلا مع حد أدنى لعدد الخطط، ويثبته اختبار.
- آخر حالة في الأرشيف: أُصلح (`admin-web/src/features/dashboard/ReportsPage.test.tsx`): خلية تبدأ بـ`= + - @` أو جدولة تُكتب نصًا. باقٍ: أقل وأعلى خطة في تقرير الإنفاق، وسجل الاستيراد، و«موثّق» بلا وثيقة
- درجة الأرشيف: متوسطة

### RA-BE-02: `OTP_GLOBAL_DAILY_LIMIT` (150) بلا تنبيه قبل بلوغه (J1-19)، ويُقرأ في موضعين ...
- الجزء: الخادم
- الخطورة: حرجة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 438)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/modules/identity/internal/auth/otp-dispatch-quota.service.ts، backend/src/platform/health/health.controller.ts
- السبب الجذري: لا شيء يقرأ الحصة إلا الإرسال نفسه
- الحل الجذري: `/ready` يقول سعة الرموز (عادي/قرب الحد/وصل الحد) من صف الحصة نفسه، وتنبيه قبل بلوغ الحد، والحد يُقرأ في موضع واحد (8006fc617). ملاحظة: عبارة «حد العنوان يبقى بقرار D92» قرار مكتوب لا عيب باقٍ. جواب بقايا الأرشيف (القاعدة D): «حد العنوان يبقى بقرار D92» قرار مكتوب لا عيب.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c (الإصلاح 8006fc617): `node --test -r ts-node/register test/health-readiness.test.ts` من backend ← rc=0، نجح 24، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/otp-capacity.test.ts` من backend ← rc=0، نجح 3، فشل 0، متجاوز 0 حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على 8006fc617^ مع اختبارات 8006fc617، الأمر `TS_NODE_TRANSPILE_ONLY=true node --test -r ts-node/register test/health-readiness.test.ts test/otp-capacity.test.ts ` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط أربعة اختبارات «a up/near_limit/exhausted… code quota reads …» في health-readiness؛ الحفظ docs/closure/evidence/RA-BE-02/parent-8006fc617/. الخطورة أُرجعت إلى خطورة المصدر (مانع = حرجة) لعدم وجود أساس كافٍ لخفضها (القاعدة E). نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-02/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: `/ready` يعرض otpCapacity بحالاته الثلاث وينجح اختباره، والحد يُقرأ في موضع واحد.
- آخر حالة في الأرشيف: اكتُشفت، أُصلحت `8006fc617`: `/ready` يقول `otpCapacity` (عادي، قرب الحد عند 80%، وصل الحد) من صف الحصة نفسه عبر منفذ عام في الهوية، وتنبيه `aarast-whatsapp-codes-near-limit` من أول قراءة، والحد يُقرأ في موضع واحد. حد العنوان يبقى بقرار D92 (حسابه وموعد مراجعته فيه). تحقق: 26 اختبارًا (الحالات الخمس للنسبة، النافذة المنتهية، الصف المقروء)، `npm run architecture` كاملًا، الحزمة 1933 (1905 نجح، 0 فشل، 28 متجاوز)
- درجة الأرشيف: مانع

### RA-BE-10: عشرة مسارات في الخادم بلا نادٍ في الجوال ولا اللوحة ولا الموقع (القائمة في 3.0): كل واحد إما كود ...
- الجزء: الخادم
- الخطورة: منخفضة
- الحالة: أُصلحت ولم يكتمل التحقق
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 1850)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/modules (الكود الميت المحذوف)، backend/test/architecture-r3-context-modules-b.test.ts
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: حُذف الكود الميت (الصفحة الرئيسية القديمة للحساب، ملخص المساهمات) وبقيت مسارات سبب بقائها مكتوب. grep في backend/src عن `findCurrentPlanningPlan` و`toPlanResponse` و`users/lookup`: لا نتيجة. جواب بقايا الأرشيف (القاعدة D): المسارات التي «تبقى بسبب مكتوب» (إضافة الضيوف دفعة، قراءة الخدمة، تعديل التقييم وحذفه، الخروج من كل الأجهزة، me، مسارات إرفاق الصور) قرار الأرشيف؛ ولا عقد اختباري يثبت القائمة (انظر الدليل).
- الدليل: لا اختبار يثبت قائمة المسارات الباقية بلا نادٍ ولا يمنع عودة المحذوف. (تحقق 2026-11-30 على 05b3ca83c) حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor).
- إثبات الإغلاق: عقد مسارات يسرد المسارات العشرة بلا نادٍ، كل واحد حُذف أو سببه مكتوب في العقد، ويفشل على مسار جديد بلا نادٍ.
- المرحلة: P-TEST
- معيار القبول: اختبار عقد يفشل عند ظهور مسار بلا نادٍ وبلا سبب مكتوب.
- آخر حالة في الأرشيف: اكتُشفت (مصفوفة العقد، 2026-11-07؛ يُحسم كل واحد في المرحلة 1). فُحص الصلاحيات أولًا: البحث بالرقم كان تسربًا فصار RA-BE-11 وحُذف؛ وصور الخدمات العامة صارت RA-BE-12 وأُصلحت. حُسم الباقي بالكلفة والأثر (2026-11-07): حُذف الكود الميت الذي لا يكسر حذفه إثباتًا مغلقًا: الصفحة الرئيسية القديمة للحساب (المسار وخدمته وملف استعلاماته و`findCurrentPlanningPlan` و`toPlanResponse`)، ومسار ملخص المساهمات (خدمته باقية لأن لوحة الخطة تقرؤها). يبقى بسبب مكتوب: إضافة الضيوف دفعة واحدة (صحيح ومحروس، وإثبات ...
- درجة الأرشيف: 2

### RA-BE-100: إيقاف مزود يرسل إشعار «حجزك المؤكد…» لمن أرسل الطلب حتى لو خرج من الخطة، ولا يصل صاحب الخطة ...
- الجزء: الخادم
- الخطورة: عالية
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 570)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/admin/admin.service.ts:1036، backend/src/modules/marketplace/internal/marketplace-admin.service.ts:124
- السبب الجذري: لا يمر بـ`resolveProviderUpdateRecipientInTransaction`
- الحل الجذري: `settleBookingsOnSuspensionInTransaction` يأخذ دالة المستلم إجباريًا وإشعار كل طلب لخطة يمر بقاعدة المستلم (c2b473e6a).
- الدليل: الدخان `booking-smoke` وحده يثبت السلوك على قاعدة حقيقية، ولم يُشغَّل هنا (يحتاج Postgres وRedis وS3 معزولة). الإصلاح المنسوب: c2b473e6a. (تحقق 2026-11-30 على 05b3ca83c) حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). أُعيد التشغيل بتاريخ 2026-11-30: `npm run -s smoke:booking` من backend على قاعدة معزولة على 05b3ca83c ← rc=0، 17 فحصًا نجح، 0 فشل. يفشل بدون الإصلاح (الطريق أ): عيب مزروع في worktree معزولة على 05b3ca83c (إشعار الإيقاف يذهب لمن أرسل الطلب بدل صاحب الخطة فرجع دخان booking rc=1) ثم رجع الاختبار ينجح بعد التراجع عنه؛ الأوامر والنتائج والرقعة في docs/closure/evidence/RA-BE-100/planted-notice-to-requester-not-plan-owner/ (change.patch وcommand.txt وbase.txt وresult.txt). نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-100/now/.
- إثبات الإغلاق: إعادة `npm run -s smoke:booking` بعد كل تغيير يمس الإيقاف.
- المرحلة: P-TEST
- معيار القبول: إيقاف مزود يُشعر صاحب الخطة لا من أرسل الطلب وخرج منها.
- آخر حالة في الأرشيف: تحققتُ من الكود (مراجعة الإشعارات)، مفتوحة أُصلحت (2026-11-08): `settleBookingsOnSuspensionInTransaction` يأخذ دالة المستلم إجباريًا، وإشعار كل طلب لخطة يمر بقاعدة `resolveProviderUpdateRecipientInTransaction` (صاحب الخطة، أو من طلب ما دام له حق المزودين). تحقق: دخان الحجوزات على قاعدة حقيقية (طلب من غير مشارك في خطة → الإشعار لصاحبها) (`booking-smoke`): كل خطواته تمر، وبكسر الإصلاح يفشل (الإشعار للطالب)
- درجة الأرشيف: 1

### RA-BE-101: مشرف له حساب مزود يراجع صور ملفه ويحذف تقييماته (`admin-portfolio-review.ts:107-150`، ...
- الجزء: الخادم
- الخطورة: متوسطة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 571)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/admin/admin-portfolio-review.ts، backend/src/admin/admin-mutation-executor.ts
- السبب الجذري: رفض «على قائمتك» غائب عن الإشراف
- الحل الجذري: قرار صورة المعرض وإخفاء التقييم وحالته وحالة رد المزود ترفض حين يكون المزود حساب المشرف نفسه.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c (الإصلاح d2b49872e): `node --test -r ts-node/register test/admin-own-listing.test.ts` من backend ← rc=0، نجح 2، فشل 0، متجاوز 0 حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على d2b49872e^ مع اختبارات d2b49872e، الأمر `TS_NODE_TRANSPILE_ONLY=true node --test -r ts-node/register test/admin-own-listing.test.ts test/notification-mutation-atomicity.test.ts test/notification-contributor-scope.test.ts test/task-links.test.ts test/financial-integrity.test.ts test/erasure-ports.test.ts test/featured-placement.test.ts test/insights-owner-ports.test.ts ` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط «RA-BE-101: a team member does not decide on his own business's photos» و«every review moderation asks whose listing it is first»؛ الحفظ docs/closure/evidence/RA-BE-101/parent-d2b49872e/. أساس الخطورة (القاعدة E): يتطلب مشرفًا له حساب مزود في الوقت نفسه (حالة نادرة بنص الأرشيف)، وقراراته مسجلة في سجل التدقيق. نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-101/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: مشرف له حساب مزود لا يستطيع قرارًا على ملفه، ويثبته admin-own-listing.test.ts.
- آخر حالة في الأرشيف: تحققتُ من الكود، مفتوحة (يحتاج مشرفًا له حساب مزود) أُصلحت (2026-11-08): قرار صورة المعرض وإخفاء التقييم وحالته وحالة رد المزود ترفض حين يكون المزود حساب المشرف نفسه، كما يُرفض اليوم قرار طلبه وتمييز قائمته. تحقق: `admin-own-listing.test.ts` (كسر الشرط يُفشله)
- درجة الأرشيف: 1

### RA-BE-102: في مهلة حذف صاحب الخطة تبقى إشعارات المشارك تُعدّ ولا تُفتح ولا تُحذف (404)
- الجزء: الخادم
- الخطورة: متوسطة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 572)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/notifications/notifications.service.ts:1389-1424 (enterableMemberships)
- السبب الجذري: القائمة والعدّ بلا فلتر المهلة، والإجراء الواحد به
- الحل الجذري: القائمة والعدّ و«قريتها كلها» تقرأ عضويات الخطط التي يدخلها القارئ (`enterableMemberships`)، وخطة صاحبها في مهلة الحذف تُترك.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c (الإصلاح d2b49872e): `node --test -r ts-node/register test/notification-mutation-atomicity.test.ts` من backend ← rc=0، نجح 11، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/notification-contributor-scope.test.ts` من backend ← rc=0، نجح 8، فشل 0، متجاوز 0 حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على d2b49872e^ مع اختبارات d2b49872e، الأمر `TS_NODE_TRANSPILE_ONLY=true node --test -r ts-node/register test/admin-own-listing.test.ts test/notification-mutation-atomicity.test.ts test/notification-contributor-scope.test.ts test/task-links.test.ts test/financial-integrity.test.ts test/erasure-ports.test.ts test/featured-placement.test.ts test/insights-owner-ports.test.ts ` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط «RA-BE-102: a plan whose owner waits out the account's deletion leaves the member's list and count»؛ الحفظ docs/closure/evidence/RA-BE-102/parent-d2b49872e/. أساس الخطورة (القاعدة E): يمس إشعارات مشارك في خطة صاحبها في مهلة الحذف فقط، بلا فقد بيانات ولا مال. نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-102/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: إشعارات خطة صاحبها في مهلة الحذف تغيب من القائمة والعدّ، ويثبته اختبار notification-mutation-atomicity (RA-BE-102).
- آخر حالة في الأرشيف: تحققتُ من الكود، مفتوحة أُصلحت (2026-11-08): القائمة والعدّ و«قريتها كلها» تقرأ عضويات الخطط التي يدخلها القارئ فقط (`enterableMemberships`: خطة صاحبها في المهلة تُترك)، فتعود الإشعارات وحدها إن تراجع. إشعار «خطتك متوقفة» بلا خطة فيبقى ظاهرًا. تحقق: دخان الرئيسية على قاعدة حقيقية (`dashboard-summary-smoke`): 94 من 94، وبكسر الإصلاح يفشل «كل إشعار في القائمة ينفتح» بالعيب نفسه (يُعرض ويرد 404)
- درجة الأرشيف: 1

### RA-BE-104: حفظ المناسبة الرئيسية بلا نت بعد أن حفظها عضو يرد 409 `EVENT_TYPE_EXISTS` وتُعلَّق، ومخرجها «احذفه» ...
- الجزء: الخادم
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 574)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/wedding-plans/plan-events.service.ts:206-212، mobile/lib/core/network/api_client.dart:1136
- السبب الجذري: لا صف «إنشاء» للمناسبة الرئيسية
- الحل الجذري: المطلوب: حفظ المناسبة الرئيسية بلا نت بعد أن حفظها عضو يصير تعديلًا (أو يُعامَل 409 EVENT_TYPE_EXISTS على أنه موجود) فلا يعلّق الطابور.
- الدليل: تحقق 2026-11-30 على 05b3ca83c: الكود: `isUniqueViolation` ← 409 `EVENT_TYPE_EXISTS` (plan-events.service.ts:206-212)، والجوال يعرف الرمز للرسالة فقط (api_client.dart:1136) ولا يعاملها كنجاح. لم يُعاد إنتاج التعليق على الجوال (لا محاكي في هذه المرحلة).
- إثبات الإغلاق: اختبار جوال: صف إنشاء مناسبة رئيسية تردّ عليه 409 EVENT_TYPE_EXISTS يُسوّى ويخرج من الطابور.
- المرحلة: P-MOB
- معيار القبول: صف حفظ المناسبة الرئيسية الذي يرد 409 EVENT_TYPE_EXISTS لا يبقى معلقًا.
- آخر حالة في الأرشيف: تحققتُ (P13)، مفتوحة
- درجة الأرشيف: 2

### RA-BE-105: فحص تكرار الرقم على الخطة كلها يخبر المساعد هل رقم ما في قائمة صاحب الخطة
- الجزء: الخادم
- الخطورة: منخفضة
- الحالة: ثبت عدم صحتها
- حالة الإنتاج: لا تنطبق
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 575)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/guests/guests.service.ts:1303-1307، backend/prisma/schema/collaboration.prisma:113
- السبب الجذري: الفريد على الخطة كلها
- الحل الجذري: لا شيء يُصلح: لا يوجد ضيف «خاص» في الخطة. جدول الضيوف بلا أي عمود خصوصية (grep private في guests.prisma: لا نتيجة)، والصلاحية الوحيدة للضيوف `canManageGuests` (collaboration.prisma:113 و219) فمن يستطيع إضافة ضيف يقرأ القائمة كلها أصلًا.
- الدليل: تحقق 2026-11-30 على 05b3ca83c: ثبت بالقراءة: فحص التكرار على الخطة كلها لا يكشف لصاحبه شيئًا لا يراه، لأن كل من يدير الضيوف يرى كل الضيوف.
- إثبات الإغلاق: لا إجراء؛ يُحذف من المفتوحات عند المراجعة المستقلة.
- المرحلة: P-REVIEW
- معيار القبول: لا إجراء. يُعاد فتحه إن أُضيفت قائمة ضيوف خاصة بعضو.
- آخر حالة في الأرشيف: تحققتُ (G7)، مفتوحة
- درجة الأرشيف: 2

### RA-BE-106: صفحة الرد على الويب تقول «تأكد من النت» عند 429 (`rsvp.js:261-271`)
- الجزء: الخادم
- الخطورة: منخفضة
- الحالة: أُصلحت ولم يكتمل التحقق
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 576)، evidence/archive-open-ids/result.txt
- الملفات: deploy/public-site/rsvp.js:546-551، deploy/public-site/rsvp-page.test.mjs:276
- السبب الجذري: كل رد غير 404 يُقرأ انقطاعًا
- الحل الجذري: صفحة الرد تعرف 429 (`throw new Error("rate")` ثم «محاولات كثيرة. انتظر دقيقة») ولا تقول «تأكد من النت».
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c: `node --test deploy/public-site/rsvp-page.test.mjs` ← نجح 23، فشل 0 حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). الناقص لإكمال القاعدة A: اختبار rsvp-page.test.mjs نجح على 05b3ca83c (23)، لكنه على 491a05cc1^ لا يسقط فيه اختبار 429 باسمه؛ فلم يثبت أنه يفشل بدون الإصلاح.
- إثبات الإغلاق: زرع عيب في deploy/public-site/rsvp.js يعيد «تأكد من النت» عند 429 وفشل rsvp-page.test.mjs.
- المرحلة: P-REVIEW
- معيار القبول: رد 429 يظهر «محاولات كثيرة»، ويثبته rsvp-page.test.mjs (الحالة [429, …]).
- آخر حالة في الأرشيف: تحققتُ (G10)، مفتوحة
- درجة الأرشيف: 2

### RA-BE-107: معرّفات ربط المال في ردود إنشاء المهام لمن لا يرى المال (P22)؛ مسح التذكيرات يقرأ كل الخطط بلا حد ...
- الجزء: الخادم
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 577)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/notifications/notifications.service.ts:877 (listPlansInStatus بلا حد)
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: المطلوب: مسح التذكيرات يقرأ الخطط على دفعات بحد.
- الدليل: تحقق 2026-11-30 على 05b3ca83c: تأكد الجزء الثالث (P23): الفحص الساعي يقرأ كل الخطط في حالتي PLANNING وARCHIVED بلا حد (`this.plans.listPlansInStatus(tx, [...])`)، والكود نفسه كان في الإنتاج. أما P20 (appRole من الطلب) فلا أثر له في أي DTO (grep في backend/src: لا نتيجة)، وP22 وC2 لم يُفحصا.
- إثبات الإغلاق: اختبار يمسح 10 آلاف خطة على دفعات بحد ثابت، وفحص P22 وC2 بعد ذلك.
- المرحلة: P-ARCH
- معيار القبول: مسح التذكيرات لا يحمّل كل الخطط في ذاكرة واحدة، ويثبته اختبار.
- آخر حالة في الأرشيف: تحققتُ، مفتوحة (درجة 3)
- درجة الأرشيف: 3

### RA-BE-11: مسار البحث `users/lookup` (بخطة ورقم) كان يرد باسم الحساب ومعرّفه لأي رقم، وحارسه «من يدير أعضاء ...
- الجزء: الخادم
- الخطورة: حرجة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 1851)، evidence/archive-open-ids/result.txt
- الملفات: backend/test/privacy-contract.test.ts:75-84
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: حُذف مسار `users/lookup` وخدمته (grep في backend/src: لا `@Get("lookup")` ولا `findApplicationUserByPhone`). جواب بقايا الأرشيف (القاعدة D): `user-lookup.dto.ts` ما زال موجودًا بلا استعمال (backend/src/modules/identity/api/user-dto/user-lookup.dto.ts) لأن إثبات R5 يثبّت بصمته (backend/architecture/r5-identity-relocation.json:167)؛ لا مسار يستعمله.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c (الإصلاح c8ea168f9): `node --test -r ts-node/register test/privacy-contract.test.ts` من backend ← rc=0، نجح 5، فشل 0، متجاوز 0 حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على c8ea168f9^ مع اختبارات c8ea168f9، الأمر `TS_NODE_TRANSPILE_ONLY=true node --test -r ts-node/register test/privacy-contract.test.ts ` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط «no route looks an account up by its phone» (ما زال @Get('lookup') موجودًا)؛ الحفظ docs/closure/evidence/RA-BE-11/parent-c8ea168f9/. نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-11/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: privacy-contract.test.ts ينجح، وفيه فحص يمنع عودة مسار lookup.
- آخر حالة في الأرشيف: ثبت: دخان `sharing-security` بثلاث محاولات (غريب عبر خطته هو، المالك، المدير المفوّض) فشلت الثلاث قبل الإصلاح (الاسم والمعرّف يُردّان). أُصلح: حُذف المسار وخدمته ونوع رده ودالة المستودع (`findApplicationUserByPhone`)؛ ملف `user-lookup.dto.ts` يبقى بلا استعمال لأن إثبات R5 المغلق يشترط وجوده ببصمته. تحقق: الدخان 39/39 بعد الإصلاح، واختبار في `privacy-contract.test.ts` يمنع عودة المسار
- درجة الأرشيف: مانع

### RA-BE-12: ردود الخدمات العامة (`/api/v1/services`، `/api/v1/providers/:id/services`، `/api/v1/services/:id`، ...
- الجزء: الخادم
- الخطورة: متوسطة
- الحالة: أُصلحت ولم يكتمل التحقق
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 1852)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/marketplace/marketplace.presenter.ts:308,418 (NO_PUBLIC_SERVICE_IMAGES)
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: الاستعلامات العامة لا تجلب الصور والعرض العام يرد `images: []` (ad11d7689). جواب بقايا الأرشيف (القاعدة D): الحقل `images` يبقى في الرد فارغًا للتطبيقات التي تقرؤه (D93) بقرار الأرشيف.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c (الإصلاح ad11d7689): `node --test -r ts-node/register test/dashboard-summary-presenter.test.ts` من backend ← rc=0، نجح 22، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/marketplace-presenter.test.ts` من backend ← rc=0، نجح 11، فشل 0، متجاوز 0 حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). الناقص لإكمال القاعدة A: لا اختبار وحدة يغطي منع صور الخدمة العامة (marketplace-presenter.test.ts لا يذكرها)؛ دخان `npm run -s smoke:provider-dashboard` نجح على 05b3ca83c (rc=0) لكن لم يُزرع عيب يُفشله.
- إثبات الإغلاق: `npm run -s smoke:provider-dashboard` ينجح، ويفشل حين يعرض marketplace.presenter.ts الصور.
- المرحلة: P-REVIEW
- معيار القبول: ردود الخدمات العامة بلا روابط صور خدمة، ويثبته marketplace-presenter.test.ts.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة RA-BE-10، 2026-11-07). ثبت: دخان `provider-dashboard` يرفق صورة ثم يقرأ المسارات العامة الأربعة؛ على الكود القديم حملتها الأربعة (4 فشل). أُصلحت `ad11d7689`: الاستعلامات العامة لا تجلب الصور، والعرض العام يرد `images: []` (الحقل باقٍ للتطبيقات التي تقرؤه، D93)؛ لوحة المزود ولوحة الإدارة تريانها كما هي. تحقق: الدخان 117/117، دخان السوق 119/119، والحزمة 1922 نجح و0 فشل
- درجة الأرشيف: 2

### RA-BE-124: حجز معرّف الطلب في الخادم لا يُفك إلا عند 400 و422؛ بعد 403 أو 404 أو 409 أو توقف الخادم أثناء ...
- الجزء: الخادم
- الخطورة: عالية
- الحالة: مكررة
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 1722)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/platform/idempotency/idempotency.interceptor.ts
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: العيب نفسه الذي وصفه RA-BE-143 (حجز معرّف الطلب لا يُفك بعد 403/404/409) وقد صرّح بذلك نصه: «وهو RA-BE-124». يُتابع في RA-BE-143.
- الدليل: قراءة 2026-11-30 على 05b3ca83c: نص RA-BE-143 يقول صراحة «وهو RA-BE-124»؛ العيب واحد (حجز الإعادة بعد 403/404/409). لا حاجة لتشغيل ثانٍ. حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor).
- إثبات الإغلاق: لا إجراء؛ يُحذف من المفتوحات عند المراجعة المستقلة.
- المرحلة: P-REVIEW
- معيار القبول: يُغلق بإغلاق RA-BE-143.
- مكرر من: RA-BE-143
- آخر حالة في الأرشيف: قرأت المعترض وتأكدت من سلوك الإبقاء؛ الأثر على الجوال من المراجعة
- درجة الأرشيف: 1

### RA-BE-125: ما بقي على موعد يُحسب بقاعدتين: كل موعد وحده (التذكيرات، صفحة الموعد، `overdueCount`) والمواعيد ...
- الجزء: الخادم
- الخطورة: منخفضة
- الحالة: ثبت عدم صحتها
- حالة الإنتاج: لا تنطبق
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 1723)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/modules/finance/domain/payment-schedule-policy.ts:32، backend/src/modules/finance/infrastructure/money-picture.ts:313، mobile/lib/features/finance/models/wedding_cost.dart:389
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: لا قاعدتان: الخادم يسقف كل تذكير بما بقي على اتفاقه في كل مكان (`scheduleAmountDue`)، والجوال يجمع تذكيرات الاتفاق الواحد بحد ما بقي (`dueSchedulesTotal`)، فلا يُعدّ الباقي مرتين.
- الدليل: تحقق 2026-11-30 على 05b3ca83c: لا قاعدتان: الخادم يسقف كل تذكير بما بقي على اتفاقه في كل مكان (`scheduleAmountDue`)، والجوال يجمع تذكيرات الاتفاق الواحد بحد ما بقي (`dueSchedulesTotal`)، فلا يُعدّ الباقي مرتين. `node --test -r ts-node/register test/payment-schedule-due.test.ts` من backend ← rc=0، نجح 4، فشل 0، متجاوز 0
- إثبات الإغلاق: لا إجراء؛ يُحذف من المفتوحات عند المراجعة المستقلة.
- المرحلة: P-REVIEW
- معيار القبول: لا إجراء. payment-schedule-due.test.ts ينجح (تذكير لا يطلب أكثر مما يتبقى).
- آخر حالة في الأرشيف: فُحص: قاعدة واحدة لا قاعدتان (2026-11-13). الخادم يسقف كل موعد وحده (`scheduleAmountDue`) في كل مكان، والجوال يسقف المجموع بما بقي (`dueSchedulesTotal`) فلا يُعدّ الباقي مرتين؛ «الدفعات» تعرض الموعد التالي وحده، فيظهر 200 عليه. ما بدا تناقضًا هو التصميم المكتوب (المواعيد تذكيرات لا حجوزات، G32). نقل الباقي لأقدم موعد قاعدة مختلفة تغيّر دفع موعد بعينه، فلم أغيّرها؛ وصف الاتفاق صار يطابق التذكير (RA-MO-170)
- درجة الأرشيف: 1

### RA-BE-129: الخروج من التطبيق يحتاج رمز دخول صالحًا؛ إن انتهى يبقى رمز التجديد حيًّا في الخادم 30 يومًا
- الجزء: الخادم
- الخطورة: متوسطة
- الحالة: أُصلحت ولم يكتمل التحقق
- حالة الإنتاج: لم يُتحقق منها
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 1746)، evidence/archive-open-ids/result.txt
- الملفات: mobile/lib (مسار الخروج)، mobile/test/features/auth/logout_expired_token_test.dart
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: الخروج بعد انتهاء رمز الدخول يستبدله بزوج جديد في الذاكرة فقط قبل مسح الجلسة، فيصل الخادم إلغاء الجلسة وتسجيل الجهاز.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c: `flutter test test/features/auth/logout_expired_token_test.dart` من mobile ← All tests passed (rc=0) سبب حالة الإنتاج: إصلاح في تطبيق الجوال: لا يصير «في الإنتاج» إلا بإصدار APK، ولا يُثبته الخادم. الناقص لإكمال القاعدة A: اختبار الجوال logout_expired_token_test نجح على 05b3ca83c، ولم يُجرَّب بدون الإصلاح (لم يُجهَّز flutter في worktree المعزولة)؛ حالة الإنتاج للجوال: لا سجل للحفظ الذي بُنيت منه نسخة التطبيق الموزعة؛ يُسأل رشاد.
- إثبات الإغلاق: زرع العيب في مسار الخروج بالجوال وفشل الاختبار.
- المرحلة: P-REVIEW
- معيار القبول: اختبار الخروج برمز منتهٍ ينجح.
- آخر حالة في الأرشيف: أُصلحت في الجوال بلا تغيير في واجهة الخادم: رمز الدخول يعيش 15 دقيقة، فالخروج بعدها كان يُرفض، ومعه إلغاء تسجيل الجهاز للتنبيهات (فيبقى الجوال يستلم تنبيهات الحساب). الآن حين يكون الرمز منتهيًا يُستبدل قبل مسح الجلسة بزوج جديد في الذاكرة فقط (مهلة 1.5 ثانية داخل مهلة الالتقاط)، والطلبان يحملانه؛ بلا نت أو برفض يبقى الزوج القديم والخروج على الجوال يكمل. الدليل: `logout_expired_token_test.dart` (الكود القديم يرسل الخروج مباشرة بالرمز المنتهي ولا يستبدله)
- درجة الأرشيف: 3

### RA-BE-138: حجز رفضه المزود يبقى اتفاقًا في المال: قبول العرض ينشئ البند قبل تأكيد المزود ...
- الجزء: الخادم
- الخطورة: حرجة
- الحالة: أُصلحت ولم يكتمل التحقق
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 769)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/marketplace/bookings.service.ts، backend/src/modules/finance/infrastructure/finance-port.service.ts، ترحيل cost_booking_fell_through
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: البند يبقى في «اتفقت على» ويُعلَّم `bookingFellThroughAt` ولا يُحذف آليًا، والعميل يُنبَّه ويرى «احذف البند؟» (Q-34 ب). ملاحظة: عبارة «(أ) لاحقًا لم يُنفَّذ» تصف خيارًا لم يُعتمد في Q-34 لا عيبًا باقيًا. جواب بقايا الأرشيف (القاعدة D): «(أ) لاحقًا لم يُنفَّذ»: خيار لم يُعتمد في Q-34 (اعتُمد ب).
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c (الإصلاح ترحيل 20261125040000_cost_booking_fell_through): `node --test -r ts-node/register test/bookings-service.test.ts` من backend ← rc=0، نجح 22، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/b5-review-money.test.ts` من backend ← rc=0، نجح 12، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/finance-port.test.ts` من backend ← rc=0، نجح 6، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/b4-notifications.test.ts` من backend ← rc=0، نجح 9، فشل 0، متجاوز 0؛ `flutter test test/features/finance/money_booking_fell_through_test.dart` من mobile ← All tests passed (rc=0) حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على f59560931^ مع اختبارات f59560931، الأمر `TS_NODE_TRANSPILE_ONLY=true node --test -r ts-node/register test/bookings-service.test.ts test/b5-review-money.test.ts test/finance-port.test.ts test/b4-notifications.test.ts ` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط «RA-BE-138: an item whose booking fell through stays agreed and is named for attention» و«a provider's decline keeps the item, marks it…»؛ الحفظ docs/closure/evidence/RA-BE-138/parent-f59560931/. اختبار الجوال money_booking_fell_through_test جزء الجوال ولم يُجرَّب بدون إصلاحه. الناقص لإكمال القاعدة A: معيار القبول يشترط اختبار الجوال money_booking_fell_through_test، وهو لم يُجرَّب بدون الإصلاح (لا flutter pub get في worktree المعزولة)؛ الجزء الخادمي فقط فشل بدون الإصلاح.
- إثبات الإغلاق: زرع عيب في مسار الجوال («احذف البند؟») وفشل money_booking_fell_through_test، أو تشغيله على أبي f59560931 بعد إعداد flutter.
- المرحلة: P-REVIEW
- معيار القبول: اعتذار المزود أو إلغاؤه يعلّم الاتفاق ولا يحذفه، ويثبته الاختبار الخادمي واختبار الجوال.
- آخر حالة في الأرشيف: أُصلح (`backend/test/bookings-service.test.ts`، `backend/test/b5-review-money.test.ts`، `backend/test/finance-port.test.ts`، `backend/test/b4-notifications.test.ts`، `mobile/test/features/finance/money_booking_fell_through_test.dart`): Q-34 (ب) الآن، البند يبقى في «اتفقت على» ولا يُحذف آليًا؛ اعتذار المزود أو إلغاؤه يعلّم الاتفاق (`WeddingCost.bookingFellThroughAt`، هجرة `20261125040000_cost_booking_fell_through`) وتنبيه العميل يقول «وبنده باقي في «اتفقت على»، احذفه…»، و«يحتاج انتباهك» يسمّيه ...
- درجة الأرشيف: حرجة

### RA-BE-139: خصوصية: عضو بصلاحية المزودين يرى كل محادثات الخطة مع المزودين لا محادثاته فقط ...
- الجزء: الخادم
- الخطورة: حرجة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 770)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/conversations/conversations.service.ts، ترحيل helper_provider_threads
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: العضو الذي يدير المزودين وليس شريكًا يرى محادثات طلباته فقط، وكل جهة طالبة خيطها، والمالك والشريك يقرآن الكل.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c (الإصلاح ترحيل 20261125180000_helper_provider_threads): `node --test -r ts-node/register test/stored-permission-boundary.test.ts` من backend ← rc=0، نجح 5، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/conversation-helper-threads.test.ts` من backend ← rc=0، نجح 12، فشل 0، متجاوز 0 حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على ddd123a3c^ مع اختبارات ddd123a3c، الأمر `TS_NODE_TRANSPILE_ONLY=true node --test -r ts-node/register test/stored-permission-boundary.test.ts ` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط «RA-BE-139: a helper reads and hears only the conversations of his own requests» و«the inbox lists a helper's own-request conversations, not the plan's»؛ الحفظ docs/closure/evidence/RA-BE-139/parent-ddd123a3c/. يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على 6ec482c7f^ مع اختبارات 6ec482c7f، الأمر `TS_NODE_TRANSPILE_ONLY=true node --test -r ts-node/register test/conversation-helper-threads.test.ts ` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط «the owner's side asks into the plan's one shared thread…» و«a helper asks into his own thread…»؛ الحفظ docs/closure/evidence/RA-BE-139/parent-6ec482c7f/. نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-139/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: مساعد لا يرى خيط المالك ولا خيط مساعد آخر، ويثبته الاختباران.
- آخر حالة في الأرشيف: أُصلح (`backend/test/stored-permission-boundary.test.ts`، `backend/test/conversation-helper-threads.test.ts`): Q-33 (أ)، العضو الذي يدير المزودين وليس شريكًا يقرأ ويُنبَّه بمحادثات طلباته فقط (القائمة والفتح والغرفة الحية ورسائل المزود)، والمالك والشريك يقرآن الكل. وصارت محادثة الخطة مع المزود خيطًا لكل جهة طالبة (2026-11-25): المالك والشريكان خيط واحد، وكل مساعد يطلب المزود نفسه له خيطه (`Conversation.helperThread` و`helperUserId`، الهجرة `20261125180000_helper_provider_threads`)، فلا يرى ...
- درجة الأرشيف: حرجة

### RA-BE-140: ميزانية رموز الدخول 150 يوميًا للتطبيق كله (`compose.yml:170`، `runtime-environment.ts:23`) تُستنزف ...
- الجزء: الخادم
- الخطورة: متوسطة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 771)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/modules/identity/internal/auth/otp-dispatch-quota.service.ts
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: حصة الجوال (10/ساعة و20/يوم بمعرّفه العشوائي) وحصة الرقم موجودتان وثابتتان باختبار. الباقي المقبول: 3 شبكات بـ50 رمزًا يوميًا لكل منها تستهلك الـ150 كلها.
- الدليل: تحقق 2026-11-30 على 05b3ca83c: أُعيد التشغيل: `node --test -r ts-node/register test/client-device.test.ts` من backend ← rc=0، نجح 2، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/otp-dispatch-quota.test.ts` من backend ← rc=0، نجح 21، فشل 0، متجاوز 0. حصة الجوال (10/ساعة و20/يوم بمعرّفه العشوائي) وحصة الرقم موجودتان وثابتتان باختبار. الباقي المقبول: 3 شبكات بـ50 رمزًا يوميًا لكل منها تستهلك الـ150 كلها. حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). أساس الخطورة (القاعدة E): حصة الجوال والرقم تحدّ الاستنزاف بجهاز وعنوان؛ الباقي ثلاث شبكات بـ50 رمزًا لكل منها وقبله D92 عن علم.
- إثبات الإغلاق: اختبار يفشل على الكود الحالي ويمر بعد الإصلاح، ويُسجَّل أمره ونتيجته وحفظه.
- المرحلة: P-DEC
- معيار القبول: قرار مكتوب بإبقاء 150 أو رفعها، وإن رُفع فاختبار للسقف الجديد.
- القرار: D92 يقبل هذا الثمن عن علم (رقم واتساب يُحمى من الحظر). يُعاد النظر فيه إن أراد صاحب المشروع سقفًا أعلى أو بوابة إضافية.
- آخر حالة في الأرشيف: أُصلح حصة الرقم وحصة الجوال (`backend/test/otp-dispatch-quota.test.ts`، `backend/test/client-device.test.ts`، `mobile/test/core/network/client_device_id_test.dart`): للجوال حصته بمعرّفه العشوائي (`X-Aarast-Device`، مفتاح عدّ لا ثقة: 10 في الساعة و20 في اليوم عبر كل الأرقام والعناوين) بجنب حصة الرقم وسقفه؛ وسقف التطبيق كله يبقى 150 بـD92 (حماية رقم واتساب من الحظر) ويُضبط بـ`OTP_GLOBAL_DAILY_LIMIT`. سيناريو الاستنزاف صار محدودًا لكل جوال ولكل عنوان (حد العنوان عبر كل المعرّفات يبقى 10 في 10 ...
- درجة الأرشيف: عالية

### RA-BE-143: سجلات التكرار المعلقة تصير 503 دائمًا: الحجز يُحرّر على 400/422 فقط ...
- الجزء: الخادم
- الخطورة: عالية
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 774)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/platform/idempotency/idempotency.interceptor.ts، backend/src/platform/database/prisma.service.ts، deploy/monitoring
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: رفض تحت 500 وإلغاء التسلسل يحرران الحجز، و5xx بعد إثبات معاملة يبقى للمصالحة، ولا يُحفظ للإعادة غير 2xx، ومقياس الحجوزات المعلقة وتنبيهه.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c: `node --test -r ts-node/register test/idempotency-interceptor.test.ts` من backend ← rc=0، نجح 39، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/scheduler-lock.test.ts` من backend ← rc=0، نجح 4، فشل 0، متجاوز 0؛ `node --test deploy/monitoring/monitoring-config.test.mjs` ← نجح 5، فشل 0؛ `flutter test test/features/chat/chat_provider_reliability_test.dart` من mobile ← All tests passed (rc=0) حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على e524ebd48^ مع اختبارات e524ebd48، الأمر `TS_NODE_TRANSPILE_ONLY=true node --test -r ts-node/register test/idempotency-interceptor.test.ts ` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط «RA-BE-143: a 4xx raised inside the transaction releases the reservation» (503 «still in progress» وهو العيب نفسه) وخمسة اختبارات أخرى؛ الحفظ docs/closure/evidence/RA-BE-143/parent-e524ebd48/. نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-143/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: الإعادة بمعرّف طلب رُفض بـ409/403/404 تُنفَّذ من جديد، ويثبته idempotency-interceptor.test.ts (39 اختبارًا).
- آخر حالة في الأرشيف: أُصلح (`backend/test/idempotency-interceptor.test.ts`): الرفض تحت 500 (409 `BUDGET_CHANGED_ELSEWHERE` و403 و404 و429 من داخل المعاملة) وإلغاء التسلسل أو الجمود يحررون الحجز، فالإعادة بالمعرف نفسه تُنفَّذ من جديد؛ و5xx أو خطأ مجهول أو P2028 يحرره فقط إن لم تُثبَّت أي معاملة في الطلب (علامة لكل طلب تضعها `runRetryableTransaction` و`PrismaService.$transaction` بعد الإثبات)، وإلا يبقى للمصالحة: `createCost` يُثبت ثم يفشل في عرض البند، والإعادة لا تنشئ بندًا ثانيًا. لا يُحفظ للإعادة إلا رد 2xx. ...
- درجة الأرشيف: عالية

### RA-BE-145: استنزاف الذاكرة والمعالج على t3.small: sharp حتى 25 ميغابكسل داخل الخادم بلا حد تزامن ...
- الجزء: الخادم
- الخطورة: منخفضة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 776)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/modules/identity/internal/auth/password-hash.ts:1-27 (bcryptjs)، backend/src/media/media-image-sanitizer.ts
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: sharp محدود 12 ميغابكسل ومهمة واحدة (مثبت باختبار). الباقي: `bcryptjs` (جافاسكربت خالص) ما زال يحسب كلمات المرور والرموز (password-hash.ts:1، :18، :22) على الخادم نفسه.
- الدليل: تحقق 2026-11-30 على 05b3ca83c: أُعيد التشغيل: `node --test -r ts-node/register test/media-image-variants.test.ts` من backend ← rc=0، نجح 10، فشل 0، متجاوز 0. sharp محدود 12 ميغابكسل ومهمة واحدة (مثبت باختبار). الباقي: `bcryptjs` (جافاسكربت خالص) ما زال يحسب كلمات المرور والرموز (password-hash.ts:1، :18، :22) على الخادم نفسه. الباقي قائم: password-hash.ts لم يتغير في النافذة.
- إثبات الإغلاق: اختبار يفشل على الكود الحالي ويمر بعد الإصلاح، ويُسجَّل أمره ونتيجته وحفظه.
- المرحلة: P-OPS
- معيار القبول: قياس زمن حلقة الأحداث تحت 20 تسجيل دخول متزامنًا، وقرار بنقل التجزئة لخيط عامل أو مكتبة أصلية إن تجاوز العتبة.
- آخر حالة في الأرشيف: أُصلح جزئيًا (`backend/test/media-image-variants.test.ts`): sharp حده 12 ميغابكسل ومهمة واحدة في وقتها؛ يبقى bcryptjs على حلقة الأحداث
- درجة الأرشيف: متوسطة

### RA-BE-147: النسخ الاحتياطي يومي بلا WAL ولا استرجاع لنقطة زمنية، في منطقة وحساب واحد، ودور الخادم يقدر يكتب ...
- الجزء: الخادم
- الخطورة: متوسطة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: لم يُتحقق منها
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 778)، evidence/archive-open-ids/result.txt
- الملفات: deploy/aws/backup-contract.test.mjs، deploy/aws/host/wal-sync.sh، deploy/aws/host/base-backup.sh، deploy/aws/host/pitr-restore.sh
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: أرشفة WAL ونسخة أساس أسبوعية واسترجاع نقطة زمنية بسكربتات مجرّبة بأوامر مزيفة. الباقي: نسخة في منطقة وحساب آخرين، ومنع الكتابة فوق `backups/*` (Object Lock)، وتجربة الاسترجاع على الخادم.
- الدليل: تحقق 2026-11-30 على 05b3ca83c: أُعيد التشغيل: `node --test deploy/aws/backup-contract.test.mjs` ← نجح 5، فشل 0. أرشفة WAL ونسخة أساس أسبوعية واسترجاع نقطة زمنية بسكربتات مجرّبة بأوامر مزيفة. الباقي: نسخة في منطقة وحساب آخرين، ومنع الكتابة فوق `backups/*` (Object Lock)، وتجربة الاسترجاع على الخادم. سبب حالة الإنتاج: لا قراءة للخادم هنا: لا يُعرف إن كانت أرشفة WAL مفعلة في الإنتاج.
- إثبات الإغلاق: اختبار يفشل على الكود الحالي ويمر بعد الإصلاح، ويُسجَّل أمره ونتيجته وحفظه.
- المرحلة: P-OPS
- معيار القبول: استرجاع إلى لحظة معيّنة على بيئة منفصلة ينجح بوقت موثق، ونسخة في حساب ثانٍ تُقرأ.
- المتطلب الخارجي: قرار صاحب المشروع بحساب ومنطقة ثانيين، وتجربة استرجاع على الخادم لا تُجرى بلا إذنه (لا كتابة على الخادم في Phase 0).
- آخر حالة في الأرشيف: أُصلح جزئيًا (`deploy/aws/backup-contract.test.mjs`): Postgres يؤرشف WAL (`archive_mode=on`، `archive_timeout=300`)، و`wal-sync.sh` يرسله كل 5 دقائق إلى `backups/wal/`، و`base-backup.sh` نسخة أساس أسبوعية، و`pitr-restore.sh` يسترجع إلى ثانية معيّنة في نسخة مؤقتة معزولة لا تمس الحية. جُرّب بلا Docker (سكربتات مع `aws` و`docker` مزيفين) ولم يُجرَّب على الخادم. المتبقي: نسخة في منطقة وحساب آخرين (قرار صاحب المشروع)، ومنع الكتابة فوق `backups/*` (الحماية الآن إصدارات الحاوية بلا Object Lock)، ...
- درجة الأرشيف: متوسطة

### RA-BE-149: `/ready` عام ويعمل فحوصًا حقيقية ويكشف سعة الرموز؛ كلمة سر التطبيق 6 أحرف بتكلفة 10؛ Sentry بلا ...
- الجزء: الخادم
- الخطورة: منخفضة
- الحالة: أُصلحت ولم يكتمل التحقق
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 780)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/platform/health/health.controller.ts، backend/src/shared-kernel/text/new-password.ts، backend/src/platform/observability/sentry-scrub.ts، backend/src/shared-kernel/money/currency.ts
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: حد `/ready`، كلمة مرور 8 أحرف، تكلفة التجزئة، منظف Sentry، فصل مفاتيح التوقيع عن JWT_SECRET، قائمة عملات واحدة (YER/SAR/USD). جواب بقايا الأرشيف (القاعدة D): «بلا قيد في القاعدة» (WeddingPlan.currency): زال، القيد WeddingPlan_currency_supported في ترحيل 20261125200000_supported_currencies.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c: `node --test -r ts-node/register test/health-readiness.test.ts` من backend ← rc=0، نجح 24، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/auth-password-policy.test.ts` من backend ← rc=0، نجح 7، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/auth-app-password-phone-proof.test.ts` من backend ← rc=0، نجح 14، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/password-hash-cost.test.ts` من backend ← rc=0، نجح 7، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/supported-currency.test.ts` من backend ← rc=0، نجح 4، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/sentry-scrub.test.ts` من backend ← rc=0، نجح 5، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/jwt-signing-keys.test.ts` من backend ← rc=0، نجح 6، فشل 0، متجاوز 0؛ `npx vitest run src/features/audit/AuditLogsPage.test.tsx src/features/auth/LoginPage.test.tsx src/features/dashboard/DashboardPage.test.tsx src/features/dashboard/ReportsPage.test.tsx src/features/moderation/ModerationPages.test.tsx src/features/providers/ProfileChangesPage.test.tsx src/features/users/UserDetailsPage.test.tsx src/layout/useQueueCounts.test.ts` من admin-web (الأمر كما شُغّل فعلًا؛ 8 ملفات نجحت و65 اختبارًا و0 فشل)؛ `node --test deploy/aws/uptime-probe.test.mjs` ← نجح 6، فشل 0. لم تُشغَّل هنا اختبارات الجوال `set_password_sheet_test.dart` و`reset_password_flow_test.dart` (جزء الجوال من البند). حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). الناقص لإكمال القاعدة A: تحقق جزئي: حد /ready فشل بدون إصلاحه (84f8aff3b)، وقائمة العملات بعيب مزروع (انظر RA-BE-52)؛ أما كلمة المرور 8 أحرف وتكلفة التجزئة وSentry وفصل مفاتيح JWT فاختباراتها جديدة وتسقط على أبيها بخطأ تحميل فلا تُحتسب ولم تُزرع لها عيوب؛ واختبارا الجوال لم يُشغَّلا.
- إثبات الإغلاق: زرع عيب لكل جزء (طول كلمة المرور، PASSWORD_HASH_COST، منظف Sentry، اشتقاق مفاتيح JWT) وفشل اختباراته، وتشغيل set_password_sheet_test وreset_password_flow_test.
- المرحلة: P-REVIEW
- معيار القبول: الاختبارات المسمّاة تنجح، وجرى فحص اختبارات الجوال المذكورة (set_password_sheet, reset_password_flow) عند أول تشغيل للجوال.
- آخر حالة في الأرشيف: أُصلح (`backend/test/health-readiness.test.ts`، `deploy/aws/uptime-probe.test.mjs`، `backend/test/auth-password-policy.test.ts`، `backend/test/auth-app-password-phone-proof.test.ts`، `backend/test/password-hash-cost.test.ts`، `backend/test/supported-currency.test.ts`، `mobile/test/features/settings/set_password_sheet_test.dart`، `mobile/test/features/auth/reset_password_flow_test.dart`، `admin-web/src/features/auth/LoginPage.test.tsx`، `backend/test/sentry-scrub.test.ts`، ...
- درجة الأرشيف: منخفضة

### RA-BE-152: تعديلات المزود بعد الاعتماد تنزل حيّة بلا مراجعة (الاسم، الشعار، الغلاف، المدينة، الهاتف — ...
- الجزء: الخادم
- الخطورة: متوسطة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 783)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/provider-dashboard/provider-dashboard.service.ts، backend/src/admin/admin-profile-change-review.ts، ترحيل provider_profile_changes
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: تعديلات الاسم والشعار والغلاف والمدينة والفئة بعد الاعتماد صارت طلب تعديل يوافق عليه المشرف وقفل الفئة 409. الباقي: الهاتف لم يدخل الطابور، و«موثّق» يبقى بعد تعديل يُوافَق عليه.
- الدليل: تحقق 2026-11-30 على 05b3ca83c: أُعيد التشغيل: `node --test -r ts-node/register test/provider-profile-change.test.ts` من backend ← rc=0، نجح 11، فشل 0، متجاوز 0؛ `npx vitest run src/features/audit/AuditLogsPage.test.tsx src/features/auth/LoginPage.test.tsx src/features/dashboard/DashboardPage.test.tsx src/features/dashboard/ReportsPage.test.tsx src/features/moderation/ModerationPages.test.tsx src/features/providers/ProfileChangesPage.test.tsx src/features/users/UserDetailsPage.test.tsx src/layout/useQueueCounts.test.ts` من admin-web (الأمر كما شُغّل فعلًا؛ 8 ملفات نجحت و65 اختبارًا و0 فشل). تعديلات الاسم والشعار والغلاف والمدينة والفئة بعد الاعتماد صارت طلب تعديل يوافق عليه المشرف وقفل الفئة 409. الباقي: الهاتف لم يدخل الطابور، و«موثّق» يبقى بعد تعديل يُوافَق عليه. الباقي قائم (الهاتف خارج الطابور) بنص الأرشيف، ولم يتغير شيء في النافذة يعالجه. حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor).
- إثبات الإغلاق: اختبار يفشل على الكود الحالي ويمر بعد الإصلاح، ويُسجَّل أمره ونتيجته وحفظه.
- المرحلة: P-UX
- معيار القبول: تعديل هاتف المزود بعد الاعتماد يدخل المراجعة، وقرار «موثّق» بعد التعديل مكتوب ومثبت باختبار.
- آخر حالة في الأرشيف: COVER`)، ومنفذ الوسائط `promoteTargetMedia` يضعها مكان القديمة عند الموافقة ويحذف القديمة، والرفض والسحب يحذفانها. «تعديلات الملفات» في الإدارة (`GET /admin/provider-profile-changes`، `PATCH /admin/provider-profile-changes/:id/decision`) خلف `PROVIDERS_READ`/`PROVIDERS_WRITE` وسجل التدقيق بالسبب وقبل/بعد، والمزود يوصله القرار (`PROVIDER_PROFILE_CHANGE_REVIEWED`). وفي «ملفي» سطر «قيد المراجعة» بما ينتظر و«اسحب التعديل» (`DELETE /api/v1/provider/me/profile/pending-change`)، وفي التعديل كل حقل ...
- درجة الأرشيف: متوسطة

### RA-BE-155: الطلب يصل ناقصًا: مشاركة الميزانية والهاتف افتراضيًا لا، والفترة «ما حددت»
- الجزء: الخادم
- الخطورة: منخفضة
- الحالة: أُصلحت ولم يكتمل التحقق
- حالة الإنتاج: لم يُتحقق منها
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 786)، evidence/archive-open-ids/result.txt
- الملفات: mobile/lib/features/marketplace (نافذة الطلب)، mobile/test/features/marketplace/quote_request_screen_test.dart
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: نافذة الطلب تشارك بند العميل ورقمه افتراضيًا مع مفتاحين لإطفائهما، والمسودة القديمة تأخذ الافتراضي.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c (الإصلاح 823305589): `flutter test test/features/marketplace/quote_request_screen_test.dart` من mobile ← All tests passed (rc=0) سبب حالة الإنتاج: إصلاح في الجوال: لا يصير «في الإنتاج» إلا بإصدار APK. الناقص لإكمال القاعدة A: اختبار quote_request_screen_test نجح، ولم يُجرَّب بدون الإصلاح؛ الإنتاج للجوال: لا سجل للحفظ الذي بُنيت منه نسخة التطبيق الموزعة؛ يُسأل رشاد.
- إثبات الإغلاق: زرع افتراضي «لا» لمشاركة الميزانية والهاتف وفشل الاختبار.
- المرحلة: P-REVIEW
- معيار القبول: quote_request_screen_test ينجح (مشاركة افتراضية ومفتاحان).
- آخر حالة في الأرشيف: أُصلح (`mobile/test/features/marketplace/quote_request_screen_test.dart`): الحكم (D124، لا سؤال): نافذة الطلب تشارك بند العميل ورقمه افتراضيًا ومعهما مفتاحان لإطفائهما، والمسودة القديمة بلا المفتاحين تأخذ الافتراضي؛ الخادم يبقى على «لا» حين لا يرسل الجوال القيمة. الفترة تبقى اختيارية
- درجة الأرشيف: متوسطة

### RA-BE-163: لا قاعدة تمنع فتوى شرعية أو قانونية (المهر) أو نصيحة اقتراض عامة (`prompt.ts:131`)؛ لا فحص للأرقام ...
- الجزء: الخادم
- الخطورة: منخفضة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 639)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/dashboard/assistant/assistant.prompt.ts، backend/src/dashboard/assistant/assistant.service.ts
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: قواعد منع الفتوى والرأي القانوني ونصيحة الاقتراض، و«أقساط» ممنوعة، وردّ `max_tokens` المقطوع يُعلَّم `truncated` (مثبتة باختبارات). الباقي بنص الأرشيف: فحص الأرقام المكتوبة في الجواب لم يُنفَّذ.
- الدليل: تحقق 2026-11-30 على 05b3ca83c: أُعيد التشغيل: `node --test -r ts-node/register test/assistant.test.ts` من backend ← rc=0، نجح 34، فشل 0، متجاوز 0. قواعد منع الفتوى والرأي القانوني ونصيحة الاقتراض، و«أقساط» ممنوعة، وردّ `max_tokens` المقطوع يُعلَّم `truncated` (مثبتة باختبارات). الباقي بنص الأرشيف: فحص الأرقام المكتوبة في الجواب لم يُنفَّذ. الباقي قائم: لم أجد أثرًا لفحص الأرقام في assistant.service.ts (grep عن digit/أرقام: لا نتيجة). حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor).
- إثبات الإغلاق: اختبار يفشل على الكود الحالي ويمر بعد الإصلاح، ويُسجَّل أمره ونتيجته وحفظه.
- المرحلة: P-UX
- معيار القبول: جواب المساعد الذي يحمل رقم مال لا يطابق بيانات الخطة يُرفض أو يُعلَّم، ويثبته اختبار، أو قرار مكتوب بإسقاط الفحص.
- آخر حالة في الأرشيف: أُصلح (`backend/test/assistant.test.ts`، `mobile/test/features/wedding_plans/plan_assistant_test.dart`): قواعد تمنع الفتوى (يُحال لشيخ) والرأي القانوني (لمحامي) ونصيحة الاقتراض كلها، و«تقسيط» شيلت من الموجّه و«أقساط» ممنوعة فيه؛ الرد المقطوع عند `max_tokens` يرجع `truncated` والجوال يقول «الجواب طويل، اسأل بشكل أضيق». فحص الأرقام المكتوبة في الجواب لم يُنفذ (خارج التكليف)
- درجة الأرشيف: متوسطة

### RA-BE-165: سقف التكلفة 30 دولارًا شهريًا للخدمة كلها على Opus (`assistant-config.ts:19`)؛ عند السقف 503 للجميع ...
- الجزء: الخادم
- الخطورة: متوسطة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 641)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/dashboard/assistant/assistant-config.ts، backend/src/dashboard/assistant/assistant.service.ts
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: سقف شهري لكل حساب، وفحص الميزانية والحجز خطوة واحدة تحت قفل استشاري، والمهلة تُبقي الكلفة المحجوزة، والعميل بلا إعادة محاولة داخلية.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c: `node --test -r ts-node/register test/assistant.test.ts` من backend ← rc=0، نجح 34، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/assistant-model-client.test.ts` من backend ← rc=0، نجح 5، فشل 0، متجاوز 0. دخان `assistant-report-smoke` (20 سؤالًا متزامنًا على قاعدة حقيقية) لم يُشغَّل هنا. حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على ed0a8a23b^ مع اختبارات ed0a8a23b، الأمر `TS_NODE_TRANSPILE_ONLY=true node --test -r ts-node/register test/assistant-model-client.test.ts test/assistant.test.ts ` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط «RA-BE-165: a call that may have been billed keeps its reserved cost…» و«each account has its own monthly cap…» و«a timeout is one attempt…»؛ الحفظ docs/closure/evidence/RA-BE-165/parent-ed0a8a23b/. يفشل بدون الإصلاح (الطريق أ): عيب مزروع في worktree معزولة على 05b3ca83c (حُذف القفل الاستشاري من reserveQuestion: دخان assistant-report ← 7 !== 5 من عشرين سؤالًا متزامنًا) ثم رجع الاختبار ينجح بعد التراجع عنه؛ الأوامر والنتائج والرقعة في docs/closure/evidence/RA-BE-165/planted-no-advisory-lock/ (change.patch وcommand.txt وbase.txt وresult.txt). نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-165/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: assistant.test.ts وassistant-model-client.test.ts ينجحان (سقف الحساب والحجز والمهلة).
- آخر حالة في الأرشيف: أُصلح (`backend/test/assistant.test.ts`، `mobile/test/features/wedding_plans/plan_assistant_test.dart`، `backend/scripts/smoke/assistant-report-smoke.ts`): سقف شهري لكل حساب `AARAST_ASSISTANT_USER_MONTHLY_USD` (الافتراضي 1) برسالة «خلصت أسئلتك هذا الشهر، ترجع أول الشهر» والبقية تسأل، والسقف العام باقٍ؛ الفحص والحجز خطوة واحدة تحت قفل استشاري بأقصى كلفة للنداء، والجواب يسوّيها بكلفتها، والمهلة أو انقطاع الاتصال بعد الإرسال يبقي الكلفة المحجوزة؛ والعميل بلا إعادة محاولة داخلية (`maxRetries: 0`) ...
- درجة الأرشيف: متوسطة

### RA-BE-169: الحظر ضعيف: أي مدير من جهة العميل يرفع حظر عضو آخر (`conversations.repository.ts:122-130`)، والحظر ...
- الجزء: الخادم
- الخطورة: متوسطة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 647)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/conversations/conversation-policy.ts:130-140، backend/src/provider-dashboard/provider-dashboard.service.ts:1880-1895
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: حظر جهة العميل لصاحبه (403 `CONVERSATION_BLOCKED_BY_OTHER`) والعرض والتعديل على محادثة محظورة 409 `CONVERSATION_BLOCKED`، والسحب يبقى ممكنًا. ملاحظة: عبارة «السحب يبقى ممكنًا» قرار مقصود (يحرر العميل) لا عيب باقٍ. بقيت ثغرة طلب العرض الجديد من محظور وهي في RA-BE-66.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c: `node --test -r ts-node/register test/provider-chat-logic.test.ts` من backend ← rc=0، نجح 11، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/quote-provider-notifications.test.ts` من backend ← rc=0، نجح 17، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/conversation-lifecycle-locks.test.ts` من backend ← rc=0، نجح 3، فشل 0، متجاوز 0؛ `flutter test test/features/chat/chat_provider_reliability_test.dart` من mobile ← All tests passed (rc=0) حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق أ): عيب مزروع في worktree معزولة على 05b3ca83c (شرط 403 CONVERSATION_BLOCKED_BY_OTHER معطَّل فسقط «RA-BE-169: only the one who blocked lifts the block») ثم رجع الاختبار ينجح بعد التراجع عنه؛ الأوامر والنتائج والرقعة في docs/closure/evidence/RA-BE-169/planted-customer-block-lifted-by-anyone/ (change.patch وcommand.txt وbase.txt وresult.txt). (اختبار 43a4c6fd7 على أبيه يسقط بـTypeError لأن الدالة جديدة فلا يُحتسب). نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-169/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: الاختبارات الثلاثة تنجح.
- آخر حالة في الأرشيف: أُصلح (`backend/test/provider-chat-logic.test.ts`، `backend/test/quote-provider-notifications.test.ts`، `backend/test/conversation-lifecycle-locks.test.ts`، `mobile/test/features/chat/chat_provider_reliability_test.dart`): حظر جهة العميل لصاحبه، لا يرفعه غيره (403 `CONVERSATION_BLOCKED_BY_OTHER`) ولا يأخذه بحظر ثانٍ، والجوال يعرض جواب الخادم؛ المحادثة المحظورة من أي جهة ترفض عرضًا جديدًا وتعديله (409 `CONVERSATION_BLOCKED`) فلا تنبيه. السحب يبقى ممكنًا مع تنبيهه بحكم المهمة (يحرر العميل من ...
- درجة الأرشيف: متوسطة

### RA-BE-170: المحادثات لا تُغلق أبدًا: لا كود يكتب `Conversation.closedAt`، فبعد الرفض أو الإلغاء أو الانتهاء ...
- الجزء: الخادم
- الخطورة: منخفضة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 648)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/conversations/conversation-lifecycle.ts، ترحيل notifications_chat_leftovers
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: توقيت `Conversation.pushStopsAt` يوقف تنبيهات محادثة انتهى كل ما فيها بعد 30 يومًا (Q-42 أ) ومثبت باختبار. الباقي بنص الأرشيف: حجز يُنهيه إيقاف المزود (B-42) لا يضبط التوقيت، ولم يُشغَّل شيء على قاعدة حقيقية.
- الدليل: تحقق 2026-11-30 على 05b3ca83c: أُعيد التشغيل: `node --test -r ts-node/register test/conversation-push-window.test.ts` من backend ← rc=0، نجح 6، فشل 0، متجاوز 0. توقيت `Conversation.pushStopsAt` يوقف تنبيهات محادثة انتهى كل ما فيها بعد 30 يومًا (Q-42 أ) ومثبت باختبار. الباقي بنص الأرشيف: حجز يُنهيه إيقاف المزود (B-42) لا يضبط التوقيت، ولم يُشغَّل شيء على قاعدة حقيقية. حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor).
- إثبات الإغلاق: اختبار يفشل على الكود الحالي ويمر بعد الإصلاح، ويُسجَّل أمره ونتيجته وحفظه.
- المرحلة: P-UX
- معيار القبول: إيقاف مزود له حجز مفتوح يضبط توقيت إيقاف التنبيهات، ويثبته اختبار.
- آخر حالة في الأرشيف: أُصلح (D124، Q-42 (أ)؛ `backend/test/conversation-push-window.test.ts`): بعد الرفض أو الإلغاء أو الانتهاء، أو رفض الحجز أو إلغائه أو انتهائه («تم» أو «ما صار» أو الإكمال الآلي)، تبقى المحادثة مفتوحة للكتابة، وإن لم يبقَ فيها شيء حي (طلب ينتظر ردًا أو عرضًا، أو عرض مقبول حجزه لم يُطلب أو لم ينتهِ) توقفت تنبيهات رسائلها، في الصندوق وعلى الجوال، بعد 30 يومًا من الانتهاء؛ وإن بقي شيء حي فلا توقف. والتوقيت `Conversation.pushStopsAt` (ترحيل `20261125140000_notifications_chat_leftovers`) ويمسحه طلب ...
- درجة الأرشيف: متوسطة

### RA-BE-172: حدود الردود لكل IP ومسار لا لكل رابط (`guest-rsvp.controller.ts:132,148,165`): ضيوف خلف شبكة مشتركة ...
- الجزء: الخادم
- الخطورة: متوسطة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 654)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/guests/rsvp-throttle.ts، backend/src/guests/guest-rsvp.controller.ts
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: حدود ردود الضيف بالرابط مع العنوان لا بالعنوان وحده لخمسة مسارات، ويبقى سقف 300 في الدقيقة للعنوان. جواب بقايا الأرشيف (القاعدة D): سقف 300 في الدقيقة للعنوان عبر المسارات الخمسة قائم عمدًا (backend/src/guests/rsvp-throttle.ts:22) بنص الأرشيف.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c: `node --test -r ts-node/register test/rsvp-link-throttle.test.ts` من backend ← rc=0، نجح 5، فشل 0، متجاوز 0 حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق أ): عيب مزروع في worktree معزولة على 05b3ca83c (rsvpLinkTracker يعدّ العنوان وحده فسقط اختباران «two guests behind one address are counted apart…» و«one address trying many distinct well-formed links…») ثم رجع الاختبار ينجح بعد التراجع عنه؛ الأوامر والنتائج والرقعة في docs/closure/evidence/RA-BE-172/planted-tracker-per-address-only/ (change.patch وcommand.txt وbase.txt وresult.txt). نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-172/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: ضيفان على شبكة واحدة برابطين لا يتشاركان عدًّا، ويثبته rsvp-link-throttle.test.ts.
- آخر حالة في الأرشيف: أُصلح (`backend/test/rsvp-link-throttle.test.ts`): حدود ردود الضيف بالرابط مع العنوان لا بالعنوان والمسار، لخمسة مسارات (`rsvp-throttle.ts`)؛ ضيوف شبكة واحدة لا يستهلكون عدًّا واحدًا، ومن يفتح روابط كثيرة لا يقطع عنه معاينات غيرها. ويبقى للعنوان سقف 300 في الدقيقة عبر المسارات الخمسة معًا (مقيّد ثانٍ باسم `rsvpAddress`)، فمن يجرّب روابط كثيرة صحيحة الشكل من عنوان واحد يُرَدّ بعده
- درجة الأرشيف: متوسطة

### RA-BE-174: روابط الردود لا تنتهي، وتغيير الرد يزعج المالك: لا فحص تاريخ في ...
- الجزء: الخادم
- الخطورة: متوسطة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 657)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/guests/guest-rsvp.service.ts، deploy/public-site/rsvp.js
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: الرابط يفتح حتى نهاية اليوم السابع بعد العرس ثم 410 `RSVP_LINK_EXPIRED`، وتغييرات ضيف واحد في ساعة تُدمج بتنبيه واحد.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c: `node --test -r ts-node/register test/guest-rsvp.test.ts` من backend ← rc=0، نجح 38، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/notification-logic.test.ts` من backend ← rc=0، نجح 13، فشل 0، متجاوز 0؛ `node --test deploy/public-site/rsvp-page.test.mjs` ← نجح 23، فشل 0 حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على 0042f91c8^ مع اختبارات 0042f91c8، الأمر `TS_NODE_TRANSPILE_ONLY=true node --test -r ts-node/register test/guest-rsvp.test.ts test/notification-logic.test.ts ` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط «RA-BE-174: the link closes seven days after the wedding…» (Missing expected rejection)؛ الحفظ docs/closure/evidence/RA-BE-174/parent-0042f91c8/. يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على 0042f91c8^ مع اختبارات 0042f91c8، الأمر `node --test deploy/public-site/rsvp-page.test.mjs` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط «RA-BE-174: a link closed after the wedding says so»؛ الحفظ docs/closure/evidence/RA-BE-174/parent-0042f91c8-mjs/. نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-174/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: guest-rsvp وnotification-logic وrsvp-page تنجح (انتهاء الرابط والدمج).
- آخر حالة في الأرشيف: أُصلح (`backend/test/guest-rsvp.test.ts`، `backend/test/notification-logic.test.ts`، `deploy/public-site/rsvp-page.test.mjs`): الرابط يفتح حتى نهاية اليوم السابع بعد العرس بتوقيت عدن ثم 410 `RSVP_LINK_EXPIRED` للقراءة والرد و«انفتحت» والصورة، والمعاينة تعود عامة، والصفحة تقول «العرس فات»؛ خطة بلا تاريخ يبقى رابطها. تغييرات ضيف واحد في ساعة تنبيه واحد يُعاد كتابته بآخر رد ويرجع غير مقروء، بلا إشعار جوال ثانٍ
- درجة الأرشيف: متوسطة

### RA-BE-176: سجل المساهمات يبقي بيانات شخصية للأبد بعد حذف الخطة أو الحساب: لقطاته تحمل اسم الضيف وعنوان الخطة ...
- الجزء: الخادم
- الخطورة: متوسطة
- الحالة: قرار ينتظر الاعتماد
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 662)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/modules/collaboration/internal/contribution-history.service.ts:292، backend/src/modules/collaboration/public/contribution-snapshot.builder.ts
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: `actorReference` صار HMAC بسر الخادم ويرفض الإنتاج مفتاحًا ضعيفًا، واللقطة الجديدة بلا أسماء (مثبتة). الباقي: مدة احتفاظ سجل المساهمات نفسه (رأي قانوني)، والصفوف المكتوبة قبل الإصلاح تبقى ببصمة SHA-256 بلا سر.
- الدليل: تحقق 2026-11-30 على 05b3ca83c: `actorReference` صار HMAC بسر الخادم ويرفض الإنتاج مفتاحًا ضعيفًا، واللقطة الجديدة بلا أسماء (مثبتة). الباقي: مدة احتفاظ سجل المساهمات نفسه (رأي قانوني)، والصفوف المكتوبة قبل الإصلاح تبقى ببصمة SHA-256 بلا سر. `node --test -r ts-node/register test/contribution-actor-reference.test.ts` من backend ← rc=0، نجح 7، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/contribution-history-names.test.ts` من backend ← rc=0، نجح 2، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/auth-otp-mode.test.ts` من backend ← rc=0، نجح 27، فشل 0، متجاوز 0 حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). أساس الخطورة (القاعدة E): البصمة والأسماء أُصلحت ويبقى رأي المدة القانوني وصفوف قديمة ببصمة بلا سر؛ لا يكشف الأسماء.
- إثبات الإغلاق: قرار مكتوب في DECISIONS.md ثم الاختبار المناسب له.
- المرحلة: P-DEC
- معيار القبول: قرار مكتوب بالمدة، وإن كانت محدودة فمهمة تنظيف مثبتة باختبار.
- القرار: ما مدة احتفاظ سجل المساهمات بعد حذف الحساب أو الخطة؟ (رأي رشاد القانوني). وهل تُعاد كتابة بصمات الصفوف القديمة؟ المُشغّل يمنع تعديلها اليوم.
- آخر حالة في الأرشيف: أُصلح منه البصمة والأسماء (`backend/test/contribution-actor-reference.test.ts`): `actorReference` صار HMAC-SHA256 بسر الخادم `CONTRIBUTION_ACTOR_REF_SECRET`، والخادم لا يقلع في الإنتاج بدونه. الصفوف المكتوبة قبل الإصلاح تبقى كما هي ببصمة SHA-256 بلا سر (المُشغّل يمنع تغيير `actorReference`)، فمن عنده معرّف حساب مُحي قبل الإصلاح ما زال يربط أحداثه؛ والعضو الحي يُعرف من ربط فترته بحسابه (`actorUserId`) فلا ينقطع عن سجله القديم. وأُصلحت الأسماء (D124، ...
- درجة الأرشيف: عالية

### RA-BE-178: الحذف يمسح سجلات غيره: إيصالات رفعها عضو في تكاليف المالك (`finance-port.service.ts:97-108`) خلافًا ...
- الجزء: الخادم
- الخطورة: متوسطة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 665)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/modules/finance/infrastructure/finance-port.service.ts:97-108، backend/prisma/schema/messaging.prisma، ترحيل erasure_keeps_others_records
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: إيصالات العضو على تكلفة المالك تبقى ورافعها «عضو سابق»، ورسائله تبقى بلا كاتب، وحذف المزود يبقي صفًّا باسم «مزود محذوف»، ومفتاح الملف بلا معرّف الرافع. جواب بقايا الأرشيف (القاعدة D): الملفات المخزنة قبل 2026-11-25 تبقى بمسارها القديم `cost-receipt/<userId>/…` بقرار الأرشيف وتوثيقه في docs/backend/API_CONTRACT.md (لا نقل).
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c (الإصلاح ترحيل 20261125060000_erasure_keeps_others_records): `node --test -r ts-node/register test/erasure-keeps-others-records.test.ts` من backend ← rc=0، نجح 7، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/account-deletion.test.ts` من backend ← rc=0، نجح 19، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/erasure-ports.test.ts` من backend ← rc=0، نجح 12، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/private-media-opaque-key.test.ts` من backend ← rc=0، نجح 4، فشل 0، متجاوز 0 حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على d5a92c5b7^ مع اختبارات d5a92c5b7، الأمر `TS_NODE_TRANSPILE_ONLY=true node --test -r ts-node/register test/erasure-keeps-others-records.test.ts test/account-deletion.test.ts test/erasure-ports.test.ts ` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط ستة اختبارات «RA-BE-178: …» (رسائل العضو، إيصاله، ملفات ما يبقى، محو المزود)؛ الحفظ docs/closure/evidence/RA-BE-178/parent-d5a92c5b7/. يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على 4197046d7^ مع اختبارات 4197046d7، الأمر `TS_NODE_TRANSPILE_ONLY=true node --test -r ts-node/register test/private-media-opaque-key.test.ts ` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط «a new cost-receipt/chat-image is stored under an opaque segment»؛ الحفظ docs/closure/evidence/RA-BE-178/parent-4197046d7/. نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-178/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: الاختبارات الأربعة تنجح.
- آخر حالة في الأرشيف: أُصلح (`backend/test/erasure-keeps-others-records.test.ts`، `backend/test/account-deletion.test.ts`، `backend/test/erasure-ports.test.ts`): الإيصال الذي رفعه العضو على تكلفة المالك يبقى بملفه ورافعه «عضو سابق» (`uploadedByUserId` يصير فارغًا)، وما يُحذف إلا إيصالات الخطط المحذوفة وتكاليفه الخاصة؛ ورسائله في محادثات المالك تبقى بلا كاتب (`ChatMessage.senderUserId` اختياري و`SET NULL`، ترحيل `20261125060000_erasure_keeps_others_records`)؛ ومرفقات الرسائل والإيصالات وبطاقة الدعوة لا تُحذف ملفاتها ...
- درجة الأرشيف: متوسطة

### RA-BE-180: أعمدة مال بلا قيود CHECK في القاعدة (`FundingSource.amount`، `LoanRepayment.amount`، ...
- الجزء: الخادم
- الخطورة: منخفضة
- الحالة: أُصلحت ولم يكتمل التحقق
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 667)، evidence/archive-open-ids/result.txt
- الملفات: backend/prisma/migrations/20261125120000_data_integrity_constraints، backend/prisma/migrations/20261125150000_ledger_erasure_function
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: قيود CHECK للمال والتقييم، ومفاتيح أجنبية، ودالة محو الدفتر، وبصمة الإيصال العشوائية. جواب بقايا الأرشيف (القاعدة D): قائمة «يبقى بلا مفتاح عمدًا» (سجل التدقيق، ErasedAccount/ErasedPlan، المعرّفات متعددة الأنواع، grantedById، RefreshToken.replacedById …) قرار الأرشيف المكتوب لا عيب؛ لم تُفحص كل واحدة في مخطط 05b3ca83c هنا.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c: `node --test -r ts-node/register test/data-integrity-constraints.test.ts` من backend ← rc=0، نجح 7، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/account-deletion.test.ts` من backend ← rc=0، نجح 19، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/erasure-ports.test.ts` من backend ← rc=0، نجح 12، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/ledger-erasure.test.ts` من backend ← rc=0، نجح 4، فشل 0، متجاوز 0؛ `node --test deploy/dokploy/scripts/postgres-least-privilege.test.mjs` ← نجح 5، فشل 0.  الإصلاح المنسوب: ترحيل 20261125120000. (تحقق 2026-11-30 على 05b3ca83c) حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). شُغّل `npm run -s smoke:schema-equivalence` على قاعدة معزولة على 05b3ca83c ← rc=0، «migrations replayed … match prisma/schema»؛ وهو يثبت تطابق المخطط لا رفض مبلغ سالب أو تقييم 6، فلا يُحتسب للنقطتين 2 و3 (لم تُجرَّب محاولة إدراج على قاعدة بترحيلات الأب).
- إثبات الإغلاق: تشغيل الترحيلات على قاعدة معزولة (`npm run -s smoke:schema-equivalence`) ثم محاولة إدراج مبلغ سالب وتقييم 6 ورفضهما.
- المرحلة: P-TEST
- معيار القبول: القاعدة ترفض مبلغًا سالبًا وتقييمًا خارج 1-5 في اختبار على قاعدة حقيقية.
- آخر حالة في الأرشيف: أُصلح (`backend/test/data-integrity-constraints.test.ts`، `backend/test/account-deletion.test.ts`، `backend/test/ledger-erasure.test.ts`، `backend/test/erasure-ports.test.ts`، `deploy/dokploy/scripts/postgres-least-privilege.test.mjs`): قيود CHECK والمفاتيح الأولى ببصمة الإيصال العشوائية (هجرة `20261125120000`). وإعداد الجلسة `aarast.allow_ledger_purge` زال: هجرة `20261125150000_ledger_erasure_function` تعيد كتابة حارس `CostPayment` فلا يقبل حذفًا إلا من داخل `aarast_erase_cost_ledger(cost)` ...
- درجة الأرشيف: منخفضة

### RA-BE-181: استعلامات بطيئة: دعوات المستخدم بالرقم وحده بلا فهرس مناسب (`sharing.repository.ts:111-120`)، ...
- الجزء: الخادم
- الخطورة: منخفضة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 668)، evidence/archive-open-ids/result.txt
- الملفات: backend/prisma/migrations/20261125130000_search_and_invite_indexes، backend/src/modules/marketplace/infrastructure/provider-read.service.ts
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: فهارس trigram وفهرس دعوات الرقم واستيراد الضيوف بعدد استعلامات ثابت (مثبتة بنصوص الترحيل واختبارات). الباقي بنص الأرشيف: قائمة الخدمات ثلاثة استعلامات للصفحة، والمفتاح بحرفين فأقل يمسح الجدول، ولغة قاعدة الإنتاج لم تُفحص.
- الدليل: تحقق 2026-11-30 على 05b3ca83c: أُعيد التشغيل: `node --test -r ts-node/register test/guest-bulk-import-batching.test.ts` من backend ← rc=0، نجح 5، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/contribution-history-batch.test.ts` من backend ← rc=0، نجح 2، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/marketplace-search-index.test.ts` من backend ← rc=0، نجح 4، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/data-integrity-constraints.test.ts` من backend ← rc=0، نجح 7، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/admin-search-index.test.ts` من backend ← rc=0، نجح 3، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/admin-owner-ports.test.ts` من backend ← rc=0، نجح 16، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/marketplace-read-ports.test.ts` من backend ← rc=0، نجح 4، فشل 0، متجاوز 0. فهارس trigram وفهرس دعوات الرقم واستيراد الضيوف بعدد استعلامات ثابت (مثبتة بنصوص الترحيل واختبارات). الباقي بنص الأرشيف: قائمة الخدمات ثلاثة استعلامات للصفحة، والمفتاح بحرفين فأقل يمسح الجدول، ولغة قاعدة الإنتاج لم تُفحص. حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor).
- إثبات الإغلاق: اختبار يفشل على الكود الحالي ويمر بعد الإصلاح، ويُسجَّل أمره ونتيجته وحفظه.
- المرحلة: P-OPS
- معيار القبول: قياس زمن بحث الخدمات على بيانات بحجم الإنتاج تحت حد مكتوب.
- آخر حالة في الأرشيف: أُصلح (`backend/test/guest-bulk-import-batching.test.ts`، `backend/test/contribution-history-batch.test.ts`، `backend/test/marketplace-search-index.test.ts`، `backend/test/data-integrity-constraints.test.ts`، `backend/test/admin-search-index.test.ts`، `backend/test/admin-owner-ports.test.ts`، `backend/test/marketplace-read-ports.test.ts`): دعوات الرقم بفهرس جزئي، واستيراد الضيوف بعدد استعلامات ثابت، وبحث السوق `LIKE` على النص المطوي بفهارس trigram (هجرة `20261125130000`). وبحث لوحة الإدارة ...
- درجة الأرشيف: منخفضة

### RA-BE-182: نقل العرس ينقل الأحداث التي مضت: كل حدث مؤرخ في الخطة ينتقل بلا شرط «من اليوم» ...
- الجزء: الخادم
- الخطورة: متوسطة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 670)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/modules/planning/infrastructure/plan-events.repository.ts:153-156، backend/src/modules/tasks/infrastructure/task-work.repository.ts:303-309
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: نقل العرس ينقل الأحداث والمهام المفتوحة المؤرخة من اليوم بتوقيت صنعاء فقط، والماضي يبقى، والنقل للأبكر يوقف المهمة على اليوم. جواب بقايا الأرشيف (القاعدة D): «الأحداث المنقولة للأبكر لا تُوقف على اليوم»: قرار الخطة (المهام فقط)؛ backend/src/modules/planning/infrastructure/plan-events.repository.ts:153-165 ينقل الأحداث من اليوم بلا تثبيت، وهو المطلوب.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c: `node --test -r ts-node/register test/wedding-date-move.test.ts` من backend ← rc=0، نجح 8، فشل 0، متجاوز 0 حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على 48942eed4^ مع اختبارات 48942eed4، الأمر `TS_NODE_TRANSPILE_ONLY=true node --test -r ts-node/register test/wedding-date-move.test.ts ` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط «moving the wedding moves only the events dated from today in Sana'a» وخمسة أخرى؛ الحفظ docs/closure/evidence/RA-BE-182/parent-48942eed4/. نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-182/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: wedding-date-move.test.ts ينجح.
- آخر حالة في الأرشيف: أُصلح (`backend/test/wedding-date-move.test.ts`، وجُرّب الاستعلامان على Postgres 16): نقل العرس ينقل الأحداث والمهام المفتوحة المؤرخة من اليوم بتوقيت صنعاء فقط، والماضي يبقى؛ والنقل للأبكر يوقف المهمة على اليوم، وتذكيرها ينتقل بما انتقلت. وعلى «انقل المهام» نفسها القاعدة ذاتها. الأحداث المنقولة للأبكر لا تُوقف على اليوم (الخطة قالت المهام فقط)
- درجة الأرشيف: متوسطة

### RA-BE-186: المزود لا يصله إشعار جوال بطلب جديد: `QUOTE_REQUEST_SUBMITTED` (عالي الأولوية، «ردّ… خلال 7 أيام») ...
- الجزء: الخادم
- الخطورة: عالية
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 679)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/push/push-notification.policy.ts
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: طلب جديد وقبول العرض ورفضه واعتماد المزود ورفضه تصل جوال المزود (Q-48 أ).
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c: `node --test -r ts-node/register test/provider-push.test.ts` من backend ← rc=0، نجح 8، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/push-notifications.test.ts` من backend ← rc=0، نجح 18، فشل 0، متجاوز 0 حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على 0bf13651d^ مع اختبارات 0bf13651d، الأمر `TS_NODE_TRANSPILE_ONLY=true node --test -r ts-node/register test/provider-push.test.ts test/push-notifications.test.ts ` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط «a new request splits: the customer's acknowledgement stays in the inbox, the provider's notice pushes» و«an offer accepted or rejected pushes to the provider» و«push policy is limited to the notification types…»؛ الحفظ docs/closure/evidence/RA-BE-186/parent-0bf13651d/. نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-186/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: provider-push.test.ts وpush-notifications.test.ts ينجحان.
- آخر حالة في الأرشيف: أُصلح (`backend/test/provider-push.test.ts`, `backend/test/push-notifications.test.ts`): الخيار (أ) من Q-48: طلب جديد وقبول العرض ورفضه واعتماد المزود ورفضه تصل جوال المزود، وإقرار العميل بطلبه يبقى في الصندوق، والتقييمات في الصندوق فقط؛ نص إعدادات المزود «الطلبات والعروض والحجوزات والرسائل» صحيح كما هو
- درجة الأرشيف: عالية

### RA-BE-190: «ألف مبروك» يوم العرس لا يُرسل: اليوم 0 واليوم 1 خطوة واحدة (`plan-reminders.ts:293-300,323`، ...
- الجزء: الخادم
- الخطورة: منخفضة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 687)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/notifications/plan-reminders.ts، backend/src/modules/notifications/infrastructure/push-delivery.service.ts
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: «ألف مبروك» يوم العرس ودمج رسائل المحادثة وردود الضيوف وأنواع الدفع مثبتة باختبارات. الباقي بنص الأرشيف: تأخر «بنذكّرك» حتى 59 دقيقة لم يُنفَّذ، وأُعيد رسم لوحتين مرجعيتين في الجوال.
- الدليل: تحقق 2026-11-30 على 05b3ca83c: أُعيد التشغيل: `node --test -r ts-node/register test/guest-rsvp.test.ts` من backend ← rc=0، نجح 38، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/notification-logic.test.ts` من backend ← rc=0، نجح 13، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/notification-settings-truth.test.ts` من backend ← rc=0، نجح 6، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/outbox-logic.test.ts` من backend ← rc=0، نجح 28، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/push-notifications.test.ts` من backend ← rc=0، نجح 18، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/task-due-reminders.test.ts` من backend ← rc=0، نجح 12، فشل 0، متجاوز 0. «ألف مبروك» يوم العرس ودمج رسائل المحادثة وردود الضيوف وأنواع الدفع مثبتة باختبارات. الباقي بنص الأرشيف: تأخر «بنذكّرك» حتى 59 دقيقة لم يُنفَّذ، وأُعيد رسم لوحتين مرجعيتين في الجوال. حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor).
- إثبات الإغلاق: اختبار يفشل على الكود الحالي ويمر بعد الإصلاح، ويُسجَّل أمره ونتيجته وحفظه.
- المرحلة: P-UX
- معيار القبول: تذكير «بنذكّرك» يصل خلال 5 دقائق من موعده، ويثبته اختبار.
- آخر حالة في الأرشيف: أُصلح جزئيًا (`backend/test/task-due-reminders.test.ts`، `backend/test/push-notifications.test.ts`، `backend/test/outbox-logic.test.ts`، `backend/test/notification-logic.test.ts`، `backend/test/notification-settings-truth.test.ts`، `backend/test/guest-rsvp.test.ts`، `mobile/test/features/settings/settings_account_gate_test.dart`): «ألف مبروك» يوم العرس خطوة ومفتاح بذاتهما، وتذكير «ذكّرني» لا يصل كل متابع؛ ورسائل المحادثة الواحدة تشترك في مفتاح طي ووسم وخيط (أندرويد وiOS) فتظهر تنبيهًا واحدًا؛ ...
- درجة الأرشيف: منخفضة

### RA-BE-191: المعقّم يعيد ترميز الصور بجودة 90 وحتى 8192px بلا مصغرات (جزء الخادم من RA-MO-364)
- الجزء: الخادم
- الخطورة: منخفضة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 696)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/media/media-image-sanitizer.ts
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: نسختان 480 و1080 للغلاف والشعار، والأصل بجودة 90 وحدّه 12 ميغابكسل.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c: `node --test -r ts-node/register test/media-image-variants.test.ts` من backend ← rc=0، نجح 10، فشل 0، متجاوز 0 حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على 21d7ad64e^ مع اختبارات 21d7ad64e، الأمر `TS_NODE_TRANSPILE_ONLY=true node --test -r ts-node/register test/media-image-variants.test.ts ` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط «a verified cover is kept with its two copies beside it» و«an image over 12 megapixels is refused»؛ الحفظ docs/closure/evidence/RA-BE-191/parent-21d7ad64e/. نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-191/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: media-image-variants.test.ts ينجح.
- آخر حالة في الأرشيف: أُصلح (`backend/test/media-image-variants.test.ts`): نسختان 480 و1080 للغلاف والشعار؛ الأصل يبقى بجودة 90 وحده 12 ميغابكسل
- درجة الأرشيف: منخفضة

### RA-BE-20: اسم صاحب أي رقم وحسابه يُعرفان برقمه. (أ) «أضف مشاركًا» `POST ...
- الجزء: الخادم
- الخطورة: عالية
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 475)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/modules/collaboration/internal/sharing.service.ts:372-390
- السبب الجذري: البحث عن الحساب بالرقم يرجع للطالب
- الحل الجذري: الإضافة المباشرة ترد دائمًا 400 `ADD_BY_INVITE` قبل أي بحث ولا تضيف أحدًا؛ والدعوة لا ترد بيانات المدعو قبل القبول. ملاحظة: الباقي في نص الأرشيف («الإضافة بـuserId») أُغلق لاحقًا بـRA-BE-42: `create()` يرمي ADD_BY_INVITE لكل طلب.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c (الإصلاح 6325b3066): `node --test -r ts-node/register test/sharing-permission-ceiling.test.ts` من backend ← rc=0، نجح 50، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/sharing-reinvite-authority.test.ts` من backend ← rc=0، نجح 8، فشل 0، متجاوز 0 حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على 6325b3066^ مع اختبارات 6325b3066، الأمر `TS_NODE_TRANSPILE_ONLY=true node --test -r ts-node/register test/sharing-permission-ceiling.test.ts ` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط «RA-BE-20: adding a participant by number says the same of every number and adds no one»؛ الحفظ docs/closure/evidence/RA-BE-20/parent-6325b3066/. باقي الأرشيف (الإضافة بـuserId تضم حسابًا بلا قبول) زال: `create()` يرمي ADD_BY_INVITE لكل طلب (backend/src/modules/collaboration/internal/sharing.service.ts:385). أساس الخطورة (القاعدة E): الطريق الذي كان يرد اسم صاحب الرقم لا ينادي به الجوال ولا اللوحة بنص الصف، فلا يبلغه إلا طلب مباشر من حساب مسجل وبحدّ الطلبات. نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-20/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: sharing-permission-ceiling.test.ts (50) وsharing-reinvite-authority.test.ts ينجحان.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة الهوية، وتحققتُ من الطريقين والرد)، أُصلحت: الإضافة المباشرة برقم ترد 400 `ADD_BY_INVITE` («المشارك ينضم بدعوة يقبلها، لا بإضافة رقمه.») قبل أي بحث، بالجواب نفسه لكل رقم؛ والإضافة بـ`userId` تبقى (تستعملها الفحوص لتجهيز المشاركين)؛ والدعوة لا تسمّي حسابها (`inviteeUserId`، `invitee`) حتى تُقبل، ويبقى الاسم والرقم اللذان كتبهما الداعي. تحقق: اختبار «رقم مسجّل ورقم مجهول يردان الشيء نفسه ولا يُضاف أحد» فشل أولًا ثم مر؛ واختباران كانا يقرآن `created.invitee` من الرد (وهو العيب ...
- درجة الأرشيف: مانع (خصوصية)

### RA-BE-23: عملة الخطة تتغير بعد تسجيل مال لها فيُقرأ بعملة أخرى: قفل العملة في استبدال الميزانية يعدّ ...
- الجزء: الخادم
- الخطورة: حرجة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 479)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/money/money-budget.service.ts، backend/src/shared-kernel/money/currency.ts
- السبب الجذري: القفل يعرف الاتفاقات ولا يعرف بقية المال، والجوال يعيد حساب القفل بعدّ آخر
- الحل الجذري: قفل العملة قاعدة واحدة تعدّ الاتفاقات ومصادر التمويل وسداد القروض، والجوال يقرأ القفل من الخادم.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c (الإصلاح a92d18bb2): `node --test -r ts-node/register test/financial-integrity.test.ts` من backend ← rc=0، نجح 15، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/funding-sources.test.ts` من backend ← rc=0، نجح 5، فشل 0، متجاوز 0. اختبارا الجوال (القفل من الخادم) لم يُشغَّلا هنا. حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). دخان `npm run -s smoke:mahr` من backend على قاعدة معزولة على 05b3ca83c ← 69 نجح، 0 فشل (rc=0). يفشل بدون الإصلاح (الطريق أ): عيب مزروع في worktree معزولة على 05b3ca83c (قفل العملة لا يعدّ مصادر التمويل في budget-category.repository.ts: دخان mahr ← 65 نجح و4 فشل) ثم رجع الاختبار ينجح بعد التراجع عنه؛ الأوامر والنتائج والرقعة في docs/closure/evidence/RA-BE-23/planted-currency-lock-ignores-funding/ (change.patch وcommand.txt وbase.txt وresult.txt). ملاحظة: معيار قبول RA-BE-23 خادمي (financial-integrity وfunding-sources) ولا يشترط الجوال؛ اختبارا الجوال لم يُجرَّبا. نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-23/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: financial-integrity.test.ts وfunding-sources.test.ts ينجحان.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة المال (3) و(7)، وتحققتُ من القفل والمخطط وشرط الجوال)، أُصلحت: قاعدة واحدة (`isPlanCurrencyLocked`: أي اتفاق بأي حالة أو أي مصدر تمويل) في الاستبدال، والملخص ينشرها `currencyLocked` لصاحب الخطة وحده (`null` لغيره، لأنها تقول إن عنده مالًا خاصًا)، والجوال يقرؤها (`currencyFixed`، وعدّ الاتفاقات احتياطًا لخادم أقدم ولخطة على الجوال)، وسطر الجوال «ثابتة بعد أول اتفاق» صار «ثابتة بعد ما يتسجّل فيها مال» بلا مخاطبة، وكلمات الرفض كذلك. تحقق: في دخان المهر على خادم حقيقي: خطة العروسة ...
- درجة الأرشيف: مانع (رقم مال)

### RA-BE-25: عكس دفعة أكملت اتفاقًا لا يرجّع تذكيراته: إكمال الاتفاق يلغي تذكيراته المنتظرة ويغلق مهامها ...
- الجزء: الخادم
- الخطورة: عالية
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 481)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/modules/finance/infrastructure/finance-port.service.ts، ترحيل schedule_cancelled_by_paid_in_full
- السبب الجذري: التذكير الملغى بالإكمال والملغى باليد بحالة واحدة بلا علامة
- الحل الجذري: إكمال الاتفاق يعلّم التذكير بـ`cancelledByPaidInFullAt` والعكس يرجّعه، والملغى باليد يبقى ملغى.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c (الإصلاح ترحيل 20261108130000_schedule_cancelled_by_paid_in_full): `node --test -r ts-node/register test/task-links.test.ts` من backend ← rc=0، نجح 20، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/financial-integrity.test.ts` من backend ← rc=0، نجح 15، فشل 0، متجاوز 0. دخان `money-apis-smoke` (87 من 87) لم يُشغَّل هنا. حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على d2b49872e^ مع اختبارات d2b49872e، الأمر `TS_NODE_TRANSPILE_ONLY=true node --test -r ts-node/register test/admin-own-listing.test.ts test/notification-mutation-atomicity.test.ts test/notification-contributor-scope.test.ts test/task-links.test.ts test/financial-integrity.test.ts test/erasure-ports.test.ts test/featured-placement.test.ts test/insights-owner-ports.test.ts ` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط «RA-BE-25: paid in full marks the reminders it cancels, so they can come back»؛ الحفظ docs/closure/evidence/RA-BE-25/parent-d2b49872e/. يفشل بدون الإصلاح (الطريق أ): عيب مزروع في worktree معزولة على 05b3ca83c (restoreSchedulesWhenOwedAgain لا تعيد شيئًا: فشل «RA-BE-25: money owed again brings back…» في task-links)) ثم رجع الاختبار ينجح بعد التراجع عنه؛ الأوامر والنتائج والرقعة في docs/closure/evidence/RA-BE-25/planted-no-restore-after-reversal/ (change.patch وcommand.txt وbase.txt وresult.txt). نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-25/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: task-links.test.ts وfinancial-integrity.test.ts ينجحان.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة المال (4)، وتحققتُ من الطريقين). الإصلاح يحتاج علامة في القاعدة (ترحيل): إما سبب للإلغاء يحييه العكس، وإما ألا يُلغى التذكير بالإكمال بل يُقرأ «مسدَّدًا» ما دام الاتفاق مدفوعًا. يُنفذ بعد بقية الموانع. أُصلحت (2026-11-08) بالطريق الأول: ترحيل `20261108130000_schedule_cancelled_by_paid_in_full` (عمود `cancelledByPaidInFullAt`، مثبت): الإكمال يعلّم التذكيرات التي ألغاها، وعكس الدفعة أو رفع المبلغ يرجعها `PENDING` مع مهامها، كل واحد بحد الباقي (قاعدة ...
- درجة الأرشيف: 1

### RA-BE-26: مزود طلب حذف حسابه تبقى قائمته عامة 30 يومًا وتستقبل طلبات لا يقدر يرد عليها: لا شيء في السوق ولا ...
- الجزء: الخادم
- الخطورة: عالية
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 482)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/marketplace/quote-request-creation.ts:145 (PROVIDER_LEAVING)، backend/src/modules/marketplace/infrastructure/marketplace-erasure.service.ts
- السبب الجذري: الحذف بمهلة صُمم للحساب، ولم يلحقه ظهور المزود
- الحل الجذري: قائمة مزود ينتظر حذفه تختفي من الدليل والبحث ويُرفض الطلب الجديد 409 `PROVIDER_LEAVING` وترجع إن تراجع. جواب بقايا الأرشيف (القاعدة D): صفحة المزود والطلبات القائمة تبقى عمدًا بنص الأرشيف.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c (الإصلاح d2b49872e): `node --test -r ts-node/register test/erasure-ports.test.ts` من backend ← rc=0، نجح 12، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/featured-placement.test.ts` من backend ← rc=0، نجح 15، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/insights-owner-ports.test.ts` من backend ← rc=0، نجح 10، فشل 0، متجاوز 0 حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق أ): عيب مزروع في worktree معزولة على 05b3ca83c (markOwnerLeavingInTransaction لا تفعل شيئًا: فشل «RA-BE-26: marketplace marks and clears the listings…» في erasure-ports) ثم رجع الاختبار ينجح بعد التراجع عنه؛ الأوامر والنتائج والرقعة في docs/closure/evidence/RA-BE-26/planted-owner-leaving-never-marked/ (change.patch وcommand.txt وbase.txt وresult.txt). (اختبار d2b49872e يسقط على أبيه بـTypeError لأن الدالة جديدة فلا يُحتسب، فاعتُمد الطريق أ). نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-26/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: erasure-ports.test.ts (RA-BE-26) وfeatured-placement.test.ts ينجحان.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة الهوية S1-4، وتحققتُ من الغياب ومن المسارات المفتوحة). الإصلاح: القائمة تختفي من الدليل والبحث، والطلب الجديد يُرفض بكلامه، ما دام الحذف منتظرًا، وترجع وحدها إن تراجع. جُرّب أبسط طريق ورُفض بحق: شرط في `listedProviderConditions` يقرأ `user.deletionScheduledFor` تمنعه بوابة الملكية (السوق لا يقرأ جداول الهوية، `foreign-model` في 3 ملفات)، فأُرجع. الطريق الصحيح: الهوية تخبر السوق عند الطلب والتراجع والمسح (كما تسأله اليوم عن الحجوزات القادمة، B-33)، والسوق يحفظ علامته في جدوله ...
- درجة الأرشيف: 1

### RA-BE-30: استبدال الميزانية يرد عدد اتفاقات كل بند ومعها اتفاقات الشريك الخاصة (V1 4.10)، فيعرف صاحب الخطة ...
- الجزء: الخادم
- الخطورة: منخفضة
- الحالة: أُصلحت ولم يكتمل التحقق
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 487)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/modules/finance/infrastructure/budget-category.repository.ts:56-80 (scopedCostIds)
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: عدّ اتفاقات البند في ردّ الاستبدال يُقيَّد بمعرّفات ما يراه صاحب الطلب (`scopedCostIds`). جواب بقايا الأرشيف (القاعدة D): رفض حذف بند فيه اتفاق خاص للشريك بـ409 يقول إن فيه اتفاقًا مقبول بنص الأرشيف لسلامة البيانات؛ ولم يُزرع بعد عيب يُفشل دخان money-budget (الناقص المذكور).
- الدليل: قُرئ الكود فوجد القيد، ولا اختبار وحدة يثبته (grep عن scopedCostIds في backend/test: لا نتيجة)، وشُغّل الدخان `npm run -s smoke:money-budget` من backend على قاعدة معزولة على 05b3ca83c ← rc=0، 52 نجح، 0 فشل، لكن لم يُزرع عيب يُفشله. الإصلاح المنسوب: 108e5af56. (تحقق 2026-11-30 على 05b3ca83c) حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). الدخان الأصلي للبند هو mahr (شُغّل ← 69 نجح)؛ ولم يُزرع عيب في scopedCostIds.
- إثبات الإغلاق: اختبار أو دخان: الشريك يسجّل اتفاقًا خاصًا ثم صاحبة الخطة تستبدل الميزانية فيعود عدّ 0.
- المرحلة: P-TEST
- معيار القبول: ردّ استبدال الميزانية لا يعدّ اتفاقات خاصة بغير الطالب.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة المال (6))، أُصلحت: العدّ كما يقرأ صاحب الطلب (خاص غيره لا يُعدّ). تحقق: حالة في دخان المهر (الشريك يسجّل اتفاقًا خاصًا ثم العروسة تستبدل) فشلت أولًا «قرأ 1» ثم «قرأ 0»: 67 من 67، والميزانية 52 من 52. ويبقى أن رفض حذف بند فيه خاص الشريك 409 يقول إن فيه اتفاقًا: لا بد منه لسلامة البيانات
- درجة الأرشيف: 2 (خصوصية: وجود فقط)

### RA-BE-31: كل كتابة مال من 10,000,000 فما فوق تُرفض «قيمة حساسة». لقطة السجل ...
- الجزء: الخادم
- الخطورة: حرجة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 488)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/modules/collaboration/public/contribution-snapshot.builder.ts
- السبب الجذري: فحص النص الذي يكتبه الناس طُبّق على مبالغ رقمية بعد تحويلها نصًا
- الحل الجذري: مفاتيح المبالغ لا تُفحص بأنماط أرقام الهواتف، والنص الذي يكتبه الناس يبقى مفحوصًا.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c: `node --test -r ts-node/register test/contribution-snapshot-money.test.ts` من backend ← rc=0، نجح 3، فشل 0، متجاوز 0 حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على ca120ac8c^ مع اختبارات ca120ac8c، الأمر `TS_NODE_TRANSPILE_ONLY=true node --test -r ts-node/register test/contribution-snapshot-money.test.ts ` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط «amounts of ten million and more go into the history» بالخطأ نفسه BadRequestException «Sensitive contribution snapshot value» وهو العيب؛ الحفظ docs/closure/evidence/RA-BE-31/parent-ca120ac8c/. نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-31/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: مبلغ 10,000,000 فأكثر يُسجَّل في السجل، ويثبته contribution-snapshot-money.test.ts.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة المشاركة، وقستُ البناء نفسه)، أُصلحت: مفاتيح المبالغ (`totalAmount`، `paidAmount`، `amount`) حين قيمتها مبلغ بقاعدة المال (12 خانة وخانتان) لا تُفحص بأنماط الهاتف؛ والنص الذي يكتبه الناس يبقى مفحوصًا (عنوان يشبه رقمًا يُترك خارج السجل كما كان)، ونص يشبه رقمًا تحت مفتاح مبلغ يبقى مرفوضًا. تحقق: 3 اختبارات فشل منها اثنان أولًا (المبالغ من عشرة ملايين، والعنوان الشبيه برقم مع مبلغ كبير)، ثم 10 من 10 مع اختبارات خصوصية السجل القائمة؛ وبوابة R7 (نقل الملف) تمر بلا تغيير بصمة
- درجة الأرشيف: مانع (رحلة تقف)

### RA-BE-34: رسائل الدعوة على واتساب تخرج من الرقم نفسه الذي يرسل رموز الدخول، ولا شيء يعدّها: لا حصة في ...
- الجزء: الخادم
- الخطورة: حرجة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 490)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/modules/identity/internal/identity-transient-delivery.adapter.ts، backend/src/modules/collaboration/internal/invitation-delivery.service.ts
- السبب الجذري: الحصص بُنيت لرموز الدخول وحدها، ورسائل الدعوة أُضيفت بعدها على الطريق نفسه بلا حصة
- الحل الجذري: ثلاثة حدود يومية لرسائل الدعوة: الرقم 3، والتطبيق 300، والمرسِل أو الخطة 20. ملاحظة: عبارة «عدّ المرسِل يقرأ الدعوات بلا فهرس» ملاحظة سعة مؤجلة بنص الأرشيف لا عيب وظيفي.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c (الإصلاح ec15a2e0c): `node --test -r ts-node/register test/invite-delivery.test.ts` من backend ← rc=0، نجح 14، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/sharing-permission-ceiling.test.ts` من backend ← rc=0، نجح 50، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/architecture-r6-sharing-otp-transport.test.ts` من backend ← rc=0، نجح 18، فشل 0، متجاوز 0 حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على 2957ce4e5^ مع اختبارات 2957ce4e5، الأمر `TS_NODE_TRANSPILE_ONLY=true node --test -r ts-node/register test/invite-delivery.test.ts test/sharing-permission-ceiling.test.ts ` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط «RA-BE-34: one sender gets a day's cap of invite messages…» و«an invite past the day's message budget is not sent…»؛ الحفظ docs/closure/evidence/RA-BE-34/parent-2957ce4e5/. الباقي الصريح في الأرشيف حاضر: عدّ المرسِل بلا فهرس على inviterUserId (backend/prisma/schema/collaboration.prisma:208، وفهارس 238-243 بلا inviterUserId).
- إثبات الإغلاق: فهرس على inviterUserId أو قياس عدّ المرسِل في مرحلة السعة.
- المرحلة: P-REVIEW
- معيار القبول: invite-delivery.test.ts وsharing-permission-ceiling.test.ts ينجحان.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة المشاركة (3))، أُصلحت بثلاثة حدود يومية: الرقم الواحد 3 رسائل، والتطبيق كله 300 (في المرسِل، بجدول حصص الرموز نفسه وبمفاتيح منفصلة فلا تأكل الدعوات حصة الدخول)، والمرسِل الواحد أو الخطة الواحدة 20 (في المشاركة، من وقت المحاولة المختوم على الدعوة، فالتذكير يُعدّ أيضًا). بعد الحد لا تُرسل الرسالة وتبقى الدعوة برابطها «ما انرسلت، انسخ الرابط». تحقق: على القاعدة المحلية بالمرسِل الحقيقي (الإرسال مستبدل بعدّاد): «أُرسلت، أُرسلت، أُرسلت، رُفضت» وثلاث رسائل فقط. واختباران جديدان: الرقم ...
- درجة الأرشيف: مانع (حظر رقم الدخول)

### RA-BE-40: مشارك يُرفض تعديله في قسم ليس له يأخذ «Wedding plan not found» (404)، فيقول الجوال إنه ما لقى ...
- الجزء: الخادم
- الخطورة: متوسطة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 496)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/modules/collaboration/internal/permission.service.ts
- السبب الجذري: الرد الموحد 404 صُمم لمن هو خارج الخطة (لا يعرف أنها موجودة)، وطُبق على العضو أيضًا
- الحل الجذري: العضو المرفوض كتابته يأخذ 403 `SECTION_PERMISSION_MISSING` والخارج عن الخطة يبقى 404.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c (الإصلاح 155951515): `node --test -r ts-node/register test/section-permission-refusal.test.ts` من backend ← rc=0، نجح 2، فشل 0، متجاوز 0. دخان التزامن `phase2-sharing-permission-concurrency-smoke` لم يُشغَّل هنا. حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على 155951515^ مع اختبارات 155951515، الأمر `TS_NODE_TRANSPILE_ONLY=true node --test -r ts-node/register test/section-permission-refusal.test.ts ` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط «RA-BE-40: a member refused a section's write is told why» (رمز guests: يرد 404 بدل 403)؛ الحفظ docs/closure/evidence/RA-BE-40/parent-155951515/. الدخان الذي فاتَ الأرشيف صُحّح بعدها: phase2-sharing-permission-concurrency-smoke.ts:191-198 يتوقع 403 SECTION_PERMISSION_MISSING. نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-40/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: section-permission-refusal.test.ts ينجح.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة المشاركة (12))، أُصلحت: العضو يأخذ 403 `SECTION_PERMISSION_MISSING` «ما عندك صلاحية تعدّل في هذا القسم. صاحب الخطة يقدر يفتحها لك.»، ومن هو خارج الخطة يبقى 404 لا يعرف شيئًا. القراءة كما هي (D52). تحقق: اختبار جديد لاثني عشر فحص كتابة فشل أولًا (404) ثم مر، وخارج الخطة 404 في الفحوص المقفلة الستة. وعلى خادم حقيقي فشلت عشرة فحوص دخان كانت تنتظر 404 لكتابة عضو مرفوضة (وهو العيب نفسه)، فصُححت لتنتظر 403 بالرمز وسببها مكتوب في كل واحد: المال 75، والميزانية 52، والأدوار 74، والمشاركة ...
- درجة الأرشيف: 2

### RA-BE-43: إعادة إرسال القبول بعد ضياع رده ترد 409 إنجليزيًا «Contribution dedupe key conflict» إن تغيرت ...
- الجزء: الخادم
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 516)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/modules/collaboration/internal/sharing.service.ts:1004-1010، backend/src/modules/collaboration/internal/contribution-history.service.ts:120-122
- السبب الجذري: الإعادة تكتب ما كُتب، لتغطي القبول القديم الذي سبق السجل
- الحل الجذري: المطلوب: إعادة القبول بعد ضياع الرد لا تسجّل مساهمة جديدة ببصمة تغيرت، أو تعيد الرد الأول.
- الدليل: تحقق 2026-11-30 على 05b3ca83c: مسار الإعادة ما زال يستدعي `recordAcceptedInviteMemberForInviterInTransaction` (السطر 1004) فيرمي «Contribution dedupe key conflict» (contribution-history.service.ts:121) إن اختلفت بصمة العضو. قُرئ الكود ولم يُجرَّب على قاعدة.
- إثبات الإغلاق: اختبار: قبول ثم تغيير صلاحيات العضو ثم إعادة القبول بالرمز نفسه يرد 200 بالعضو لا 409.
- المرحلة: P-UX
- معيار القبول: إعادة القبول لا ترد 409 مهما تغيرت صلاحيات العضو بين المحاولتين.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة المشاركة (13))، تحققتُ في الكود، مفتوحة بعد RA-BE-42
- درجة الأرشيف: 3

### RA-BE-44: صورة خدمة لم يراجعها أحد تظهر في كرت المزود في رئيسية الخطة: `listActivePlanProviderLinks` يقرأ أول ...
- الجزء: الخادم
- الخطورة: متوسطة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 499)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/dashboard/dashboard-summary.presenter.ts:349-356، backend/src/modules/marketplace/infrastructure/provider-read.service.ts:196
- السبب الجذري: طريق فات RA-BE-12
- الحل الجذري: كرت المزود في رئيسية الخطة يأخذ الغلاف أو الشعار فقط ولا يرجع لصورة خدمة. ملاحظة: الاستعلام ما زال يقرأ رابط الصورة ولا يستعمله (provider-read.service.ts:196): لا أثر ظاهر للمستخدم، والخادم لا يرسله.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c (الإصلاح 480e1ebb4): `node --test -r ts-node/register test/dashboard-summary-presenter.test.ts` من backend ← rc=0، نجح 22، فشل 0، متجاوز 0 حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على c91117c5e^ مع اختبارات c91117c5e، الأمر `TS_NODE_TRANSPILE_ONLY=true node --test -r ts-node/register test/dashboard-summary-presenter.test.ts ` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط «RA-BE-44: a provider card never falls back to a service photo nobody reviewed»؛ الحفظ docs/closure/evidence/RA-BE-44/parent-c91117c5e/. الباقي الصريح (درجة 3) حاضر: الاستعلام ما زال يجلب imageUrl ولا يستعمله (backend/src/modules/marketplace/infrastructure/provider-read.service.ts:196-203).
- إثبات الإغلاق: إزالة جلب imageUrl بعد رفع قفل بصمة R12B في dashboard.contracts.ts.
- المرحلة: P-REVIEW
- معيار القبول: dashboard-summary-presenter.test.ts (RA-BE-44) ينجح.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة السوق (6))، تحققتُ في الكود، أُصلحت: الكرت يأخذ غلاف المزود أو شعاره فقط، فلا تخرج صورة الخدمة من الخادم. تحقق: اختبار جديد (مزود بلا غلاف ولا شعار وله صورة خدمة ← بلا صورة) فشل أولًا ثم مر. يبقى (درجة 3): الاستعلام ما زال يقرأ رابط الصورة ولا يستعمله، لأن نوعه في `dashboard.contracts.ts` مقفول ببصمة R12B؛ حاولت حذفه ففشلت البوابة فرجعت الملف كما كان
- درجة الأرشيف: 2

### RA-BE-45: صاحب التقييم الذي أخفاه فريق اعّرست يحذفه (`deleteReview` لا ينظر في حالته) ثم يكتب غيره ...
- الجزء: الخادم
- الخطورة: عالية
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 500)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/marketplace/marketplace.service.ts (deleteReview)، backend/scripts/smoke/review-reply-smoke.ts
- السبب الجذري: الحذف كُتب قبل الإخفاء
- الحل الجذري: التقييم المخفي لا يحذفه كاتبه، 409 `REVIEW_HIDDEN`.
- الدليل: لا اختبار وحدة لـREVIEW_HIDDEN (grep في backend/test: لا نتيجة)؛ والدخان `review-reply-smoke` وحده يثبته ولم يُشغَّل هنا. الإصلاح المنسوب: ea28321e5. (تحقق 2026-11-30 على 05b3ca83c) حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). أُعيد التشغيل بتاريخ 2026-11-30: `npm run -s smoke:review-reply` على قاعدة معزولة على 05b3ca83c ← rc=0، 12 فحصًا نجح، 0 فشل. يفشل بدون الإصلاح (الطريق أ): عيب مزروع في worktree معزولة على 05b3ca83c (شرط REVIEW_HIDDEN معطَّل فيحذف كاتب التقييم المخفي تقييمه: rc=1) ثم رجع الاختبار ينجح بعد التراجع عنه؛ الأوامر والنتائج والرقعة في docs/closure/evidence/RA-BE-45/planted-hidden-review-deletable/ (change.patch وcommand.txt وbase.txt وresult.txt). نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-45/now/.
- إثبات الإغلاق: إعادة `npm run -s smoke:review-reply`.
- المرحلة: P-TEST
- معيار القبول: كاتب تقييم أخفاه الفريق لا يحذفه ولا يكتب بديلًا.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة السوق (5))، تحققتُ في الكود، أُصلحت: التقييم المخفي لا يحذفه كاتبه، 409 `REVIEW_HIDDEN` «تقييمك مخفي بقرار فريق اعّرست، فما ينحذف ولا يظهر لأحد.»، والجوال لا يحذف التقييمات أصلًا (الطريق كان من الواجهة مباشرة). تحقق: في دخان التقييمات على خادم حقيقي: بعد «أخفِ» من الإدارة يحاول كاتبه الحذف ثم كتابة غيره؛ فشل أولًا («Missing expected rejection»: الحذف مر) ثم مر: الحذف 409 والتقييم باقٍ مخفيًا والكتابة الثانية 409
- درجة الأرشيف: 1 (الإشراف، سياسة المحتوى في Play)

### RA-BE-46: «ما صار» من المزود يغلق تقييم الزبون مهما كان السبب (`hasCompletedBookingWith` يطلب `notHappenedAt: ...
- الجزء: الخادم
- الخطورة: متوسطة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 501)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/marketplace/booking-aftercare.ts، backend/src/modules/marketplace/infrastructure/marketplace-booking.repository.ts (hasCompletedBookingWith)
- السبب الجذري: B-22 أغلق التقييم لكل «ما صار» ولم يفرّق بالسبب
- الحل الجذري: «ما حضرنا» (`WE_DID_NOT_ATTEND`) يبقي تقييم الزبون مفتوحًا والأسباب الأخرى تغلقه.
- الدليل: لا اختبار وحدة يذكر WE_DID_NOT_ATTEND (grep في backend/test: لا نتيجة)؛ الدخان `marketplace-smoke` وحده يثبته ولم يُشغَّل. الإصلاح المنسوب: a95a2614b. (تحقق 2026-11-30 على 05b3ca83c) حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). أُعيد التشغيل بتاريخ 2026-11-30: `npm run -s smoke:marketplace` ← rc=0، 122 نجح، 0 فشل. يفشل بدون الإصلاح (الطريق أ): عيب مزروع في worktree معزولة على 05b3ca83c («ما حضرنا» يغلق التقييم كبقية الأسباب: 121 نجح و1 فشل) ثم رجع الاختبار ينجح بعد التراجع عنه؛ الأوامر والنتائج والرقعة في docs/closure/evidence/RA-BE-46/planted-we-did-not-attend-closes-review/ (change.patch وcommand.txt وbase.txt وresult.txt). جواب القاعدة D على صف RA-BE-46 نفسه: لا بقية صريحة فيه؛ الكرت في الجوال («قيّمهم يستفيد غيرك») جزء جوال لم يُجرَّب هنا. نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-46/now/.
- إثبات الإغلاق: إعادة `npm run -s smoke:marketplace`.
- المرحلة: P-TEST
- معيار القبول: تقييم الزبون لا يُغلق بـ«ما حضرنا» من المزود.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة السوق (2))، تحققتُ في الكود، أُصلحت: «ما حضرنا» (`WE_DID_NOT_ATTEND`) يبقي التقييم مفتوحًا، والأسباب الأخرى (غياب الزبون، قوة قاهرة، قرار رسمي) تغلقه كما كان؛ وكرت الطلب في الجوال يقول عندها «قالوا إنهم ما حضروا. قيّمهم يستفيد غيرك.» بدل «كلّم الدعم» (D98). تحقق: في دخان السوق: «ما صار» لغياب الزبون يرفض التقييم، و«ما حضرنا» يقبله، ففشل أولًا ثم مر 122 من 122؛ واختبار الكرت في الجوال للسببين
- درجة الأرشيف: 2

### RA-BE-49: قفل المزود ليوم يترك طلبات الحجز في ذلك اليوم منتظرة: `blockDate` يرفض إن كان فيه حجز مؤكد فقط، ...
- الجزء: الخادم
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 503)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/marketplace/bookings.service.ts:500-519
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: المطلوب: قفل يوم فيه طلب منتظر ينبّه المزود أو يرفض الطلب المنتظر برسالة للزبون، فلا يبقى ينتظر حتى المهلة.
- الدليل: تحقق 2026-11-30 على 05b3ca83c: `blockDate` يرفض فقط حين `hasConfirmedBookingOn` (bookings.service.ts:508) ولا يلمس الطلبات المنتظرة، والملف لم يتغير في النافذة.
- إثبات الإغلاق: اختبار: طلب منتظر في يوم ثم قفل اليوم يعطي نتيجة معرّفة (رفض الطلب أو تنبيه).
- المرحلة: P-UX
- معيار القبول: قفل يوم فيه طلب حجز منتظر لا يترك الزبون ينتظر بلا ردّ.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة السوق (11))، تحققتُ في الكود، مفتوحة
- درجة الأرشيف: 3

### RA-BE-50: المزود يقرأ في لوحته أنه «مميز الآن» (`featured.active = startsAt <= now`، ...
- الجزء: الخادم
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 504)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/provider-dashboard/provider-dashboard.service.ts:2273
- السبب الجذري: لوحة المزود تقرأ المدة وحدها لا القاعدة الواحدة B-43
- الحل الجذري: المطلوب: `featured.active` في لوحة المزود يقرأ قاعدة الظهور الواحدة (حساب مستلَم وخدمة نشطة) لا المدة وحدها.
- الدليل: تحقق 2026-11-30 على 05b3ca83c: السطر 2273: `active: provider.featuredPeriod.startsAt.getTime() <= Date.now()` بلا شرط الحساب والخدمة، والملف لم يتغير في النافذة.
- إثبات الإغلاق: اختبار: مزود مميز وقف كل خدماته يرى `active: false` أو رسالة سببها.
- المرحلة: P-UX
- معيار القبول: لوحة المزود لا تقول «مميز الآن» لمن لا يراه الزبائن.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة السوق (8))، تحققتُ في الكود، مفتوحة
- درجة الأرشيف: 3

### RA-BE-52: العملة نص حر بلا قائمة ولا حد طول في الخدمات والباقات والعروض (`create/update-provider-service`، ...
- الجزء: الخادم
- الخطورة: منخفضة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 506)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/shared-kernel/money/currency.ts:9-16 (SUPPORTED_CURRENCIES)
- السبب الجذري: لا قائمة عملات واحدة في الخادم
- الحل الجذري: قائمة العملات الثلاث في الخادم (`SUPPORTED_CURRENCIES = [YER, SAR, USD]`) وغيرها 400 `UNSUPPORTED_CURRENCY`، وأُغلق الجزء الباقي من هذا البند بـRA-BE-149.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c: `node --test -r ts-node/register test/supported-currency.test.ts` من backend ← rc=0، نجح 4، فشل 0، متجاوز 0 حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق أ): عيب مزروع في worktree معزولة على 05b3ca83c (SUPPORTED_CURRENCIES وُسّعت بـEUR وXYZ فسقط اختباران في supported-currency) ثم رجع الاختبار ينجح بعد التراجع عنه؛ الأوامر والنتائج والرقعة في docs/closure/evidence/RA-BE-52/planted-currency-list-widened/ (change.patch وcommand.txt وbase.txt وresult.txt). الجزء المفتوح في الأرشيف (قائمة العملات الثلاث في الخادم) موجود: currency.ts:9 وقيد القاعدة WeddingPlan_currency_supported (ترحيل 20261125200000). نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-52/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: supported-currency.test.ts ينجح.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة السوق (13))، تحققتُ في الكود. نصفها أُصلح مع RA-BE-15: العملة صار لها حد 8 في كل هذه النماذج، والميزانية تشترط ثلاثة أحرف (`money-budget.service.ts`). مفتوح: قائمة العملات الثلاث في الخادم
- درجة الأرشيف: 3

### RA-BE-53: «الدفعة القادمة» أكبر من الباقي، والتذكير لا يُدفع: الاتفاق المدفوع كاملًا يلغي تذكيراته (R4)، أما ...
- الجزء: الخادم
- الخطورة: حرجة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 507)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/modules/finance/domain/payment-schedule-policy.ts:32، backend/src/modules/finance/infrastructure/money-picture.ts:313
- السبب الجذري: التذكير يحمل المبلغ الذي كتبه المستخدم، ولا شيء يقيسه بما بقي فعلًا
- الحل الجذري: التذكير المنتظر يطلب الأقل من مبلغه وما بقي على اتفاقه (`scheduleAmountDue`).
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c (الإصلاح a49c2e536): `node --test -r ts-node/register test/payment-schedule-due.test.ts` من backend ← rc=0، نجح 4، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/money-tab-rules.test.ts` من backend ← rc=0، نجح 32، فشل 0، متجاوز 0 حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على a49c2e536^ مع اختبارات a49c2e536، الأمر `TS_NODE_TRANSPILE_ONLY=true node --test -r ts-node/register test/payment-schedule-due.test.ts ` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط «RA-BE-53: «the next payment» in the money picture asks for what is left» (والثلاثة الأخرى بـTypeError لأن scheduleAmountDue جديدة فلا تُحتسب)؛ الحفظ docs/closure/evidence/RA-BE-53/parent-a49c2e536/. نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-53/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: payment-schedule-due.test.ts وmoney-tab-rules.test.ts ينجحان.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة المال (11))، تحققتُ في الكود، أُصلحت بقاعدة واحدة في المال (`scheduleAmountDue`): التذكير المنتظر يطلب الأقل من مبلغه ومما بقي على اتفاقه الآن، كما يقول نموذجه أصلًا (التذكير ملاحظة لا حجز، ويُقيَّد بالباقي) لكن عند القراءة والدفع لا عند الكتابة وحدها. تمر بها «الدفعة القادمة» في ملخص المال، والرئيسية وبنودها، وتذكيرات المواعيد (من حدّ المال نفسه، `finance-port.service.ts`)، وكل رد تذكير (`amountDue`، ومبلغه كما كُتب يبقى للتعديل)، والدفع يسجّل `amountDue`. وقاعدة الدفتر في ...
- درجة الأرشيف: مانع (رقم مال)

### RA-BE-54: بريد الملف الشخصي: `PATCH` الملف يقبل `email` والتطبيق لا يكتبه أبدًا (لا شاشة ترسله)، والعمود ...
- الجزء: الخادم
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 508)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/modules/identity/internal/profile/users.service.ts:219-246
- السبب الجذري: حقل بقي في النموذج بعد أن صار الدخول بالرقم
- الحل الجذري: المطلوب: الملف الشخصي لا يقبل `email` (التطبيق لا يكتبه) أو لا يكشف أن البريد مستعمل.
- الدليل: تحقق 2026-11-30 على 05b3ca83c: `updateMe` ما زال يقرأ `dto.email` ويرمي `ConflictException("Email is already registered")` عند التكرار (السطور 219 و246)، والملف لم يتغير في النافذة. لم يُنفَّذ طلب HTTP.
- إثبات الإغلاق: اختبار: PATCH الملف بحقل email لا يغيّر شيئًا ولا يرد 409 يكشف حسابًا.
- المرحلة: P-UX
- معيار القبول: تغيير الملف بحقل email لا يكشف وجود بريد في حساب آخر.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة الهوية (S1-1))، تحققتُ في الكود، مفتوحة: الملف لا يقبل البريد
- درجة الأرشيف: 3

### RA-BE-55: حدود الرموز لكل عنوان (10 في عشر دقائق، و50 في اليوم) تعدّ العنوان كاملًا ...
- الجزء: الخادم
- الخطورة: متوسطة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 509)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/modules/identity/internal/auth/auth.service.ts:3121-3129، backend/src/modules/identity/internal/auth/otp-dispatch-quota.service.ts
- السبب الجذري: المفتاح عنوان IP كما وصل
- الحل الجذري: حد العنوان يعدّ شبكة IPv6 /64 مرسِلًا واحدًا (مثبت باختبارين). الباقي: استعادة كلمة سر الإدارة (`requestAdminPasswordReset`) تستهلك `otpDispatchQuota.consume(phone, context)` بجمهور PUBLIC فتشارك الحد اليومي العام، بينما دخول الإدارة حصل على يوم خاص في الجولة الأخيرة (f8c3155d8، بعد الإنتاج).
- الدليل: تحقق 2026-11-30 على 05b3ca83c: أُعيد التشغيل: `node --test -r ts-node/register test/otp-dispatch-quota.test.ts` من backend ← rc=0، نجح 21، فشل 0، متجاوز 0. حد العنوان يعدّ شبكة IPv6 /64 مرسِلًا واحدًا (مثبت باختبارين). الباقي: استعادة كلمة سر الإدارة (`requestAdminPasswordReset`) تستهلك `otpDispatchQuota.consume(phone, context)` بجمهور PUBLIC فتشارك الحد اليومي العام، بينما دخول الإدارة حصل على يوم خاص في الجولة الأخيرة (f8c3155d8، بعد الإنتاج). جزء الاستعادة قائم في الإنتاج (الجمهور PUBLIC)، وجزء دخول الإدارة معالج في f8c3155d8 غير المنشور. أساس الخطورة (القاعدة E): أُصلح حد الشبكة IPv6؛ يبقى مشاركة استعادة كلمة سر الإدارة للحد اليومي فقط، ويحتاج استنزاف 150 رمزًا.
- إثبات الإغلاق: اختبار يفشل على الكود الحالي ويمر بعد الإصلاح، ويُسجَّل أمره ونتيجته وحفظه.
- المرحلة: P-LIVE
- معيار القبول: استعادة الإدارة تُحسب في يوم الإدارة لا في يوم الجمهور، ويثبته اختبار على otp-dispatch-quota.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة الهوية (S1-5))، تحققتُ في الكود، أُصلحت: حدود العنوان تعدّ مرسِلًا (`otpIpSubject`): IPv6 بشبكته ‎/64 مهما كُتب، وIPv4 المكتوب بصيغة IPv6 هو نفسه. تحقق: اختباران جديدان (عشرة رموز من عناوين مختلفة في شبكة واحدة ثم الحادي عشر يُرفض 429 وشبكة أخرى تمر؛ والصيغتان لعنوان IPv4 واحد تُعدّان معًا) فشلا أولًا ثم مرّا، وحدود الرموز 7 من 7. يبقى: إعادة كلمة سر الإدارة تشارك حد التطبيق اليومي، والحد العام نفسه (D92)
- درجة الأرشيف: 1 (توقف الدخول للجميع)

### RA-BE-57: تعارض مؤقت في القاعدة بعد أربع محاولات يصل المستخدم «الرمز خطأ أو انتهى» (`P2034` ← 400 ...
- الجزء: الخادم
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 511)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/modules/identity/internal/auth/auth.service.ts:1082-1088، :2654-2657، :2862-2865
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: المطلوب: تعارض مؤقت P2034 يرد 503 «حاول مرة ثانية» لا «الرمز خطأ».
- الدليل: تحقق 2026-11-30 على 05b3ca83c: ثلاثة مواضع ما زالت تحوّل P2034 إلى `OTP_INVALID_OR_EXPIRED` (400) أو `otpInvalid()`، والسطور لم تتغير في النافذة (git diff بلا P2034).
- إثبات الإغلاق: اختبار: P2034 مزيف من المعاملة يرد 503 برمز إعادة المحاولة.
- المرحلة: P-UX
- معيار القبول: تعارض مؤقت في القاعدة لا يقول لمن كتب رمزًا صحيحًا إنه خطأ.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة الهوية (3))، تحققتُ في الكود، مفتوحة: 503 «حاول مرة ثانية»
- درجة الأرشيف: 3

### RA-BE-58: الرقم الأجنبي بصيغتين: `+X` و`00X` يصيران `+X`، والأرقام وحدها تبقى `X` ...
- الجزء: الخادم
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 512)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/shared-kernel/phone/phone-normalizer.ts:37-42
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: المطلوب: صيغ الرقم الأجنبي كلها تطبّع إلى `+X`.
- الدليل: تحقق 2026-11-30 على 05b3ca83c: السطر 37-42: `+X` و`00X` تصيران `+X` والأرقام وحدها تبقى `X` (`return digits`)، والملف لم يتغير في النافذة. لم يُجرَّب تسجيل بالصيغتين.
- إثبات الإغلاق: اختبار وحدة: normalize("00441234567890") و("441234567890") يعطيان القيمة نفسها.
- المرحلة: P-UX
- معيار القبول: الرقم الأجنبي بأي صيغة يعطي مفتاحًا واحدًا في الحساب وفي حد الرموز.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة الهوية (3))، تحققتُ في الكود، مفتوحة
- درجة الأرشيف: 3

### RA-BE-59: تأكيد تغيير الرقم وكلمة سر التطبيق يفحصان `status` داخل المعاملة ولا يفحصان مهلة الحذف ...
- الجزء: الخادم
- الخطورة: منخفضة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 513)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/modules/identity/internal/auth/auth.service.ts:2106-2208، :1962-2044
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: تغيير الرقم صار يطلب رمز الرقم الحالي ويُبلغ الرقم القديم (`tellPreviousPhone`، RA-BE-141). الباقي: `confirmPhoneChange` و`setApplicationPassword` لا يفحصان `deletionScheduledFor` داخل المعاملة (يفحصان الحالة وحدها).
- الدليل: تحقق 2026-11-30 على 05b3ca83c: تغيير الرقم صار يطلب رمز الرقم الحالي ويُبلغ الرقم القديم (`tellPreviousPhone`، RA-BE-141). الباقي: `confirmPhoneChange` و`setApplicationPassword` لا يفحصان `deletionScheduledFor` داخل المعاملة (يفحصان الحالة وحدها). الباقي قائم: لا فحص deletionScheduledFor في المسارين.
- إثبات الإغلاق: اختبار يفشل على الكود الحالي ويمر بعد الإصلاح، ويُسجَّل أمره ونتيجته وحفظه.
- المرحلة: P-UX
- معيار القبول: طلب حذف يُحفظ بين الحارس والمعاملة يمنع تغيير الرقم وكلمة السر، ويثبته اختبار.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة الهوية (3) وS1-3)، تحققتُ في الكود، مفتوحة
- درجة الأرشيف: 3

### RA-BE-60: اسم الإدارة يصل في إشعارات الحذف وفي ملف البيانات المصدَّر: `account.name` و`User.email` بدل هوية ...
- الجزء: الخادم
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 514)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/modules/identity/infrastructure/data-request.repository.ts:101-109، backend/src/modules/identity/internal/profile/account-deletion.service.ts:284
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: المطلوب: ملف البيانات المصدَّر وإشعارات الحذف يقرآن هوية التطبيق (`appName`/`appEmail`) لا حقول الإدارة.
- الدليل: تحقق 2026-11-30 على 05b3ca83c: `findExportProfile` يختار `name` و`email` ويصدّرهما (data-export.service.ts:224-225)، وإشعارات الحذف تستعمل `account.name` (account-deletion.service.ts:284)، والملفان لم يتغيرا في النافذة.
- إثبات الإغلاق: اختبار: حساب إدارة مرتبط بحساب تطبيق يصدّر `appName` لا اسم الإدارة.
- المرحلة: P-UX
- معيار القبول: اسم الإدارة وبريدها لا يظهران في ملف بيانات التطبيق ولا في إشعارات الحذف.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة الهوية (3))، تحققتُ في الكود، مفتوحة
- درجة الأرشيف: 3 (خصوصية)

### RA-BE-61: حد البلاغات المفتوحة عن إجابات المساعد (20) يُعدّ ثم يُكتب بلا قفل ...
- الجزء: الخادم
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 515)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/modules/identity/infrastructure/assistant-report.service.ts:18-31
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: المطلوب: العدّ والكتابة تحت قفل أو قيد فريد يمنع تجاوز 20 بلاغًا مفتوحًا.
- الدليل: تحقق 2026-11-30 على 05b3ca83c: `recordAnswerReport` يعدّ ثم يكتب (`count` ثم `createMany`) بلا معاملة ولا قفل، والملف لم يتغير في النافذة.
- إثبات الإغلاق: اختبار تزامن: 25 بلاغًا متزامنًا من حساب واحد لا يتجاوز عدد المفتوح 20.
- المرحلة: P-UX
- معيار القبول: بلاغات متزامنة لا تتجاوز حد 20 مفتوحًا للحساب.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة الهوية (3))، تحققتُ في الكود، مفتوحة
- درجة الأرشيف: 3

### RA-BE-63: حفظ خطة الجوال في الحساب يُرفض للأبد حين فيها تذكير أكبر مما بقي على اتفاقه: الاستيراد يرد 400 ...
- الجزء: الخادم
- الخطورة: عالية
- الحالة: أُصلحت ولم يكتمل التحقق
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 530)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/modules/finance/domain/payment-schedule-policy.ts:49، backend/src/wedding-plans/wedding-plans.service.ts (الاستيراد)
- السبب الجذري: فحص الاستيراد كُتب قبل أن يصير التذكير «ما بقي»
- الحل الجذري: الاستيراد لا يرفض خطة فيها تذكير أكبر من الباقي؛ يأخذ التذكير بقيمة الاتفاق ويبقى التذكير ويطلب الباقي.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c: `node --test -r ts-node/register test/financial-ledger.test.ts` من backend ← rc=0، نجح 5، فشل 0، متجاوز 0. اختبار financial-ledger يحمل تعليقًا بأن سطر رفض الاستيراد غُيّر (RA-BE-63) لكن لا اختبار وحدة يثبت قبول الخطة؛ الدخان `onboarding-active-plan` يثبته، وشُغّل `npm run -s smoke:onboarding-active-plan` على قاعدة معزولة على 05b3ca83c ← rc=0، 62 نجح، 0 فشل، لكن لم يُزرع عيب في ترتيب كتابة التذكير يُفشله (الناقص). الإصلاح المنسوب: ba1f5d4d7. (تحقق 2026-11-30 على 05b3ca83c) حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). أساس الخطورة (القاعدة E): لا يضيع شيء: الخطة تبقى على الجوال، وتقع الحالة فقط حين تُسجَّل دفعة مباشرة بعد تذكير أكبر من الباقي.
- إثبات الإغلاق: `npm run -s smoke:onboarding-active-plan` ينجح (اتفاق مليون وتذكير 500 ألف ودفعة 800 ألف تُحفظ الخطة)، أو اختبار وحدة لخدمة الاستيراد.
- المرحلة: P-TEST
- معيار القبول: خطة جوال فيها تذكير أكبر من الباقي تُحفظ في الحساب.
- آخر حالة في الأرشيف: غير مذكور في المصدر
- درجة الأرشيف: مانع

### RA-BE-64: خطة جوال فيها أكثر من 200 ضيف لا تُحفظ في الحساب. الاستيراد يقبل 200 ضيف و300 مهمة و300 اتفاق ...
- الجزء: الخادم
- الخطورة: عالية
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 531)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/onboarding/dto/import-local-plan.dto.ts:264-294
- السبب الجذري: حدود الاستيراد لم تُطابق ما يصنعه الجوال (عدا البنود، J1-13)
- الحل الجذري: حدود الاستيراد تتبع ما تحمله الخطة (`PLAN_GUESTS_MAX` للضيوف، وحدود المهام والاتفاقات).
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c (الإصلاح ba1f5d4d7): `node --test -r ts-node/register test/local-plan-import.test.ts` من backend ← rc=0، نجح 5، فشل 0، متجاوز 0 حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق أ): عيب مزروع في worktree معزولة على 05b3ca83c (@ArrayMaxSize(200) بدل PLAN_GUESTS_MAX فسقط «the import takes as many guests as a plan holds…» في local-plan-import) ثم رجع الاختبار ينجح بعد التراجع عنه؛ الأوامر والنتائج والرقعة في docs/closure/evidence/RA-BE-64/planted-guest-limit-back-to-200/ (change.patch وcommand.txt وbase.txt وresult.txt). أساس الخطورة (القاعدة E): لا يضيع شيء: الخطة تبقى على الجوال، ويقع العيب فقط لخطة فيها أكثر من 200 ضيف أو 300 مهمة أو 300 اتفاق. نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-64/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: خطة بأكثر من 200 ضيف تُحفظ، ويثبته local-plan-import.test.ts مع حدود DTO.
- آخر حالة في الأرشيف: غير مذكور في المصدر
- درجة الأرشيف: مانع

### RA-BE-65: إعادة الحفظ بعد ضياع الرد تمسح ما أُضيف بعده. الاستيراد المكرر بالمعرّف نفسه يرجع الخطة الأولى كما ...
- الجزء: الخادم
- الخطورة: حرجة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 532)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/wedding-plans/wedding-plans.service.ts:483-490، mobile/lib/features/onboarding/screens/local_plan_migration_screen.dart
- السبب الجذري: الإعادة تفترض أن الخطة لم تتغير
- الحل الجذري: بصمة محتوى الخطة: الإعادة بالمحتوى نفسه ترجع الخطة نفسها، والمختلف 409، والجوال يعالج 409 ويحفظ خطة ثانية.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c (الإصلاح ff3359601): `node --test -r ts-node/register test/local-plan-import.test.ts` من backend ← rc=0، نجح 5، فشل 0، متجاوز 0. اختبارا الجوال للبند لم يُشغَّلا هنا. حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق أ): عيب مزروع في worktree معزولة على 05b3ca83c (isSameLocalPlanImport ترجع true دائمًا فسقط «a replay is the same save only when the stored fingerprint says so») ثم رجع الاختبار ينجح بعد التراجع عنه؛ الأوامر والنتائج والرقعة في docs/closure/evidence/RA-BE-65/planted-replay-always-same-save/ (change.patch وcommand.txt وbase.txt وresult.txt). اختبارا الجوال للبند لم يُشغَّلا هنا. ملاحظة: معيار قبول RA-BE-65 خادمي (local-plan-import.test.ts) ولا يشترط الجوال؛ اختبارا الجوال جزء من الحل ولم يُجرَّبا. نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-65/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: local-plan-import.test.ts ينجح (البصمة لا تتغير بترتيب العناصر، والإعادة المعروفة فقط).
- آخر حالة في الأرشيف: غير مذكور في المصدر
- درجة الأرشيف: مانع (ضياع بيانات)

### RA-BE-66: الحظر يوقف رسائل الدردشة فقط: طلب عرض جديد من العميل المحظور يعيد فتح المحادثة نفسها ويصل المزود ...
- الجزء: الخادم
- الخطورة: متوسطة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 533)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/marketplace/quote-request-creation.ts:173، backend/src/provider-dashboard/provider-dashboard.service.ts:1891
- السبب الجذري: الحظر بُني في الدردشة وحدها
- الحل الجذري: العروض والتعديلات على محادثة محظورة تُرفض 409 (RA-BE-169، مثبت). الباقي: طلب عرض جديد من عميل محظور يمر عبر `ensureConversationContext` (quote-request-creation.ts:173) بلا أي فحص حظر (grep: لا ذكر لـblock في الملف).
- الدليل: تحقق 2026-11-30 على 05b3ca83c: أُعيد التشغيل: `node --test -r ts-node/register test/provider-chat-logic.test.ts` من backend ← rc=0، نجح 11، فشل 0، متجاوز 0؛ `node --test -r ts-node/register test/quote-provider-notifications.test.ts` من backend ← rc=0، نجح 17، فشل 0، متجاوز 0. العروض والتعديلات على محادثة محظورة تُرفض 409 (RA-BE-169، مثبت). الباقي: طلب عرض جديد من عميل محظور يمر عبر `ensureConversationContext` (quote-request-creation.ts:173) بلا أي فحص حظر (grep: لا ذكر لـblock في الملف). الباقي قائم: quote-request-creation.ts لم يتغير في النافذة. أساس الخطورة (القاعدة E): الحظر يعمل في الدردشة والعروض والتعديلات (RA-BE-169)؛ يبقى طلب عرض جديد من محظور فقط.
- إثبات الإغلاق: اختبار يفشل على الكود الحالي ويمر بعد الإصلاح، ويُسجَّل أمره ونتيجته وحفظه.
- المرحلة: P-UX
- معيار القبول: طلب عرض جديد في محادثة محظورة من أي طرف يرد 409 برمز، ويثبته اختبار.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة الدردشة M2)، تحققتُ في الكود، مفتوحة. القرار المنطقي: الحظر يمنع كل تواصل جديد بين الطرفين (طلب، عرض، تعديل)، والقائم يبقى (D50)
- درجة الأرشيف: 1

### RA-BE-68: حجز البند يغلق كل مهمة مفتوحة مربوطة به، ومنها مهمة فتحها صاحبها بيده ...
- الجزء: الخادم
- الخطورة: عالية
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 535)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/modules/tasks/infrastructure/tasks-port.service.ts:296-304، ترحيل task_reopened_by_hand
- السبب الجذري: لا علامة لما غيّره صاحبه بيده
- الحل الجذري: إعادة فتح مهمة منتهية باليد تعلّمها `reopenedByHandAt` والحجز القائم لا يغلقها.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c (الإصلاح ترحيل 20261108120000_task_reopened_by_hand): `node --test -r ts-node/register test/task-links.test.ts` من backend ← rc=0، نجح 20، فشل 0، متجاوز 0 حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على d2b49872e^ مع اختبارات d2b49872e، الأمر `TS_NODE_TRANSPILE_ONLY=true node --test -r ts-node/register test/admin-own-listing.test.ts test/notification-mutation-atomicity.test.ts test/notification-contributor-scope.test.ts test/task-links.test.ts test/financial-integrity.test.ts test/erasure-ports.test.ts test/featured-placement.test.ts test/insights-owner-ports.test.ts ` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط «RA-BE-68: a finished task reopened by hand is marked, an open one moved by hand is not»؛ الحفظ docs/closure/evidence/RA-BE-68/parent-d2b49872e/. نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-68/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: task-links.test.ts ينجح (المهمة المعاد فتحها لا يغلقها الحجز).
- آخر حالة في الأرشيف: اكتُشفت (مراجعة المهام P5)، تحققتُ في الكود، مفتوحة أُصلحت (2026-11-08): ترحيل `20261108120000_task_reopened_by_hand` (عمود `reopenedByHandAt`، مثبت): إعادة فتح مهمة منتهية باليد تعلّمها، والحجز القائم لا يغلقها؛ تنمسح العلامة حين يسقط ذلك الحجز أو الدفعة أو تُربط المهمة من جديد، فالحجز التالي يغلقها كما قبل. تحقق: اختباران في `task-links.test.ts` (كسر الشرط يُفشل واحدًا)، ودخان المال على قاعدة حقيقية (`money-apis-smoke`): 87 من 87، وبكسر الإصلاح يفشل فحصه («عكس الدفعة اللي أكملته يرجّع ...
- درجة الأرشيف: 1

### RA-BE-74: رد الضيف على مناسبة لم يعد مدعوًا لها يرد 404، وصفحة الرد تعامل كل 404 «الرابط ما يشتغل» ...
- الجزء: الخادم
- الخطورة: متوسطة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 541)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/guests/guest-rsvp.service.ts:523-530، deploy/public-site/rsvp.js
- السبب الجذري: 404 واحد لمعنيين
- الحل الجذري: 409 `RSVP_EVENT_NOT_INVITED` للمناسبة التي لم تعد في الدعوة، والرابط الميت يبقى 404، والصفحة تعيد قراءة الدعوة.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c (الإصلاح b8da94025): `node --test -r ts-node/register test/guest-rsvp.test.ts` من backend ← rc=0، نجح 38، فشل 0، متجاوز 0؛ `node --test deploy/public-site/rsvp-page.test.mjs` ← نجح 23، فشل 0 حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على b8da94025^ مع اختبارات b8da94025، الأمر `TS_NODE_TRANSPILE_ONLY=true node --test -r ts-node/register test/guest-rsvp.test.ts ` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط «a reply to an event taken out of the invitation is a conflict…»؛ الحفظ docs/closure/evidence/RA-BE-74/parent-b8da94025/. يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على b8da94025^ مع اختبارات b8da94025، الأمر `node --test deploy/public-site/rsvp-page.test.mjs` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط «RA-BE-74: a reply to an event taken out of the invitation reloads it and says so»؛ الحفظ docs/closure/evidence/RA-BE-74/parent-b8da94025-mjs/. نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-74/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: guest-rsvp.test.ts وrsvp-page.test.mjs ينجحان.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة الضيوف G2)، تحققتُ من الطرفين، أُصلحت `b8da94025`: 409 `RSVP_EVENT_NOT_INVITED` «هذي المناسبة ما عادت في دعوتك.»، والرابط الميت يبقى 404؛ والصفحة تعيد قراءة الدعوة كما هي الآن بسطر «تغيّرت دعوتك قبل ما يوصل ردك، وهذي هي الحين.». تحقق: حالة في `guest-rsvp.test.ts`، و`rsvp-page.test.mjs` يشغّل `rsvp.js` نفسه (فشلت حالته على الصفحة القديمة)، وصار في البوابات تلقائيًا (`deploy//*.test.mjs`: 73 من 73)
- درجة الأرشيف: 2

### RA-BE-75: إصدار رابط الدعوة يعلّم الضيف «أُرسلت» قبل أي إرسال (`guest-rsvp.service.ts:303-308`، ...
- الجزء: الخادم
- الخطورة: متوسطة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 542)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/guests/guest-rsvp.service.ts:610-640 (settleInvitationSend)
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: D116: إصدار الرابط يجهّز إرسالًا ولا يعلّم الضيف مدعوًّا؛ لا يُعلَّم إلا حين يقول الشخص إنه أرسل (`settleInvitationSend`: SENT يحدّث الحالة). ملاحظة: الوصف الأصلي (`guest-rsvp.service.ts:303-308` يعلّم «أُرسلت» قبل الإرسال) لم يعد صحيحًا بعد إعادة التصميم.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c (الإصلاح 491a05cc1): `node --test -r ts-node/register test/guest-rsvp.test.ts` من backend ← rc=0، نجح 38، فشل 0، متجاوز 0 حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على 491a05cc1^ مع اختبارات 491a05cc1، الأمر `TS_NODE_TRANSPILE_ONLY=true node --test -r ts-node/register test/guest-rsvp.test.ts ` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط «the owner gets the guest's link and a WhatsApp text; only the hash is kept, and nothing is sent yet» و«D116: the link is the same on every send…» (وsettleInvitationSend بـTypeError لأنها جديدة فلا تُحتسب)؛ الحفظ docs/closure/evidence/RA-BE-75/parent-491a05cc1/. نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-75/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: guest-rsvp.test.ts ينجح (تسوية الإرسال بنتيجته).
- آخر حالة في الأرشيف: اكتُشفت (مراجعة الضيوف G3)، تحققتُ من الخادم ومن الورقة (`guest_send_sheet.dart:41-68`)، مفتوحة
- درجة الأرشيف: 2

### RA-BE-79: حظر جهة العميل للجهة كلها: أي عضو يدير المزودين يرفع حظرًا وضعه صاحب الخطة ويُمسح اسم واضعه ...
- الجزء: الخادم
- الخطورة: متوسطة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 546)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/conversations/conversation-policy.ts:114-140، backend/src/modules/messaging/infrastructure/conversations.repository.ts:147-168
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: حظر جهة العميل لصاحبه (`customerSideBlockedById`) ولا يرفعه غيره (403 `CONVERSATION_BLOCKED_BY_OTHER`)، وبهذا اتُّخذ القرار الذي كان البند ينتظره.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c: `node --test -r ts-node/register test/provider-chat-logic.test.ts` من backend ← rc=0، نجح 11، فشل 0، متجاوز 0 حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق أ): عيب مزروع في worktree معزولة على 05b3ca83c (شرط 403 معطَّل في customerSideBlockWrite فيرفع أي عضو حظر غيره فسقط «RA-BE-169: only the one who blocked lifts the block» في provider-chat-logic) ثم رجع الاختبار ينجح بعد التراجع عنه؛ الأوامر والنتائج والرقعة في docs/closure/evidence/RA-BE-79/planted-customer-block-lifted-by-anyone/ (change.patch وcommand.txt وbase.txt وresult.txt). نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-79/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: provider-chat-logic.test.ts ينجح (CONVERSATION_BLOCKED_BY_OTHER).
- آخر حالة في الأرشيف: اكتُشفت (مراجعة الدردشة M5)، تحققتُ في الكود، مفتوحة (يحتاج قرار من يرفع حظر من)
- درجة الأرشيف: 2

### RA-BE-81: إرسال رسالة عبر HTTP بلا حد لكل حساب غير الحد العام (1000 في الدقيقة لكل عنوان، ...
- الجزء: الخادم
- الخطورة: متوسطة
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 548)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/conversations/conversation-policy.ts:39 (MESSAGE_RATE_LIMITED)، backend/test/provider-status-access.test.ts:428
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: 30 رسالة في الدقيقة لكل حساب تُعدّ من القاعدة في معاملة الإرسال، وفوقها 429 `MESSAGE_RATE_LIMITED`.
- الدليل: لا اختبار وحدة لـMESSAGE_RATE_LIMITED (grep في backend/test: لا نتيجة)؛ provider-status-access.test.ts يذكر العدّ في تعليق فقط، والإثبات في دخان لم يُشغَّل. الإصلاح المنسوب: 104491984. (تحقق 2026-11-30 على 05b3ca83c) حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). أُعيد التشغيل بتاريخ 2026-11-30: `npm run -s smoke:conversation-unification` ← rc=0. يفشل بدون الإصلاح (الطريق أ): عيب مزروع في worktree معزولة على 05b3ca83c (حد 30 رسالة في الدقيقة رُفع 1000 ضعف: rc=1) ثم رجع الاختبار ينجح بعد التراجع عنه؛ الأوامر والنتائج والرقعة في docs/closure/evidence/RA-BE-81/planted-no-per-account-message-limit/ (change.patch وcommand.txt وbase.txt وresult.txt). بقايا الأرشيف: (1) حد القناة الحية 20 يُصفَّر بإعادة الاتصال: زالت، البوابة backend/src/conversations/conversations.gateway.ts:157,195 لا تحمل إلا join وread ولا إرسال عبر القناة. (2) «رسالة جديدة تُرسل قبل رسائل تنتظر على الجوال فيتغير ترتيبها»: ما زالت حاضرة (mobile/lib/features/chat/providers/chat_provider.dart:373 يرسل مباشرة دون فحص الصندوق المنتظر)؛ قديمة وليست من هذا الإصلاح.
- إثبات الإغلاق: ترتيب الرسائل المنتظرة في chat_provider.dart (بند جوال) ثم إعادة الدخان.
- المرحلة: P-TEST
- معيار القبول: حساب يرسل أكثر من 30 رسالة في الدقيقة يأخذ 429 `MESSAGE_RATE_LIMITED`.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة الدردشة M7)، تحققتُ في الكود، أُصلحت: 30 رسالة في الدقيقة لكل حساب، يُعدّ من القاعدة نفسها في معاملة الإرسال (فهرس `[senderUserId, createdAt]` موجود)، لا لكل عنوان شبكة لأن شبكات الجوال اليمنية تجمع جوالات كثيرة خلف عنوان؛ وفوقها 429 `MESSAGE_RATE_LIMITED` بنص عربي و`retryAfterSeconds`. ووُجد معه في الجوال: الدردشة كانت تحذف أي رسالة يرد عليها الخادم بـ4xx، ومنها 429؛ صار «ليس الآن» (408 و429 و401 الذي لم يعالجه التجديد) قاعدة واحدة في `ApiException.isNotNow` يقرؤها طابور العمل ...
- درجة الأرشيف: 2

### RA-BE-83: استيراد خطة الجوال يُسقط بصمت الضيف الثاني على رقم واحد (`createMany … skipDuplicates`، ...
- الجزء: الخادم
- الخطورة: متوسطة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 550)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/wedding-plans/wedding-plans.service.ts:862-880، backend/src/modules/guests/infrastructure/guests-port.service.ts:52-58
- السبب الجذري: اكتُشفت (مراجعة التخطيط P10)، أُصلحت (2026-11-08): الضيف الثاني على رقم مأخوذ يبقى باسمه بلا رقم، ورقمه في ملاحظته («رقمه نفس رقم أبو محمد: …»)، فلا يضيع أحد والقيد «ضيف لكل رقم» باقٍ. تحقق: الدخان: «أبو محمد» بالرقم و«أم محمد» بلا رقم وملاحظتها فيها الرقم
- الحل الجذري: الضيف الثاني على رقم مأخوذ يبقى باسمه بلا رقم ورقمه في ملاحظته فلا يضيع أحد.
- الدليل: قُرئ الكود فوجد الإصلاح (الضيف الثاني على رقم مأخوذ يُحفظ بلا رقم وملاحظته «رقمه مطابق لرقم …»)، لكن لا اختبار وحدة له (grep عن sharesWith وعن النص في backend/test وscripts/smoke: لا نتيجة)؛ الإثبات في دخان لم يُشغَّل. الإصلاح المنسوب: ba1f5d4d7. (تحقق 2026-11-30 على 05b3ca83c) حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). أُعيد التشغيل بتاريخ 2026-11-30: `npm run -s smoke:onboarding-active-plan` ← rc=0، 62 نجح، 0 فشل. يفشل بدون الإصلاح (الطريق أ): عيب مزروع في worktree معزولة على 05b3ca83c (الضيف الثاني يحمل الرقم نفسه فيُسقطه skipDuplicates: 59 نجح و3 فشل) ثم رجع الاختبار ينجح بعد التراجع عنه؛ الأوامر والنتائج والرقعة في docs/closure/evidence/RA-BE-83/planted-duplicate-phone-kept-silently-dropped/ (change.patch وcommand.txt وbase.txt وresult.txt). نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-83/now/.
- إثبات الإغلاق: إعادة `npm run -s smoke:onboarding-active-plan`.
- المرحلة: P-TEST
- معيار القبول: استيراد ضيفين على رقم واحد لا يُسقط أحدهما.
- آخر حالة في الأرشيف: غير مذكور في المصدر
- درجة الأرشيف: 2

### RA-BE-84: حذف مناسبة يحذف ردود كل ضيوفها عليها (`onDelete: Cascade` في `GuestEventInvite`، ...
- الجزء: الخادم
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 551)، evidence/archive-open-ids/result.txt
- الملفات: backend/prisma/schema/guests.prisma:138، backend/src/wedding-plans/plan-events.controller.ts:119
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: المطلوب: حذف مناسبة فيها ردود يُنبّه عدد الردود أو يمنع الحذف، أو يحتفظ بالردود.
- الدليل: تحقق 2026-11-30 على 05b3ca83c: `planEvent ... onDelete: Cascade` (guests.prisma:138) فحذف المناسبة يحذف ردود ضيوفها. بحثت في mobile/lib عن استدعاء حذف مناسبة فلم أجد (الجوال لا يحذف مناسبات اليوم)، فالأثر قائم على استدعاء مباشر للمسار `DELETE ...:eventId`.
- إثبات الإغلاق: اختبار: حذف مناسبة لها ردود يرد تحذيرًا أو 409، أو لا يحذف الردود.
- المرحلة: P-UX
- معيار القبول: حذف مناسبة لها ردود لا يمحو الردود بصمت.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة التخطيط P12)، تحققتُ من القيد؛ لم أتحقق بعد من غياب التأكيد في الجوال
- درجة الأرشيف: 2

### RA-BE-85: `null` صريح في حقل اختياري يصير 500 (`@IsOptional` يمرره): `{"name":null}` لضيف أو مجموعة أو خطة أو ...
- الجزء: الخادم
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 552)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/guests/guests.service.ts:1402-1406، backend/src/guests/dto/update-guest.dto.ts
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: المطلوب: `null` الصريح في حقل اختياري يُرفض 400 أو يُعامل كغائب.
- الدليل: تحقق 2026-11-30 على 05b3ca83c: جُرّب 2026-11-30: `plainToInstance(UpdateGuestDto, {name:null})` ثم `validate` ← 0 أخطاء (`@IsOptional` يمرر null)، ثم `requiredName(null)` يستدعي `value.trim()` (guests.service.ts:1406) فيرمي TypeError ← 500. الأمر: `node -r ts-node/register probe85.tmp.ts` من backend (ملف مؤقت حُذف؛ الحفظ في docs/closure/evidence/RA-BE-85/).
- إثبات الإغلاق: اختبار HTTP: PATCH ضيف بـ`{"name":null}` يرد 400 لا 500.
- المرحلة: P-UX
- معيار القبول: null في أي حقل اختياري يرد 400 برمز تحقق ولا يصل 500.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة الضيوف G4 والتخطيط P16)، تحققتُ من سلوك `@IsOptional` ومن الدوال، مفتوحة
- درجة الأرشيف: 3

### RA-BE-88: بلاغ ثانٍ عن محادثة يرجع البلاغ «مفتوحًا» ويكتب سببه فوق قرار الفريق (`upsert … update: { reason, ...
- الجزء: الخادم
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 555)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/modules/messaging/infrastructure/conversations.repository.ts:187-195
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: المطلوب: بلاغ ثانٍ من المبلِّغ نفسه لا يعيد فتح بلاغ أُغلق ولا يكتب فوق سببه وقرار الفريق.
- الدليل: تحقق 2026-11-30 على 05b3ca83c: `reportConversation` يستعمل `upsert` بـ`update: { reason, status: 'OPEN' }` (السطر 190) فيعيد فتح البلاغ المغلق ويستبدل سببه؛ والملف لم يتغير في النافذة.
- إثبات الإغلاق: اختبار: بلاغ أُغلق ثم بلاغ ثانٍ من المبلِّغ يُنشئ صفًّا جديدًا أو يبقى مغلقًا بسببه.
- المرحلة: P-UX
- معيار القبول: بلاغ ثانٍ لا يمحو سبب البلاغ الأول ولا قرار الفريق عليه.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة الدردشة M10)، تحققتُ في الكود، مفتوحة
- درجة الأرشيف: 3

### RA-BE-89: `starterTaskService(key)` يقرأ كائنًا عاديًا بالمفتاح (`task-starter-services.ts:21`)، ...
- الجزء: الخادم
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 556)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/tasks/task-starter-services.ts:20-22، backend/src/tasks/tasks.service.ts:1232
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: المطلوب: البحث بالمفتاح في جدول بلا نموذج (`Object.hasOwn` أو Map).
- الدليل: تحقق 2026-11-30 على 05b3ca83c: جُرّب 2026-11-30: `starterTaskService("constructor")` و`("toString")` ترجعان `function` (لا null)، فيمرر `tasks.service.ts:1232` الدالة إلى `finance.findItemForService` كأنها اسم خدمة. الأمر في docs/closure/evidence/RA-BE-89/command.txt. لم يُتتبع الخطأ النهائي حتى 500 (DTO يسمح بـstarterKey حتى 120 حرفًا).
- إثبات الإغلاق: اختبار: إنشاء مهمة بـ`starterKey: "constructor"` يرد 201 بلا ربط لا 500.
- المرحلة: P-UX
- معيار القبول: starterKey غير معروف لا يغيّر سلوك الربط ولا يرمي.
- آخر حالة في الأرشيف: اكتُشفت (مراجعة المهام P15)، تحققتُ من القراءة؛ لم أتحقق بعد من أن المسار يصل 500
- درجة الأرشيف: 3

### RA-BE-90: جسم طلب أكبر من 100 كيلوبايت أو ليس JSON، على أي مسار، يرد 500 «Internal server error» بلا سبب، ...
- الجزء: الخادم
- الخطورة: متوسطة
- الحالة: أُصلحت وتحقق إصلاحها
- حالة الإنتاج: مُصلحة في الإنتاج
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 557)، evidence/archive-open-ids/result.txt
- الملفات: backend/src/platform/http/global-exception.filter.ts
- السبب الجذري: فلتر الأخطاء لا يعرف أخطاء قارئ الجسم (لها `type` و`status` وليست `HttpException`)
- الحل الجذري: فلتر الأخطاء يرد على أخطاء قارئ الجسم بحالتها (413 `REQUEST_TOO_LARGE`، 400/415 `REQUEST_BODY_INVALID`).
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c (الإصلاح ba1f5d4d7): `node --test -r ts-node/register test/global-exception-filter.test.ts` من backend ← rc=0، نجح 6، فشل 0، متجاوز 0 حالة الإنتاج: الإصلاح أو اختباره موجود في a3e6fe82d (git cat-file وgit merge-base --is-ancestor). يفشل بدون الإصلاح (الطريق ب): في worktree معزولة على ba1f5d4d7^ مع اختبارات ba1f5d4d7، الأمر `TS_NODE_TRANSPILE_ONLY=true node --test -r ts-node/register test/local-plan-import.test.ts test/global-exception-filter.test.ts ` (بلا فحص أنواع لأن عميل Prisma المولَّد يطابق 05b3ca83c) فسقط «a body too large or not JSON keeps its 4xx status, an Arabic reason and a code»؛ الحفظ docs/closure/evidence/RA-BE-90/parent-ba1f5d4d7/. نتيجة «ينجح الآن» (النقطة 1) محفوظة في docs/closure/evidence/RA-BE-90/now/.
- إثبات الإغلاق: إعادة تشغيل الأوامر المذكورة في الدليل بعد كل تغيير يمس الملفات المذكورة، وتبقى خضراء.
- المرحلة: P-REVIEW
- معيار القبول: global-exception-filter.test.ts ينجح.
- آخر حالة في الأرشيف: اكتُشفت (2026-11-08)، أُصلحت: الفلتر يرد على أخطاء قارئ الجسم بحالتها (413 `REQUEST_TOO_LARGE`، 400/415 `REQUEST_BODY_INVALID`) وجملة عربية. تحقق: اختبار الفلتر (وشيء يشبهها فقط يبقى 500)، والدخان: 413 لطلب كبير بلا جلسة
- درجة الأرشيف: 2

### RA-TS-01: نحو 700 صورة فشل golden متروكة في 12 مجلد `failures/` (مستثناة من git)
- الجزء: الفحوص
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: لا تنطبق
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 453)، evidence/archive-open-ids/result.txt
- الملفات: mobile/test/**/failures/ (مستثناة في .gitignore:16)
- السبب الجذري: بقايا تشغيلات قديمة
- الحل الجذري: المطلوب: فحص يحذف مجلدات failures قبل التشغيل أو لا يتركها، فلا تُحتسب أدلة قديمة.
- الدليل: تحقق 2026-11-30 على 05b3ca83c: عدّ 2026-11-30: 15 مجلد `failures/` فيها 910 ملفًا في mobile/test (أمر find ثم عدّ). مستثناة من git (.gitignore:16) فلا أثر على المستودع، وأثرها محلي على الجهاز.
- إثبات الإغلاق: سكربت أو خطوة في gates تحذف failures قبل flutter test، والعدّ بعد التشغيل الأخضر 0.
- المرحلة: P-TEST
- معيار القبول: بعد تشغيل أخضر لا يبقى مجلد failures.
- آخر حالة في الأرشيف: اكتُشفت، تحقق أنها لا تعني عطلًا (خط الأساس أخضر)، وحُذفت المجلدات محليًا
- درجة الأرشيف: 3

### RA-TS-02: اختبار أمني للخادم يُتجاوز على ويندوز ولا يعمل في أي مكان ما دام CI متوقفًا
- الجزء: الفحوص
- الخطورة: متوسطة
- الحالة: أُصلحت ولم يكتمل التحقق
- حالة الإنتاج: لا تنطبق
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 521)، evidence/archive-open-ids/result.txt
- الملفات: backend/test/openwa-credential-file.test.ts:118، .github/workflows/ci.yml:23-43
- السبب الجذري: الاختبار يحتاج صلاحيات ملفات POSIX، والجولة كلها على ويندوز
- الحل الجذري: الاختبار الذي يُتجاوز على ويندوز يعمل في لينكس: جوب backend في CI على ubuntu-latest يشغّل `npm test`.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c (الإصلاح 05b3ca83c): `node --test -r ts-node/register test/openwa-credential-file.test.ts` من backend ← rc=0، نجح 4، فشل 0، متجاوز 1 (وفي حاوية لينكس node:24-alpine: 5 من 5). آخر تشغيل أخضر لـCI على main: 46306348482 بتاريخ 2026-11-29 (gh run list)؛ وأحدث تشغيل (46319058765) لم يبدأ بسبب الفوترة (NEW-350)، فلا يُحسب CI دليلًا حاليًا. الناقص لإكمال القاعدة A: شُغّل الاختبار في حاوية لينكس (5 من 5) لكن CI معطّل بالفوترة (NEW-101)، فلا CI أخضر يثبت أنه يعمل تلقائيًا، وهذا شرط معيار القبول.
- إثبات الإغلاق: جوب backend في CI أخضر على main بعد حل NEW-101 يشغّل openwa-credential-file.test.ts بلا تجاوز.
- المرحلة: P-REVIEW
- معيار القبول: الاختبار ينجح في حاوية لينكس (5 من 5)، وجوب backend في CI أخضر على main.
- آخر حالة في الأرشيف: تحقق (2026-11-07): شُغّل في حاوية لينكس (`node:24-alpine`) على الكود الحالي: `openwa-credential-file.test.ts` كاملًا 5 من 5، منها الاختبار المتجاوز (ملف الاعتماد يرفض الصلاحيات الواسعة والروابط الرمزية). أمر التشغيل صار بوابة مكتوبة قبل كل إصدار في `docs/qa/README.md`
- درجة الأرشيف: 2

### RA-TS-10: 54 اختبار جوال تفشل على صندوق لينكس السحابي وتمر كلها على ويندوز؛ والخطة جعلت قائمتها شرطًا («لا ...
- الجزء: الفحوص
- الخطورة: متوسطة
- الحالة: لم يُتحقق منها
- حالة الإنتاج: لم يُتحقق منها
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 1772)، evidence/archive-open-ids/result.txt
- الملفات: mobile/test (54 اختبارًا)، .github/workflows/ci.yml:147-179
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: السبب غير معروف بنص الأرشيف.
- الدليل: تحقق 2026-11-30 على 05b3ca83c: لم يُتحقق: يحتاج تشغيل اختبارات الجوال على لينكس (الجوب `mobile` في CI)، ولا صندوق لينكس ولا مجموعة اختبارات الجوال الكاملة في هذه المرحلة (Flutter يُسلسل ولا walks ولا محاكي).
- إثبات الإغلاق: تشغيل `flutter test --exclude-tags golden` في جوب `mobile` في CI على آخر main وقراءة عدد الفاشل (الأرشيف: 54 على صندوق سحابي).
- المرحلة: P-TEST
- معيار القبول: قائمة الفاشل على لينكس معروفة بالاسم وسببها، أو صفر.
- آخر حالة في الأرشيف: مفتوحة: السبب في الصندوق غير معروف. القائمة صارت تنقص فقط ولا تعذر فشلًا على ويندوز (`AGENTS.md`)، والدمج يشغّل الكل على ويندوز
- درجة الأرشيف: 2

### RA-TS-20: CI لا يبني نسخة إصدار (`ci.yml` بلا `appbundle --release` ولا `test-android-release-config.mjs`)، ...
- الجزء: الفحوص
- الخطورة: عالية
- الحالة: أُصلحت جزئيًا
- حالة الإنتاج: لا تنطبق
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 708)، evidence/archive-open-ids/result.txt
- الملفات: .github/workflows/ci.yml:144-179، scripts/supply-chain-contract.test.mjs
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: CI يشغّل عقود النشر وسلسلة التوريد وحارس إعداد الإصدار واختبارات الجوال بثلاث مناطق زمنية. الباقي: `flutter test --exclude-tags golden` (ci.yml:179) ما زال يسقط اختبارات الجولدن، ولا بناء AAB موقّع ولا `integration_test/` في CI (تعليق ci.yml:144-145 يقول إنها «الخطوات التالية»).
- الدليل: تحقق 2026-11-30 على 05b3ca83c: أُعيد التشغيل: `node --test scripts/supply-chain-contract.test.mjs` ← نجح 6، فشل 0. CI يشغّل عقود النشر وسلسلة التوريد وحارس إعداد الإصدار واختبارات الجوال بثلاث مناطق زمنية. الباقي: `flutter test --exclude-tags golden` (ci.yml:179) ما زال يسقط اختبارات الجولدن، ولا بناء AAB موقّع ولا `integration_test/` في CI (تعليق ci.yml:144-145 يقول إنها «الخطوات التالية»).
- إثبات الإغلاق: اختبار يفشل على الكود الحالي ويمر بعد الإصلاح، ويُسجَّل أمره ونتيجته وحفظه.
- المرحلة: P-TEST
- معيار القبول: جوب CI يبني AAB موقّعًا ويشغّل integration_test، وجوب golden على ويندوز، وكلها خضراء.
- المتطلب الخارجي: أسرار توقيع الإصدار وقرار إعادة رسم الصور المرجعية العشرين على ويندوز (رشاد).
- آخر حالة في الأرشيف: أُصلح جزئيًا (`scripts/supply-chain-contract.test.mjs`): CI صار يشغّل كل عقود النشر وسلسلة التوريد، وحارس إعداد الإصدار (`test-android-release-config.mjs`) بلا بناء ولا توقيع، واختبارات الجوال في UTC وAsia/Aden وAmerica/Los_Angeles. لم يُنفَّذ بعد (يحتاج رشاد): وظيفة golden على ويندوز (غير حاجبة حتى إعادة رسم الصور العشرين ثم تُحوَّل حاجبة)، ووظيفة المحاكي لـ`integration_test/`، وبناء AAB الموقّع (أسرار التوقيع)
- درجة الأرشيف: عالية

### RA-TS-23: ساعتان: `lib` يقرأ `DateTime.now()` مباشرة 97 مرة فلا يغطيه `pinAppClock`؛ ...
- الجزء: الفحوص
- الخطورة: متوسطة
- الحالة: أُصلحت ولم يكتمل التحقق
- حالة الإنتاج: لم يُتحقق منها
- المصدر: docs/archive/RELEASE_AUDIT.md (السطر 711)، evidence/archive-open-ids/result.txt
- الملفات: mobile/test/core/utils/app_clock_only_test.dart
- السبب الجذري: غير مذكور في المصدر
- الحل الجذري: كل قراءة ساعة في `lib` صارت `appNow()` ويفشل الفحص عند أي `DateTime.now` جديد؛ أربعة مواضع بالساعة الحقيقية بسبب مكتوب. ملاحظة: عبارة «يبقى بالساعة الحقيقية أربعة مواضع» استثناءات مكتوبة بأسبابها وفي القائمة التي يفحصها الاختبار نفسه (grep عدّ DateTime.now() في mobile/lib: 4). جواب بقايا الأرشيف (القاعدة D): «صور تحتاج إعادة رسم على ويندوز» (assistant_answer.png وصور now_tasks): لوحات golden لم تُشغَّل هنا؛ assistant_answer.png تغيّرت لاحقًا في a7e43372d؛ ومواضع الساعة الأربعة الحقيقية مكتوبة الأسباب في القائمة التي يفحصها الاختبار.
- الدليل: أُعيد التشغيل بتاريخ 2026-11-30 على 05b3ca83c: `flutter test test/core/utils/app_clock_only_test.dart` من mobile ← All tests passed (rc=0) سبب حالة الإنتاج: إصلاح في الجوال: لا يصير «في الإنتاج» إلا بإصدار APK. الناقص لإكمال القاعدة A: app_clock_only_test نجح، ولم يُجرَّب بإدخال DateTime.now جديد في lib؛ الإنتاج للجوال: لا سجل للحفظ الذي بُنيت منه نسخة التطبيق الموزعة؛ يُسأل رشاد.
- إثبات الإغلاق: إدخال DateTime.now() في mobile/lib وفشل الفحص.
- المرحلة: P-REVIEW
- معيار القبول: app_clock_only_test ينجح.
- آخر حالة في الأرشيف: أُصلح (`mobile/test/core/utils/app_clock_only_test.dart`): كل قراءة ساعة في `lib` صارت `appNow()` (98 موضعًا) ويفشل الفحص عند أي `DateTime.now` جديد؛ يبقى بالساعة الحقيقية أربعة مواضع بسبب مكتوب فوق كل واحد (معرّف سطر لا يتكرر مع ساعة مثبتة: `funding_api`، `chat_provider`، `money_budget_screen.rows`؛ وقت تعديل ملف: `aarast_image_disk_cache`). في الاختبارات صار `appNow()` بدل `DateTime.now()` في 39 ملفًا، وحُذف المقارن المتسامح من `now_home_test`. صور تحتاج إعادة رسم على ويندوز: ...
- درجة الأرشيف: متوسطة

### NEW-350: كل وظائف CI على الفرع لا تبدأ بسبب فوترة الحساب (13 وظيفة فشلت في ثانيتين)
- الجزء: الاختبارات والبنية
- الخطورة: عالية
- الحالة: مكررة
- مكرر من: NEW-101
- حالة الإنتاج: لا تنطبق
- المصدر: evidence/NEW-350/result.txt
- الملفات: .github/workflows/ci.yml
- السبب الجذري: GitHub لا يبدأ الوظائف: «recent account payments have failed or your spending limit needs to be increased» (ملاحظة الوظائف في التشغيل 46319058765، دفع 2026-11-29T22:40:08Z على phase/audit-remediation-2026-11-29)
- الحل الجذري: تسوية الدفع أو رفع حد الإنفاق في إعدادات الفوترة للحساب، ثم إعادة تشغيل CI على الفرع
- الدليل: تحقق 2026-11-30 على 05b3ca83c: `gh run view 46319058765` ← 13 وظيفة فشلت في 2-3 ثوانٍ كلها بالملاحظة نفسها؛ `gh run list --limit 5` يبين آخر تشغيل أخضر على main هو 46306348482 (2026-11-29) وأن الأحدث فشل. الحفظ في docs/closure/evidence/NEW-350/.
- إثبات الإغلاق: `gh run list --limit 3` على الفرع يعرض تشغيلًا كاملًا بوظائفه (backend وmobile وadmin-web وsecrets-scan) أخضر بعد تسوية الفوترة
- المرحلة: P-RELEASE
- معيار القبول: آخر تشغيل CI على الفرع يبدأ كل وظائفه وتنجح، وتُسجَّل نتيجته في الدليل
