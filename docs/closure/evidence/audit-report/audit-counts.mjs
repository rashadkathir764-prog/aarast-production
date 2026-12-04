#!/usr/bin/env node
// Counts behind docs/closure/AUDIT_REPORT.md (Phase 0, task 17). Read-only: it reads files and runs read-only git
// commands, and prints. It writes nothing. Run from the repository root:
//   node docs/closure/evidence/audit-report/audit-counts.mjs
import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import { pathToFileURL } from 'node:url';

const ROOT = process.cwd();
const CLOSURE = path.join(ROOT, 'docs/closure');
const { parseItemsDetailed, commitTokens, STATUSES, SEVERITIES, PRODUCTION_STATUSES } = await import(
  pathToFileURL(path.join(CLOSURE, 'tools/registry-check.mjs')).href
);

const read = (rel) => fs.readFileSync(path.join(ROOT, rel), 'utf8');
const git = (...args) => execFileSync('git', args, { cwd: ROOT, encoding: 'utf8', maxBuffer: 64 * 1024 * 1024 }).trim();
const out = [];
const say = (s = '') => out.push(s);
const tally = (arr, key) => arr.reduce((m, x) => ((m[key(x)] = (m[key(x)] ?? 0) + 1), m), {});
const line = (obj, order) => (order ?? Object.keys(obj)).map((k) => `${k}=${obj[k] ?? 0}`).join('; ');

// ---------------------------------------------------------------- registry
const partFiles = fs.readdirSync(path.join(CLOSURE, 'registry')).filter((n) => n.endsWith('.md')).sort();
const items = [];
for (const f of partFiles) {
  for (const it of parseItemsDetailed(read(`docs/closure/registry/${f}`)).items) items.push({ ...it, file: f });
}
const F = (it, k) => it.fields[k] ?? '';
const status = (it) => F(it, 'الحالة');
const sev = (it) => F(it, 'الخطورة');
const prod = (it) => F(it, 'حالة الإنتاج');
const SEV_ORDER = [...SEVERITIES, 'غير محددة بعد'];
const FIXED = new Set(STATUSES.slice(1, 4));

say('== A. registry totals (docs/closure/registry/*.md)');
say(`items=${items.length}; distinct ids=${new Set(items.map((i) => i.id)).size}`);
say(`per part file: ${line(tally(items, (i) => i.file))}`);
say(`by status: ${line(tally(items, status), STATUSES)}`);
const unknownStatus = items.filter((i) => !STATUSES.includes(status(i)));
say(`status outside the eleven: ${unknownStatus.length}`);
say(`by severity: ${line(tally(items, sev), SEV_ORDER)}`);
say(`by production status: ${line(tally(items, prod), PRODUCTION_STATUSES)}`);
say('status x severity:');
for (const s of STATUSES) say(`  ${s}: ${line(tally(items.filter((i) => status(i) === s), sev), SEV_ORDER)}`);
const prefixOf = (id) => id.replace(/-\d+$/, '');
say(`by id prefix: ${line(tally(items, (i) => prefixOf(i.id)))}`);
const agentPrefixes = ['REL', 'DOC', 'MOB', 'MONEY', 'SEC', 'CODE', 'ARCH', 'TEST'];
say(`agent-report items (REL DOC MOB MONEY SEC CODE ARCH TEST): ${items.filter((i) => agentPrefixes.includes(prefixOf(i.id))).length}`);
const late = ['NEW-901', 'NEW-920', 'NEW-921', 'NEW-922', 'NEW-923', 'NEW-924', 'NEW-925', 'NEW-926'];
say(`added after the merge (${late.join(' ')}): present=${late.filter((id) => items.some((i) => i.id === id)).length}`);
say('');

