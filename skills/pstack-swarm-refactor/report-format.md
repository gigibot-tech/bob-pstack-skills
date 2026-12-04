# Report formats

## Worker report (the worker's final message, at most 60 lines)

Start with one word:
- `PASS`: everything green and every file in the slice handled.
- `ISSUES`: done, but the worker can prove problems, or some files were skipped.
- `BLOCKED`: could not proceed.

Then, in this order:
1. Branch name and `git rev-parse HEAD`. Base SHA.
2. Method: paste the last verify output (type-check line, test suite and test lines, the "still over the limit" count).
3. A table: `original file: lines before -> lines after (number of new files)`.
4. Every file still over the limit, with a one-line reason.
5. Skipped seams and why.
6. Issues, each with evidence (command and output). A worker that can prove a defect lists every one it can prove, not only the first.
7. Things noticed but not changed: dead code, duplicates, suspicious behavior.

No pasted code. A report without the SHAs and the verify output is rejected and the slice is respawned once.

## Consolidated report (what you return to the user)

- **Goal and contract:** the goal, the pin the behavior was held against, the base SHA.
- **Result table:** one row per slice, with status, files before and after, still-over-limit files.
- **Equivalence proof:** what was compared (old vs new outputs, build, rendered output), with the method.
- **Merge notes:** overlaps with work that landed on the target branch since the base, and how each was resolved.
- **Gaps and dropouts:** a gap is not a pass.
- **Noticed, not changed:** worker-reported problems, each labeled `reported by worker` or `verified by me`.
- **Reverted or skipped:** what was reverted because it did not lower reader load.
- **Principles applied:** the principle names from `principles.md` and the specific choice each one changed.
- **Open and next:** what the user still has to decide. Branches and worktrees left behind.

Lead with what changes for the user. Short declarative sentences. Label each claim as measured, inferred, or guess.
