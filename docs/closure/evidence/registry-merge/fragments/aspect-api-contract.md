# جوانب api-contract

- القاعدة: 05b3ca83c، والإنتاج a3e6fe82d، والتاريخ 2026-11-30

### NEW-820: ثلاثة عشر مسارًا في الخادم بلا مستعمل في الجوال ولا لوحة الإدارة ولا موقع الدعوات، وليست في CODE-07
- الجزء: تكامل عقد الواجهات
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: evidence/aspect-api-contract/unused-routes.txt
- الملفات: `backend/src/conversations/conversations.controller.ts:40`، `backend/src/dashboard/assistant/assistant.controller.ts:55`، `backend/src/guests/guests.controller.ts:117`، `backend/src/marketplace/marketplace.controller.ts:218` و`227`، `backend/src/modules/collaboration/api/sharing.controller.ts:67`، `backend/src/modules/identity/api/account-deletion-status.controller.ts:49`، `backend/src/provider-dashboard/provider-dashboard.controller.ts:187` و`204` و`234` و`247`، `backend/src/tasks/tasks.controller.ts:74`، `backend/src/wedding-plans/wedding-plans.controller.ts:35`
- السبب الجذري: لا فحص يقابل مسارات الخادم بمن يستعملها. المقابلة الآلية لـ360 مسارًا (قراءة `@Controller` و`@Get/@Post/@Patch/@Put/@Delete`) بـ359 طلبًا من الجوال واللوحة وموقع الدعوات تترك 29 مسارًا بلا مستعمل: ستة ليست للمنتج (فحوص الصحة و`/metrics` وتنزيل التصدير)، وعشرة في CODE-07، وهذه الثلاثة عشر لا يغطيها CODE-07 (ومسار إضافة المشارك المباشر مذكور في RA-BE-20، `registry/archive.md:964`، بأن الجوال لا يستعمله، فلا ينقصه إلا قرار المسار نفسه). منها: `/api/v1/conversations/:id/messages` (الجوال يقرأ `/timeline`)، وسحب موافقة المساعد بالخطة `/api/v1/wedding-plans/:weddingPlanId/assistant/consent` (الجوال يسحبها بـ`/api/v1/me/assistant/consent`)، وتعديل التقييم وحذفه `/api/v1/reviews/:id` (والعيب RA-BE-45 في حذف التقييم قائم في مسار لا يستعمله التطبيق)، وإضافة مشارك مباشرة `/api/v1/wedding-plans/:weddingPlanId/members` بالطريقة POST.
- الحل الجذري: قرار من رشاد لكل مسار: يُحذف مع خدمته واختباراته، أو يُوصَّل بما يستعمله. ثم فحص يقابل المسارات بالمستعملين (السكربتات في `evidence/aspect-api-contract/scripts/`) ويفشل إن ظهر مسار بلا مستعمل غير مدرج في قائمة معلنة.
- الدليل: 2026-11-30 على 05b3ca83c: `node docs/closure/evidence/aspect-api-contract/scripts/compare-routes.mjs` ← `backend routes 360 used 331 unused 29` (`routes-compare.txt`). المعالجات الثلاثة عشر (واحد لكل مسار، باثني عشر اسمًا لأن `findOne` في ملفين) موجودة في a3e6fe82d: حلقة `git show a3e6fe82d:backend/src/<ملف> | grep -E "^\s+(async )?<معالج>\("` على الثلاثة عشر ← `found in a3e6fe82d: 13 of 13`. فحص سلبي يثبت أن المقارن يكشف الطريقة الخاطئة والمسار الخاطئ (`negative-control.txt`).
- إثبات الإغلاق: `node docs/closure/evidence/aspect-api-contract/scripts/compare-routes.mjs ...` يعدّ المسارات بلا مستعمل فيجد الستة غير المنتجية وما أُبقي بقرار فقط.
- المرحلة: P-ARCH
- معيار القبول: كل مسار منتج في الخادم له مستعمل أو سطر في قائمة معلنة بسبب بقائه، والمسارات الثلاثة عشر مذكورة في قرار.

