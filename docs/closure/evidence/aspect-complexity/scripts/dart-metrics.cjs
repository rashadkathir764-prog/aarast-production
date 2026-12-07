'use strict';
// Heuristic Dart metrics (no analyzer API available offline): function bodies found by brace matching.
// cyclomatic = 1 + if/for/while/case/catch/&&/||/??/ternary(?:) inside the body (nested closures counted on their own)
// cognitive  = approx: control keywords weighted (1 + control nesting inside the function) + logical-operator sequences
// usage: node dart-metrics.cjs <lib-dir> <out.json>
const fs = require('fs');
const path = require('path');
const [libDir, outFile] = process.argv.slice(2);

function walk(dir, acc) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) { if (e.name === 'generated' || e.name === 'l10n') continue; walk(p, acc); }
    else if (e.name.endsWith('.dart') && !/\.(g|freezed)\.dart$/.test(e.name)) acc.push(p);
  }
  return acc;
}

function strip(src) {
  const out = src.split('');
  const n = src.length;
  let i = 0;
  const blank = (a, b) => { for (let k = a; k < b; k++) if (out[k] !== '\n') out[k] = ' '; };
  function skipString(i) { // src[i] is a quote; returns index after the string
    const q = src[i];
    const triple = src.startsWith(q + q + q, i);
    const raw = i > 0 && src[i - 1] === 'r';
    let j = i + (triple ? 3 : 1);
    while (j < n) {
      const c = src[j];
      if (!raw && c === '\\') { j += 2; continue; }
      if (!raw && c === '$' && src[j + 1] === '{') {
        let depth = 1; j += 2;
        while (j < n && depth > 0) {
          const d = src[j];
          if (d === "'" || d === '"') { j = skipString(j); continue; }
          if (d === '{') depth++; else if (d === '}') depth--;
          j++;
        }
        continue;
      }
      if (triple) { if (src.startsWith(q + q + q, j)) return j + 3; }
      else { if (c === q) return j + 1; if (c === '\n') return j; }
      j++;
    }
    return j;
  }
  while (i < n) {
    const c = src[i];
    if (c === '/' && src[i + 1] === '/') { let j = i; while (j < n && src[j] !== '\n') j++; blank(i, j); i = j; continue; }
    if (c === '/' && src[i + 1] === '*') { let j = src.indexOf('*/', i + 2); j = j < 0 ? n : j + 2; blank(i, j); i = j; continue; }
    if (c === "'" || c === '"') { const j = skipString(i); out[i] = c; blank(i + 1, j - 1); if (j - 1 > i) out[j - 1] = c; i = j; continue; }
    i++;
  }
  return out.join('');
}

const CONTROL = new Set(['if', 'for', 'while', 'switch', 'catch']);
const BLOCKWORDS = new Set(['try', 'else', 'finally', 'do']);
const countRe = {
  if: /\bif\b/g, for: /\bfor\b/g, while: /\bwhile\b/g, case: /\bcase\b/g, catch: /\bcatch\b/g,
  and: /&&/g, or: /\|\|/g, qq: /\?\?(?!=)/g,
};

