# إعدادات اعّرست (أسماء فقط)

آخر تحديث: 29 نوفمبر 2026 · للمشغّل التقني

هذه **أسماء** الإعدادات ومعناها. القيم سرية: لا تُكتب في هذا المستودع ولا
تُرسل في محادثة. مكانها:

- الخادم: `/opt/aarast/app/.env` على خادم الإنتاج (صلاحية `0600`). هذا الملف
  يملأ `${...}` في `deploy/aws/compose.yml` فقط: الإعداد الذي لا يمرّره قسم
  `backend` هناك لا يصل إلى الخادم.
- طرق الدخول (D139): في AWS SSM تحت `/aarast/sign-in/`، يكتبها
  `pwsh -File deploy/aws/sign-in-settings.ps1`، ويقرؤها كل نشر.
- بناء التطبيق: متغيرات بيئة على جهاز البناء، أو `mobile/android/key.properties`
  (غير محفوظ في git) لمفتاح التوقيع.
- القائمة الكاملة لما يقرؤه الخادم مع شرح كل اسم: `backend/.env.example`، واختبار
  `backend/test/env-example-coverage.test.ts` يفشل إن نقص منها اسم.

## الخادم

| الاسم | المعنى | من أين |
|---|---|---|
| `AWS_REGION` | منطقة AWS | ثابت (`eu-central-1`) |
| `AARAST_API_HOST` / `AARAST_ADMIN_HOST` / `AARAST_SITE_HOST` | عناوين الخادم ولوحة الإدارة والموقع | الدومين |
| `AARAST_DIRECT_API_IP` | عنوان IPv4 العام الثابت لاتصال API عبر HTTPS دون DNS؛ ليس سرًا | مخرج `PublicIp` من بنية AWS |
| `AARAST_MEDIA_BUCKET` | حاوية S3 للصور | مخرجات بنية AWS |
| `OPENWA_LINK_TARGET` | المستخدم والخادم لنفق OpenWA | ثابت مؤقت |
| `POSTGRES_DB` | اسم قاعدة البيانات | ثابت |
| `POSTGRES_OWNER_USER` / `POSTGRES_OWNER_PASSWORD` | مالك قاعدة البيانات | يُولَّد على الخادم |
| `AARAST_DB_MIGRATOR_USER` / `AARAST_DB_MIGRATOR_PASSWORD` / `AARAST_DB_MIGRATOR_DATABASE_URL` | حساب تطبيق التحديثات | يُولَّد على الخادم |
| `AARAST_DB_RUNTIME_USER` / `AARAST_DB_RUNTIME_PASSWORD` / `AARAST_DB_RUNTIME_DATABASE_URL` | حساب التشغيل اليومي (صلاحيات أقل) | يُولَّد على الخادم |
| `JWT_ACCESS_SECRET` | منه تُشتق مفاتيح التوقيع لكل غرض (RA-BE-149)؛ تغييره يُخرج الجميع | يُولَّد على الخادم |
| `AUTH_LOGIN_THROTTLE_PEPPER` | حماية عدّاد محاولات الدخول | يُولَّد على الخادم |
| `CONTRIBUTION_ACTOR_REF_SECRET` | مفتاح مرجع المشارك في سجل المساهمات (RA-BE-176)؛ الخادم لا يقلع بدونه ولا بقيمة أقصر من 32 حرفًا أو فيها `replace-with` أو `change-me` أو `example`، وتغييره يفصل ما سجّله الشخص قبله عمّا بعده | يُولَّد على الخادم |
| `METRICS_TOKEN` | رمز قراءة `/metrics` | يُولَّد على الخادم |
| `SENTRY_DSN` | إرسال أعطال الخادم إلى Sentry (فارغ = متوقف) | حساب Sentry |
| `PUSH_NOTIFICATIONS_ENABLED` / `FIREBASE_PROJECT_ID` | إشعارات الجوال؛ مفتاح الخدمة يُحفظ في AWS SSM لا في الملف | حساب Firebase |
| `ANTHROPIC_API_KEY` | مفتاح المساعد الذكي (فارغ = المساعد متوقف) | حساب Anthropic |
| `AARAST_ASSISTANT_MODEL` | نموذج المساعد (الافتراضي `claude-opus-5-5`؛ المقبول أيضًا `claude-sonnet-5-5` و`claude-haiku-5-5`) | قرار |
| `AARAST_ASSISTANT_DAILY_LIMIT` | أسئلة المساعد لكل حساب في اليوم (الافتراضي 10) | قرار |
| `AARAST_ASSISTANT_MONTHLY_BUDGET_USD` | سقف إنفاق المساعد الشهري بالدولار (الافتراضي 30) | قرار |
| `AARAST_ASSISTANT_USER_MONTHLY_USD` | سقف إنفاق المساعد الشهري لكل حساب بالدولار (الافتراضي 1)؛ عند بلوغه يتوقف ذلك الحساب وحده حتى أول الشهر (RA-BE-165) | قرار |
| `FIREBASE_EXPECTED_PROJECT_ID` | مشروع Firebase المتوقع؛ مفتاح خدمة لمشروع آخر يوقف الإقلاع بدل أن يرسل إشعارات باسمه | حساب Firebase |
| `OTP_GLOBAL_DAILY_LIMIT` | عدد رموز واتساب للتطبيق كله في اليوم (الافتراضي 150)، يحمي الرقم من الحظر (D92) | قرار |
| `MIN_CLIENT_CONTRACT` | أقدم عقد تطبيق يخدمه الخادم (الافتراضي 0 يخدم الكل)؛ النسخ الأقدم ترى «حدّث التطبيق» (D93، OPERATIONS.md) | قرار عند كل كسر |
| `ADMIN_FIREBASE_PROJECT_ID` / `AUTH_ADMIN_FIREBASE_WEB_API_KEY` / `AUTH_ADMIN_FIREBASE_APP_ID` / `AUTH_ADMIN_FIREBASE_PROVIDERS` | دخول لوحة الإدارة بـGoogle أو Apple عبر مشروع Firebase للوحة (D139 (8))؛ الأخير `google` أو `apple` أو كلاهما بفاصلة | حساب Firebase |