// ---------------------------------------------------------------- live
const live = items.filter((i) => prod(i) === 'قائمة في الإنتاج');
say('== B. items whose production status is «قائمة في الإنتاج»');
say(`count=${live.length}; by severity: ${line(tally(live, sev), SEV_ORDER)}`);
say(`by main status: ${line(tally(live, status), STATUSES)}`);
const liveCrit = live.filter((i) => sev(i) === 'حرجة');
say(`critical live, not «مكررة»: ${liveCrit.filter((i) => status(i) !== 'مكررة').map((i) => i.id).join(', ')}; «مكررة»: ${liveCrit.filter((i) => status(i) === 'مكررة').map((i) => `${i.id}<-${F(i, 'مكرر من')}`).join(', ')}`);
for (const s of SEV_ORDER) {
  const ids = live.filter((i) => sev(i) === s).map((i) => `${i.id}[${status(i)}]`);
  if (ids.length) say(`  ${s}: ${ids.join(', ')}`);
}
const unv = items.filter((i) => prod(i) === 'لم يُتحقق منها');
say(`production «لم يُتحقق منها»: ${unv.length}; by severity: ${line(tally(unv, sev), SEV_ORDER)}`);
say(`production «لم يُتحقق منها» and severity حرجة/عالية: ${unv.filter((i) => ['حرجة', 'عالية'].includes(sev(i))).map((i) => i.id).join(', ')}`);
say('');

say('== C. every critical item');
const crit = items.filter((i) => sev(i) === 'حرجة');
say(`count=${crit.length}; by status: ${line(tally(crit, status), STATUSES)}; by production: ${line(tally(crit, prod), PRODUCTION_STATUSES)}`);
for (const i of crit) say(`  ${i.id} | ${status(i)} | ${prod(i)} | ${i.file} | ${i.title.slice(0, 110)}`);
say('');
say('== C2. open high items (status مفتوحة ومؤكدة, severity عالية)');
const openHigh = items.filter((i) => sev(i) === 'عالية' && status(i) === STATUSES[0]);
say(`count=${openHigh.length}: ${openHigh.map((i) => i.id).join(', ')}`);
say('');

