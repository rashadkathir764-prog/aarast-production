# دراسة: الأرقام الدولية في أعرست (تصميم بلا كود)

- التاريخ: 2026-12-05، على الفرع `phase/audit-remediation-2026-11-29` (قراءة فقط: لم يُشغَّل اختبار، ولم يُتصل بخادم، ولم تُقرأ بيانات الإنتاج).
- القرار الملزم: D158 (يلغي D152 وDEC-86): كل رقم دولي صحيح مدعوم في التطبيق والخادم واللوحة؛ اختيار الدولة (اليمن افتراضًا)، وتحقق صحيح، وتخزين E.164، ومعالجة المخزن بلا فقد حساب ولا تكراره. وD143: كل ترحيل يعمل معه الكود السابق.
- البنود: NEW-924، RA-BE-58، RA-MO-229، Q-12، والرأي المستقل في DEC-86 (`docs/closure/DECISIONS_PENDING.md:1078`).
- اختصارات: «ط» = `backend/src/shared-kernel/phone/phone-normalizer.ts`، «ج» = `mobile/lib/core/phone/phone_number_utils.dart`، «خ» = `backend/src/modules/identity/internal/auth/auth.service.ts`.

## 1. الجرد: كل ما يمس الرقم اليوم

العدد: نحو 260 موضعًا في نحو 85 ملفًا: في الخادم 47 نداءً لـ`PhoneNormalizer` في 9 ملفات، و39 حقل رقم في 31 ملف DTO، و13 عمودًا، و7 كتابات نصية بلا تطبيع، و11 موضع نقل وحصة وبحث؛ وفي الجوال 127 نداءً في 48 ملفًا فوق ملفات `core/phone` الأربعة؛ وفي اللوحة 9 مواضع عرض و4 خانات.

### 1.1 الخادم: القاعدة نفسها

| الموضع | القاعدة اليوم |
|---|---|
| ط:19-41 | يحوّل الأرقام العربية والفارسية، ويحذف المسافات والشرطة والأقواس، ويقبل `+` أو `00` أو أرقامًا وحدها |
| ط:105-117 | يُقرأ يمنيًا: ما بدأ بـ`967`، وأي عشرة أرقام أولها صفر، وأي تسعة أرقام؛ والمحلي 8 أو 9 أرقام بلا شرط بادئة. فرقم سعودي محلي `05xxxxxxxx` يصير `+9675xxxxxxxx` (NEW-924) |
| ط:36-40 | غير اليمني: `+X` أو `00X` يصير `+X`؛ وبلا بادئة يبقى أرقامًا وحدها بلا `+` (RA-BE-58: رقم واحد بصيغتين، فحسابان وحصتا رموز) |
| ط:60-76 | `lookupVariants`: صيغ البحث القديمة (`00967…`، `967…`، `0…`، المحلي؛ و`00X` و`X`) |
| ج:186-204 | الجوال أضيق: اليمني تسعة أرقام أولها 7 فقط، و`requireYemeni` يرفض كل ما سواه (ج:83). فالقاعدتان مختلفتان، وهذا أصل NEW-924 |

### 1.2 الخادم: المستعملون