### طرق الدخول (D139، من SSM)

كل طريقة تتوقف ما دامت قيمها فارغة، والطريقة نصف المضبوطة توقف النشر.

| الاسم | المعنى | من أين |
|---|---|---|
| `AUTH_GOOGLE_CLIENT_IDS` | معرّفات عملاء OAuth (أندرويد وويب) مفصولة بفاصلة؛ يُبنى التطبيق بمعرّف الويب في `AARAST_GOOGLE_SERVER_CLIENT_ID` | Google Cloud |
| `AUTH_EMAIL_SMTP_URL` / `AUTH_EMAIL_FROM` | خادم البريد (`smtp://` أو `smtps://` مع بياناته) والمرسل لرموز البريد | مزوّد البريد |
| `AUTH_APPLE_CLIENT_ID` / `AUTH_APPLE_TEAM_ID` / `AUTH_APPLE_KEY_ID` / `AUTH_APPLE_PRIVATE_KEY` / `AUTH_APPLE_TOKEN_KEY` | دخول Apple: الخمسة معًا أو لا شيء؛ الأخير يشفّر رموز Apple المحفوظة | عضوية Apple |

يُستحسن أيضًا وضع حد إنفاق شهري من لوحة Anthropic نفسها، كضمان ثانٍ فوق
سقف التطبيق.

## بناء تطبيق Android

| الاسم | المعنى |
|---|---|
| `AARAST_API_BASE_URL` | عنوان الخادم الذي يتصل به التطبيق |
| `AARAST_INVITE_HOST` | دومين روابط الدعوات وتأكيد الحضور |
| `AARAST_PUBLIC_ORIGIN` | أصل الروابط الذي يكتبه الخادم (`INVITE_PUBLIC_ORIGIN`)، `https://<الدومين>` بلا مسار؛ مضيفه يجب أن يساوي `AARAST_INVITE_HOST` وإلا يفشل فحص الإصدار (RA-OP-30) |
| `AARAST_FIREBASE_API_KEY` / `AARAST_FIREBASE_APP_ID` / `AARAST_FIREBASE_MESSAGING_SENDER_ID` / `AARAST_FIREBASE_PROJECT_ID` | ربط الإشعارات (من ملف `google-services.json` لمشروع Firebase) |
| `AARAST_SENTRY_DSN` / `AARAST_SENTRY_TRACES_SAMPLE_RATE` | أعطال التطبيق إلى Sentry |
| `SENTRY_AUTH_TOKEN` / `SENTRY_ORG` / `SENTRY_PROJECT` / `SENTRY_RELEASE` | رفع رموز الأعطال إلى Sentry عند بناء نسخة المتجر؛ `bundleRelease` يشترطها |
| `AARAST_GOOGLE_SERVER_CLIENT_ID` | معرّف عميل الويب في Google Cloud؛ بدونه لا يظهر زر Google في التطبيق ولو كان مفعّلًا على الخادم |
| `AARAST_ENVIRONMENT` | اسم البيئة في التطبيق (`production` لنسخة المتجر) |
| `AARAST_SUPPORT_WHATSAPP` | رقم واتساب فريق الدعم بالصيغة الدولية (`+<رمز الدولة><الرقم>`، أرقام فقط)، يظهر في «المساعدة». رقم الفريق الحقيقي من صاحب المشروع؛ نسخة المتجر (`bundleRelease`) تفشل بدونه أو مع مثال التوثيق (RA-ST-09) |
| `AARAST_ANDROID_APPLICATION_ID` | معرّف التطبيق (الافتراضي `com.aarast.aarast_mobile`) |
| `AARAST_ANDROID_APP_LABEL` | اسم التطبيق تحت الأيقونة (الافتراضي "اعّرست") |
| `AARAST_ANDROID_STORE_FILE` / `AARAST_ANDROID_STORE_PASSWORD` / `AARAST_ANDROID_KEY_ALIAS` / `AARAST_ANDROID_KEY_PASSWORD` | مفتاح توقيع التطبيق |
