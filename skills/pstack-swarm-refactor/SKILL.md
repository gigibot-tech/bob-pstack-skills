---
name: pstack-swarm-refactor
description: Run a behavior-preserving refactor (splitting oversized files into small modules, restructuring without changing behavior) as a parallel swarm of subagents, each in its own git worktree, with a pinned baseline and a read-only verify script. Use when asked to "swarm" a refactor, split many large files in parallel, or do a modularity cleanup across a codebase where a single pass would be too slow or too context-heavy.
---

# pstack swarm refactor

A port of the pstack `swarm` skill plus the `refactoring` playbook and a worker brief, adapted to Bob.
The structure changes. The behavior does not. You own the contract, the workers only move code.

Related files in this folder:
- `worker-brief-template.md`: the brief every worker reads first. Fill the placeholders, save it in the repo, and point each worker at it.
- `verify-template.sh`: read-only baseline-vs-worktree check. Adapt the commands to the project.
- `principles.md`: the pstack principles that shape each decision. Cite the ones you applied.
- `report-format.md`: the report every worker returns and the consolidated report you return.

## When to swarm and when not to

Swarm only if the work splits into slices that do not touch the same files and each slice is self-contained. Bob spawns subagents sparingly, only for self-contained tasks that would flood the main context, so say so in the plan. Do a small or tightly coupled refactor directly, with the single-agent steps in Phase 3 and Phase 6.
Subagents do not see this conversation unless you pass `fork_context: true`. They return a summary only and are not interactive. Every brief therefore stands alone.
Bob asks the user to approve each spawn. Ask for one approval for the whole fan-out when you can. If the active mode disallows spawning, do the slices yourself in order, one worktree or branch per slice, with the same brief and verify script.

## Phase 1: Frame

Open a todo list with one entry per phase before doing anything. Restate the goal and the smallest change that meets it.

1. State the done predicate as something falsifiable, for example "every file in `features/x` is at most 200 lines, tsc errors equal the baseline, the test counts equal the baseline".
2. Pin the behavior contract first. Type check and lint are not a pin. Capture a baseline from the pre-change commit: type-check output, test results, line counts, import cycles if the project has a tool for it. If an area has no tests and the move is risky, write a characterization test before moving anything.
3. Record the base commit SHA. Every worker branches from it.

## Phase 2: Partition (separate before serializing shared state)

1. List the candidate files and size them.
2. Partition into slices so that no file appears in two slices. Balance by lines, not by file count. One huge file can be its own slice.
3. Give each worker its own git worktree and branch from the base SHA, for example `refactor/<topic>-s<N>` in a sibling directory outside the main checkout. Never let two workers write to the same checkout.
4. Decide the naming rule for new files up front so paths cannot collide, for example a sibling folder `<OriginalBaseName>Parts/` per original file. No barrel `index` files in shared folders. File names say what they hold.
5. Do not over-fan. Eight to ten workers is plenty. More workers mean more merge and review work for you.

## Phase 3: Write the contract

1. Copy `worker-brief-template.md` into the repo (for example `.bob/refactor/WORKER_BRIEF.md`) and fill in project name, base SHA, worktree layout, the hard rules, and the verify command.
2. Copy and adapt `verify-template.sh` next to it. Run it once on the base to confirm it reports "same as baseline" before any worker starts. A verify script that has never passed on the base proves nothing.
3. Keep the contract short and strict. The hard rules in the template are the part that keeps behavior unchanged:
   - Pure move, no logic rewrite, no renames of anything exported.
   - Each original file keeps its path and every export, so no file outside the slice needs an edit and existing mocks keep working.
   - Imports go one way, original entry to parts. Parts never import the entry.
   - Move text with tools (sed line ranges, small scripts), do not retype it.
   - One unit equals one extracted module. Verify after each unit. Commit only when green.
   - No dead-code deletion in the move. Report it instead.

## Phase 4: Fan out

Spawn all workers in one go, each in the background where Bob allows it. Use a `general` subagent with full tool access. Use the lightest model that can follow the brief for mechanical moves, and a stronger one for the largest or subtlest slices.

Each worker prompt has this shape and nothing else:

```
You are swarm worker sN of N. First read <absolute path>/WORKER_BRIEF.md in full and follow it exactly (rules, verify script, report format).

Your worktree: <absolute worktree path> (branch <branch>, base <sha>). File paths below are relative to that worktree.

Your slice:
- <path> (<lines>)
...

Where new files go: <rule>. Other workers own all other files; do not edit them.

Goal: done when <the per-slice predicate>, the verify script is green on your last commit, and your report follows the brief.
```

If a worker drops out, continue with N-1 and note the gap. Do not pretend a gap is a pass.

## Phase 5: Aggregate and merge

1. Read each worker's report. Start from the first word: `PASS`, `ISSUES`, or `BLOCKED`. Reject a report that does not paste the verify output and the base SHA. Respawn that slice once with the original brief, the later directives, and the prior report and branch. After a second miss, record a gap.
2. Review each worker's diff yourself. You own every worker's output. A summary is not evidence.
3. Merge the worker branches onto one integration branch. If the real target branch has moved since the base SHA, replay the patch on top of it, not a snapshot of your tree, and hand-port any overlap. Then rerun the verify script and the project's full test suite on the merged result.
4. Run an equivalence check on the real artifact where possible: a production build, a rendered-output comparison, or recorded outputs replayed against the new code. "It compiles" is not proof.

## Phase 6: Confirm it is worth keeping

The success measure is reduced reader load. If a split adds layers, one-caller wrappers, or fragments without a natural seam, revert it. Files between the target size and 1.5 times it only need a split where there is an obvious seam.
Order the history as small steps: a subtraction commit (dead weight removed), then the reshape, then follow-on cleanup. Each commit stays green.

## Phase 7: Report

Return one consolidated report, no raw worker dumps, in the shape of `report-format.md`:
- the structure that changed and the pin it was held against
- a result table per slice, with status, files before and after
- the equivalence proof and its method
- bugs and suspicious code the workers noticed but did not change, each labeled as reported by a worker and not verified by you unless you checked it
- gaps, dropouts, what is still open
- the principles that shaped decisions, from `principles.md`

Clean up the temporary worktrees afterwards. Check each target before deleting it and tell the user which branches remain.

## Guardrails

- Never push, deploy, delete data, or force-push without explicit user approval. Workers must never push or touch the main checkout.
- If the cleanup reveals a missing feature or a real bug, split it out. Ship the structural change first against the pinned contract.
- Do not claim done until the verify script and the full tests agree with the baseline on the merged result.
