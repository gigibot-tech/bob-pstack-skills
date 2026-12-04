#!/usr/bin/env bash
# Read-only verify script for a swarm refactor worker. Run from inside a worktree.
# Adapt the three marked sections to the project. Run it once on the untouched base first:
# it must say "SAME AS BASELINE" there before any worker starts.
#
# One-time baseline capture (on the base commit, in the main checkout):
#   <type-check command> 2>&1 | <normalize> > "$R/tsc-baseline.txt"
#   <test command> > "$R/tests-baseline.txt"
#   <line counts> > "$R/lines-baseline.txt"

R="${REFACTOR_DIR:-.bob/refactor}"      # folder holding the baselines (absolute path is safer)
BASE="${BASE_SHA:?set BASE_SHA to the base commit}"
ROOT=$(git rev-parse --show-toplevel) || exit 2
cd "$ROOT" || exit 2

# Share dependencies instead of installing them again.
[ -e node_modules ] || ln -s "${MAIN_CHECKOUT:?set MAIN_CHECKOUT}/node_modules" node_modules

# 1/3 TYPE CHECK. Strip line numbers so moved code does not change the diff.
# Adapt: replace the command and the filter with the project's own.
norm() { grep -E "error TS" | grep -vE "(\.test\.|__tests__)" | sed -E 's/^[^(]+\([0-9]+,[0-9]+\): //' | sort | uniq -c; }
echo "== 1/3 type check: must equal the baseline =="
if diff <(cat "$R/tsc-baseline.txt") <(npx tsc --noEmit -p tsconfig.json 2>&1 | norm); then
  echo "TSC: SAME AS BASELINE"
else
  echo "TSC: DIFFERENT (lines starting with > are new, < are gone)"
fi

# 2/3 TESTS related to the changed files only. Adapt for the project's test runner.
CHANGED=$( { git diff --name-only "$BASE" -- ; git ls-files --others --exclude-standard; } | grep -E '\.(ts|tsx|js|jsx)$' | sort -u)
echo; echo "== 2/3 tests related to your changed files =="
if [ -n "$CHANGED" ]; then
  npx jest --findRelatedTests $CHANGED --silent --passWithNoTests 2>&1 | grep -E "^(FAIL|Tests:|Test Suites:)" | sort -u
else
  echo "no changed source files"
fi

# 3/3 LINE COUNTS, largest first, and how many files are still over the target.
LIMIT="${LINE_LIMIT:-200}"
echo; echo "== 3/3 line counts of changed and new files =="
[ -n "$CHANGED" ] && for f in $CHANGED; do [ -f "$f" ] && echo "$(wc -l < "$f" | tr -d ' ') $f"; done | sort -rn | head -40
echo; echo "files still over $LIMIT lines: $( [ -n "$CHANGED" ] && for f in $CHANGED; do [ -f "$f" ] && [ "$(wc -l < "$f")" -gt "$LIMIT" ] && echo "$f"; done | wc -l | tr -d ' ')"
