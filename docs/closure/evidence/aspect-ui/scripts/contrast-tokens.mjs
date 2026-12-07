// Task 13e: WCAG 2.x contrast of the app's own colour tokens, computed from
// the numbers in mobile/lib/core/experience_v3/aarast_v3_foundations.dart
// (read from the file, not typed here). Pairs are text token on surface token.
// Usage: node contrast-tokens.mjs <repo-root>
import fs from 'node:fs';
import path from 'node:path';

const root = process.argv[2];
const file = path.join(root, 'mobile/lib/core/experience_v3/aarast_v3_foundations.dart');
const text = fs.readFileSync(file, 'utf8');
const color = {};
let inColor = false;
text.split('\n').forEach((line, i) => {
  if (/abstract final class AarastV3Color/.test(line)) inColor = true;
  else if (inColor && /^}/.test(line)) inColor = false;
  if (!inColor) return;
  const m = line.match(/static const (\w+) = Color\(0xFF([0-9A-Fa-f]{6})\);/);
  if (m) color[m[1]] = { hex: m[2].toUpperCase(), line: i + 1 };
  const alias = line.match(/static const (\w+) = (\w+);/);
  if (alias && color[alias[2]]) color[alias[1]] = { ...color[alias[2]], line: i + 1 };
});
// The bride's accent has two shades written inline (aarast_journey_profile.dart,
// JourneyAccent.bride); read them from that file as well.
const profile = fs.readFileSync(
  path.join(root, 'mobile/lib/core/experience_v3/aarast_journey_profile.dart'),
  'utf8',
);
const brideBlock = profile.slice(profile.indexOf('static const bride = JourneyAccent('));
const brideDark = brideBlock.match(/primaryDark:\s*Color\(0xFF([0-9A-Fa-f]{6})\)/);
const brideMid = brideBlock.match(/primaryMid:\s*Color\(0xFF([0-9A-Fa-f]{6})\)/);
const brideNight = brideBlock.match(/night:\s*Color\(0xFF([0-9A-Fa-f]{6})\)/);
const lineOfProfile = (needle) =>
  profile.slice(0, profile.indexOf(needle)).split('\n').length;
if (brideDark) color.brideDark = { hex: brideDark[1].toUpperCase(), line: lineOfProfile(brideDark[0]) };
if (brideMid) color.brideMid = { hex: brideMid[1].toUpperCase(), line: lineOfProfile(brideMid[0]) };
if (brideNight) color.brideNight = { hex: brideNight[1].toUpperCase(), line: lineOfProfile(brideNight[0]) };
const lin = (v) => {
  v /= 255;
  return v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4;
};
const lum = (hex) => {
  const n = parseInt(hex, 16);
  return 0.2126 * lin((n >> 16) & 255) + 0.7152 * lin((n >> 8) & 255) + 0.0722 * lin(n & 255);
};
const ratio = (a, b) => {
  const la = lum(color[a].hex);
  const lb = lum(color[b].hex);
  return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05);
};
const pairs = [
  ['text', 'canvas'], ['text', 'paper'],
  ['textMuted', 'canvas'], ['textMuted', 'paper'], ['textMuted', 'paperQuiet'],
  ['textFaint', 'canvas'], ['textFaint', 'paper'], ['textFaint', 'paperQuiet'],
  ['textFaint', 'primarySoft'], ['textFaint', 'line'],
  ['primary', 'paper'], ['primary', 'canvas'], ['primary', 'primarySoft'],
  ['primaryDark', 'primarySoft'],
  ['onPrimary', 'primary'], ['onPrimary', 'primaryDark'],
  ['onPrimaryMuted', 'primary'], ['onPrimaryMuted', 'primaryDark'],
  ['brandAccentStrong', 'paper'], ['brandAccentStrong', 'canvas'], ['brandAccentStrong', 'brandAccentSoft'],
  ['ink', 'saffron'], ['ink', 'brandAccent'], ['onPrimary', 'saffron'],
  ['cobalt', 'paper'], ['cobalt', 'cobaltSoft'], ['cobalt', 'canvas'],
  ['mint', 'paper'], ['mint', 'mintSoft'], ['mint', 'canvas'],
  ['amber', 'paper'], ['amber', 'amberSoft'],
  ['rose', 'paper'], ['rose', 'roseSoft'], ['rose', 'canvas'], ['onPrimary', 'rose'],
  ['danger', 'paper'], ['danger', 'dangerSoft'], ['danger', 'canvas'], ['onPrimary', 'danger'],
  ['lilac', 'paper'], ['lilac', 'lilacSoft'], ['lilac', 'canvas'],
  ['googleButtonText', 'paper'],
  // the bride's accent, as the groom's pairs above (profile file lines, not foundations)
  ['rose', 'roseSoft'], ['brideDark', 'roseSoft'], ['brideDark', 'canvas'], ['brideDark', 'paper'],
  ['roseSoft', 'rose'], ['roseSoft', 'brideDark'], ['onPrimary', 'brideDark'],
  ['brideMid', 'brideDark'], ['textFaint', 'roseSoft'], ['textMuted', 'roseSoft'],
];
const rows = [['text_token', 'surface_token', 'text_hex', 'surface_hex', 'ratio', 'AA_normal_4.5', 'AA_large_3.0', 'foundations_line']];
for (const [fg, bg] of pairs) {
  if (!color[fg] || !color[bg]) {
    rows.push([fg, bg, color[fg]?.hex ?? '?', color[bg]?.hex ?? '?', 'missing token', '', '', '']);
    continue;
  }
  const r = ratio(fg, bg);
  rows.push([
    fg, bg, color[fg].hex, color[bg].hex, r.toFixed(2),
    r >= 4.5 ? 'pass' : 'FAIL', r >= 3 ? 'pass' : 'FAIL',
    `${color[fg].line}`,
  ]);
}
console.log(rows.map((r) => r.join('\t')).join('\n'));