| الموضع | ما يفعله |
|---|---|
| خ:673، :904، :918-919، :1529-1541، :2067، :2114، :2355، :2381، :2568، :2698، :2938-2970، :3033-3042، :3125-3137، :3434 | الدخول والتسجيل وتغيير الرقم وربطه وطلب الرمز واستعادة المدير والحذف العام: `normalizeRequired` ثم البحث بالصيغ |
| `backend/src/modules/identity/infrastructure/auth-user.repository.ts:15-18` | يبحث بالصيغة الموحدة أولًا ثم بالصيغ القديمة (قاعدة قديمة قد تحمل `7xxxxxxxx` و`+9677xxxxxxxx` معًا، خ:1535-1538) |
| `identity-user-port.service.ts:86`، `:96` | بحث المستخدم بالصيغ (الدعوة بالرقم) |
| `modules/collaboration/internal/sharing.service.ts:658`، `:1418`، `:1717`، `:1754`، `:2058`، `:2094`، `:2352`؛ `invite-access.service.ts:39`، `:60` | الدعوة والمشارك: `PlanInvite.normalizedPhone` ومطابقة رقم الحساب برقم الدعوة (`areEquivalent`) |
| `guests/guests.service.ts:493`، `:1206`، `:1284`؛ `guests.repository.ts:266` | الضيف: الرقم والموحد شيء واحد، والتكرار في الخطة بالموحد |
| `wedding-plans/wedding-plans.service.ts:744`، `:790`، `:870` | استيراد خطة الجوال: يطبّع رقم الطرف والمصدر والضيف؛ ورقم المسؤول عن المهمة لا (`:852-853`) |
| `tasks/tasks.service.ts:222`، `:1133`؛ `wedding-costs/wedding-costs.service.ts:352`، `:672`، `:1831`؛ `money/funding-sources.service.ts:153`، `:200` | رقم المسؤول والطرف والمصدر يُحفظ نصًا كما كُتب، بلا تطبيع ولا تحقق: نفس الحقل يُطبَّع في الاستيراد ولا يُطبَّع في الكتابة الحية |
| `marketplace/marketplace.service.ts:455-459` | طلب العرض: `contactPhone` كما كُتب و`contactNormalizedPhone` موحدًا |
| `provider-dashboard/provider-dashboard.service.ts:300-342`، `:440`، `:781-785`؛ `modules/marketplace/public/provider-claim-phone.ts:12`؛ `provider-dashboard.repository.ts:411` | طلب المزوّد ومطالبته بملف مُدرج بالرقم، ورقمه وواتسابه |
| `admin/admin-mutation-executor.ts:65-80`؛ `marketplace-admin.repository.ts:518` | الإدارة تُدرج مزوّدًا برقمه، وتمنع رقمًا مستعملًا بالصيغ |
| `modules/identity/infrastructure/identity-admin.service.ts:128`، `:176` | بحث اللوحة عن حساب: `contains` على النص الخام؛ `0777…` أو رقم بمسافات لا يجد `+967777…` |
| `platform/otp-transport/openwa-transient-text.ts:47-48`، `:72` | الرمز إلى معرّف واتساب من الأرقام على نطاق `c.us`؛ يشترط 8 إلى 15 رقمًا، فيصلح لأي دولة عدا أرقام قليلة أقصر من 8 خانات |
| `platform/otp-transport/whatsapp-otp.channel.ts:43` | القناة الرسمية: الأرقام وحدها، تصلح لأي دولة |
| `modules/identity/internal/auth/otp-dispatch-quota.service.ts:318-360`؛ `login-throttle.service.ts:130` | حصص الرموز ومحاولات الدخول مفتاحها الرقم الموحد؛ فصيغتان لرقم واحد = حصتان (RA-BE-58) |
| `modules/collaboration/public/contribution-snapshot.builder.ts:60-62` | حارس يمنع الرقم في سجل المساهمات؛ نمطه الثاني يمني (`967`، ثم 7) |
| DTO: `request-otp.dto.ts:5-8`، `login.dto.ts:8`، `register.dto.ts:13`، `complete-registration.dto.ts:24`، `change-phone.dto.ts:16`، `:23`، `create-plan-invite.dto.ts:27-31`، `create-shared-member.dto.ts:21`، `request-invite-otp.dto.ts:7`، `create-guest.dto.ts:23-26`، `create-quote-request.dto.ts:51-54`، `apply-provider.dto.ts:46-49`، `update-provider-profile.dto.ts:29`، `:34`، `admin-listed-provider.dto.ts:9-16`، `create-task.dto.ts:25-27` وغيرها | `IsString` وطول 40 (32 في الإدراج) وحده؛ لا تحقق دولة في أي DTO. ورقم المهمة بلا حد طول (`create-task.dto.ts:25-27`) |

### 1.3 قاعدة البيانات

| العمود | القيد |
|---|---|
| `User.phone` (`backend/prisma/schema/identity.prisma:73`) | فريد على النص الخام (`20260602181910_init_user_model/migration.sql:23`)؛ فـ`7xxxxxxxx` و`+9677xxxxxxxx` يعيشان معًا |
| `Guest.phone` و`normalizedPhone` (`guests.prisma:34-35`، `:67`) | فريد في الخطة، وقيد يساويهما (`20260726030000_enforce_unique_guest_phone/migration.sql:136-143`)؛ ذلك الترحيل نقل قاعدة ط إلى SQL حرفًا بحرف (`:14-78`) |
| `PlanInvite.phone`، `normalizedPhone` (`collaboration.prisma:211-212`، `:241`) | فهرس، وفهرس جزئي على الموحد (`20261125130000_search_and_invite_indexes/migration.sql:48-49`) |
| `Provider.phone`، `whatsapp` (`marketplace.prisma:104-105`) | بلا قيد فريد؛ المنع في الكود |
| `QuoteRequest.contactPhone`، `contactNormalizedPhone` (`marketplace.prisma:277-278`، `:317`) | فهرس |
| `WeddingTask.responsiblePhone` (`tasks.prisma:20`)، `WeddingCost.partyPhone` (`finance.prisma:116`)، `FundingSource.sourcePhone` (`finance.prisma:240`) | نص حر |
| `OtpCode.phone` (`identity.prisma:344`)، `LoginThrottle`، `OtpDispatchQuota` | عابرة (دقائق وأيام)؛ لا تحتاج ترحيلًا |

