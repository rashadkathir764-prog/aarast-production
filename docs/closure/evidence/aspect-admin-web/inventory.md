# جرد لوحة الإدارة (admin-web) على 05b3ca83c

المصدر: `admin-web/src/App.tsx` (المسارات)، `admin-web/src/layout/adminNavigation.ts` (القائمة)، `backend/src/admin/admin.controller.ts` و`admin-audit.controller.ts` و`backend/src/catalogs/catalogs.controller.ts` (الصلاحيات في الخادم).

## الأدوار (الخادم هو المرجع: `backend/src/modules/backoffice/domain/admin-permissions.ts`)
- SUPER_ADMIN: كل الصلاحيات الخمس عشرة.
- OPERATIONS: DASHBOARD_READ وREPORTS_READ وقراءة وكتابة المستخدمين والمزودين والخدمات والكتالوج، مع REVIEWS_READ وCONVERSATION_REPORTS_READ فقط. بلا REVIEWS_WRITE ولا CONVERSATION_REPORTS_WRITE ولا AUDIT_READ.
- MODERATOR: DASHBOARD_READ وPROVIDERS_READ وREVIEWS_READ/WRITE وCONVERSATION_REPORTS_READ/WRITE.
- SUPPORT: قراءة فقط: DASHBOARD وUSERS وPROVIDERS وSERVICES وCATALOG.
- AUDIT_READ لا يملكه إلا SUPER_ADMIN. الواجهة تنسخ التعداد نفسه في `features/auth/adminPermissions.ts` وتأخذ قائمة صلاحيات المستخدم من الخادم (`adminPermissions`)، فلا جدول أدوار ثانٍ فيها.

## الصفحات: المسار | الوظيفة | صلاحية الواجهة | الخادم
- `/login`: دخول بالهاتف وكلمة السر ورمز واتساب، أو بالبريد/Google/Apple | عامة | `POST auth/admin/login` و`login/complete` و`login/email` و`login/provider` و`password-reset/*` (حد 10 في الدقيقة).
- `/account/sign-in`: طرق الدخول (ربط وفك البريد وGoogle وApple) | جلسة إدارة فقط | `GET/POST auth/admin/methods/*` (JwtSessionGuard).
- `/`: الصندوق (طوابير الإجراءات) | DASHBOARD_READ | `admin/dashboard/stats` DASHBOARD_READ؛ `conversation-reports` و`assistant-reports` CONVERSATION_REPORTS_READ؛ `portfolio-items` PROVIDERS_READ؛ `reviews` REVIEWS_READ؛ `data-requests` USERS_READ. الواجهة تطلب كل طابور بحسب صلاحية الكتابة (`useQueueCounts.ts`).
- `/reports`: تقارير السوق | REPORTS_READ | `admin/reports/success` و`reports/overview`.
- `/providers/applications` و`/:id`: طلبات الانضمام | PROVIDERS_READ | `providers/applications`؛ approve وreject وrequest-changes PROVIDERS_WRITE.
- `/providers` و`/:id`: دليل المزوّدين وتفاصيلهم | PROVIDERS_READ | `providers` GET؛ suspend وactivate وverify وunverify والإنشاء PROVIDERS_WRITE.
- `/providers/listed`: ملفات بلا حساب (المطالبات) | PROVIDERS_READ | `provider-claims` GET؛ approve وreject PROVIDERS_WRITE.
- `/profile-changes`: تعديلات ملفات المزودين المعتمدين | PROVIDERS_READ | `provider-profile-changes` GET؛ decision PROVIDERS_WRITE.
- `/services`: الخدمات | SERVICES_READ | `services` GET؛ POST وPATCH وDELETE SERVICES_WRITE.
- `/featured`: الباقات والظهور المميز | PROVIDERS_READ | `featured-periods` GET؛ المنح والإنهاء PROVIDERS_WRITE.
- `/users` و`/:id`: المستخدمون | USERS_READ | `users` GET؛ activate وdisable USERS_WRITE.
- `/data-requests`: الحذف المعلق وتنزيل البيانات | USERS_READ | `data-requests` GET؛ restore USERS_WRITE.
- `/conversation-reports`: بلاغات المحادثة وإجابات المساعد | CONVERSATION_REPORTS_READ | القرار CONVERSATION_REPORTS_WRITE.
- `/reviews`: التقييمات | REVIEWS_READ | status وreply-status وDELETE REVIEWS_WRITE.
- `/photos`: صور المعرض المعلقة | PROVIDERS_READ | `portfolio-items` GET PROVIDERS_READ؛ decision REVIEWS_WRITE، وزر القرار تحت `Can REVIEWS_WRITE` فهو متسق.
- `/bookings`: الحجوزات، قراءة فقط | PROVIDERS_READ | `bookings` GET.
- `/categories` و`/cities` و`/reference-catalogs` و`/administrative-areas`: الكتالوج | CATALOG_READ | الكتابة CATALOG_WRITE.
- `/audit-logs`: سجل التدقيق | AUDIT_READ | `admin/audit-logs` GET فقط.
- `/admin` يعيد إلى `/`، و`/providers/new` و`/cities/new` و`/services/new` تعيد إلى القوائم، وأي مسار آخر صفحة 404.

