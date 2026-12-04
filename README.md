# bob-pstack-skills

Three workflow skills for **IBM Bob**, adapted from the **pstack** plugin for Claude Code and Cursor.
Two of them teach Bob to split work across parallel subagents and to run large refactors without changing behavior. The third checks a state-machine model and draws it as a chart.

| Skill | What it does | Ask Bob for it with |
|---|---|---|
| `pstack-swarm` | Fans out N workers on independent slices or competing attempts, waits for all of them, and returns one consolidated report. | "swarm this", "race these approaches", parallel coverage across modules |
| `pstack-swarm-refactor` | Splits large files into smaller modules in parallel. Each worker gets its own git worktree. A baseline and a read-only verify script prove the behavior did not change. | "swarm a modularity refactor of X", "split every file over 200 lines in parallel" |
| `statechart` | Checks a TLA+ model of a system that moves between states (a product flow, a protocol, a service) against its rules. Draws the model as a Mermaid chart. For each broken rule, the report gives the shortest path to the broken state. | "statechart this flow", "show this bug as a path through states" |

---

## Install

```bash
cd bob-pstack-skills
./install.sh
```

This copies all three skills into `~/.bob/skills/`, so Bob can use them in every project.
Then open **Bob Settings > Skills** and check that all three are listed.

### Install options

| Command | What it does |
|---|---|
| `./install.sh` | Global install into `~/.bob/skills/`. |
| `./install.sh --project ~/code/myapp` | Install for that one project only, into `~/code/myapp/.bob/skills/`. |
| `./install.sh --link` | Symlink the skills instead of copying them. Bob reads them straight from this repo, and `git pull` updates them. |
| `./install.sh --force` | Replace installed skills that differ from this repo. |
| `./install.sh --uninstall` | Remove the skills from the target. Add `--project DIR` to remove them from a project. |
| `./install.sh --help` | Show the usage text. |

Options combine, for example `./install.sh --project ~/code/myapp --link`.

**Nothing is deleted.** When a skill is replaced or removed, the old copy moves to `skill-backups/` next to the skills folder: `~/.bob/skill-backups/` for a global install, `<project>/.bob/skill-backups/` for a project. That folder is outside `skills/` on purpose, so Bob does not load a backup as a second skill with the same name.

The installer checks every skill before it changes anything. If one conflicts and you did not pass `--force`, it stops and changes nothing.

### Install by hand

```bash
mkdir -p ~/.bob/skills
cp -R skills/pstack-swarm skills/pstack-swarm-refactor skills/statechart ~/.bob/skills/
```

For one project, use `<project>/.bob/skills` instead of `~/.bob/skills`.

---

## Check that Bob sees them

1. Open **Bob Settings**, then the **Skills** tab. All three skills should be listed with their location.
2. Start a new conversation. Skills load once per conversation, so an open chat will not pick up a fresh install.
3. Ask for something the description matches, for example: *"swarm this: review these 8 endpoints for missing input validation, one worker per endpoint"*. Bob decides which skill fits from each skill's description. By default it asks you to approve the skill before it runs. To skip that prompt, turn on the **Skills** toggle under **Bob Settings > Auto-Approve**.

If a skill is missing from the Skills tab, check that its folder contains a `SKILL.md` with `name` and `description` in the front matter. Bob ignores skills without a description.

---

## Where Bob looks, and what wins

- `<project>/.bob/skills/` holds project-level skills. They apply only in that project.
- `~/.bob/skills/` holds global skills. They apply in every project.
- If a project and the global folder both have a skill with the same name, the project one wins.

---

## Using the skills

### `pstack-swarm`

Use it when the work splits into pieces that do not touch the same files, or when you want several attempts at one task and the best result.

Examples:
- *"swarm this: check each service in `services/` for unhandled promise rejections, one worker per service"*
- *"race three approaches to the caching bug and tell me which one passes the tests first"*

What happens:
1. Bob writes the done condition and picks a shape: partition into slices, race N workers on the same brief, or both.
2. It asks you to approve the fan-out once, then starts the workers.
3. Each worker gets a brief that stands alone (template: `skills/pstack-swarm/worker-brief-template.md`) and returns `PASS`, `ISSUES`, or `BLOCKED` with evidence.
4. Bob checks the results. A result without the SHAs or method its brief asked for is dropped and respawned once. A gap is never counted as a pass.
5. Bob returns one report (format: `skills/pstack-swarm/report-format.md`).