### NEW-821: صفحات موقع الدعوات العامة ما زالت بلهجة قديمة، واختباراتها تثبّتها، ولا بوابة تغطيها
- الجزء: الواجهة والتجربة
- الخطورة: متوسطة
- الحالة: مكررة
- مكرر من: NEW-170
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: evidence/aspect-api-contract/text-inventory.txt
- الملفات: `deploy/public-site/rsvp.js:40` و`103` و`119` و`127-128` و`132` و`249` و`409` و`552`، `deploy/public-site/invite.html:10` و`18` و`34` و`48` و`52` و`69-70`، `deploy/public-site/invite.js:30`، `deploy/public-site/rsvp.html:30`، `deploy/public-site/support.html:37` و`44` و`58`، `deploy/public-site/rsvp-page.test.mjs:188` و`581`، `deploy/public-site/public-site.test.mjs:96-107`
- السبب الجذري: D129 يجعل «الفصحى المبسطة الدافئة» مرجعًا لكل نص «في التطبيق والخادم والموقع ولوحة الإدارة» (`docs/project/LANGUAGE.md`)، وD138 يعلن اكتمال الترحيل «في الجوال والخادم ولوحة الإدارة» ولا يذكر الموقع. صفحة الرد على الدعوة هي ما يراه الضيف بلا تطبيق، وفيها: «تأكد من النت وحاول مرة ثانية»، «تقدر تغيّر ردك متى ما تشتي»، «هذي الدعوة انتهت، وما عاد الرابط يفتح»، «تغيّرت دعوتك قبل ما يوصل ردك، وهذي هي الحين». واختبارات الموقع تثبّت هذه الكلمات (`rsvp-page.test.mjs:188` و`581`، و`public-site.test.mjs:96-107` يشترط «الدعوة تنفتح في تطبيق اعّرست» و«الرابط ما يعرض اسم الخطة»). ولا بوابة لهجة على `deploy/public-site/` (`one_dialect_test.dart` للجوال، و`copy-language.test.ts` لفهارس الخادم).
- الحل الجذري: ترحيل نصوص الصفحات الخمس إلى الفصحى بقاموس LANGUAGE.md مع صيغتي القارئ، وتغيير الاختبارات التي تثبّت الكلمات القديمة، وبوابة لهجة تغطي `deploy/public-site/` بعدّ لا يزيد.
- الدليل: 2026-11-30 على 05b3ca83c: `grep -cE 'الحين|ما عاد|قبل ما|متى ما|بعد ما|مرة ثانية|ما يعرض|ما يشتغل|من النت|تشتي|هذي|تنفتح|جاية|ما تقدر|اللي'` على الملفات الخمسة ← rsvp.js 9، invite.html 7، support.html 3، invite.js 1، rsvp.html 1 (21 سطرًا)؛ والعدد نفسه في a3e6fe82d لكل ملف. فحص الكلمات نفسها على لوحة الإدارة: صفر (`lang-scan.txt`).
- إثبات الإغلاق: الأمر نفسه يعطي صفرًا على الملفات الخمسة، ويمر اختبار موقع الدعوات بالنصوص الجديدة.
- المرحلة: P-UX
- معيار القبول: لا كلمة من قائمة LANGUAGE.md §6 في نصوص `deploy/public-site/`، وبوابة تفشل عند ظهور كلمة جديدة.

