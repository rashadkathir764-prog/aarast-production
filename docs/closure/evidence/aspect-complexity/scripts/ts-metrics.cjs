'use strict';
// Read-only metrics: cyclomatic, cognitive (Sonar-style approximation), length, nesting depth per function.
// usage: node ts-metrics.cjs <typescript-module-dir> <src-dir> <out.json> [--jsx]
const fs = require('fs');
const path = require('path');
const [tsDir, srcDir, outFile] = process.argv.slice(2);
const ts = require(path.join(tsDir, 'node_modules', 'typescript'));
const K = ts.SyntaxKind;

function walkDir(dir, acc) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, e.name);
    if (e.isDirectory()) {
      if (['node_modules', 'dist', 'generated'].includes(e.name)) continue;
      walkDir(p, acc);
    } else if (/\.(ts|tsx)$/.test(e.name) && !/\.(spec|test)\.tsx?$/.test(e.name) && !/\.d\.ts$/.test(e.name)) acc.push(p);
  }
  return acc;
}
const isFn = (n) =>
  ts.isFunctionDeclaration(n) || ts.isMethodDeclaration(n) || ts.isArrowFunction(n) ||
  ts.isFunctionExpression(n) || ts.isConstructorDeclaration(n) || ts.isGetAccessor(n) || ts.isSetAccessor(n);

function fnName(n, sf) {
  if (n.name && n.name.getText) return n.name.getText(sf);
  if (ts.isConstructorDeclaration(n)) return 'constructor';
  const p = n.parent;
  if (p && ts.isVariableDeclaration(p)) return p.name.getText(sf);
  if (p && ts.isPropertyAssignment(p)) return p.name.getText(sf);
  if (p && ts.isPropertyDeclaration(p)) return p.name.getText(sf);
  if (p && ts.isCallExpression(p)) {
    const callee = p.expression.getText(sf).slice(0, 30);
    return `<callback of ${callee}>`;
  }
  return '<anonymous>';
}

function measure(fn, sf) {
  let cyc = 1;
  let cog = 0;
  let maxNest = 0;
  const body = fn.body;
  if (!body) return null;
  function visit(n, nest) {
    if (n !== fn && isFn(n)) return; // nested functions measured on their own
    let inc = false;
    switch (n.kind) {
      case K.IfStatement: {
        cyc++;
        const isElseIf = n.parent && ts.isIfStatement(n.parent) && n.parent.elseStatement === n;
        cog += isElseIf ? 1 : 1 + nest;
        inc = !isElseIf;
        // else branch plain
        if (n.elseStatement && !ts.isIfStatement(n.elseStatement)) cog += 1;
        visit(n.expression, nest + (inc ? 0 : 0));
        visit(n.thenStatement, nest + 1);
        if (n.elseStatement) visit(n.elseStatement, ts.isIfStatement(n.elseStatement) ? nest : nest + 1);
        maxNest = Math.max(maxNest, nest + 1);
        return;
      }
      case K.ForStatement: case K.ForInStatement: case K.ForOfStatement: case K.WhileStatement: case K.DoStatement:
        cyc++; cog += 1 + nest; maxNest = Math.max(maxNest, nest + 1);
        ts.forEachChild(n, (c) => visit(c, nest + 1));
        return;
      case K.SwitchStatement:
        cog += 1 + nest; maxNest = Math.max(maxNest, nest + 1);
        ts.forEachChild(n, (c) => visit(c, nest + 1));
        return;
      case K.CaseClause: cyc++; break;
      case K.CatchClause:
        cyc++; cog += 1 + nest; maxNest = Math.max(maxNest, nest + 1);
        ts.forEachChild(n, (c) => visit(c, nest + 1));
        return;
      case K.ConditionalExpression:
        cyc++; cog += 1 + nest; maxNest = Math.max(maxNest, nest + 1);
        ts.forEachChild(n, (c) => visit(c, nest + 1));
        return;
      case K.BinaryExpression: {
        const op = n.operatorToken.kind;
        if (op === K.AmpersandAmpersandToken || op === K.BarBarToken || op === K.QuestionQuestionToken) {
          cyc++;
          // +1 per sequence of same operator
          const p = n.parent;
          const sameParent = p && ts.isBinaryExpression(p) && p.operatorToken.kind === op;
          if (!sameParent) cog += 1;
        }
        break;
      }
      case K.BreakStatement: case K.ContinueStatement:
        if (n.label) cog += 1;
        break;
    }
    ts.forEachChild(n, (c) => visit(c, nest));
  }
  ts.forEachChild(body, (c) => visit(c, 0));
  const start = sf.getLineAndCharacterOfPosition(fn.getStart(sf)).line + 1;
  const end = sf.getLineAndCharacterOfPosition(fn.getEnd()).line + 1;
  return { cyc, cog, len: end - start + 1, nest: maxNest, line: start };
}

const files = walkDir(srcDir, []);
const out = [];
let totalLines = 0;
const fileStats = [];
for (const f of files) {
  const text = fs.readFileSync(f, 'utf8');
  const lines = text.split('\n').length;
  totalLines += lines;
  const sf = ts.createSourceFile(f, text, ts.ScriptTarget.Latest, true, f.endsWith('x') ? ts.ScriptKind.TSX : ts.ScriptKind.TS);
  let nFn = 0;
  (function v(n) {
    if (isFn(n)) {
      const m = measure(n, sf);
      if (m) { nFn++; out.push({ file: path.relative(srcDir, f).replace(/\\/g, '/'), name: fnName(n, sf), ...m }); }
    }
    ts.forEachChild(n, v);
  })(sf);
  // class-level cohesion/size data
  const classes = [];
  (function v(n) {
    if (ts.isClassDeclaration(n) && n.name) {
      const methods = n.members.filter((m) => ts.isMethodDeclaration(m) || ts.isGetAccessor(m) || ts.isSetAccessor(m));
      const ctor = n.members.find((m) => ts.isConstructorDeclaration(m));
      const deps = ctor ? ctor.parameters.length : 0;
      classes.push({ name: n.name.text, methods: methods.length, ctorDeps: deps, lines: sf.getLineAndCharacterOfPosition(n.getEnd()).line - sf.getLineAndCharacterOfPosition(n.getStart(sf)).line + 1 });
    }
    ts.forEachChild(n, v);
  })(sf);
  fileStats.push({ file: path.relative(srcDir, f).replace(/\\/g, '/'), lines, fns: nFn, classes });
}
fs.writeFileSync(outFile, JSON.stringify({ files: files.length, totalLines, fns: out, fileStats }));
console.log(`files=${files.length} lines=${totalLines} functions=${out.length}`);