### `pstack-swarm-refactor`

Use it for restructuring that must not change behavior: splitting files over about 200 lines, moving styles and types out of components, extracting hooks.

Before the first worker starts, set up the contract:

1. Copy `skills/pstack-swarm-refactor/worker-brief-template.md` into your repo, for example as `.bob/refactor/WORKER_BRIEF.md`. Fill in every `<placeholder>`. Mark the hard rules that fit your stack.
2. Copy `skills/pstack-swarm-refactor/verify-template.sh` next to it and adapt the three marked sections to your project: the type check, the tests, and the line counts.
3. Capture a baseline on the base commit. Run the verify script there first. It must report "same as baseline" before any worker starts. A script that has never passed on the base proves nothing.

Then ask for the refactor, for example: *"swarm a modularity refactor of `src/features/media`: split every file over 200 lines, nothing may change behavior. Base commit is `abc1234`."*

Bob then:
1. Splits the files into slices that do not overlap, one worktree and one branch per slice.
2. Fans out the workers. Each one moves code verbatim in small units and runs the verify script after each unit. It commits only when the script is green.
3. Reviews each worker's diff itself, merges the branches onto one integration branch, reruns the verify script and your full test suite, and reports.

The verify script takes environment variables. Set them to absolute paths:

```bash
export BASE_SHA=abc1234
export MAIN_CHECKOUT=/absolute/path/to/your/repo
export REFACTOR_DIR=/absolute/path/to/your/repo/.bob/refactor
bash .bob/refactor/verify-template.sh
```

### `statechart`

Use it to check a model of a system that moves between states against its rules, and to draw the model as a chart. For each rule that breaks, the report gives the shortest path of steps that reaches the broken state. TLC, the model checker, also goes past a broken state, so the chart shows what happens after a bug.

Examples:
- *"statechart this checkout flow: check that a payment can't be captured twice"*
- *"show this login bug as a path through states"*

What it needs:
- **A TLA+ spec.** Bob writes the spec and its config in a scratch folder outside your repo, following the skill's rules. Each rule the reader agrees to becomes an `INVARIANT`. `Next` is a disjunction of the actions.
- **A runtime for the CLI.** Node 22.18 to 22.x, Node 23.6 or later, Bun 1.1.5 or later, or Deno 2.0 or later. The `scripts/statechart` wrapper uses the first of Node, Bun, and Deno that it finds at a suitable version.
- **mise, and network access on the first run.** The first run installs TLC and Java with mise. Install mise before you use the skill.

Run it by hand, if you want to check a spec yourself:

```bash
~/.bob/skills/statechart/scripts/statechart SPEC.tla --config SPEC.cfg --out SPEC-chart
```

`--out` must be a new or empty folder. The run writes `report.md`, `chart.mmd` (the Mermaid chart), `tlc.out`, and `tlc-RULE.out` for each rule that breaks. The chart draws up to 500 states. Above that it draws only the paths to the broken rules.

Rendering: `skills/statechart/references/render.md` installs the npm package `pele@1.9.0` to turn `chart.mmd` into an SVG. That document also names the Pele API at `https://pele.run/api`. **Before you render a private model, check what that package sends and where.** This repo has not verified it.

Cleanup: when a run ends, `scripts/janitor.ts` deletes the temporary folders the run created (one next to the `--out` folder, one in the system temp folder) and stops TLC's process group. Bob's skill starts it. You do not call it yourself.

---

## How Bob's subagents shape the swarm skills

The two swarm skills are written around the rules in Bob's public docs. `statechart` does not spawn subagents.

- **Bob spawns subagents sparingly.** It uses them for self-contained work that would flood the main chat. Ask for one fan-out up front so you approve once, not once per worker.
- **You approve each spawn.** Bob waits for your confirmation before it starts a subagent.
- **Subagents do not see your chat.** They get only the brief Bob writes. So every brief must stand alone, which is why the skills ship brief templates.
- **Subagents are not interactive.** They return a summary to Bob. Bob does not share state or files with them unless the brief includes them.
- **Some modes forbid subagents.** In those modes the skills tell Bob to run the slices one after another, with the same briefs and the same report format.
- **Subagent types:** `explore` is read-only and runs on a lighter model. `general` has full tool access. The skills use `explore` for investigation and `general` for workers that write.

