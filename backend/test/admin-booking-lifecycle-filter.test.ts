import assert from "node:assert/strict";
import test from "node:test";
import { BookingStatus, type Prisma } from "@prisma/client";
import { bookingLifecycle } from "../src/marketplace/booking-policy";
import { lifecycleWhere } from "../src/modules/marketplace/infrastructure/marketplace-admin.repository";

// Review 2026-12-09: the desk's status filter read the stored status while
// its table showed the status people read, so «انتهى» missed requests whose
// day passed, and «مؤكد» listed completed ones. The filter must find exactly
// the bookings the table labels with that status.

interface Row {
  status: BookingStatus;
  eventDate: Date;
  completedAt: Date | null;
  notHappenedAt: Date | null;
}

type Field = keyof Row;

/** The few conditions `lifecycleWhere` writes, read as Prisma reads them. */
function matches(row: Row, where: Prisma.BookingWhereInput): boolean {
  for (const [key, condition] of Object.entries(where)) {
    if (key === "AND") {
      if (!(condition as Prisma.BookingWhereInput[]).every((one) => matches(row, one))) return false;
      continue;
    }
    if (key === "OR") {
      if (!(condition as Prisma.BookingWhereInput[]).some((one) => matches(row, one))) return false;
      continue;
    }
    if (key === "NOT") {
      if (matches(row, condition as Prisma.BookingWhereInput)) return false;
      continue;
    }
    const value = row[key as Field];
    if (condition === null) {
      if (value !== null) return false;
    } else if (typeof condition === "object" && !(condition instanceof Date)) {
      const ops = condition as { not?: null; lt?: Date; gte?: Date };
      if ("not" in ops && ops.not === null && value === null) return false;
      if (ops.lt && !((value as Date) < ops.lt)) return false;
      if (ops.gte && !((value as Date) >= ops.gte)) return false;
    } else if (value !== condition) {
      return false;
    }
  }
  return true;
}

const now = new Date("2026-11-10T09:00:00.000Z");
const day = (value: string) => new Date(`${value}T00:00:00.000Z`);
const statuses = [
  BookingStatus.REQUESTED,
  BookingStatus.CONFIRMED,
  BookingStatus.DECLINED,
  BookingStatus.CANCELLED,
  BookingStatus.EXPIRED,
];
const days = ["2026-11-01", "2026-11-07", "2026-11-08", "2026-11-09", "2026-11-10", "2026-11-12"];

test("the desk's status filter finds exactly what its table labels so", () => {
  const rows: Row[] = [];
  for (const status of statuses) {
    for (const date of days) {
      for (const completedAt of [null, day(date)]) {
        for (const notHappenedAt of [null, day(date)]) {
          if (status !== BookingStatus.CONFIRMED && (completedAt || notHappenedAt)) continue;
          if (completedAt && notHappenedAt) continue;
          rows.push({ status, eventDate: day(date), completedAt, notHappenedAt });
        }
      }
    }
  }
  const filters = [...statuses, "COMPLETED", "NOT_HAPPENED"] as const;
  for (const row of rows) {
    const reads = bookingLifecycle(row.status, row.eventDate, now, row.notHappenedAt, row.completedAt);
    for (const filter of filters) {
      assert.equal(
        matches(row, { AND: lifecycleWhere(filter, now) } as Prisma.BookingWhereInput),
        reads === filter,
        `${filter} vs ${JSON.stringify(row)} (reads ${reads})`,
      );
    }
  }
});
