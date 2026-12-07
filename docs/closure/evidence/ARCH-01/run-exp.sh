#!/usr/bin/env bash
# t8 planted-fault driver (2026-11-30, base 05b3ca83c).
# usage: run-exp.sh <worktree> <evidence-dir> <mode>
#   mode "arch"  : every step of `npm run architecture` run one by one (exit code per step), from backend/
#   mode "cmd"   : the commands listed in <evidence-dir>/commands.list, one per line, run from the worktree root
# The driver applies <evidence-dir>/change.patch, runs, reverses the patch, and proves the worktree is clean.
set -u
WT="$1"; EXP="$2"; MODE="$3"
cd "$WT" || exit 9
if [ -n "$(git status --short)" ]; then echo "worktree not clean before $EXP" >&2; exit 9; fi
HEADSHA=$(git rev-parse HEAD)
if [ -f "$EXP/apply.sh" ]; then bash "$EXP/apply.sh" "$WT" || { echo "APPLY FAILED" > "$EXP/result.txt"; exit 9; }; else git apply "$EXP/change.patch" || { echo "APPLY FAILED" > "$EXP/result.txt"; exit 9; }; fi
{
  echo "experiment: $(basename "$EXP")"
  echo "date: $(date -u +%Y-%m-%dT%H:%M:%SZ)  worktree HEAD: $HEADSHA (detached, throwaway)"
  echo "applied: $([ -f "$EXP/apply.sh" ] && echo "bash apply.sh (change.patch documents it)" || echo "git apply change.patch") -> git status --short:"
  git status --short | sed 's/^/  /'
} > "$EXP/result.txt"
: > "$EXP/output.txt"
STEPS="architecture:imports architecture:ownership architecture:ports architecture:r3 architecture:r4 architecture:r5 architecture:r6 architecture:r7 architecture:r8 architecture:r12a architecture:r12b architecture:r12c"
if [ "$MODE" = "arch" ]; then
  echo "command: cd backend && for s in $STEPS; do npm run -s \$s; done   (each step of npm run architecture, run separately)" >> "$EXP/result.txt"
  fails=""
  for s in $STEPS; do
    echo "=== npm run -s $s" >> "$EXP/output.txt"
    (cd "$WT/backend" && npm run -s "$s") >> "$EXP/output.txt" 2>&1
    code=$?
    echo "=== exit $code" >> "$EXP/output.txt"
    echo "  $s exit=$code" >> "$EXP/result.txt"
    [ $code -ne 0 ] && fails="$fails $s"
  done
  echo "steps that failed:${fails:- none}" >> "$EXP/result.txt"
  echo "=> npm run architecture (the && chain of the same steps) would exit $([ -z "$fails" ] && echo 0 || echo non-zero)" >> "$EXP/result.txt"
fi
if [ -f "$EXP/commands.list" ]; then
  while IFS= read -r c; do
    [ -z "$c" ] && continue
    echo "=== $c" >> "$EXP/output.txt"
    (cd "$WT" && bash -c "$c") >> "$EXP/output.txt" 2>&1
    code=$?
    echo "=== exit $code" >> "$EXP/output.txt"
    echo "command: $c  -> exit=$code" >> "$EXP/result.txt"
  done < "$EXP/commands.list"
fi
cd "$WT"
if [ -f "$EXP/revert.sh" ]; then bash "$EXP/revert.sh" "$WT" || echo "REVERSE FAILED" >> "$EXP/result.txt"; else git apply -R "$EXP/change.patch" || echo "REVERSE FAILED" >> "$EXP/result.txt"; fi
left=$(git status --short)
if [ -n "$left" ]; then echo "WORKTREE NOT CLEAN AFTER: $left" >> "$EXP/result.txt"; else echo "reverted: $([ -f "$EXP/revert.sh" ] && echo "bash revert.sh" || echo "git apply -R change.patch"); git status --short is empty" >> "$EXP/result.txt"; fi
cat "$EXP/result.txt"
