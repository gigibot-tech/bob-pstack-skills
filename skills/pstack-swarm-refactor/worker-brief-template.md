# Worker brief: <topic> refactor (behavior-preserving)

Fill every `<placeholder>` before saving this file in the repo. Workers read it as their only context.

Project: <name>, a <stack> app. You split oversized source files into small cohesive modules.
Nothing about how the app behaves may change.

## Where you work
- You own ONE git worktree, given in your prompt (`<worktree-root>/sN`, branch `refactor/<topic>-sN`, base commit `<sha>`).
  Confirm with `git -C <worktree> log -1 --oneline` that HEAD is `<sha>`.
- Every shell call starts in a fresh shell: begin each one with `cd <worktree> &&`. Use absolute paths for file reads and edits.
- NEVER touch `<main checkout path>` (the main checkout), never switch branches, never push, never run `git worktree`,
  never start a dev server, never install packages, never edit package.json, tsconfig, test config, or baselines.
- Other workers edit other files in their own worktrees at the same time. Edit ONLY the files in your slice list, and create new files only
  as described below. Your branch will be merged with theirs, and touching anything else would conflict.

## What to do
Split every file in your slice into smaller cohesive modules. Largest file first.
- Target: every resulting file at most <200> lines. Cohesion beats the number: stop at the natural seam. A file between <200> and <300> lines only needs a split if there
  is an obvious seam. Do not create fragments just to hit a number. At the end list every file still over the target with a one-line reason.
- Typical seams: style objects into a styles module, constants and pure helpers into a helpers module, types into a types module,
  groups of state and effects into custom hooks, render sections into sub-components, big handlers into plain functions that take their inputs as arguments.
- Where new files go: a sibling folder named `<OriginalBaseName>Parts/` next to the original.
  File names say what they hold (`useCoverageState.ts`, `CoverageHeader.tsx`, `coverageStyles.ts`). No `part1`, `utils2`, `misc`.
  No barrel `index.ts` files in shared folders.

## Hard rules
1. Pure move, no behavior change. Move code verbatim. No logic rewrites, no renames of anything exported, no new dependencies, no reformatting of code you do not move,
   no new comments (keep existing comments with the code they describe), no dead-code deletion (report dead or duplicate code instead of deleting it).
2. Public surface stays identical. Each listed file keeps its path and keeps exporting every name it exported before, including the default export. For a component file the original keeps
   the now slim component and imports its extracted parts. For a hook, service, or util file the original becomes a thin entry that imports from the parts and re-exports what it exported.
   No file outside your slice may need an edit. Mocks in existing tests point at the original paths and must keep working. Do not edit tests.
3. Import direction is one way: original entry to parts. Parts never import the entry file, because that creates cycles. Parts may import each other only if it is acyclic.
4. Framework semantics. <For React: keep hook call order and the identity of state, refs, and callbacks. Do not define components inside components. Do not add memo, useCallback, or useMemo that was not there. When you extract a sub-component from inline JSX, pass what it needs as props and do not change what renders.> Replace this line with the rules that matter for the project's stack.
5. Move text with tools, do not retype it: for big blocks use `sed -n 'A,Bp' file > new` (or a small script) to copy line ranges, then fix imports and exports, then delete the range from the original.
   Retyping 1,000 lines by hand is how bugs get in. Read large files in chunks and write down the seams (line ranges) before cutting.
6. Sequence verifiable units. One unit is one extracted module or a small batch. After each unit, run the verify script, and only when it is green start the next unit.
   Green means: `<the exact green condition, for example "TSC: SAME AS BASELINE" and no FAIL in tests other than the known baseline failures listed here: ...>`. Then commit in your worktree:
   `git add -A && git commit -m "Split <FileName>: <what moved where>"`.
   If a unit goes red and you cannot fix it quickly, `git checkout -- .` and `git clean -fd` back to the last green commit, skip that seam, and report it.

Verify script (read-only, run from inside your worktree, takes about <N> minutes):
`cd <worktree> && bash <path>/verify.sh`
It compares your tree with the baseline measured at commit `<sha>`. If it prints DIFFERENT, lines starting with `>` are messages you introduced: fix them.
The typical cause is a missing import or a name that was not exported.

## Report (your final message, at most 60 lines)
Follow `report-format.md` (worker report section). Start with one word: `PASS`, `ISSUES`, or `BLOCKED`. Do not paste code.
