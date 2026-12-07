# Play Store Listing — Aarast

Snapshot date: 2026-08-11

Ready-to-paste Arabic-first listing copy for the Yemen market. Recheck every
claim against the exact signed store build before publishing; source text and
local tests are not evidence that a production release or public domain is live.

## App name (max 30)

```text
اعّرست — تخطيط عرسك
```

## Short description (max 80)

```text
خطّط لعرسك: ميزانية وتكاليف ودفعات ومواعيد، مهام ومدعوون في مكان واحد.
```

## Full description (max 4000)

```text
اعّرست تطبيق يمني لتخطيط الأعراس بواجهة عربية واضحة. يساعدك على تنظيم المال،
المهام، المدعوين، المشاركة، والتواصل مع مزوّدي الخدمات ضمن خطة عرس واحدة.

• الميزانية والتكاليف
حدّد ميزانية عامة اختيارية، ونظّمها ضمن فئات، وسجّل تكاليف العرس والمبالغ التي
دفعتها فعلياً. يمكنك أيضاً إضافة مواعيد دفع تذكيرية تحت كل تكلفة. هذه السجلات
للتخطيط الشخصي؛ التطبيق لا ينفّذ دفعات ولا يحجز مبالغ.

• المهام والجدول الزمني
أنشئ مهام التحضير، حدّد مواعيدها ومسؤوليها، وتابع ما اكتمل وما بقي.

• المدعوون
أضف المدعوين ونظّمهم في مجموعات وتابع حالة الدعوة والردود المتاحة في خطتك.

• المشاركة بصلاحيات واضحة
شارك خطة العرس مع من تختاره وحدّد ما يستطيع كل عضو عرضه أو إدارته. تبقى
الميزانية والفئات والتكاليف والدفعات ومواعيد الدفع خاصة ما لم تمنح صلاحية
مالية صريحة.

• مزوّدو الخدمات وعروض الأسعار
تصفّح مزوّدي خدمات الأعراس، وأرسل طلب عرض سعر، وتابع الرد والتواصل المرتبط
به داخل التطبيق. هذه مرحلة تخطيط وطلب عرض سعر؛ لا تعني حجزاً مؤكداً أو دفعاً.

• استمرار محدود عند انقطاع الشبكة
تعرض بعض الشاشات آخر بيانات محفوظة، وتدعم بعض العمليات المحددة الحفظ للمزامنة
عند عودة الاتصال. تختلف الإتاحة دون إنترنت حسب الميزة، وتحتاج وظائف الخادم
والتواصل والمزامنة إلى الشبكة.

خصوصيتك أولاً: لا نبيع بياناتك، ولا نعرض إعلانات من شبكات إعلانية (المزود الذي
يدفع ليظهر أولًا يحمل علامة «مميز» واضحة)، ولا نعالج مدفوعات أو نخزّن
بيانات بطاقات بنكية. بيانات التخطيط المالي التي تدخلها خاصة افتراضياً وتخضع
للصلاحيات التي تختارها.
```

## Category and tags

- Category: **Lifestyle** (alternative: Events).
- Tags: wedding planning, budget, tasks, guests.

## Content rating

- Target audience: adults planning a wedding.
- Expected IARC result: **Everyone / 3+**, subject to the answers entered in
  the current console questionnaire. Do not publish a predicted rating as an
  approved rating.

## Ads and payments declarations (D96)

- **Contains ads: No.** No ad network or SDK. A provider may pay the team to
  come up first; that is paid placement, which Google's ads declaration
  excludes ("isn't meant to cover … paid product placement"), and the app
  labels it for the couples («مميز» → «هذا المزود دفع عشان يطلع أول. مو ترشيح
  من اعّرست.»). The listing text says so rather than "no ads" alone.
- **In-app purchases: none.** The placement is sold by the team directly to
  the business, outside the app. The app never invites paying for it (Play
  payments policy, section 4: an app may not lead users to a payment method
  other than Google Play billing); the provider's «الظهور المميز» row only
  shows a placement the team already recorded, and leads nowhere.

## Contact and policy

- Support email: **not set yet (release blocker RA-ST-01).** The old
  `info@aarast.app` is on another company's domain with no mail on it and was
  removed on 2026-11-07. It needs an address the owner reads, for example a
  Namecheap forward on `shadowgardn.com`; Play also requires a web way to ask
  for account deletion without the app, which that address provides.
- Privacy policy: `https://aarast.shadowgardn.com/privacy`, once the
  `aarast.*` names point at the AWS host (today they reach the old rk-server
  stack, RA-OP-02).
- Support and account deletion: `https://aarast.shadowgardn.com/support`, same
  condition.

The repository contains static source for both URLs, with no forms, analytics,
or third-party scripts on those two pages. Verify HTTPS responses and final
content in the deployed environment before entering the links in a store.

## External assets still required

- 512×512 store icon: **drawn 2026-12-06** in the D180 burgundy,
  `mobile/test/store/out/icon_512.png` (from `mobile/tool/brand/draw_icon.py`,
  the same generator as the launcher icons). Awaits Rashad's look.
- 1024×500 feature graphic: **drawn 2026-12-06**,
  `mobile/test/store/out/feature_graphic.png` (the app's own wordmark,
  `mobile/test/store/store_graphics_test.dart`). Awaits Rashad's look.
- At least two phone screenshots from the exact release candidate; four to
  eight Arabic RTL screenshots are recommended. Not taken yet: they come from
  the signed release build on a phone.
- Optional promo video.

These assets, final signing, console upload, and store approval remain external
release gates. Placeholder or locally generated evidence must not be presented
as store acceptance.