الصيغ التي تكتبها البذور والاختبارات: `+9677xxxxxxxx` (نحو 170) وتسعة أرقام وحدها (نحو 150) وبمسافات (8) وبأرقام عربية (1)؛ ولا رقم خليجي في `backend/test` (NEW-924).

### 1.4 الجوال

| الموضع | القاعدة اليوم |
|---|---|
| `mobile/lib/core/phone/yemeni_phone_normalizer.dart:3-55` | `normalizeYemeniPhone` يرمي لغير اليمني؛ والرسالة «نقبل الأرقام اليمنية فقط حاليًا.» (`:47-55`) |
| ج:39-111 | `analyze`: اليمني «صحيح»، وغير اليمني «تحذير» يُحفظ كما كُتب (`:99-110`)، وما بدأ بصفر وطوله 10 فأقل «غير صحيح» (`:210`) |
| ج:133-170 | العرض: اليمني بمجموعات (`:220-223`)، وغيره كما كُتب؛ والمقارنة بالصيغة الموحدة |
| `mobile/lib/core/experience_v3/aarast_journey_entry.dart:420-552` | `JourneyPhoneField`: «+967» ثابت لا يُختار (`:494-503`)، وتلميح `7XX XXX XXX`، وحذف `967` من اللصق (`:861-882`)، والتجميع ثلاثًا لتسعة أرقام فقط (`:887-930`). في ست شاشات: `login_screen.dart:182`، `register_screen.dart:210`، `provider_register_screen.dart:111`، `reset_password_screen.dart:150`، `account_code_form.dart:123`، `invite_decision_screen.dart:544` |
| `mobile/lib/features/auth/data/auth_repository.dart:196-574`، `:1077`؛ `auth_controller.dart:138` | كل طلب هوية يمر بـ`normalizeYemeniPhone`؛ والمقارنة به ترمي لرقم أجنبي |
| `mobile/lib/shared/widgets/contact_phone_field.dart:15-100` | خانة رقم التواصل، تلميح `77xxxxxxx`؛ في `guest_form_sheet.dart:345`، `create_task_components.dart:114`، `edit_provider_profile_screen.dart:165` |
| `settings/widgets/change_phone_sheet.dart:106-116`، `sharing/widgets/add_participant_sheet.dart:336-343` | خانة خام، ورفض «اكتب رقم جوال يمني صحيح» |
| `finance/screens/cost_form_screen.pieces.dart:195`، `finance/widgets/funding_widgets.dart:476`؛ `finance_api.costs.dart:501-502`، `funding_api.dart:82` | رقم الطرف والمصدر يُرسل نصًا كما كُتب |
| `sharing/data/sharing_api.dart:297-300`، `marketplace/data/marketplace_api.dart:1620-1623`، `provider_portal/providers/provider_dashboard_provider.dart:1767` | الدعوة وطلب العرض ورقم المزوّد: يمني فقط |
| `core/contacts/contact_picker_service.dart:121-151` | الاستيراد: أول رقم يمني في بطاقة الاسم، وإلا الأول؛ والرقم الخليجي المحلي يصير «غير صحيح» (RA-MO-229) |
| `core/phone/phone_links.dart:5-16`، `phone_message_links.dart:25-37` | `wa.me` بالأرقام بلا `+`، ولا رابط لرقم بلا دولة؛ و`tel:` و`sms:` |
| `sharing/models/participant_access.dart:147-155`، `support/screens/support_screen.dart:195-203`، `core/widgets/aarast_phone_text.dart:31` | العرض: يحذف `+967` لليمني، والعزل LTR موجود (ج:144-156) |

### 1.5 اللوحة

`admin-web/src/design_system/Desk.tsx:299-306` (`phoneSpaced`: اليمني ثلاثًا بلا مفتاح، وغيره كما خُزن)، في `UsersPage.tsx:138`، `UserDetailsPage.tsx:95`، `DataRequestsPage.tsx:134`، `:145`، `ProviderApplicationsPage.tsx:60`، `ProviderClaimsPage.tsx:151`، `:175`، `ServicesPage.tsx:197`، `ConversationReportsPage.tsx:193`. والخانات: `LoginPage.tsx:154` و`:416-421` (الرقم كما كُتب)، و`AddListedProviderCard.tsx:91`، `:102` (رقم المزوّد وواتسابه)، والبحث (1.2).

## 2. القواعد المستهدفة

