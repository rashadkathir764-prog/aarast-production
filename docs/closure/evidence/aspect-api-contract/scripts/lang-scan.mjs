// Scan user-facing Arabic literals in every layer for words banned by docs/project/LANGUAGE.md (§2, §6, §7) and
// the word «أقساط» banned in the UI (AGENTS.md). Read-only. Usage: node lang-scan.mjs <repoRoot>
import { readFileSync, readdirSync, statSync } from 'node:fs';
import { join, relative } from 'node:path';

const root = process.argv[2];
const BACKSLASH = String.fromCharCode(92);
const AR = /[؀-ۿ]/;

const WORDS = {
  'اللي': 'عامية (§6)',
  'ايش': 'عامية (§6)',
  'إيش': 'عامية (§6)',
  'عشان': 'عامية (§6)',
  'لسا': 'عامية (§6)',
  'بكرة': 'عامية (§6)',
  'كمان': 'عامية (§6)',
  'شوي': 'عامية (§6)',
  'شوف': 'عامية (§6)',
  'بعدين': 'عامية (§6)',
  'مين': 'عامية (§6)',
  'تشتي': 'عامية (§6)',
  'هذي': 'عامية (§6)',
  'ليش': 'عامية (§6)',
  'كذا': 'عامية (§6)',
  'زين': 'عامية (§6)',
  'انحفظ': 'عامية (§6)',
  'النت': 'عامية (§6)',
  'يرجى': 'ممنوع (§2)',
  'الرجاء': 'ممنوع (§2)',
  'نرجو': 'ممنوع (§2)',
  'تعذّر': 'ممنوع (§2)',
  'تعذر': 'ممنوع (§2)',
  'أقساط': 'ممنوعة في الواجهة (AGENTS.md)',
  'قسط': 'قريبة من أقساط',
  'فلتر': 'قاموس (§3)',
  'العروسة': 'قاموس (§6: العروس)',
};
const DIGITS = /[٠-٩]/; // Arabic-Indic digits, banned (§2)
const OTP = /\bOTP\b/;

function walk(d, exts, out = []) {
  for (const n of readdirSync(d)) {
    if (['node_modules', '.dart_tool', 'build', 'dist', '.git', 'generated'].includes(n)) continue;
    const f = join(d, n);
    if (statSync(f).isDirectory()) walk(f, exts, out);
    else if (exts.some((e) => n.endsWith(e)) && !/\.(spec|test)\.(ts|tsx)$/.test(n) && !/_test\.dart$/.test(n)) out.push(f);
  }
  return out;
}
const layers = [
  { name: 'backend', dir: 'backend/src', exts: ['.ts'] },
  { name: 'mobile', dir: 'mobile/lib', exts: ['.dart', '.arb'] },
  { name: 'admin', dir: 'admin-web/src', exts: ['.ts', '.tsx'] },
  { name: 'public-site', dir: 'deploy/public-site', exts: ['.js', '.html'] },
];
const wordRes = Object.keys(WORDS).map((w) => [w, new RegExp('(^|[^\\u0600-\\u06FF])' + w.replace(/[.*+?^${}()|[\]\\]/g, '\\$&') + '($|[^\\u0600-\\u06FF])')]);
const result = {};
for (const L of layers) {
  result[L.name] = { words: {}, digits: [], otp: [], files: 0 };
  for (const f of walk(join(root, L.dir), L.exts)) {
    result[L.name].files++;
    const rel = relative(root, f).split(BACKSLASH).join('/');
    const src = readFileSync(f, 'utf8');
    const lines = src.split('\n');
    for (let i = 0; i < lines.length; i++) {
      const line = lines[i];
      if (/^\s*(\/\/|\*|\/\*)/.test(line)) continue;
      for (const m of line.matchAll(/(['"`])((?:(?!\1)[^\\\n]|\\.)*)\1/g)) {
        const t = m[2];
        if (!AR.test(t)) {
          if (OTP.test(t) && /[A-Za-z]{3}/.test(t) && /otp/i.test(t) && /\s/.test(t) && /[ a-z]{12}/.test(t)) result[L.name].otp.push(rel + ':' + (i + 1));
          continue;
        }
        if (DIGITS.test(t)) result[L.name].digits.push(rel + ':' + (i + 1));
        for (const [w, re] of wordRes) if (re.test(t)) (result[L.name].words[w] ||= []).push(rel + ':' + (i + 1));
      }
    }
  }
}
for (const [layer, r] of Object.entries(result)) {
  console.log('== ' + layer + ' (' + r.files + ' files)');
  for (const [w, locs] of Object.entries(r.words)) console.log('  ' + w + ' [' + WORDS[w] + ']: ' + locs.length + '  e.g. ' + locs.slice(0, 3).join(', '));
  console.log('  Arabic-Indic digits in Arabic literals: ' + r.digits.length + (r.digits.length ? '  e.g. ' + r.digits.slice(0, 3).join(', ') : ''));
}