function analyzeFile(file) {
  const raw = fs.readFileSync(file, 'utf8');
  const s = strip(raw);
  const lineAt = (() => { const starts = [0]; for (let i = 0; i < s.length; i++) if (s[i] === '\n') starts.push(i + 1); return (pos) => { let lo = 0, hi = starts.length - 1; while (lo < hi) { const m = (lo + hi + 1) >> 1; if (starts[m] <= pos) lo = m; else hi = m - 1; } return lo + 1; }; })();
  const stack = []; // {kind:'fn'|'ctl'|'type'|'lit', start, name, parentFn, text segments}
  const fns = [];
  const types = [];
  const fnStack = () => { for (let k = stack.length - 1; k >= 0; k--) if (stack[k].kind === 'fn') return stack[k]; return null; };
  let segStart = 0; // text since last brace belongs to the innermost fn
  function addText(a, b) {
    const f = fnStack();
    if (!f) return;
    f.text.push(s.slice(a, b));
  }
  for (let i = 0; i < s.length; i++) {
    const c = s[i];
    if (c !== '{' && c !== '}') continue;
    addText(segStart, i);
    if (c === '{') {
      // classify
      let j = i - 1; while (j >= 0 && /\s/.test(s[j])) j--;
      let kind = 'lit', name = '', ctlWord = '';
      // strip trailing async markers
      let before = s.slice(Math.max(0, j - 200), j + 1);
      const m = before.match(/\)\s*(?:async\*?|sync\*|async)?\s*$/);
      if (m) {
        // find matching '(' backwards
        let k = j - (m[0].length - 1) ; // position of ')'
        k = s.lastIndexOf(')', j);
        let depth = 0, p = k;
        for (; p >= 0; p--) { if (s[p] === ')') depth++; else if (s[p] === '(') { depth--; if (depth === 0) break; } }
        let q = p - 1; while (q >= 0 && /\s/.test(s[q])) q--;
        const idm = s.slice(Math.max(0, q - 60), q + 1).match(/([A-Za-z_$][\w$]*)\s*$/);
        const ident = idm ? idm[1] : '';
        if (CONTROL.has(ident)) kind = 'ctl';
        else { kind = 'fn'; name = ident || '<closure>'; if (!ident) { const f = fnStack(); name = '<closure in ' + (f ? f.name : '?') + '>'; } }
      } else {
        const wm = before.match(/([A-Za-z_$][\w$]*)\s*$/);
        const w = wm ? wm[1] : '';
        if (BLOCKWORDS.has(w)) { kind = 'ctl'; ctlWord = w; }
        else if (wm) {
          // getter: "get name {"
          const gm = before.match(/\bget\s+([A-Za-z_$][\w$]*)\s*$/);
          if (gm) { kind = 'fn'; name = 'get ' + gm[1]; }
          else if (/\b(class|mixin|extension|enum)\b[^;{}=]*$/.test(before) || /\bextension\b/.test(before)) { kind = 'type'; name = w; }
          else kind = 'lit';
        }
      }
      // find start of header line for fn length
      const hdrLine = lineAt(i);
      const f = fnStack();
      const sub = kind !== 'ctl' ? '' : (BLOCKWORDS.has(ctlWord) ? (ctlWord === 'else' ? 'e' : 'p') : 'c');
      const entry = { kind, name, sub, startLine: hdrLine, text: [], ctlDepth: 0, parentFn: f };
      if (kind === 'ctl' && f) { /* control block nesting inside fn */ }
      stack.push(entry);
      if (kind === 'ctl' && f) f.text.push('{' + entry.sub);
    } else {
      const e = stack.pop();
      if (e && e.kind === 'ctl') { const f2 = fnStack(); if (f2) f2.text.push('}'); }
      if (e && e.kind === 'fn') {
        const text = e.text.join(' ');
        const cnt = (re) => (text.match(re) || []).length;
        // ternary: whitespace-delimited '?' (not ?., ??, ?[ , nullable type 'T?')
        const tern = (text.match(/(?<=\s)\?(?=\s)/g) || []).length;
        const cyc = 1 + cnt(countRe.if) + cnt(countRe.for) + cnt(countRe.while) + cnt(countRe.case) + cnt(countRe.catch) + cnt(countRe.and) + cnt(countRe.or) + cnt(countRe.qq) + tern;
        // cognitive approx via nesting: re-scan text with brace tracking inside fn text
        let nest = 0, cog = 0, maxNest = 0;
        const body = text;
        // walk body: need nesting; approximate using braces/parentheses present in body text (nested fn bodies removed already)
        // Control braces carry their kind: {c = body of if/for/while/switch/catch (nests), {e = else body (+1, nests),
        // {p = try/finally/do body (plain, does not nest). A braceless `if (x) return;` therefore cannot leak nesting.
        const tokenRe = /\b(if|for|while|switch|catch)\b|\{[cep]|\}|&&|\|\||(?<=\s)\?(?=\s)/g;
        let mm; const nestStack = []; let lastOp = null;
        while ((mm = tokenRe.exec(body))) {
          const t = mm[0];
          if (t[0] === '{') { const nests = t[1] !== 'p'; if (t[1] === 'e') cog += 1; nestStack.push(nests ? 1 : 0); if (nests) { nest++; maxNest = Math.max(maxNest, nest); } }
          else if (t === '}') { const v = nestStack.pop(); if (v) nest--; }
          else if (/^(if|for|while|switch|catch)$/.test(t)) { const prev = body.slice(Math.max(0, mm.index - 8), mm.index); const elseIf = /else\s*$/.test(prev); cog += elseIf ? 1 : 1 + nest; lastOp = null; }
          else if (t === '&&' || t === '||') { if (lastOp !== t) cog += 1; lastOp = t; }
          else { cog += 1 + nest; }
        }
        fns.push({ file: path.relative(libDir, file).replace(/\\/g, '/'), name: e.name, line: e.startLine, len: lineAt(i) - e.startLine + 1, cyc, cog, nest: maxNest });
      } else if (e && e.kind === 'type') {
        types.push({ name: e.name, line: e.startLine, len: lineAt(i) - e.startLine + 1 });
      }
    }
    segStart = i + 1;
  }
  return { fns, types, lines: raw.split('\n').length };
}
var pendingCtl = false;
const files = walk(libDir, []);
const allFns = [], fileStats = [];
let totalLines = 0;
for (const f of files) {
  pendingCtl = false;
  const r = analyzeFile(f);
  allFns.push(...r.fns);
  totalLines += r.lines;
  fileStats.push({ file: path.relative(libDir, f).replace(/\\/g, '/'), lines: r.lines, fns: r.fns.length, classes: r.types.map((t) => ({ name: t.name, methods: 0, ctorDeps: 0, lines: t.len })) });
}
fs.writeFileSync(outFile, JSON.stringify({ files: files.length, totalLines, fns: allFns, fileStats }));
console.log(`files=${files.length} lines=${totalLines} functions(with block body)=${allFns.length}`);