1. **المدخل**: كل خانة رقم = مفتاح دولة يُختار (اليمن افتراضًا) + الرقم الوطني. لصق أو تعبئة تلقائية تبدأ بـ`+` أو `00` (بأرقام عربية أو لاتينية، بمسافات أو شرطات) تغيّر الدولة إلى دولة الرقم وتضع الباقي في الخانة؛ فلا يُقرأ رقم دولي بالدولة المختارة أبدًا. وصفر البادئة الوطنية يُحذف بالمكتبة لا بقاعدة مكتوبة.
2. **ما يرسله التطبيق الجديد**: E.164 دائمًا (`+9665…`). فالخادم لا يخمّن دولة لرقم من التطبيق الجديد، ولا حقل جديد في أي DTO، ولا رفع لرقم العقد (`api_contract.dart:8`).
3. **الخادم**: ما بدأ بـ`+` أو `00` يُقرأ دوليًا. والرقم الوطني بلا مفتاح (التطبيقات القديمة، والطلب المباشر) يُقرأ بدولة اليمن وحدها؛ فإن لم يصح يمنيًا رُفض في الهوية، ولا يُعاد تفسيره بدولة أخرى. فـ`05xxxxxxxx` بلا مفتاح يُرفض بدل أن يصير `+9675…`، و`+9665xxxxxxxx` (أو اختيار السعودية في التطبيق) سعودي.
4. **صنفان من الرقم، بدالتين في ط**:
   - **رقم هوية** (الحساب، الرمز، الدعوة بالرقم، المطالبة بملف، المزوّد): رقم صحيح بالبيانات الوصفية، ونوعه جوال أو «ثابت أو جوال» (رمز واتساب لا يصل لهاتف ثابت). يُخزَّن E.164.
   - **رقم تواصل** (الضيف، المسؤول، الطرف، المصدر، رقم طلب العرض): يُخزَّن E.164 إن صح؛ وإلا يُقبل ما قبله الخادم القديم بصيغته القديمة، لأن طابور التطبيق القديم يتوقف عند أي 4xx («ذاكرة»: عقد أخطاء المزامنة؛ `client-contract.ts:3-11`). لا رفض جديد لما قُبل من قبل.
   - استثناء واحد معلن للهوية: حساب قائم رقمه بصيغة تطبيق اليوم (`+9677` وثمانية أرقام) يبقى يدخل ولو لم تعرف البيانات الوصفية بادئته، ولا يُقبل بها رقم جديد. يُلغى إن عدّ الجرد (4.1) صفرًا في `ye_mobile_unlisted`.
5. **التحقق في الجوال**: لا يمنع الإرسال إلا ما يستحيل طوله لتلك الدولة؛ و«صحيح لكن غير معروف» يُترك للخادم ويُعرض رده. السبب: التطبيق المثبت يبقى سنوات ببيانات قديمة، فلا يصير أشد من الخادم.
6. **العرض**: التنسيق الوطني لليمني كما اليوم (`7XX XXX XXX`)، والدولي لغيره (`+966 5X XXX XXXX`)، داخل عزل LTR (`AarastPhoneText`، ج:144-156)، ومسافات لا تنكسر. اللوحة كذلك.
7. **التفرد**: `User.phone` فريد على E.164 بعد الترحيل؛ وقبله يبقى البحث بالصيغ (`auth-user.repository.ts:15-18`). الضيف فريد في الخطة على E.164، أو على الصيغة القديمة لرقم لم يتحدد بلده. لا دمج حسابات آليًا أبدًا.
8. **المطابقة** (جهات الاتصال، الضيوف، الدعوات، رقم الحساب برقم الدعوة): مفتاح المقارنة E.164؛ وجهة اتصال محفوظة بلا مفتاح تُقرأ باليمن. في الاستيراد لا يُسقط رقم بصمت: ما لم يصح يمنيًا يظهر في صفه «حدد دولة الرقم» (RA-MO-229).
9. **رمز واتساب والحصص**: الرمز إلى أي دولة بالقناة نفسها؛ ومفتاح كل حصة وكل حد دخول هو E.164، فـ`00X` و`+X` و`X` حصة واحدة (يغلق RA-BE-58). أرقام اليمن لا تتغير صيغتها، فلا تنقطع نوافذ قائمة. حارس OpenWA يقبل 7 خانات (أقصر رقم E.164 صحيح) بدل 8.
10. **روابط واتساب**: `wa.me/<E.164 بلا +>` كما اليوم (`phone_links.dart:8`)، وتعمل الآن لكل دولة.

## 3. المكتبة لكل منصة