### NEW-822: عشرة رموز خطأ لها نص عربي في الخادم يستبدله الجوال بنص آخر، وستة منها مختلفة القراءة
- الجزء: الاتساق من أول المسار لآخره
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: evidence/aspect-api-contract/text-inventory.txt
- الملفات: `mobile/lib/core/network/api_client.dart:851-864` و`1072-1237`، `backend/src/modules/collaboration/public/collaboration-permission.port.ts:91-92` و`181`، `backend/src/modules/collaboration/internal/sharing.service.ts:286-297` و`1608`، `backend/src/conversations/conversations.service.ts:943` و`961`
- السبب الجذري: الجوال يترجم رمز الخطأ عند حدّ الشبكة (`_localizedServerMessage`، وتعليقه `api_client.dart:851-853` يقول إن القصد ألا تتسرب إنجليزية الخادم إلى الشاشات). ففي 47 رمزًا من الـ57 رسالة الخادم بالإنجليزية (عمود «server arabic = 0» في `code-text-parity.txt`)، واستبدال الجوال هو الترجمة الوحيدة بقصد معلن، وليس مصدرين لنص واحد، ولا يخصه هذا البند. أما العشرة الباقية فلها نص عربي في الخادم والجوال يستبدله، فللرمز جملتان: واحدة يقرؤها مستعمل التطبيق وأخرى يقرؤها كل مستعمل آخر. أربعة منها بالنص نفسه (`CONVERSATION_CLOSED`، `CONVERSATION_BLOCKED`، `PROVIDER_LEAVING`، و`ALREADY_A_MEMBER` الذي لا يفرق فيه نص الخادم «هذا الرقم مشارك في الخطة من قبل.» عن نص الجوال إلا بالنقطة في آخره، `sharing.service.ts:289` و`api_client.dart:1221`)، وستة مختلفة القراءة: `TASK_PERMISSION_REVOKED` (الخادم «لم تعد لديك صلاحية لتنفيذ هذه المهمة»، والجوال «لم تعد عندك صلاحية على هذه المهمة»)، و`VIEWER_CANNOT_EDIT` (الخادم ««مشاهد» لا يعدّل شيئًا في الخطة، والتعديل يحتاج الدور الآخر.»، والجوال ««مشاهد» لا يعدّل شيئًا. الدور الآخر هو الذي يعدّل»)، و`INVITE_ALREADY_PENDING` (الخادم ينتهي بـ«ولم يُرد عليها بعد.» والجوال «الدعوة مرسلة إلى هذا الرقم من قبل. التذكير يكفي بدل دعوة أخرى»)، و`CANNOT_INVITE_SELF` و`PLAN_DELETION_PENDING` و`MEMBERSHIP_CHANGED_SINCE_LEAVE_REQUEST`. وتعديل نص الخادم لأحد هذه العشرة لا يصل إلى التطبيق. والسؤال المفتوح للسبعة والأربعين: هل يرى عميل غير الجوال (اللوحة أو موقع الدعوات) رسالتها الإنجليزية؟
- الحل الجذري: للعشرة وحدها: إما أن يرسل الخادم النص النهائي بصيغتي القارئ فيُحذف الاستبدال، أو يبقى الاستبدال مع ملف تثبيت يولّده الخادم ويقرؤه اختبار الجوال كما في `guest_invitation_fixtures.json`. وللسبعة والأربعين: لا تغيير مطلوب هنا، وإنما يُتحقق هل يصل نص الخادم الإنجليزي إلى أي عميل غير الجوال.
- الدليل: 2026-11-30 على 05b3ca83c: `node docs/closure/evidence/aspect-api-contract/scripts/code-text-parity.mjs .` ← `codes mapped on the phone: 57`، `with the same text also on the server: 3`، `with a server site but different Arabic text (possible drift): 7` (`code-text-parity.txt:1-3`)؛ والصفوف ذات «server arabic» أكبر من صفر عشرة بالضبط، والباقية 47 بصفر. المقارنة آلية تقريبية، وقُرئت النصوص السبعة التي عدّها السكربت مختلفة بالعين في الفحص ومراجعته: ستة مختلفة القراءة فعلًا، و`ALREADY_A_MEMBER` فرقه النقطة في آخر نص الخادم وحدها، فيُعدّ مع المتطابقة. لا اختبار يذكر «أُغلقت هذه المحادثة» في الخادم أو الجوال. الخطورة منخفضة وتبقى: أثر القراءة المختلفة جملة واحدة في عشرة رموز، ولا مال ولا خصوصية.
- إثبات الإغلاق: اختبار يقارن نص كل رمز من العشرة في الجوال بنص الخادم أو يثبت أن الجوال لا يستبدله.
- المرحلة: P-UX
- معيار القبول: كل رمز من العشرة يُقرأ بجملة واحدة في كل مستعمل، ويفشل اختبار إن اختلف نصان.

