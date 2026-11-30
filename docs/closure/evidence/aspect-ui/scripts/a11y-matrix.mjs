// Task 13e: matrices per run from a11y/results.tsv (written by
// a11y-summary.mjs). Prints Markdown. Usage: node a11y-matrix.mjs <results.tsv>
import fs from 'node:fs';

const rows = fs
  .readFileSync(process.argv[2], 'utf8')
  .split('\n')
  .slice(1)
  .filter(Boolean)
  .map((l) => l.split('\t'));
const get = (run, size, screen, guide) =>
  rows.find((r) => r[0] === run && r[1] === size && r[2] === screen && r[3] === guide);
const screens = [...new Set(rows.filter((r) => r[0] === 'main' && !r[2].startsWith('control')).map((r) => r[2]))];
const cellOf = (r) => (!r ? 'لم يُشغَّل' : r[4] === 'PASS' ? 'ناجح' : `فشل ${r[5]}`);
const out = [];
const p = (s = '') => out.push(s);

function table(title, cols, guide) {
  // cols: [[header, run, size], ...]
  p(`### ${title}`);
  p();
  p(`| الشاشة | ${cols.map((c) => c[0]).join(' | ')} |`);
  p(`|---|${cols.map(() => '---').join('|')}|`);
  for (const s of screens) {
    p(`| ${s} | ${cols.map((c) => cellOf(get(c[1], c[2], s, guide))).join(' | ')} |`);
  }
  p();
}
const fonts = [
  ['320 × 1.3', 'main', '320x800@1.3'],
  ['360 × 1.3', 'main', '360x800@1.3'],
  ['420 × 1.3', 'main', '420x900@1.3'],
];
const ahem = [
  ['320 × 1.3', 'ahem', '320x800@1.3-ahem'],
  ['360 × 1.3', 'ahem', '360x800@1.3-ahem'],
  ['420 × 1.3', 'ahem', '420x900@1.3-ahem'],
];
const ahemBride = [
  ['320 × 1.3 عروسة', 'ahem-bride', '320x800@1.3-ahem-bride'],
  ['360 × 1.3 عروسة', 'ahem-bride', '360x800@1.3-ahem-bride'],
  ['420 × 1.3 عروسة', 'ahem-bride', '420x900@1.3-ahem-bride'],
];
const extra = [
  ['360 × 1.0', 'extra-scale1', '360x800@1.0'],
  ['360 × 2.0', 'extra-scale2', '360x800@2.0'],
  ['390 × 1.3', 'extra-390-tablet', '390x844@1.3'],
  ['لوح 800×1280 × 1.3', 'extra-390-tablet', '800x1280@1.3'],
  ['360 طويل (2400) × 1.3', 'tall', '360x2400@1.3'],
];
table('هدف اللمس (androidTapTargetGuideline) بخط التطبيق', fonts, 'androidTapTargetGuideline');
table('اسم الزر (labeledTapTargetGuideline) بخط التطبيق', fonts, 'labeledTapTargetGuideline');
table('التباين (textContrastGuideline) بخط التجربة، ألوانه مضبوطة (القراءة الصحيحة)', ahem, 'textContrastGuideline');
table('التباين (textContrastGuideline) بخط التجربة، بلون العروسة (الوردي)', ahemBride, 'textContrastGuideline');
table('التباين (textContrastGuideline) بخط التطبيق، قراءة منحازة (انظر الضوابط في row.md)', fonts, 'textContrastGuideline');
table('أبعاد إضافية: هدف اللمس', extra, 'androidTapTargetGuideline');
table('أبعاد إضافية: اسم الزر', extra, 'labeledTapTargetGuideline');
console.log(out.join('\n').trimEnd());