**مصدر الحقيقة: الخادم**. التطبيق ينسّق ويرشد، والخادم يحكم؛ ويقرأ الاثنان من حزمة اختبارات واحدة. لا قاعدة مكتوبة باليد بعد اليوم: تُحذف ط:105-128 وج:186-223 وترحيل SQL لا يعيد كتابة قاعدة الدولة.

| المنصة | الاختيار | لماذا |
|---|---|---|
| الخادم | `libphonenumber-js`، مدخل `libphonenumber-js/max` (رخصة MIT، يصونها Nikolay Kuchumov، catamphetamine). موجودة اليوم في القفل 1.13.8 تبعيةً لـ`class-validator` (`backend/package-lock.json:2705`، `:4191-4196`) | منقولة من بيانات Google الوصفية؛ و`max` وحده يتحقق بأنماط الأرقام ونوعها، أما المدخل الافتراضي `min` فيتحقق بالطول فقط. حجمها على الخادم لا يهم (نحو 150 كيلوبايت للبيانات) |
| الجوال | `phone_numbers_parser` (رخصة MIT، دارت خالصة بلا قناة منصة، متزامنة) | تعمل في المدقق المتزامن وبلا شبكة (D85)، وبياناتها من المصدر نفسه. البديل `dlibphonenumber` (Apache-2.0) نقل حرفي أثقل. المكتبات بقناة منصة غير متزامنة فلا تصلح للمدقق. الحجم والناشر والرخصة يُتحقق منها على pub.dev قبل الإضافة، ويُقاس فرق حجم APK في الخطوة 3 |
| اللوحة | `libphonenumber-js` نفسها بالإصدار نفسه، للعرض وتنظيف نص البحث فقط | نفس سلوك الخادم في التنسيق؛ التحقق يبقى للخادم |

- **أسماء الدول بالعربية**: ملف بيانات واحد (رمز ISO ← الاسم بالعربية) يُولَّد مرة من CLDR ويُحفظ، مع اختبار أن كل دولة تدعمها المكتبة لها اسم. لا حزمة منتقي جاهزة: واجهتها تخالف هيئة «فيروز».
- **نفس معنى البيانات الوصفية**: الإصداران مثبتان بالضبط (لا `^`) في `package.json` و`pubspec.yaml`. ملف حالات واحد `backend/test/fixtures/phone-cases.json` (المدخل، الدولة، E.164 المتوقع أو الرفض، الصنف) يقرؤه اختبار الخادم واختبار الجوال (`File('../backend/test/fixtures/phone-cases.json')`). تحديث أي مكتبة لا يمر إلا والحالات خضراء في الجهتين.
- **إجراء القفل في الخادم**: نقل `libphonenumber-js` إلى `dependencies` يغيّر `package.json` وجذر القفل، فيتغير `PINNED_PACKAGE_JSON_SHA256` و`PINNED_PACKAGE_LOCK_SHA256` (`backend/scripts/security/prisma-config-merge-security.cjs:58-59`، `:101-111`): سطر جديد في سلسلة الأقفال بتعليق يذكر السبب والإصدار وتحقق `npm audit signatures`، كما فُعل في `:90-100`، ولا يُضعف الفحص. وللوحة قفلها، يُفحص بمثل ذلك. وكل تبعية جديدة تُعرض على رشاد قبل إضافتها.

## 4. الأرقام القائمة

### 4.1 الجرد للقراءة فقط (يشغّله رشاد على الإنتاج قبل أي ترحيل)

لا يكتب شيئًا ولا يطبع رقمًا ولا معرّفًا؛ يطبع أعدادًا فقط. `ye_mobile_unlisted` يقارب البيانات الوصفية اليوم (بادئات 70 و71 و73 و77 و78)، ويُطابق بالمكتبة في الخطوة 2.

