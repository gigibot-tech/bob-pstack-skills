# pstack principles used by the swarm refactor

Condensed from the pstack principle skills. Name each one you applied in the final report together with the choice it changed.

## Scope and structure
- **Laziness protocol:** bias to deletion and the smallest change that solves the problem. A speculative cleanup that "might help" gets reverted.
- **Subtract before you add:** remove dead weight, collapse one-caller wrappers, drop redundant validators, then build on the simpler base.
- **Minimize reader load:** count layers and hidden state. A reshape must reduce reader load somewhere, otherwise revert it.
- **Foundational thinking / Redesign from first principles:** name the target shape as if it had been the design from day one. Name a redesign and route it to a feature, not to this refactor.
- **Model the domain:** encode the domain in a structure (typed model, table, reducer, state machine) instead of scattered conditionals. The reshape must delete branches or invalid states, not add indirection.
- **Migrate callers then delete legacy APIs:** when an API reshapes, migrate every caller and delete the old API in one wave. No shims, no parallel old and new paths. In a pure move the entry file keeps its exports instead, which is why the swarm brief forbids renames.

## Parallel work
- **Separate before serializing shared state:** concurrent workers must never write the same file or branch. One worktree and one slice each. Eliminate the sharing first.
- **Sequence work into verifiable units:** each unit ends in a check. Verify before starting the next. Order the commits so the sequence proves itself.
- **Guard the context window:** route bulk file reading and mechanical edits to subagents. Keep summaries in the main thread.
- **Never block on the human:** make any reversible choice, say what you chose and why. Stop only for a deploy, deleted data, a force-push to a shared branch, or a message to someone outside the run.

## Verification
- **Prove it works:** verify against the real artifact, not a proxy. "It compiles" is not proof.
- **Test behavior, not implementation:** when a pin is needed, assert what users can observe, so it fails when behavior breaks and survives internal moves.
- **Build the lever:** build the script that does or proves the work (the verify script, a codemod). The tool is the artifact a reviewer can rerun.
- **Explain the number:** before trusting a measured number, find what limits it and rule out that it measured something other than the work.
- **Encode lessons in structure:** if you write the same instruction twice, turn it into a script or a check.
- **Fix root causes:** a worker-found bug is reported, not patched inside a pure-move change.

## Ownership
You own every worker's output. Read the diff and write your own summary. A worker's report is a claim, not evidence. A verdict is VERIFIED, NOT VERIFIED, or INCONCLUSIVE. Inconclusive is not a pass.