### NEW-823: الكتالوج المرجعي (بنود المال والمهام) نسختان بلا اختبار تطابق بينهما
- الجزء: مصدر واحد للحقيقة
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: evidence/aspect-api-contract/catalog-drift.txt
- الملفات: `backend/src/catalogs/reference-catalog.defaults.ts:271`، `mobile/lib/features/tasks/models/task_starter_catalog.dart:100-105` و`263`، `mobile/lib/features/finance/models/money_starter_catalog.dart:150-157`
- السبب الجذري: بنود البداية مكتوبة في الخادم (يقدّمها `/api/v1/catalogs/bootstrap`) وفي الجوال (احتياطًا بلا اتصال)، ولا اختبار يقارنهما: اختبار الخادم `reference-catalogs.test.ts` واختبار الجوال `money_starter_catalog_test.dart` كل منهما يفحص جهته. نتيجة المقارنة بالنصوص العربية: 85 نصًا في الخادم و121 في الجوال، المشترك 78. المختلف: وصف مجموعة المهام المشتركة في الخادم «الأساسيات اللي يتفقون عليها.» وفي الجوال «الأساسيات التي يتفقان عليها.»، و«إطلالة العروسة» في الخادم و«إطلالة العروس» في الجوال. والجوال يعرض نص الخادم متى حُمّل الكتالوج (`task_starter_catalog.dart:100-105` و`money_starter_catalog.dart:154-157`). التداخل مع غيره: كلمة «اللي» في `reference-catalog.defaults.ts:271` مسجلة في Q-35 (`fragments/verify-archive-missed-other.md:227`)، ويبقيها D138 عمدًا لأن القائمة المنشورة تُطابَق بالاسم، فلا يُعدّ هذا البند عبارتها عامية جديدة، ولا يطلب تغييرها. ولا تغطي Q-35 ولا D138 غياب اختبار التطابق بين النسختين، وهذا هو ما يبقى هنا.
- الحل الجذري: مصدر واحد للنصوص: يولّد اختبار الخادم ملفًا ثابتًا يقرؤه اختبار الجوال (النمط نفسه في `money_plan_fixtures.json`). وما يخالف D138 يُحسم في Q-35 لا هنا، و«العروسة» تُراجع بما قرره D138 (أسماء البنود المطابَقة بالاسم لا تتغير).
- الدليل: 2026-11-30 على 05b3ca83c: `node docs/closure/evidence/aspect-api-contract/scripts/catalog-drift.mjs .` ← `backend literals 85 mobile literals 121 common 78` (`catalog-drift.txt`). ولم أشغّل شاشة الجوال لأرى النص ظاهرًا. لا اختبار جوال يقارن بالخادم: ثلاثة ملفات اختبار تذكر `money_starter_catalog` أو `task_starter_catalog` لسلوك الجوال وحده (فحص المراجع بـgrep).
- إثبات الإغلاق: اختبار يقارن نصوص النسختين ويمر، ويفشل إن اختلف نص بند أو وصف مجموعة.
- المرحلة: P-UX
- معيار القبول: نص كل بند ووصف كل مجموعة له مصدر واحد أو اختبار تطابق يفشل عند الاختلاف.

### NEW-824: صورة المال لخطة الجوال المحلية تحسب ستة أقسام لا يقارنها أي اختبار بالخادم
- الجزء: المال
- الخطورة: متوسطة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: evidence/aspect-api-contract/money-inventory.txt
- الملفات: `mobile/lib/features/finance/data/finance_local_money_summary.dart:195-229` و`317` و`521-577`، `mobile/test/features/finance/money_plan_parity_test.dart:41-53`، `mobile/test/fixtures/money_plan_fixtures.json`، `backend/test/money-plan-fixtures.test.ts`
- السبب الجذري: المال لخطة بلا خادم يحسبه الجوال (قرار معلن، ويعرفه MONEY-06). التطابق مع الخادم محروس بملف يكتبه الخادم (14 سيناريو) ويقرؤه الجوال، لكن مفاتيح الجواب فيه ثمانية فقط: `items, budget, expected, outstanding, obligations, duesByMonth, coverage, family`. وأقسام `MoneySummary` الأخرى يبنيها الجوال بنفسه بلا مقارنة: `costs` (الإجمالي والمدفوع والمتبقي)، و`paymentSchedules`، و`categories`، و`warnings`، و`funding` (المتاح والموعود والعجز والسلف)، و`mahr`. ومنها رقما «المتاح فعلًا» و«الموعود» من أرقام MONEY_TERMS الثمانية. فإذا ضُمّت الخطة إلى حساب حسبها الخادم، وقد يتغير رقم رآه صاحب الخطة.
- الحل الجذري: توسيع ملف التثبيت (`npm run contracts:money-plan`) ليكتب أقسام `costs` و`funding` و`mahr` و`categories` و`paymentSchedules` و`warnings` لكل سيناريو، وقراءتها في اختبار الجوال.
- الدليل: 2026-11-30 على 05b3ca83c: `node -e` يقرأ `money_plan_fixtures.json` ← مفاتيح `answer`: items,budget,expected,outstanding,obligations,duesByMonth,coverage,family؛ وقراءة `finance_local_money_summary.dart:202-229` تُظهر `costs` و`funding` و`mahr` من حساب الجوال (`:213` `costTotal - paidTotal`، `:568` `availableCash`). لم أشغّل اختبارات Flutter.
- إثبات الإغلاق: اختبار التطابق يفشل حين يُزرع خطأ في `_localFunding` أو في `costs.outstanding` المحليين.
- المرحلة: P-MONEY
- معيار القبول: كل قسم من أقسام صورة المال تحسبه خطة الجوال المحلية مقارَن بجواب الخادم على السيناريوهات نفسها.

