# برنامج الإغلاق

هذا المجلد هو بيت برنامج الإغلاق: خطط كل مرحلة وتصميمها، وسجل البنود الذي يتتبع ما بقي، والأدلة التي تثبت كل بند. المرجع الوحيد لتتبع الإغلاق هو السجل داخله. عند إغلاق البرنامج ينتقل المجلد كله إلى `docs/archive/` ولا يُحدَّث بعدها.

## من أين تبدأ

1. [AUDIT_REPORT.md](AUDIT_REPORT.md): التقرير الكامل، الحالات الأربع للمشروع وأقسامه التسعة عشر.
2. [LIVE_RISKS.md](LIVE_RISKS.md): ما هو قائم الآن على الخادم الحي، وخيارات احتوائه.
3. [MASTER_PLAN.md](MASTER_PLAN.md): الخطة الرئيسية المصححة، ومراحلها وبواباتها.
4. [DECISIONS_PENDING.md](DECISIONS_PENDING.md): القرارات التي تنتظر رشاد، وترتيب عرضها.

## مخرجات المرحلة 0

| الملف | ما فيه |
|---|---|
| [REGISTRY.md](REGISTRY.md) | فهرس سجل البنود: الحالات الإحدى عشرة، والأعداد، وقواعد التوليد. البنود نفسها في [registry/](registry/) |
| [REQUIREMENTS.md](REQUIREMENTS.md) | فهرس مصفوفة تتبع المتطلبات. البنود في [requirements/](requirements/) |
| [AUDIT_REPORT.md](AUDIT_REPORT.md) | التقرير الكامل: «قبل الجولتين» و«الآن» و«على الخادم الحي» لكل قسم |
| [DECISIONS_PENDING.md](DECISIONS_PENDING.md) | القرارات المعلقة: المشكلة والدليل والخيارات والتوصية والرأي المستقل |
| [MASTER_PLAN.md](MASTER_PLAN.md) | الخطة الرئيسية المصححة وتعريفات الاكتمال والبوابات |
| [ASPECTS.md](ASPECTS.md) | الجوانب السبعة عشر: حكم كل جانب ودليله ومعيار قبوله |
| [LIVE_RISKS.md](LIVE_RISKS.md) | مخاطر الخادم الحي وخيارات الاحتواء |
| [studies/](studies/) | دراسات بلا كود: منع التكرار، ومقاييس جودة الكود، وإطار تقييم الواجهة |
| [sources/](sources/) | المصادر التاريخية محفوظة بنصها، وبصماتها في [sources/README.md](sources/README.md) |
| [evidence/](evidence/) | الأدلة: لكل فحص أو بند مجلد فيه الأمر والنتيجة والحفظ الأساس |
| [tools/](tools/) | `registry-check.mjs` فاحص السجل واختباره |
| [plans/](plans/) | تصميم المرحلة 0 ([plans/2026-11-30-phase-0-design.md](plans/2026-11-30-phase-0-design.md)) وخطة تنفيذها ([plans/2026-11-30-phase-0.md](plans/2026-11-30-phase-0.md)) |

## الفحص

```
node docs/closure/tools/registry-check.mjs
node docs/closure/tools/registry-check.mjs --sources
```
