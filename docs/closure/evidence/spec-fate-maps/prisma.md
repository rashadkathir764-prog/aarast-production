# خريطة مصير Prisma (المواصفة 2026-08-04، السطور 529 إلى 541)

الحالة عند `05b3ca83c`. الأوامر من `cd /d/ && cd /d/projects/aarast/backend`.

| سطر المصدر | المسار القديم | المصير المقصود | الحالة | الأمر الذي أثبتها |
|---|---|---|---|---|
| 531 | `prisma/schema.prisma` (ملف واحد) | حل إلى مجلد `prisma/schema/` | نُقل كما قيل | `git ls-files prisma/schema.prisma` فارغ، و`ls prisma/schema` يعيد 14 ملفًا |
| 531-533 | ملف لكل مالك يطابق سجل الملكية، و13 ملفًا (12 مالكًا و`platform.prisma`) مع `_base.prisma` | 13 ملفًا و`_base` | نُقل كما قيل | `grep -c "^model " prisma/schema/*.prisma` يعيد: backoffice 1، catalog 8، collaboration 5، finance 7، guests 5، identity 14، marketplace 21، media 1، messaging 6، notifications 3، planning 3، platform 2، tasks 2، والمجموع 78. وهذه أعداد `architecture/ownership-registry.json` نفسها (مقارنة بسكربت `node -e` يقرأ ولا يكتب) |
| 535-536 | `prisma.config.ts` | `schema: "prisma/schema"` | نُقل كما قيل | `grep -n schema prisma.config.ts` يعيد السطر 9 `schema: "prisma/schema"` |
| 537-540 | فرق `migrate diff` فارغ، و`prisma/migrations/` (75) بلا مساس، وصفر ترحيل جديد في المهمة كلها | صفر ترحيل جديد | بغير ما قيل | `node scripts/architecture/published-migrations.cjs --check` (داخل `npm run architecture`) يعيد `pinned=156, modified=0`؛ أي 81 ترحيلًا أُضيفت بعد المواصفة بقرارات المنتج. وتكافؤ المخطط يثبته `node --test -r ts-node/register test/prisma-dmmf-fingerprint.test.ts test/prisma-schema-files.test.ts test/prisma-r2-manifest.test.ts test/architecture-r2-schema-layout.test.ts test/architecture-ownership.test.ts test/architecture-ports.test.ts`: tests 117، pass 117، fail 0 |
| 195-197 | عدد النماذج 48 | 48 نموذجًا | بغير ما قيل | `grep -h "^model " prisma/schema/*.prisma \| wc -l` يعيد 78 |
| 541 | `prisma/seed.ts` | تقسيم إلى مدخل رفيع، والبيانات المزروعة بلا فرق بايت | بغير ما قيل | `git ls-files prisma/seed.ts` فارغ؛ المدخل `prisma/demo-seed.ts` و`prisma/demo-seed/` (7 ملفات)، و`grep -n seed prisma.config.ts` يعيد السطر 12 `seed: "ts-node prisma/demo-seed.ts"` |