### NEW-825: «المتبقي = الإجمالي − المدفوع» يُكتب في أحد عشر ملفًا من الخادم، بعضها يقص عند الصفر وبعضها لا
- الجزء: المال
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: evidence/aspect-api-contract/money-inventory.txt
- الملفات: `backend/src/modules/finance/infrastructure/money-picture.ts:335` و`494`، `backend/src/modules/finance/public/wedding-cost.presenter.ts:90`، `backend/src/modules/finance/domain/money-plan-policy.ts:184`، `backend/src/modules/finance/domain/family-contributions-policy.ts:107`، `backend/src/modules/finance/domain/money-timeline-policy.ts:118` و`181`، `backend/src/modules/finance/domain/payment-schedule-policy.ts:17` و`37` و`48`، `backend/src/modules/finance/domain/wedding-cost-aggregate.ts:33`، `backend/src/modules/finance/infrastructure/finance-port.service.ts:595`، `backend/src/marketplace/provider-booking-money.ts:34`، `backend/src/wedding-costs/wedding-costs.service.ts:712` و`895` و`1149` و`1161` و`2484`، `backend/src/wedding-plans/wedding-plans.service.ts:682`
- السبب الجذري: MONEY_TERMS.md يقول إن الخادم يحسب كل رقم مالي في صورة المال، لكن طرح المدفوع من الإجمالي مكتوب تسع عشرة مرة في أحد عشر ملفًا (منها فحوص تحقق في `payment-schedule-policy.ts`، لا عرض رقم). مواضع تقص عند الصفر (`money-plan-policy.ts:184-185`، `family-contributions-policy.ts:107-108`، `provider-booking-money.ts:34-39`، `finance-port.service.ts:592-596`) ومواضع لا تقص (`money-picture.ts:335` و`494`، `wedding-cost.presenter.ts:90`). الرئيسية تقرأ `costs.outstanding` غير المقصوص، وتبويب المال يقرأ `outstanding.total` المقصوص، والحقل في الجوال يُختار بالترتيب (`mobile/lib/features/finance/models/money_headline.dart:105-109`). المواضع الأربعة المضافة (`wedding-costs.service.ts:1149` و`1161` و`2484`، `wedding-plans.service.ts:682`) عُدّت بالأمر ولم تُقرأ للقص عند الصفر بعد، فلا تُحسب في «يقص» ولا «لا يقص». لا فرق ظاهر اليوم لأن قاعدة `totalAmount cannot be less than paidAmount` (`wedding-cost-aggregate.ts:24`) تمنع الزيادة، فالخطر كامن: يظهر إن سمحت حالة جديدة بدفع أكثر من الإجمالي.
- الحل الجذري: دالة واحدة في `domain/` تعيد المتبقي للاتفاق بسياسة قص واحدة، وتقرؤها المواضع كلها (والعرض الإجمالي يجمع نتائجها).
- الدليل: 2026-11-30 على 05b3ca83c: `grep -rnE "totalAmount[^;]*minus[^;]*paid|\.minus\([^)]*paid" backend/src --include=*.ts` ← 24 سطرًا في 12 ملفًا؛ يُستبعد منها خمسة لا تطرح مدفوع اتفاق (`money-timeline-policy.ts:244`، `money-picture.ts:566` و`578`، `funding-sources.service.ts:454`، `wedding-costs.service.ts:1782`)، فيبقى 19 سطرًا في 11 ملفًا. وقراءة السياق (`money-inventory.txt`، الصف 4).
- إثبات الإغلاق: `grep` الأمر نفسه لا يجد الطرح إلا في الدالة الواحدة، واختبار وحدة لها يغطي الدفع الزائد.
- المرحلة: P-MONEY
- معيار القبول: موضع واحد يعرّف المتبقي للاتفاق، والرئيسية والمال والمزوّد يقرؤون منه.

