#!/usr/bin/env node
// The money/privacy set of the trial-deploy gate in docs/closure/MASTER_PLAN.md (section 6.3).
// Read-only: reads docs/closure/registry/*.md, prints to stdout, writes nothing.
// Usage (from the repository root): node gate-set.mjs
//
// The registry has no "money" or "privacy" field, so the set is computed by a written rule:
//   an item is in the set when it is critical or high, its status is not closed, and
//   (a) its id starts with MONEY- or SEC-, or
//   (b) its title line matches one of the MONEY or PRIVACY words below.
// Only the title line is read, so a word inside a long evidence text does not pull an item in.
// Items the rule cannot see are added by id in EXTRA with a written reason; none is removed by hand.

import { readFileSync, readdirSync } from 'node:fs';

const CLOSED = new Set(['أُصلحت وتحقق إصلاحها', 'مكررة', 'ثبت عدم صحتها', 'إيجابية']);
// Words are matched as substrings of the title line. Two words were dropped after a first run
// because they matched titles outside money and privacy: «تدفع» (CODE-03, «تدفع التحقق») and
// «محو» alone (NEW-513, «تمحو شجرة الإصدار»); «محو حساب» stays.
const MONEY = ['المال', 'مال ', 'دفعة', 'دفعات', 'يدفع', 'المهر', 'مهر', 'الميزانية', 'ميزانية', 'سعر', 'الدين', 'اتفاق', 'سلفة', 'أقساط', 'قسط', 'حجز', 'money', 'payment', 'price', 'budget'];
const PRIVACY = ['خصوصية', 'الخصوصية', 'صلاحية', 'صلاحيات', 'يكشف', 'تكشف', 'رقم المالك', 'رقم طرف', 'رقم العروسة', 'صور النساء', 'حفلات النساء', 'محو حساب', 'غير المشفرة', 'مكشوف', 'privacy', 'permission', 'leak'];
// Added by id after the fix-round-1 review (ج1-ث4): the rewrite of a queued «add» that may already
// have reached the server can create a second funding source (money), see NEW-921 and
// studies/idempotency.md; the title names no money word.
const EXTRA = { 'RA-MO-30': 'rewrites a queued add that may have reached the server; second funding source (NEW-921)' };

const out = [];
const rows = [];
for (const f of readdirSync('docs/closure/registry').filter((x) => x.endsWith('.md')).sort()) {
  const text = readFileSync(`docs/closure/registry/${f}`, 'utf8');
  for (const b of text.split(/^### /m).slice(1)) {
    const title = b.split('\n')[0];
    const id = title.slice(0, title.indexOf(':')).trim();
    const get = (k) => { const m = b.match(new RegExp(`^- ${k}:[ \\t]*(.*)$`, 'm')); return m ? m[1].trim() : ''; };
    const sev = get('الخطورة');
    const status = get('الحالة');
    if (CLOSED.has(status) || (sev !== 'حرجة' && sev !== 'عالية')) continue;
    const lower = title.toLowerCase();
    let why = '';
    if (/^(MONEY|SEC)-/.test(id)) why = 'id';
    else {
      const m = MONEY.find((w) => lower.includes(w.toLowerCase()));
      const p = PRIVACY.find((w) => lower.includes(w.toLowerCase()));
      if (m) why = `money:${m.trim()}`;
      else if (p) why = `privacy:${p}`;
      else if (EXTRA[id]) why = `extra:${EXTRA[id]}`;
    }
    rows.push({ id, sev: sev === 'حرجة' ? 'C' : 'H', status, phase: get('المرحلة'), prod: get('حالة الإنتاج'), why, file: f });
  }
}
const set = rows.filter((r) => r.why);
out.push(`open critical and high items: ${rows.length}; in the money/privacy set: ${set.length}`);
out.push('');
out.push('the set (id severity phase | status | production | why)');
for (const r of set) out.push(`${r.id} ${r.sev} ${r.phase} | ${r.status} | ${r.prod} | ${r.why}`);
out.push('');
out.push('ids: ' + set.map((r) => r.id).join(' '));
out.push('');
out.push('open critical and high items outside the set (id severity phase)');
for (const r of rows.filter((x) => !x.why)) out.push(`${r.id} ${r.sev} ${r.phase}`);
process.stdout.write(out.join('\n') + '\n');
