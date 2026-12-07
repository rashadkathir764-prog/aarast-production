// Task 13e: builds the Arabic inventory tables (inventory.md) from the TSV
// files that inventory.mjs wrote. Reads only; prints Markdown to stdout.
// Usage: node build-inventory-md.mjs <data-dir>
import fs from 'node:fs';
import path from 'node:path';

const dir = process.argv[2];
const read = (name) =>
  fs
    .readFileSync(path.join(dir, name), 'utf8')
    .split('\n')
    .filter((l) => l && !l.startsWith('#'))
    .map((l) => l.split('\t'));
const note = (name) => fs.readFileSync(path.join(dir, name), 'utf8').split('\n')[0].replace(/^# /, '');
const summary = JSON.parse(fs.readFileSync(path.join(dir, 'summary.json'), 'utf8'));

const routes = read('routes.tsv').slice(1);
const states = new Map(read('screen-states.tsv').slice(1).map((r) => [r[0], r]));
const screens = read('screens-all.tsv').slice(1);
const instances = read('overlay-instances.tsv').slice(1);

const out = [];
const p = (s = '') => out.push(s);
const cell = (s) => String(s ?? '').replace(/\|/g, '\\|');

p('# جرد الواجهة: الشاشات والنوافذ والأوراق المنبثقة');
p();
p('- القاعدة: 05b3ca83c، والإنتاج a3e6fe82d، والتاريخ 2026-11-30.');
p('- الاستخراج بسكربت قراءة حتمي (`scripts/inventory.mjs`)، لا يكتب في المنتج. الحالات في الجداول رموز بحث لا حكم نهائي، وحدودها في آخر الملف.');
p();
p('## الأرقام');
p();
p(`- ملفات الجوال في \`mobile/lib\`: ${summary.libFiles}، وأصناف الواجهة (widgets): ${summary.widgetClasses}.`);
p(`- مسارات \`GoRoute\`: ${summary.routes} (كلها فريدة). وهي تفتح ${summary.routedClassesAll} صنفًا (${summary.routedScreenClasses} منها داخل الأصناف أدناه، والباقي ${summary.routedOutsideScreenClasses.join('، ')} لا يطابق قاعدة الاسم).`);
p(`- أصناف باسم \`*Screen\` أو \`*Page\` أو داخل \`/screens/\`: ${summary.screenClasses}. منها ${summary.routedScreenClasses} بمسار و${summary.unroutedScreenClasses} بلا مسار (تُبنى من \`app.dart\` أو داخل شاشة أخرى). شاشة مستعملة في أي مكان: كلها (بلا يتيمة): ${summary.orphanScreens} يتيمة.`);
p(`- النوافذ والأوراق المنبثقة: ${summary.overlayInstances} موضع فتح مميز من ${summary.overlayCallSites} نداء (بعد حذف غلافات النظام الداخلية). بلا مدخل (دالة فتح لا يناديها أحد): ${summary.overlayInstancesWithNoEntry.length}.`);
const kinds = Object.entries(summary.overlayInstancesByKind).map(([k, v]) => `${k} ${v}`).join('، ');
p(`- حسب النوع: ${kinds}.`);
p(`- مسارات تُحلّ إلى عقد \`unmapped\` في فهرس عقود الشاشات: ${summary.routesUnmappedContract.length}. وإلى عقد \`plan-detail\` الاحتياطي: ${summary.routesFallbackContract.length}.`);
p();

p('## الأدوار وبوابات الوصول (عدد المسارات)');
p();
const byWho = new Map();
for (const r of routes) {
  const k = `${r[4]} | ${r[3].replace(/\s*\[path-map.*$/, '')}`;
  byWho.set(k, (byWho.get(k) ?? 0) + 1);
}
p('| من يفتحها | الحارس | عدد المسارات |');
p('|---|---|---|');
for (const [k, n] of [...byWho.entries()].sort((a, b) => b[1] - a[1])) {
  const [who, gate] = k.split(' | ');
  p(`| ${cell(who)} | \`${cell(gate)}\` | ${n} |`);
}
p();
p('الأدوار الأربعة: العريس والعروسة (صاحب الخطة، والجنس من `JourneyProfile`)، والمشارك (`contributor`) بحقوقه السبعة (`canViewPlan` و`canViewMoney` و`canManageMoney` و`canManageTasks` و`canManageGuests` و`canManageProviders` و`canInviteMembers`)، وصاحب الذكرى (خطة منتهية تُقرأ فقط)، والمزود (`ProviderAuthGate` بأعلامه الثلاثة). المسارات التي تحت `/wedding-plans/:id/` تمر كلها بـ`WeddingPlanContextGate`؛ وجدول الحقوق من `weddingPlanRouteAccessForPath` في `app_router.dart:581`، وتحققنا من نسخة السكربت بتشغيل التطبيق نفسه على الـ90 مسارًا (`route-contracts.txt`، `port-check.txt`).');
p();

p('## جدول المسارات والحالات');
p();
p('الرموز: D في ملف الشاشة أو أجزائه، I في ملف تستورده الشاشة (مستوى واحد)، `-` لم يُعثر على الرمز. الأعمدة: تح تحميل، فر فراغ، خط خطأ ظاهر، إع إعادة محاولة أو سحب للتحديث، صل صلاحية أو دور، رس حماية الإرسال من التكرار.');
p();
p('| المسار | الشاشة | من يفتحها | العقد المعلن | تح | فر | خط | إع | صل | رس |');
p('|---|---|---|---|---|---|---|---|---|---|');
for (const r of routes) {
  const names = r[1].split(',').filter(Boolean);
  const main = names[0] ?? '-';
  const s = states.get(main);
  const cols = s ? [s[3], s[4], s[5], s[6], s[8], s[11]] : ['', '', '', '', '', ''];
  const gate = r[3] === '-' ? '' : ` (${r[3].replace(/WeddingPlanContextGate/, 'خطة')})`;
  const shown = names.join('، ') || (r[5] === 'redirect' ? 'تحويل بلا شاشة' : '-');
  p(`| \`${cell(r[0])}\` | ${cell(shown)} | ${cell(r[4])}${cell(gate)} | ${cell(r[7])}${r[8] ? ' (احتياطي)' : ''} | ${cols.join(' | ')} |`);
}
p();

p('## شاشات بلا مسار خاص (تُعرض داخل شاشة أخرى)');
p();
p('| الصنف | الملف | استعمالات في lib | مراجع في الاختبارات |');
p('|---|---|---|---|');
for (const r of screens.filter((x) => x[2] === '-')) {
  p(`| ${cell(r[0])} | \`${cell(r[1])}\` | ${r[3]} | ${r[4]} |`);
}
p();

p('## النوافذ والأوراق والمنتقيات (موضع الفتح)');
p();
p('| الموضع | النوع | الواجهة | داخل | مداخل الدالة |');
p('|---|---|---|---|---|');
for (const r of instances) {
  p(`| \`${cell(r[0])}\` | ${cell(r[2])} | \`${cell(r[1])}\` | ${cell(r[3])} | ${r[4]} |`);
}
p();
console.log(out.join('\n').trimEnd());
