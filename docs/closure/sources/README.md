# Closure sources, saved as they were

These files are the historical sources the closure registry is checked against (`node docs/closure/tools/registry-check.mjs`). They are kept word for word, except for the redactions listed below. They are history, not direction: nothing here is read to decide what to build.

Why `.txt`: the originals were Markdown specs, reports and agent texts that no longer belong in the live docs tree. They are kept as plain text so the doc gates do not treat them as live docs. This was never a way to skip a check: `registry-check --sources` and `gitleaks` scan every file here.

The audit page keeps its real format (`.html`).

## Redaction

Replaced by a marker, in this order: IPv4 address `[ip]`, email `[email]`, phone number `[phone]`, cloud account id `[account]`, key or token `[secret]`, the owner's surname and other personal names `[name]`. The counts per file are in the last column. No conversation is stored here: only the final text each audit agent handed back, the master-plan draft, and the pasted wedding study.

## Files

The sha256 is of the original bytes: the git blob, the HTML file as published, or the UTF-8 text of the extracted message.

| File | Origin | sha256 of the original | Redacted |
|---|---|---|---|
| `2026-08-04-modular-monolith-architecture-design.txt` | git `d9e2191d0:docs/superpowers/specs/2026-08-04-modular-monolith-architecture-design.md` | `db4232f9795b5211532c454f838996af7e50d5aefee13a20d5e3e513539845f4` | none |
| `2026-09-01-remaining-target-design.txt` | git `d9e2191d0:docs/superpowers/specs/2026-09-01-modular-monolith-remaining-target-design.md` | `10a405fa5adb666be517d9f17f45972af854d281534bccfa2ccaa464508bea69` | none |
| `2026-09-13-requirement-traceability-matrix.txt` | git `d9e2191d0:docs/superpowers/reports/2026-09-13-modular-monolith-requirement-traceability-matrix.md` | `2635de95e39cac51f93deebf53b0d009189ecb5b66c80f0029be39a7f005c5c6` | none |
| `reports/r10.txt` | git `d9e2191d0:docs/superpowers/reports/2026-08-30-modular-monolith-r10-final-report.md` | `07092476a2a7a07dbcc1f0e8e6cfd9fd475417676273bf23d6a090dd2ae82811` | none |
| `reports/r11.txt` | git `d9e2191d0:docs/superpowers/reports/2026-09-01-modular-monolith-r11-reconciliation-report.md` | `788e2c3c3b89ff100be1dccd18ff65bc1762c88884f1233fa1e9c72e3d6efc4a` | none |
| `reports/r12a.txt` | git `d9e2191d0:docs/superpowers/reports/2026-09-01-modular-monolith-r12a-backoffice-catalog-public-contracts-report.md` | `5994bb7d09b1aabc498ae4a32482568ef60cbd0e9d337641f38384ce273a48c7` | none |
| `reports/r12b.txt` | git `d9e2191d0:docs/superpowers/reports/2026-09-02-modular-monolith-r12b-planning-public-contracts-report.md` | `6f09a0e599e0bd12321d43b91070bbf095030ae0224320b454dbc9981f06a32f` | none |
| `reports/r12c.txt` | git `d9e2191d0:docs/superpowers/reports/2026-09-08-modular-monolith-r12c-zero-cross-context-dependencies-report.md` | `2f0c82d1d4f07d8d2ac6d08c6bae9576e3f33aa82d4a2cc060937e935e6867ed` | none |
| `2026-09-24-closure-report.txt` | git `342422c67:docs/superpowers/reports/2026-09-24-modular-monolith-mission-closure-final-report.md` | `39b87829e048d05fd8481d095083be905ebab9d6c52193db23522543fc9aca60` | none |
| `audit-report-2026-11-29.html` | the third published version of the audit page (`aarast-audit.html`, session scratchpad) | `5982043df1b27ad32977d334355b69cdc4250ad340773611e8ded83de4786a72` | none |
| `master-plan-draft-2026-11-30.txt` | the full master plan the owner reviewed: the longer `Write` of the plan file (with `ق-1` to `ق-26` and `A1` to `A8`), session `8b4c12ed`, transcript line 20105 | `73ffa9453381862990cab58d43b6ceedab048716b1179031c115b728857f315c` | none |
| `wedding-study.txt` | the pasted document `wedding.md`, session `8b4c12ed`, transcript line 10693 | `eced1f1c736af2f11a75381ebd99159a9fc41021720c8ca0d7f056ff6daf5de2` | none |
| `agent-reports/rel.txt` | final message of subagent `ae058df877dcac32f` | `5fe20ffbe8f1ec7e688ca6e98658d3414a9e39dd25720a2c0d6caa1e6087c10a` | ip 4, phone 1 |
| `agent-reports/mob.txt` | final message of subagent `a3656b8b071a27945` | `9c8865ef7cfba53f0362cce4c826dfaeb715b4d4843990b5d61357499f39e916` | none |
| `agent-reports/money.txt` | final message of subagent `a0091fc82a99a9f5a` | `3b4e3dda9a26768f95d7391133361c6b30fd8e68f6ac80695bfb7fdba2a657d5` | none |
| `agent-reports/arch.txt` | final message of subagent `a86d98a3d5ec99b56` | `e6ffa96cb624b604c200baf1680710d73579b6fbafb957664e6d4ca763236e54` | none |
| `agent-reports/code.txt` | final message of subagent `ac8a4b61ef3c9cab7` | `0d536200a0b3ae29c2f9b8b76d7ae891b6b12d304dcee1bf305076ab7a9cb506` | none |
| `agent-reports/sec.txt` | final message of subagent `aa4ad6388cd53557c` | `ceb4e83ae8babda1a512f18f57540e45dcf964f6fff7ff8c0ece63f771a2343d` | none |
| `agent-reports/doc.txt` | final message of subagent `a4fc81478caf7b6dd` | `8aeaa85afdeaebf7a4484bc1513ef175da89c367c2e487f6dc96a0d659f48b9e` | none |
| `agent-reports/test.txt` | final message of subagent `a19c10c6f62b2c146` | `0de6596d35034e5765b6eb15626eeb3304436067c85de84067e26bd2b5059c3a` | none |

Session `8b4c12ed` is the old audit session (transcript kept outside the repository). The subagent texts were handed back with the `SubagentHandback` tool.

## Audit ids in the agent reports

Command, from the repository root:

```bash
cat docs/closure/sources/agent-reports/*.txt | grep -oE '^\|\s*\**(REL|MOB|MONEY|ARCH|CODE|SEC|DOC|TEST)-[0-9]+' | tr -d '|* ' | sort | uniq | wc -l
```

Result: 142 distinct ids, no id repeated across files. By prefix: REL 20, MOB 19, MONEY 13, ARCH 12, CODE 17, SEC 14, DOC 34, TEST 13.

Where this is used: the checker `docs/closure/tools/registry-check.mjs` reads these files. See also [the closure folder](../README.md).