مطابقة الواجهة للخادم: كل مسار في الواجهة يطلب صلاحية القراءة نفسها لنقاط الخادم التي يستدعيها، ولم أجد صفحة مخفية في الواجهة ومسموحة في الخادم لدور لا يجب أن يراها. الحارس في الخادم: `JwtSessionGuard` ثم `AdminGuard` (يشترط role=ADMIN وadminMfa وsessionScope=admin) ثم `AdminPermissionGuard` الذي يرفض أي نقطة بلا صلاحية معلنة. المصفوفة كاملة في `backend/test/http-routes-admin-permission-matrix.test.ts` وتفشل إذا أُضيف مسار بلا صف.

## الجلسة والأمان
- رمز الوصول في ذاكرة الصفحة فقط (`platform/api/client.ts`)، ولا `localStorage` ولا `sessionStorage` في كود الواجهة. التجديد بكعكة `aarast_admin_refresh`: httpOnly وSameSite=strict وsecure في الإنتاج ومسارها `/api/v1/auth/admin` (`auth.controller.ts:530-537`).
- عمر الجلسة 12 ساعة ثابتة من الدخول (`refresh-token-policy.ts:8`)، ورمز الوصول 15 دقيقة، والجهاز الموثوق كعكة منفصلة بالخصائص نفسها لثلاثين يومًا ومسجلة في الخادم.
- الحماية من CSRF: SameSite=strict، ونقاط التجديد والخروج تقرأ الكعكة فقط، وبقية النقاط تتطلب Bearer من الذاكرة.
- العامل الثاني: رمز واتساب لكل دخول بالهاتف إلا الجهاز الموثوق؛ واستعادة كلمة السر بواتساب أيضًا (معروف: RA-AD-26).
- ترويسات nginx: CSP وHSTS وX-Frame-Options DENY وnosniff وPermissions-Policy، وCache-Control no-store للصفحة (`admin-web/nginx.conf`).
- تجديد الجلسة بين التبويبات بقفل مشترك وقناة بث (RA-AD-04)، وانتهاء الجلسة يعيد إلى صفحة الدخول برسالة «انتهت جلسة الإدارة».

## سجل التدقيق
- معترض عام (`APP_INTERCEPTOR` في `app.module.ts:109-112`) يكتب ثلاث مراحل (محاولة ونجاح وفشل) لكل POST وPUT وPATCH وDELETE يبدأ مساره بـ`/admin` ومعه دور إدارة، ويرفض الطلب إن تعذرت كتابة «المحاولة». يحفظ السبب (`reason` أو `note`) وقبل/بعد لمن يسجلهما.
- لا يُكتب شيء لقراءات البيانات الشخصية (معروف: RA-AD-23)، ولا لأي طلب كتابة على مسارات `auth/admin` تحت `/api/v1` (الدخول، التجديد، استعادة كلمة السر، ربط وفك طرق الدخول) لأن مسارها لا يبدأ بـ`/admin` (NEW-890).
- الاحتفاظ سنتان والسجل لا يُعدَّل ولا يُحذف قبلها (RA-BE-179).

## الحالات في الصفحات
- تحميل وخطأ مع إعادة محاولة (`DeskRetry`) وفراغ: موجودة في الصفحات. انتهاء الجلسة: معالج مركزي. عطل في الرسم: `ErrorBoundary` مع إعادة تحميل. بلا صلاحية: إعادة صامتة إلى `/` (NEW-892).
- الطوابير تقرأ كل الصفحات حتى ألف صف (`everyPage`، RA-AD-07).

## الاتجاه والاتساق
- `index.html`: `lang="ar" dir="rtl"`. في CSS ثلاثة مواضع بخصائص فيزيائية (`desk.css:1122` و`1233` و`globals.css:183`)، وكلها تعمل في تطبيق عربي فقط، فلا أثر على المستخدم اليوم ولا بند لها. لا استخدام لأيقونات الأسهم في الواجهة.
- مكونات المكتب مشتركة في `design_system/Desk.tsx`.

## الاختبارات
- admin-web: 38 ملفًا و304 اختبارًا ناجحة (الصفحات الرئيسية والقائمة والعميل وErrorBoundary). عقود المعمارية: 41 ناجحًا.
- الخادم (قائمة، لم تُشغَّل هنا): `http-routes-admin-permission-matrix` و`admin-rbac-audit` و`admin-mutation-authorization` و`admin-audit-interceptor` و`admin-session-window` و`admin-trusted-device` و`admin-auth-session-security` و`admin-password-recovery`.
- بلا اختبار: `AdminMethodsPage.tsx` و`admin-methods.ts` (NEW-891)، والمسار `/profile-changes` غير مدرج في `scripts/route-smoke.mjs`.

## المتطلبات والقرارات
- الدخول والجلسة: RA-AD-04 وRA-AD-05 وRA-AD-11 (D97)؛ الاحتفاظ بالتدقيق Q-45؛ الصندوق D95 وRA-AD-27؛ الصور n07؛ الحذف n06 وD63؛ الحجوزات a12؛ المطالبات a07؛ الظهور a17؛ تعديلات الملفات Q-39؛ بلاغات العمليات Q-50 وD124.