```sql
BEGIN TRANSACTION READ ONLY;
WITH src AS (
  SELECT 'User.phone' AS col, NULL::text AS scope, "phone" AS v, ("phoneVerifiedAt" IS NOT NULL) AS verified FROM "User"
  UNION ALL SELECT 'Provider.phone', NULL, "phone", NULL FROM "Provider"
  UNION ALL SELECT 'Provider.whatsapp', NULL, "whatsapp", NULL FROM "Provider"
  UNION ALL SELECT 'Guest.phone', "weddingPlanId", "phone", NULL FROM "Guest"
  UNION ALL SELECT 'PlanInvite.phone', "weddingPlanId", "phone", NULL FROM "PlanInvite"
  UNION ALL SELECT 'PlanInvite.normalizedPhone', "weddingPlanId", "normalizedPhone", NULL FROM "PlanInvite"
  UNION ALL SELECT 'QuoteRequest.contactPhone', NULL, "contactPhone", NULL FROM "QuoteRequest"
  UNION ALL SELECT 'QuoteRequest.contactNormalizedPhone', NULL, "contactNormalizedPhone", NULL FROM "QuoteRequest"
  UNION ALL SELECT 'WeddingTask.responsiblePhone', NULL, "responsiblePhone", NULL FROM "WeddingTask"
  UNION ALL SELECT 'WeddingCost.partyPhone', NULL, "partyPhone", NULL FROM "WeddingCost"
  UNION ALL SELECT 'FundingSource.sourcePhone', NULL, "sourcePhone", NULL FROM "FundingSource"
), c AS (
  SELECT col, scope, v, verified,
    regexp_replace(translate(v, '٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹', '01234567890123456789'),
                   '[[:space:](). ‎‏⁦⁩-]', '', 'g') AS k
  FROM src WHERE v IS NOT NULL AND btrim(v) <> ''
), t AS (
  SELECT *,
    CASE
      WHEN k ~ '^\+9677[0-9]{8}$'                        THEN k
      WHEN k ~ '^009677[0-9]{8}$'                        THEN '+' || substr(k, 3)
      WHEN k ~ '^9677[0-9]{8}$'                          THEN '+' || k
      WHEN k ~ '^07[0-9]{8}$'                            THEN '+967' || substr(k, 2)
      WHEN k ~ '^7[0-9]{8}$'                             THEN '+967' || k
      WHEN k ~ '^\+[1-9][0-9]{6,14}$' AND k !~ '^\+967'  THEN k
      WHEN k ~ '^00[1-9][0-9]{6,14}$' AND k !~ '^00967'  THEN '+' || substr(k, 3)
    END AS target,
    CASE
      WHEN k !~ '^(\+|00)?[0-9]+$'                               THEN 'junk'
      WHEN k ~ '^((\+|00)?967|0)?7[0-9]{8}$' AND k !~ '7[01378][0-9]{7}$' THEN 'ye_mobile_unlisted'
      WHEN k ~ '^((\+|00)?967|0)?7[0-9]{8}$'                     THEN 'ye_mobile'
      WHEN k ~ '^(\+|00)?967'                                    THEN 'ye_other'      -- ثابت، أو محلي أجنبي قُرئ يمنيًا (+9675…)
      WHEN k ~ '^(\+|00)[1-9]'                                   THEN 'foreign_intl'
      ELSE                                                            'bare_unplaced' -- أرقام بلا مفتاح ليست يمنية الشكل
    END AS kind
  FROM c
)
SELECT 'kind' AS section, col, kind, count(*)::int AS rows,
       count(*) FILTER (WHERE target IS NOT NULL AND target <> v)::int AS would_rewrite,
       count(*) FILTER (WHERE target IS NULL)::int AS left_alone,
       count(*) FILTER (WHERE verified)::int AS verified_accounts
FROM t GROUP BY col, kind
UNION ALL
SELECT 'duplicate_after_normalising', col, 'groups=' || count(*), sum(n)::int, NULL, NULL, sum(nv)::int
FROM (SELECT col, scope, target, count(*) AS n, count(*) FILTER (WHERE verified) AS nv
      FROM t WHERE target IS NOT NULL AND col IN ('User.phone', 'Guest.phone', 'Provider.phone')
      GROUP BY col, scope, target HAVING count(*) > 1) d
GROUP BY col
ORDER BY 1, 2, 3;
ROLLBACK;
```

ما يقرره رشاد من الناتج: (أ) حسابات `ye_other` و`bare_unplaced` و`junk`: تبقى كما هي وتدخل بصيغتها (البحث بالصيغ)، ومصيرها بكلمته؛ (ب) كل مجموعة مكررة في `User.phone`: لا دمج، تبقى، ويُعرف صاحبها الحقيقي يدويًا؛ (ج) `ye_mobile_unlisted` في الحسابات: إن كان صفرًا يُلغى الاستثناء في 2.4.

### 4.2 الترحيل

- **ترحيل بيانات واحد** (`<timestamp>_normalise_phones_e164`)، SQL بالتصنيف نفسه أعلاه، وبعد نشر الكود الذي يقرأ الصيغتين (الخطوة 2)، لا قبله:
  1. `SET LOCAL lock_timeout = '15s'` في معاملة، كما في `20260726030000_enforce_unique_guest_phone/migration.sql:4-6`.
  2. يعيد كتابة الصف فقط حين `target` غير فارغ ويختلف عن القيمة؛ وفي `User.phone` و`Guest` (في الخطة) و`Provider.phone`: فقط إن لم يكن صف آخر يحمل `target` أو يصير إليه (`NOT EXISTS`). الضيف يُكتب عموداه معًا (قيد التساوي). المكرر والملتبس لا يُلمس.
  3. `RAISE NOTICE` بالأعداد فقط: أُعيد كتابته، وتُرك ملتبسًا، وتُرك مكررًا. لا رقم في السجل.
  4. متكرر بلا أثر: التشغيل الثاني لا يجد صفًا.
  5. لا يضيف قيدًا فريدًا جديدًا ولا يحذف قيدًا: `User.phone` فريد أصلًا.
