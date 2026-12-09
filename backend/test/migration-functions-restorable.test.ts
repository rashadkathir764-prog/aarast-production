import assert from "node:assert/strict";
import { readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import test from "node:test";

// Review 2026-12-09, found by the restore drill: pg_dump empties search_path,
// so a function an index is built over must name the schema of every project
// function it calls, or pg_restore cannot rebuild that index and the backup
// does not restore. Read from the latest definition of each function.
test("every project function names the schema of the project functions it calls", () => {
  const root = join(__dirname, "..", "prisma", "migrations");
  const latest = new Map<string, string>();
  for (const folder of readdirSync(root).filter((name) => /^\d{14}_/.test(name)).sort()) {
    let sql: string;
    try {
      sql = readFileSync(join(root, folder, "migration.sql"), "utf8");
    } catch {
      continue;
    }
    const definition =
      /CREATE (?:OR REPLACE )?FUNCTION\s+(?:public\.)?"?(aarast_\w+)"?\s*\([^)]*\)[\s\S]*?AS \$\$([\s\S]*?)\$\$/g;
    for (const [, name, body] of sql.matchAll(definition)) latest.set(name, `${folder}: ${body}`);
  }
  assert.ok(latest.has("aarast_search_fold"), "the search functions were read");
  for (const [name, body] of latest) {
    for (const call of body.matchAll(/(public\.)?"?(aarast_\w+)"?\s*\(/g)) {
      assert.ok(call[1], `${name} calls ${call[2]} without its schema (${body.split(":")[0]})`);
    }
  }
});
