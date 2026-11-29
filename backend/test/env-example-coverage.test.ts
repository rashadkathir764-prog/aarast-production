import assert from "node:assert/strict";
import { readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { test } from "node:test";

// RA-BE-06: `.env.example` says every variable the backend reads is listed in
// it. Nothing held it to that, and the D139 sign-in settings were missing, so
// a new team could not turn them on from the example. This reads the source.
const root = join(__dirname, "..");

function sourceText(dir: string, pattern: RegExp): string {
  return readdirSync(dir, { recursive: true })
    .map(String)
    .filter((path) => pattern.test(path))
    .map((path) => readFileSync(join(dir, path), "utf8"))
    .join("\n");
}

const srcText = sourceText(join(root, "src"), /\.ts$/);

// `environment.X`, `env.X` (a passed-in environment) and `process.env.X`.
function backendReads(): Set<string> {
  return new Set(
    [
      ...srcText.matchAll(
        /(?:\benvironment|\benv|process\.env)(?:\.([A-Z][A-Z0-9_]+)|\[["']([A-Z][A-Z0-9_]+)["']\])/g,
      ),
    ].map((match) => match[1] ?? match[2]),
  );
}

function exampleNames(): Set<string> {
  const text = readFileSync(join(root, ".env.example"), "utf8");
  return new Set(
    [...text.matchAll(/^#? ?([A-Z][A-Z0-9_]+)=/gm)].map((match) => match[1]),
  );
}

test("every variable the backend reads is listed in .env.example", () => {
  const reads = backendReads();
  const listed = exampleNames();
  assert.ok(reads.size > 40, `the scan found ${reads.size} variables`);
  const missing = [...reads].filter((name) => !listed.has(name)).sort();
  assert.deepEqual(missing, [], `not in backend/.env.example: ${missing.join(", ")}`);
});

test("every variable .env.example lists is named by the backend or its scripts", () => {
  const scripts = sourceText(join(root, "scripts"), /\.(c?js|ts)$/);
  const dead = [...exampleNames()]
    .filter((name) => !srcText.includes(name) && !scripts.includes(name))
    .sort();
  assert.deepEqual(dead, [], `listed but read nowhere: ${dead.join(", ")}`);
});