- **الرجوع (D143)**: الكود السابق يكتب `+9677…` و`+X` ويبحث بالموحد أولًا، فيقرأ البيانات المرحَّلة كما هي؛ والكود الجديد يقرأ غير المرحَّلة بالصيغ. يُثبت ذلك على نسخة من الإنتاج: الترحيل، ثم رحلات الإصدار السابق (`walks.ps1`، الدخول والضيوف والدعوة) عليها.
- **ما لا يرحَّل**: `OtpCode` والحصص (عابرة)، وسجل المساهمات (لا أرقام فيه بالحارس).
- **الاختبارات**: دخان على قاعدة معزولة بنمط `smoke:guest-phone-migration` (`backend/package.json:64`): صفوف بكل صنف، ومكرران للرقم اليمني نفسه (التسعة الأرقام بلا مفتاح، وصيغة `+967` منه) في `User` يبقيان كما هما، والتشغيل الثاني صفر، ثم الإصدار السابق يدخل بهما.

## 5. خطوات التنفيذ (كل خطوة تُشحن وحدها)

1. **الجرد** (بلا كود): يشغّل رشاد 4.1 ويكتب الأعداد في `docs/closure/evidence/`؛ يقرر (أ) و(ب) و(ج). القرارات المعلقة له في «ينتظر رشاد» بـ`STATUS.md`: حد يومي لكل مفتاح دولة في رموز واتساب (DEC-11، كلفة وحظر)، ومصير الحسابات الملتبسة.
2. **الخادم على المكتبة** (`ط` وحده، وفحص القفل): `normalizeIdentity` و`normalizeContact` بدل `normalizeRequired` و`normalizeOptional` في مواضعها (1.2)، و`lookupVariants` يبقي الصيغ القديمة، وحارس OpenWA 7 خانات، وبحث اللوحة بنص منظَّف، و`responsiblePhone` و`partyPhone` و`sourcePhone` عبر `normalizeContact`، و`MaxLength(40)` لرقم المهمة. ملف الحالات. الحالات:
   (الأرقام هنا قوالب: X رقم واحد، والطول محفوظ؛ والأرقام الفعلية في ملف حالات الاختبار.)
   - سعودي محلي `05` وبعده ثمانية X، بلا مفتاح ← يُرفض هوية، ويُحفظ تواصلًا بصيغته القديمة؛ و`+9665` وبعده ثمانية X ← نفسه؛ و`009665` وبعده ثمانية X ← نفسه؛
   - يمني بكل صيغه: `+967 7XX-XXX-XXX` و`009677` وبعده ثمانية X و`9677` وبعده ثمانية X و`07` وبعده ثمانية X و`7` وبعده ثمانية X، وبالأرقام العربية الهندية والفارسية ← `+9677` وبعده ثمانية X؛
   - `+9677` وبعده سبعة X (قصير) و`+9677` وبعده تسعة X (طويل) و`+12` وستة عشر رقمًا بعد `+` ← رفض؛ ورقم ثابت يمني لهوية ← رفض، ولتواصل ← يُقبل؛
   - الحصة: الصيغتان `00966…` و`+966…` للرقم نفسه تعدّان على مفتاح واحد؛
   - الدخول بصيغة E.164 يجد حسابًا مخزنًا بالتسعة الأرقام اليمنية بلا مفتاح (ما قبل الترحيل)، ويفضّل الموحد إن وُجد الاثنان (`auth-user.repository.ts:15-18`)؛
   - تسجيل رقم سعودي مرتين بصيغتين ← حساب واحد؛
   - طابور تطبيق قديم: ضيف برقم من ثماني خانات (قبله الخادم القديم) ← 2xx لا 4xx.
   الفحص: `node scripts/gates.mjs --quick --only backend`.
