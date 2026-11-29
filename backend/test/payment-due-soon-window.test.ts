import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { test } from "node:test";
import {
  paymentDueSoonEnd,
  startOfRiyadhDay,
} from "../src/shared-kernel/time/business-day";

// CODE-04 (audit 2026-11-29): the home's «قريبًا» ended at the end of the
// seventh day, the money tab's at its first instant. A payment date is a day
// (`@db.Date`, stored 00:00Z, 03:00 in Sana'a), so a date exactly a week
// away was due soon on the home and not in the money tab.

test("a date a week away is due soon, one eight days away is not", () => {
  const today = startOfRiyadhDay(new Date("2026-11-29T10:00:00.000Z"));
  const end = paymentDueSoonEnd(today);
  assert.ok(new Date("2026-12-06T00:00:00.000Z") <= end);
  assert.ok(new Date("2026-12-07T00:00:00.000Z") > end);
});

test("the home and the money tab read the one window", () => {
  const root = join(__dirname, "..");
  for (const path of [
    "src/dashboard/dashboard.service.ts",
    "src/modules/finance/infrastructure/money-picture.ts",
  ]) {
    const source = readFileSync(join(root, path), "utf8");
    assert.match(source, /const dueSoonEnd = paymentDueSoonEnd\(today\);/, path);
  }
});
