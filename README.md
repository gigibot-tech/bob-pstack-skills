# bob-pstack-skills

Three skills for **IBM Bob**, adapted from the **pstack** plugin for Claude Code and Cursor.

| Skill | What it does | Ask Bob |
|---|---|---|
| `pstack-swarm` | Fans out N subagents on independent slices or competing attempts, then returns one report. | "swarm this", "race these approaches" |
| `pstack-swarm-refactor` | Splits large files into smaller modules in parallel, one git worktree per worker. A baseline and a verify script prove behavior did not change. | "swarm a refactor of X", "split every file over 200 lines" |
| `statechart` | Checks a TLA+ model of a system's states against its rules and draws it as a Mermaid chart. Each broken rule gets the shortest path to it. | "statechart this flow", "show this bug as a path through states" |

## Install

```bash
./install.sh                       # global: ~/.bob/skills
./install.sh --project ~/code/app  # one project: ~/code/app/.bob/skills
```

Then check **Bob Settings > Skills**, and start a new conversation (Bob loads skills once per conversation).

| Option | Effect |
|---|---|
| `--link` | Symlink instead of copy, so `git pull` updates the skills. |
| `--force` | Replace installed skills that differ from this repo. |
| `--uninstall` | Remove the skills (add `--project DIR` for a project). |

Nothing is deleted. Replaced or removed copies move to `skill-backups/` next to the skills folder, outside `skills/` so Bob does not load them as duplicates. If any skill conflicts and you did not pass `--force`, the installer changes nothing.

By hand: `cp -R skills/* ~/.bob/skills/`.

A project skill overrides a global skill with the same name. By default Bob asks before it activates a skill. To skip that, turn on **Skills** under **Bob Settings > Auto-Approve**.

## Using them

**pstack-swarm.** Use it when work splits into pieces that do not touch the same files. Bob picks a shape (slices, a race, or both), asks you once to approve the fan-out, and starts workers with self-contained briefs. Workers return `PASS`, `ISSUES`, or `BLOCKED` with evidence. A result missing what its brief asked for is respawned once. A gap is never a pass.

**pstack-swarm-refactor.** Use it for restructuring that must not change behavior. First set up the contract: copy `worker-brief-template.md` and `verify-template.sh` from `skills/pstack-swarm-refactor/` into your repo, fill the placeholders, capture a baseline on the base commit, and confirm the verify script passes there. Then ask Bob for the refactor. It splits the files into non-overlapping slices, one worktree each. Workers move code verbatim in small units and commit only when the verify script is green. Bob reviews each diff, merges, reruns the script and your tests, and reports. The script reads `BASE_SHA`, `MAIN_CHECKOUT`, and `REFACTOR_DIR` (absolute paths).

**statechart.** Bob writes a TLA+ spec in a scratch folder outside your repo, runs `scripts/statechart SPEC.tla --out NEW_DIR`, and returns `report.md` and `chart.mmd`. It needs Node 22.18+ (or 23.6+), Bun 1.1.5+, or Deno 2+, plus `mise` and network access on the first run, which installs Java and TLC. `references/render.md` renders the chart to SVG with the npm package `pele@1.9.0` and names `https://pele.run/api`. Check what that package sends before you render a private model.

## How Bob's subagent rules shape the swarm skills

Per Bob's docs: Bob spawns subagents sparingly and you approve each spawn, so the skills ask for one fan-out up front. Subagents do not see your chat, so every brief stands alone. They return only a summary. Some modes forbid spawning, and then the skills run the slices one after another. `explore` is read-only. `general` has full tools and runs the workers that write.

## What changed from pstack

- `swarm` became `pstack-swarm`. The `refactoring` playbook, a real worker brief, and a real verify script became `pstack-swarm-refactor`, with project details turned into placeholders. The principle skills are condensed into `principles.md`.
- `statechart` is copied with one change: the Claude-only `disable-model-invocation` front-matter field is removed. Its `scripts/test/` folder (about 3.7 MB of fixtures) is left out, and `scripts/package.json` is reduced to a name and module type.
- pstack's per-role model config is dropped. Bob's docs do not describe choosing a model per subagent.
- Not included: `arena`, `interrogate`, `architect`, the other `poteto-mode` playbooks, and `cursor-team-kit`.

## Tested and not tested

- **Tested:** the installer, in a temporary home and project (fresh install, re-run, conflict, `--force`, `--link`, `--uninstall`, bad arguments). The `statechart` scripts bundle with Bun, and the CLI prints its usage.
- **Not tested:** a live Bob session, so check the Skills tab. `--link` with Bob. A full `statechart` run, which needs `mise`, Java, and TLC. Subagent behavior beyond Bob's docs.

## Credit and license

Adapted from **pstack** by Lauren Tan (MIT): <https://github.com/cursor/plugins/tree/main/pstack>. Its notice is in `LICENSE-pstack`. Keep it with the repo. This repo has no license of its own yet, so add one before you make it public.