### NEW-826: تسميات أنواع طلب المساعد في ثلاثة أماكن، وقاعدة العدد العربي مكتوبة مرتين، بلا ثابت مشترك
- الجزء: الاتساق من أول المسار لآخره
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: evidence/aspect-api-contract/text-inventory.txt
- الملفات: `mobile/lib/features/wedding_plans/models/plan_assistant.dart:6-14`، `admin-web/src/features/moderation/AssistantReportsPanel.tsx:22-30`، `backend/src/shared-kernel/voice/count-words.ts`، `mobile/lib/core/utils/arabic_count.dart`
- السبب الجذري: أنواع الطلب السبعة (`PLAN` و`BUDGET_SPLIT` ...) لها تسمية عربية في enum الجوال وفي `KIND_LABELS` بلوحة الإدارة، والرمز في الخادم. اللوحة تعيد الرمز الخام لنوع جديد (`assistantReportAsked`: `|| report.kind`)، فإضافة نوع تحتاج ثلاثة تعديلات ولا اختبار يفشل إن نُسي أحدها. وقاعدة التصريف العددي (`countedWords` في الخادم و`arabicCount` في الجوال، والتعليق في الخادم يقرّ بذلك) مكتوبة مرتين وكل منها يُختبر على حدة؛ وقرأتُ الاثنتين فوجدتهما متطابقتين اليوم.
- الحل الجذري: قائمة الأنواع بتسمياتها يخرجها الخادم (أو ملف تثبيت يكتبه اختباره) فتقرؤها اللوحة والجوال، وملف حالات عدد مشترك يقرؤه الاختباران.
- الدليل: 2026-11-30 على 05b3ca83c: `strings-duplicates.txt` يعرض النصوص السبعة نفسها في الجوال واللوحة؛ و`grep -rln "KIND_LABELS" admin-web/src` ← ملف واحد (لا اختبار يقارنه).
- إثبات الإغلاق: اختبار يفشل حين يُضاف نوع في الخادم بلا تسمية في اللوحة والجوال.
- المرحلة: P-UX
- معيار القبول: نوع جديد للمساعد لا يظهر في اللوحة برمزه الخام، وقاعدة العدد لها حالات مشتركة.

### NEW-827: ردّ الرئيسية يحمل أرقام الميزانية مرتين، أربعة منها باسمين
- الجزء: مصدر واحد للحقيقة
- الخطورة: منخفضة
- الحالة: مفتوحة ومؤكدة
- حالة الإنتاج: قائمة في الإنتاج
- المصدر: evidence/aspect-api-contract/money-inventory.txt
- الملفات: `backend/src/dashboard/dashboard.contracts.ts:40-44` و`93-100`، `backend/src/dashboard/dashboard.service.ts:530-545` و`608-620`، `mobile/lib/features/wedding_plans/models/dashboard_summary.dart:427-440`
- السبب الجذري: كل رقم من خمسة (`budgetTotal`، `confirmedCostTotal`، `paidTotal`، `outstandingTotal`، `remainingBudget`) يُرسل مرتين: في أعلى الرد، وداخل `moneySummary`، أربعة منها باسم آخر (`totalBudget`، `confirmedCost`، `paid`، `outstanding`) و`remainingBudget` بالاسم نفسه في الموضعين. والجوال يقرأ الداخلي ويعود للخارجي (`moneySummary.totalBudget ?? budgetTotal`). لا فرق في القيم اليوم لأن الاسمين من متغير واحد. وليس في العقد التباس في معنى `remainingBudget`: حقل الرد له معنى واحد دائمًا (`money.budget.remaining`، `dashboard.service.ts:414` و`541`)، وحقل `expected.budgetLeft` له حقله المستقل `moneySummary.budgetLeft` (`dashboard.contracts.ts:98`)، واسم `remainingBudget` في `dashboard.service.ts:428` اسم معامل داخلي لـ`buildFinancialWarnings` لا حقل في الرد، فلا يُعدّ هذا عيبًا.
- الحل الجذري: حقل واحد لكل رقم في رد الرئيسية، وسحب الحقول المكررة بعد رفع رقم عقد الواجهة أو بعد انتهاء النسخ القديمة (D93).
- الدليل: 2026-11-30 على 05b3ca83c: قراءة `dashboard.contracts.ts` و`dashboard.service.ts` (الأسطر أعلاه)، وأمر `grep -n "remainingBudget" backend/src/dashboard/*.ts` يثبت أن السطر 428 معامل داخلي.
- إثبات الإغلاق: `grep -n "paidTotal\|confirmedCostTotal" backend/src/dashboard/dashboard.contracts.ts` لا يجد الاسمين القديمين، واختبار الرئيسية يقرأ الحقل الواحد.
- المرحلة: P-MONEY
- معيار القبول: كل رقم مالي في رد الرئيسية باسم واحد في حقل واحد.
