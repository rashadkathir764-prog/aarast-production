# Controller rulings for all verification fragments (2026-11-30, after the t6b review)

These bind every verifier (t5, t6a, t6b, t7a, t7b, t8) and every reviewer of their fragments. They tighten `verify-instructions.md`; where the two differ, this file wins.

(Copied into the repository on 2026-11-30 from the Phase 0 workspace `.superpowers/sdd/2026-11-30-phase-0/status-rule.md`, unchanged, because registry statuses and DECISIONS_PENDING.md rely on Rules A to E.)

## Rule A: when an item may be `أُصلحت وتحقق إصلاحها`

All three must hold, each recorded in `الدليل` and in `docs/closure/evidence/<ID>/`:

1. **It passes now.** The named test or smoke passes on `05b3ca83c` today. Record the command, the result line and the date 2026-11-30.
2. **It fails without the fix.** Use one of three routes:
   - **(a) Planted fault.** Re-introduce the original defect in a detached throwaway worktree. The test must fail. Revert it, and the test must pass. Save `change.patch`, `command.txt`, `base.txt` and `result.txt`.
   - **(b) Run at the fix's parent.** In a throwaway worktree, check out `<fix>^`, copy in the test file(s) from `<fix>`, and run them. They must fail. Record the failing line.
   - **(c) Archive record.** The archive records a pre-fix failure of this same test, and `git show --stat <fix>` shows that the fix commit adds or changes that test. Cite both.
3. **It runs the defect's own path.** The test must exercise the failing case the item describes, not a neighbouring one. A test whose name carries the item id is not enough by itself. When the defect is in the backend and the cited test is a mobile one (or the other way round), point 3 fails.

If any point is missing, the status is `أُصلحت ولم يكتمل التحقق`. Then say in `الدليل` what is missing, and name in `إثبات الإغلاق` the check that will complete it.

Some items' own closure proof needs a device, an emulator, a walk or the live server. If that check was not run, they are `أُصلحت ولم يكتمل التحقق`. The exception is a defect that sits wholly in code a test reaches; Rule A then decides it. Treat like items alike: RA-MO-04 and RA-MO-312 must get the same answer.

A repeatable per-item procedure costs about five minutes. Route (b) is the cheapest when the fix commit added the test.

## Rule B: `حالة الإنتاج` for app-side defects (code under `mobile/`)

On the phone, production means the app installed on people's phones, not the server's `a3e6fe82d`. The repo records no commit for the distributed APK. The only record is `version: 1.0.0+8`, set in `a7e43372d`. `docs/project/STATUS.md:15` lists a new APK as a step still to come.

- **The fix is not an ancestor of `a3e6fe82d`:** the value is `قائمة في الإنتاج`. No APK has been built from `main` after it.
- **The fix is an ancestor of `a3e6fe82d`:** the value is `لم يُتحقق منها`, with the reason «لا سجل للحفظ الذي بُنيت منه نسخة التطبيق الموزعة؛ يُسأل رشاد».
- **The defect is in backend code that the server runs** (even when a mobile item names it): the server rule from `verify-instructions.md` applies.

### Rule A, clarification (after the t7b review)

A compile failure at `<fix>^` (the test calls a function the fix introduced) does not count for point 2. It shows that the API was new, not that the test catches the defect. In that case use route (a): plant the old behaviour in the code at `05b3ca83c` (for example, make the new function compute what the old code computed) and show that the test fails.

## Rule D: archive items are judged on the full source row

In the registry, the archive item's `آخر حالة` text is cut at about 500 characters. Read the full row in `docs/archive/` at the line its `المصدر` cites. Every explicit remainder in that row («باقٍ», «يبقى», «مفتوح:», «لم يُنفَّذ», …) must be answered in the item: either still present (then the item is partial or open, with `ملف:سطر`), or gone, with the evidence that it is gone. A remainder may not be dropped silently, and it may not be tucked into `الحل الجذري` while the status stays fixed.

## Rule E: severity changes

If you set a severity lower than the source's (archive «مانع» or `حرجة`, or the agent's critical or high), write the basis in `الدليل` in one sentence: what limits the impact or the reach. Without a basis, keep the source's severity.

## Rule C: evidence wording

`command.txt` and `result.txt` must show what actually ran. One batch run of many files is fine, but say so, give its real command and its summary line, and do not present per-item commands that were not run.