---

## What came from pstack, and what changed

| pstack original | Here | What changed |
|---|---|---|
| `swarm` skill | `pstack-swarm` | Phases kept: Frame, Fan out, Aggregate, Report. Subagent types mapped to Bob's `explore` and `general`. The approval flow is Bob's. |
| `poteto-mode` refactoring playbook | `pstack-swarm-refactor`, Phases 1 to 7 | Adapted to one worktree per worker and to Bob's approval flow. Each step names the check it ends in. |
| `WORKER_BRIEF.md` from a real refactor run | `worker-brief-template.md` | Project details turned into placeholders. Hard rules kept. |
| `verify.sh` from the same run | `verify-template.sh` | Project commands and paths turned into environment variables and marked sections. |
| pstack principle skills (`principle-*`) | `skills/pstack-swarm-refactor/principles.md` | Condensed into one file. Not the full text of each principle. |
| `statechart` skill | `skills/statechart/` | `SKILL.md` and `references/` unchanged except the front matter: the Claude-only `disable-model-invocation` field was removed. `scripts/` kept, with its `package.json` reduced to a name and the module type. Left out: `scripts/test/` and its fixture corpus (about 3.7 MB of generated charts and outputs). Run those tests from the pstack repo. |
| Per-role model config (`~/.cursor/rules/pstack-models.mdc`) | Dropped | Bob's docs do not describe choosing a model per subagent, so there is no per-role config. |

Not included: `arena`, `interrogate`, `architect`, the other `poteto-mode` playbooks, the `poteto-agent` subagent, and the `cursor-team-kit` skills.

---

## Status and limits

- **Install script:** tested in a temporary home folder and a temporary project. Covered: a fresh install, a second run (no change), a conflicting skill (nothing changed), `--force` (old copy moved to backups), `--link`, `--uninstall`, and bad arguments.
- **`statechart`:** the copied scripts bundle with Bun, so every import resolves. The CLI starts and prints its usage. It has not been run end to end. This Mac has no `mise`, and `java -version` fails, so the first real check would install mise's tools, Java, and TLC over the network. The skill's own test suite was not run here.
- **Bob itself:** not tested inside a live Bob session. Check the Skills tab after installing, and report back if a skill does not show up.
- **`--link`:** not tested with Bob. If Bob does not see linked skills, use the default copy.
- **Subagent behavior:** based on Bob's public docs. Not verified against a live run.
- **Templates:** `worker-brief-template.md` and `verify-template.sh` contain placeholders. They do nothing until you fill them in.

---

## Repository layout

```
bob-pstack-skills/
├── README.md
├── install.sh                       # the installer
├── LICENSE-pstack                   # MIT notice from the original pstack plugin
├── .gitignore
└── skills/
    ├── pstack-swarm/
    │   ├── SKILL.md                 # the instructions Bob reads
    │   ├── worker-brief-template.md
    │   └── report-format.md
    ├── pstack-swarm-refactor/
    │   ├── SKILL.md
    │   ├── worker-brief-template.md
    │   ├── verify-template.sh       # keep it executable
    │   ├── report-format.md
    │   └── principles.md
    └── statechart/
        ├── SKILL.md
        ├── references/render.md
        └── scripts/                 # the CLI; statechart is the entry point
```

Each folder under `skills/` is one skill. The installer copies or links those folders as they are.

---

## Update and remove

If you cloned the repo from a remote:

```bash
git pull
./install.sh --force     # copy mode: replace the installed copies with the new version
```

If you installed with `--link`, `git pull` is enough.

To remove the global install:

```bash
./install.sh --uninstall
```

---

## Credit and license

The skill text is adapted from **pstack** by Lauren Tan, released under the MIT License:
<https://github.com/cursor/plugins/tree/main/pstack>.
The MIT License requires the copyright notice to stay with copies of the software. That notice is in `LICENSE-pstack`. Keep it in the repo.

This repo does not declare a license of its own yet. Add one before you publish it.
