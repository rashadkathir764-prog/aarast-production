import assert from "node:assert/strict";
import { test } from "node:test";
import { PhoneNormalizer } from "../src/shared-kernel/phone/phone-normalizer";

// D158: every valid international number is taken, stored as E.164, from
// one server rule (Google's metadata through libphonenumber-js). A number
// written with `+` or `00` is read in its own country; a number without one
// is read as Yemeni and never in another country (NEW-924). Numbers already
// stored keep their identity: nothing an account, a guest or an invite holds
// today is read as another number, so no second account or guest is made.
// (Digits below follow the metadata's patterns; none is a real person's.)

const identity = (value: string) => PhoneNormalizer.normalizeRequired(value);
const contact = (value: string) => PhoneNormalizer.normalizeOptional(value);

test("D158: a Yemeni mobile in every way it is written is one E.164 number", () => {
  for (const written of [
    "777123456",
    "0777123456",
    "+967777123456",
    "+967 777-123-456",
    "00967777123456",
    "967777123456",
    "٠٧٧٧١٢٣٤٥٦",
    "۰۷۷۷۱۲۳۴۵۶",
  ]) {
    assert.equal(identity(written), "+967777123456", written);
  }
});

test("D158: a number with its country code is read in that country", () => {
  assert.equal(identity("+966 51 234 5678"), "+966512345678");
  assert.equal(identity("00966512345678"), "+966512345678");
  assert.equal(identity("+971 50 123 4567"), "+971501234567");
  assert.equal(identity("+44 7911 123456"), "+447911123456");
  // A national trunk zero written after the code is not part of the number.
  assert.equal(identity("+44 07911 123456"), "+447911123456");
  assert.equal(identity("+1 (202) 555-0123"), "+12025550123");
});

test("NEW-924: a foreign national number without its code is not made Yemeni", () => {
  // A Saudi mobile typed as at home: Yemen has no such number.
  assert.throws(() => identity("0512345678"), /valid phone number/);
  // Digits that only fit another country are not guessed into it either.
  assert.throws(() => identity("966512345678"), /valid phone number/);
});

test("D158: a number a WhatsApp code cannot reach does not open an account", () => {
  assert.throws(() => identity("+44 20 7946 0958"), /valid phone number/); // a fixed line
  assert.throws(() => identity("+1 555 555 0100"), /valid phone number/); // not a number
  assert.throws(() => identity("+967 777 12345"), /valid phone number/); // too short
  assert.throws(() => identity("+967 777 1234567"), /valid phone number/); // too long
  assert.throws(() => identity("+1234567890123456"), /valid phone number/); // over 15 digits
});

test("D158: Yemeni mobiles the metadata does not list yet still sign in", () => {
  // Today's app takes any 7 and eight digits; accounts made with them stay.
  for (const prefix of ["74", "75", "76", "79"]) {
    assert.equal(identity(`${prefix}1234567`), `+967${prefix}1234567`);
  }
});

test("RA-BE-58: one number written two ways counts as one key", () => {
  assert.equal(identity("00966512345678"), identity("+966512345678"));
  assert.equal(identity("0777123456"), identity("+967 777 123 456"));
});

test("D158: a contact number is stored as E.164 when valid and never newly refused", () => {
  assert.equal(contact("+44 20 7946 0958"), "+442079460958");
  assert.equal(contact("00966512345678"), "+966512345678");
  assert.equal(contact("0777123456"), "+967777123456");
  // What the server took before keeps its stored form: an old phone's
  // queue stops at a 4xx, and a guest saved this way is found again.
  assert.equal(contact("0512345678"), "+967512345678");
  assert.equal(contact("01234567"), "01234567");
  assert.equal(contact("   "), null);
  assert.throws(() => contact("abc"), /valid phone number/);
  assert.throws(() => contact("12345"), /valid phone number/);
});

// The stored forms: what the server wrote before D158 (accounts, invites,
// quotas) and what the guest migration 20260726030000 wrote (the same rule
// in SQL). An account found by them today is found by the same person's
// number after D158, so the sign-in reaches the same account and no second
// one is made.
const storedBefore = [
  { typed: "777123456", stored: "+967777123456" },
  { typed: "0777123456", stored: "+967777123456" },
  { typed: "+967777123456", stored: "+967777123456" },
  { typed: "00967741234567", stored: "+967741234567" },
  { typed: "+966512345678", stored: "+966512345678" },
  { typed: "00971501234567", stored: "+971501234567" },
  { typed: "+44 07911 123456", stored: "+4407911123456" },
  // Older databases hold the Yemeni local form as typed (auth-user lookup).
  { typed: "777123456", stored: "777123456" },
  { typed: "777123456", stored: "0777123456" },
  { typed: "777123456", stored: "00967777123456" },
  { typed: "777123456", stored: "967777123456" },
];

test("D158: every number stored before is found by its owner's number after", () => {
  for (const { typed, stored } of storedBefore) {
    const key = identity(typed);
    assert.ok(
      key === stored || PhoneNormalizer.lookupVariants(key).includes(stored),
      `${typed} reaches ${stored} (key ${key})`,
    );
  }
});

test("D158: every Yemeni mobile key stays exactly what was stored", () => {
  // The bulk of the stored numbers: unchanged, so quotas, invites and the
  // unique account phone keep their rows and no migration is needed for them.
  for (let local = 700000000; local <= 799999999; local += 1234567) {
    const typed = String(local);
    assert.equal(identity(typed), `+967${typed}`);
    assert.equal(contact(typed), `+967${typed}`);
  }
});

test("D158: an invite's number and the account's match however each was written", () => {
  assert.ok(PhoneNormalizer.areEquivalent("+966512345678", "00966512345678"));
  assert.ok(PhoneNormalizer.areEquivalent("0777123456", "+967777123456"));
  assert.ok(!PhoneNormalizer.areEquivalent("+966512345678", "+967512345678"));
});