3. **الجوال: المكتبة والخانة الأولى** (بعد موافقة رشاد على صورة «قبل | بعد»، القسم 6): `phone_numbers_parser` مثبتًا، و`PhoneNumberUtils` فوقها بالواجهة نفسها، وملف الأسماء العربية، و`JourneyPhoneField` بمفتاح يُختار؛ والهوية ترسل E.164. الحالات: السعودية مختارة ورقم `05` محلي ← `+9665…` لا `+967…`؛ اليمن مختارة ولصق رقم سعودي دولي ← الدولة تصير السعودية؛ لصق رقم يمني دولي بالأرقام العربية الهندية ← اليمن والتنسيق الوطني `7XX XXX XXX`؛ رقم قصير ← «رقم الجوال غير صحيح»؛ نفس الرقم بصيغتين في `areEquivalent` ← متساويان؛ اتجاه LTR في جملة عربية. الفحص: `--only mobile`، ورحلة `groom` بالدخول برقم سعودي على خادم محلي.
4. **بقية خانات الجوال**: `ContactPhoneField`، وخانة تغيير الرقم وإضافة المشارك، وخانتا الطرف والمصدر، والاستيراد مع «حدد دولة الرقم»؛ وحذف «نقبل الأرقام اليمنية فقط حاليًا.» ورفض «يمني» من الكلام (بصيغة المذكر والمؤنث، `LANGUAGE.md`). الحالات: ضيف برقم إماراتي يظهر له زر واتساب؛ جهتا اتصال يمنيتان للرقم نفسه بصيغة `07…` وصيغة `+9677…` تُعدّان تكرارًا؛ جهة سعودية محلية `05…` لا تُسقط بصمت.
5. **اللوحة**: `phoneSpaced` بالمكتبة (اليمني كما اليوم، وغيره دوليًا)، وخانتا إدراج المزوّد بمفتاح دولة، وبحث يجد `0777…` و`+967 777…`. الفحص: `--only admin`.
6. **الترحيل** (4.2)، مجربًا على نسخة من الإنتاج مع رجوع الكود، ثم يُنشر بكلمة رشاد.
7. **التنظيف**: حذف القاعدة اليمنية المكتوبة باليد من الجهتين، وتصحيح تعليق `JourneyPhoneField` (`aarast_journey_entry.dart:420-422`) وسطر D112/Q-12 المرجعي، ونمط الحارس اليمني (`contribution-snapshot.builder.ts:61`) بنمط عام مع اختبار.

## 6. الشاشات التي تتغير (تُعرض «قبل | بعد» بحجم الجوال، D133)

الهيئة المعتمدة تبقى: خانة واحدة، المفتاح يسارها داخل الإطار نفسه، والرقم بعده LTR. الجديد: المفتاح يصير قابلًا للمس (`+967 ⌄`) ويفتح ورقة سفلية: بحث، ثم اليمن أولًا، ثم الدول بأسمائها العربية مع مفاتيحها. ولا علم ولا لون جديد. وتُملأ بطاقة `.claude/skills/aarast-screen/SKILL.md` لكل واحدة قبل لمسها.

| الشاشة | التغيير |
|---|---|
| الدخول، التسجيل، تسجيل المزوّد، الاستعادة، رمز الحساب، قرار الدعوة (`JourneyPhoneField`) | المفتاح يُختار؛ التلميح مثال الدولة المختارة (`7XX XXX XXX` لليمن)؛ التجميع حسب الدولة |
| تغيير الرقم، إضافة مشارك | الخانة نفسها بدل الخانة الخام؛ رسالة الخطأ بلا «يمني» |
| الضيف، المسؤول عن المهمة، ملف المزوّد، طرف التكلفة، مصدر المال | `ContactPhoneField` بمفتاح يُختار، وزوال «لم نتمكن من التأكد من بلد الرقم» لرقم صحيح |
| استيراد الضيوف من جهات الاتصال | صف الرقم الذي لا يصح يمنيًا يقول «حدد دولة الرقم» بدل أن يُسقط |
| كل عرض رقم (تفاصيل الضيف، المشارك، المهمة، التكلفة، «حسابي») | الأجنبي بتنسيقه الدولي المجمّع؛ اليمني كما اليوم |
| اللوحة: الدخول، الاستعادة، إدراج مزوّد، القوائم | مفتاح دولة في الإدراج؛ عرض دولي للأجنبي |

## 7. ما لم يُفعل

- لم يُشغَّل الجرد ولا أي اختبار، ولم يُرسل رمز إلى رقم خارج اليمن: القناة غير الرسمية لم تُجرَّب خارج اليمن (DEC-86)؛ تُجرَّب برقم حقيقي في كل دولة يختارها رشاد قبل النشر.
- حجم `phone_numbers_parser` وناشرها ورخصتها لم تُتحقق من pub.dev في هذه الدراسة (بلا شبكة)؛ تُتحقق في الخطوة 3. وبادئات اليمن في `ye_mobile_unlisted` تقريب يُطابق بالمكتبة في الخطوة 2.