// ---------------------------------------------------------------- the two rounds
const round = git('rev-list', '--reverse', 'a3e6fe82d..05b3ca83c').split(/\s+/);
// 05b3ca83c is the verification base that almost every item cites ("على 05b3ca83c"), and it fixes nothing
// (a status-page commit), so it is left out of the match. The other 21 are matched by prefix.
const roundFix = round.filter((h) => !h.startsWith('05b3ca83c'));
// NEW-925 (found and closed in task 17) cites cb11c1ac2 only as context for TEST-01; it was not fixed by a round commit.
const CONTEXT_ONLY = new Set(['NEW-925']);
const citesRound = (it) => {
  if (CONTEXT_ONLY.has(it.id)) return [];
  const toks = commitTokens([F(it, 'الدليل'), F(it, 'الحل الجذري')].join(' '));
  return roundFix.filter((h) => toks.some((t) => h.startsWith(t)));
};
say('== D. the two remediation rounds');
say(`git rev-list --reverse a3e6fe82d..05b3ca83c: ${round.length} commits; matched as fix commits: ${roundFix.length} (all but 05b3ca83c)`);
say(`items of any status citing a round commit: ${items.filter((i) => citesRound(i).length).length}`);
say(`  of them not fixed: ${items.filter((i) => citesRound(i).length && !FIXED.has(status(i))).map((i) => `${i.id}[${status(i)}]`).join(', ')}`);
const fixed = items.filter((i) => FIXED.has(status(i)));
const fixedRound = fixed.filter((i) => citesRound(i).length);
const fixedOther = fixed.filter((i) => !citesRound(i).length);
say(`fixed statuses (2,3,4) overall: ${line(tally(fixed, status), STATUSES.slice(1, 4))}`);
say(`  citing a round commit in الدليل or الحل الجذري: ${fixedRound.length}; ${line(tally(fixedRound, status), STATUSES.slice(1, 4))}`);
for (const s of STATUSES.slice(1, 4)) say(`    ${s}: ${fixedRound.filter((i) => status(i) === s).map((i) => i.id).join(', ')}`);
say(`  not citing a round commit (fixed before a3e6fe82d or by other work): ${fixedOther.length}; ${line(tally(fixedOther, status), STATUSES.slice(1, 4))}`);
say(`  by id prefix of the latter: ${line(tally(fixedOther, (i) => prefixOf(i.id)))}`);
// the review table: commit | date | claim | verdict | evidence | linked items
const review = read('docs/closure/evidence/registry-merge/fragments/review-round-commits.md').split(/\r?\n/).filter((l) => /^\|\s*`[0-9a-f]{7,}`/.test(l));
say(`review-round-commits table rows: ${review.length}; verdicts: ${line(tally(review, (l) => l.split('|')[4].trim()))}`);
const byId = new Map(items.map((i) => [i.id, i]));
for (const l of review) {
  const cells = l.split('|').map((c) => c.trim());
  const ids = [...cells[6].matchAll(/[A-Z]+-\d+/g)].map((m) => m[0]);
  const st = ids.map((id) => `${id}:${byId.has(id) ? status(byId.get(id)) : 'غير موجود'}`);
  say(`  ${cells[1].replace(/`/g, '')} | ${cells[4]} | ${st.join('، ') || '(لا بند)'}`);
}
const introduced = ['NEW-753', 'NEW-754'].map((id) => `${id}:${sev(byId.get(id))}:${status(byId.get(id))}:${prod(byId.get(id))}`);
say(`defects introduced by round commits: ${introduced.join('; ')}`);
const fromRounds = ['NEW-755', 'NEW-756', 'NEW-757'].map((id) => `${id}:${sev(byId.get(id))}:${status(byId.get(id))}`);
say(`other new items from the round review: ${fromRounds.join('; ')}`);
say('');

// ---------------------------------------------------------------- the nineteen sections
// Each item goes to one section by its «الجزء» line. The map is fixed here so the report can be re-derived.
const SECTION_OF = {
  'قرار أو سؤال من الأرشيف': 3, 'القرارات': 3,
  'المعمارية': 4,
  'الخادم': 5, 'جودة الكود': 5, 'تعقيد الكود وقابلية صيانته': 5, 'قاعدة البيانات وسلامة البيانات': 5,
  'الأداء وكفاءة الموارد': 5, 'تكامل عقد الواجهات': 5, 'مصدر واحد للحقيقة': 5, 'الاتساق من أول المسار لآخره': 5,
  'المال': 6, 'القرارات والمال': 6, 'اللغة والمال': 6, 'السوق والمزوّدون': 6, 'الضيوف والمهام': 6, 'المنتج': 6,
  'المزود والإدارة': 6,
  'الفحوص': 7, 'الاختبارات والبوابات': 7, 'الاختبارات والبنية': 7, 'سلامة الحوكمة': 7,
  'الجوال': 8, 'العمل بلا اتصال والمزامنة': 8,
  'الواجهة ورحلات المستخدم': 9, 'واجهة الجوال': 9, 'الواجهة': 9, 'رحلة من الأرشيف': 9, 'الجوال والتجربة': 9,
  'الواجهة والتجربة': 9, 'لوحة الإدارة': 9,
  'الوثائق': 10, 'القرارات والوثائق': 10, 'الإصدار والوثائق': 10, 'السجل': 10,
  'الأمان والخصوصية': 12, 'أمان المكتبات وسلسلة التوريد': 12, 'الكود والخصوصية': 12,
  'التشغيل والنشر': 15, 'الإصدار والنشر': 15, 'الإصدار والمتجر': 15, 'النشر والتشغيل': 15, 'الإنتاج والتشغيل': 15,
  'الخادم الحي': 15, 'المتجر والسياسات': 15, 'التسليم': 15, 'الإصدار والتسليم': 15, 'التشغيل': 15,
};
say('== E. per report section (one section per item, by «الجزء»)');
const unmapped = items.filter((i) => !(F(i, 'الجزء') in SECTION_OF));
say(`unmapped items: ${unmapped.length} ${unmapped.map((i) => `${i.id}(${F(i, 'الجزء')})`).join(', ')}`);
for (const n of [3, 4, 5, 6, 7, 8, 9, 10, 12, 15]) {
  const s = items.filter((i) => SECTION_OF[F(i, 'الجزء')] === n);
  const open = s.filter((i) => status(i) === STATUSES[0]);
  const rf = s.filter((i) => FIXED.has(status(i)) && citesRound(i).length);
  const lv = s.filter((i) => prod(i) === 'قائمة في الإنتاج');
  say(`-- section ${n}: items=${s.length}`);
  say(`   now by status: ${line(tally(s, status), STATUSES)}`);
  say(`   open-and-confirmed by severity: ${line(tally(open, sev), SEV_ORDER)}`);
  say(`   fixed in the rounds (open at a3e6fe82d): ${rf.length} -> ${rf.map((i) => `${i.id}[${status(i)}]`).join(', ')}`);
  say(`   live «قائمة في الإنتاج»: ${lv.length}; ${line(tally(lv, sev), SEV_ORDER)} -> ${lv.map((i) => i.id).join(', ')}`);
  const top = s.filter((i) => ['حرجة', 'عالية'].includes(sev(i)) && !['أُصلحت وتحقق إصلاحها', 'مكررة', 'ثبت عدم صحتها'].includes(status(i)));
  say(`   critical/high still carrying work: ${top.length} (${line(tally(top, sev), ['حرجة', 'عالية'])}) -> ${top.map((i) => `${i.id}[${sev(i)}/${status(i)}]`).join(', ')}`);
}
const agentFiles = items.filter((i) => /AGENTS\.md|CLAUDE\.md|\.claude\/|\.superpowers|superpowers/i.test(F(i, 'الملفات')));
say(`-- section 11 (items whose الملفات names AGENTS.md, CLAUDE.md, .claude/ or superpowers): ${agentFiles.length} -> ${agentFiles.map((i) => `${i.id}[${status(i)}]`).join(', ')}`);
const risk = items.filter((i) => prefixOf(i.id) === 'RISK');
say(`-- section 16 RISK items: ${risk.map((i) => `${i.id}[${sev(i)}/${status(i)}/${prod(i)}]`).join(', ')}`);
const decisionItems = items.filter((i) => status(i) === 'قرار ينتظر الاعتماد');
const externalItems = items.filter((i) => status(i) === 'متطلب خارجي');
say(`-- section 17: registry items waiting for a decision=${decisionItems.length}; external requirement=${externalItems.length} -> ${externalItems.map((i) => i.id).join(', ')}`);
say('');

say('== F. named items');
const named = ['NEW-12', 'NEW-101', 'NEW-501', 'NEW-513', 'NEW-511', 'NEW-502', 'NEW-503', 'NEW-504', 'NEW-505', 'SEC-01', 'MONEY-01',
  'MONEY-02', 'SEC-02', 'NEW-02', 'NEW-03', 'NEW-04', 'NEW-05', 'NEW-201', 'NEW-863', 'NEW-864', 'NEW-901', 'NEW-920', 'NEW-921', 'NEW-922', 'NEW-923',
  'ARCH-01', 'ARCH-02', 'ARCH-03', 'CODE-03', 'TEST-03', 'MOB-02', 'MOB-05', 'RA-MO-345', 'NEW-801', 'NEW-924', 'NEW-925',
  'MOB-01', 'TEST-01', 'TEST-04', 'TEST-06', 'RA-ST-03', 'REL-09', 'RA-OP-22', 'REL-02'];
for (const id of named) {
  const i = byId.get(id);
  const dupOf = i && F(i, 'مكرر من') ? ` | مكرر من ${F(i, 'مكرر من')}` : '';
  say(i ? `  ${id} | ${sev(i)} | ${status(i)} | ${prod(i)} | ${i.file}${dupOf} | ${i.title.slice(0, 100)}` : `  ${id} | missing`);
}
say('');

// ---------------------------------------------------------------- requirements, decisions, aspects
say('== G. requirements (docs/closure/requirements/*.md)');
for (const f of fs.readdirSync(path.join(CLOSURE, 'requirements')).filter((n) => n.endsWith('.md')).sort()) {
  const r = parseItemsDetailed(read(`docs/closure/requirements/${f}`)).items;
  say(`${f}: items=${r.length}; الحكم: ${line(tally(r, (i) => F(i, 'الحكم')))}; حالة المتطلب: ${line(tally(r, (i) => F(i, 'حالة المتطلب')))}`);
  const bad = r.filter((i) => ['لا يعمل', 'بمنطق خاطئ'].includes(F(i, 'الحكم')));
  if (bad.length) say(`   لا يعمل/بمنطق خاطئ: ${bad.map((i) => `${i.id}[${F(i, 'الحكم')}]`).join(', ')}`);
}
const decs = parseItemsDetailed(read('docs/closure/DECISIONS_PENDING.md')).items;
const decKey = (i) => (F(i, 'حالة القرار').startsWith('معلّق') ? 'يبدأ بـ«معلّق»' : 'غير ذلك');
say(`== H. DECISIONS_PENDING.md: items=${decs.length}; حالة القرار: ${line(tally(decs, decKey))}`);
say(`   not starting with «معلّق»: ${decs.filter((i) => decKey(i) === 'غير ذلك').map((i) => i.id).join(', ')}`);
const aspectRows = read('docs/closure/ASPECTS.md').split(/\r?\n/).filter((l) => /^\|\s*\d+\s*\|/.test(l)).slice(0, 17);
say(`== I. ASPECTS.md summary rows=${aspectRows.length}; verdicts: ${line(tally(aspectRows, (l) => l.split('|')[3].trim()))}`);
say('');

// ---------------------------------------------------------------- LIVE_RISKS.md
const lr = read('docs/closure/LIVE_RISKS.md');
const srvStart = lr.indexOf('## المخاطر القائمة على الخادم');
const appStart = lr.indexOf('## المخاطر القائمة في التطبيق المثبت');
const appEnd = lr.indexOf('## حفظات في المدى');
const srvRows = lr.slice(srvStart, appStart).split(/\r?\n/).filter((l) => /^\|\s*\d+\s*\|/.test(l));
const appHeads = lr.slice(appStart, appEnd).split(/\r?\n/).filter((l) => /^###\s/.test(l));
const appIds = new Set(appHeads.flatMap((h) => [...h.matchAll(/[A-Z]+-\d+/g)].map((m) => m[0])));
say(`== J. LIVE_RISKS.md: server table rows=${srvRows.length}; by its severity: ${line(tally(srvRows, (l) => l.split('|')[4].trim()))}`);
say(`   installed-app headings=${appHeads.length}; ids in them=${appIds.size}`);
say('');

// ---------------------------------------------------------------- fate maps
say('== K. spec fate maps (docs/closure/evidence/spec-fate-maps/*.md), column read by its header name');
for (const m of ['backend', 'prisma', 'mobile', 'admin']) {
  const rows = read(`docs/closure/evidence/spec-fate-maps/${m}.md`).split(/\r?\n/).filter((l) => l.startsWith('|'));
  const head = rows[0].split('|').map((c) => c.trim());
  const col = (name) => head.indexOf(name);
  const body = rows.slice(2).map((l) => l.split('|').map((c) => c.trim()));
  const st = col('الحالة');
  say(`${m}: rows=${body.length}; ${line(tally(body, (c) => c[st]))}`);
  for (const c of body.filter((c) => c[st] !== 'نُقل كما قيل')) {
    say(`   ${c[col('سطر المصدر')]} | ${c[col('المسار القديم')]} | ${c[col('المصير المقصود')]} | ${c[st]}`);
  }
}
say('');

// ---------------------------------------------------------------- git: the four states and inventory
say('== L. the four project states');
say(`first commit adding ARCHITECTURE.md: ${git('log', '--diff-filter=A', '--format=%h %ad', '--date=short', '--', 'ARCHITECTURE.md')}`);
say(`first commit adding a .dependency-cruiser.cjs anywhere: ${git('log', '--diff-filter=A', '--format=%h %ad %s', '--date=short', '--', '.dependency-cruiser.cjs', '*/.dependency-cruiser.cjs').split('\n').pop()}`);
const r0 = git('log', '--diff-filter=A', '--format=%H', '--', 'ARCHITECTURE.md');
const pre = `${r0}^`;
const states = [['pre-R0 (parent of the R0 commit)', pre], ['R0 commit', r0], ['closure declaration', '342422c67'], ['before the rounds = production', 'a3e6fe82d'], ['now = main', '05b3ca83c']];
for (const [n, c] of states) say(`${n}: ${git('show', '-s', '--format=%h %ad %s', '--date=short', c)}`);
say(`commits pre-R0..342422c67: ${git('rev-list', '--count', `${pre}..342422c67`)}; 342422c67..a3e6fe82d: ${git('rev-list', '--count', '342422c67..a3e6fe82d')}; a3e6fe82d..05b3ca83c: ${git('rev-list', '--count', 'a3e6fe82d..05b3ca83c')}`);
say(`commits after the merge note 4cca54b76 up to 05b3ca83c: ${git('rev-list', '--count', '4cca54b76..05b3ca83c')}`);
say(`main = ${git('rev-parse', '--short=9', 'main')}`);
say('');
say('== M. inventory at each state (git ls-tree, tracked files)');
const tree = (c) => git('ls-tree', '-r', '--name-only', c).split('\n');
const inventory = (c) => {
  const t = tree(c);
  const cnt = (re) => t.filter((p) => re.test(p)).length;
  return {
    'backend/src ts': cnt(/^backend\/src\/.*\.ts$/),
    'backend/test files': cnt(/^backend\/test\//),
    migrations: cnt(/^backend\/prisma\/migrations\/[^/]+\/migration\.sql$/),
    'prisma models': git('grep', '-h', '-E', '^model ', c, '--', 'backend/prisma').split('\n').filter(Boolean).length,
    'mobile/lib dart': cnt(/^mobile\/lib\/.*\.dart$/),
    'mobile/test files': cnt(/^mobile\/test\//),
    'admin-web/src files': cnt(/^admin-web\/src\//),
    'docs md': cnt(/^docs\/.*\.md$/),
  };
};
const inv = {};
for (const [n, c] of states) {
  inv[c] = inventory(c);
  say(`${n} ${git('rev-parse', '--short=9', c)}: ${Object.entries(inv[c]).map(([k, v]) => `${k}=${v}`).join('; ')}`);
}
const same = Object.keys(inv[r0]).every((k) => inv[r0][k] === inv[pre][k]);
say(`inventory at the R0 commit equals its parent on all ${Object.keys(inv[r0]).length} measures: ${same}`);
say(`change a3e6fe82d -> 05b3ca83c: ${Object.keys(inv['05b3ca83c']).map((k) => `${k}=${inv['05b3ca83c'][k] - inv['a3e6fe82d'][k]}`).join('; ')}`);
const big = [
  'backend/src/modules/identity/internal/auth/auth.service.ts',
  'backend/src/modules/collaboration/internal/sharing.service.ts',
  'backend/src/wedding-costs/wedding-costs.service.ts',
];
for (const p of big) {
  const n = (c) => git('show', `${c}:${p}`).split('\n').length;
  say(`lines ${p}: 342422c67=${n('342422c67')}; a3e6fe82d=${n('a3e6fe82d')}; 05b3ca83c=${n('05b3ca83c')}`);
}

process.stdout.write(out.join('\n') + '\n');
