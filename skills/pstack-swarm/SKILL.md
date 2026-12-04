---
name: pstack-swarm
description: Fan out N parallel subagents on independent slices or competing attempts, wait for all of them, and return one consolidated report. Use for "swarm this", parallel coverage across many files or modules, racing several approaches on the same brief, review gauntlets, or wide exploration where one agent would be too slow or flood the context.
---

# pstack swarm

A port of the pstack `swarm` skill to Bob. For a behavior-preserving refactor across many files, use `pstack-swarm-refactor` instead. It adds worktrees, a baseline, and a verify script on top of this flow.

The files in this folder: `worker-brief-template.md` (the standalone brief each worker gets) and `report-format.md` (worker result and consolidated report).

## Before you start

Open a todo list with one entry per phase: Frame, Fan out, Aggregate, Report.

Bob uses subagents sparingly and asks the user to approve each spawn. Swarm only when the work splits into self-contained pieces that would flood the main context. If it does not, do it directly. Ask for one approval for the whole fan-out. If the active mode disallows spawning, run the slices yourself in order with the same briefs and the same report format.
Subagents do not see this conversation unless you pass `fork_context: true`. They return a summary only and are not interactive. Every brief must stand alone.

## Phase A: Frame

1. State the done predicate and the artifact or report the swarm must return.
2. Choose the shape:
   - **Partition:** split into slices, one worker per slice, no overlap.
   - **Race:** N workers on identical briefs. Declare the selection rule before spawning: `first pass` (first worker that passes wins), `rank all` (score every result), or `best-of` (pick the strongest against stated criteria).
   - **Mixed:** slices where each slice is raced.
3. Pick the subagent type. Use `explore` for read-only investigation, which runs on a lighter model. Use `general` when workers write or run commands.
4. Give each worker its own writable output when it writes: its own git worktree or branch, or its own folder such as `/tmp/swarm-<topic>/worker-<n>/`. Never let two workers write the same file or branch.
5. When workers verify or measure commits, each brief names the exact SHAs. A measurement brief also names the method: sample count, what one sample is, and the order. The worker records both in its result.
6. Do not over-fan. Use as many workers as there are real seams, usually 3 to 10.

## Phase B: Fan out

Spawn all workers together. Fill `worker-brief-template.md` for each one. A brief contains the goal, the scope, the exact slice or race arm, how to verify, and what to report. A worker that can prove a defect reports every defect it can prove, not only the first.

Workers report `PASS`, `ISSUES`, or `BLOCKED`, each with evidence. If a worker drops out, continue with the rest and note it.

## Phase C: Aggregate

1. Read the terminal result of each worker.
2. Drop a result that does not record the SHAs and method its brief names. Respawn that worker once with the original brief and the prior report. After a second miss, record a gap. A gap does not count as a pass.
3. For coverage, every required slice needs a result. For a race, apply the selection rule you declared up front.
4. Check claims that matter yourself. A worker's report is a claim, not evidence. Rerun a failing command or read the diff before you rely on it.
5. Do not paste raw worker output.

## Phase D: Report

Return one consolidated report in the shape of `report-format.md`: a result table, one-liners for each issue, gaps and dropouts, and the race rule when one was used.

## Rules

- Never push, deploy, delete data, or message anyone outside the run without the user's approval. Say so in each worker brief.
- Make reversible choices yourself and say what you chose. Stop only for irreversible actions.
- Parallelize only across seams. If slices touch the same files, partition differently or run them in sequence.
