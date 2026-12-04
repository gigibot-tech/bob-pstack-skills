# Worker brief template

Fill the placeholders. One brief per worker. The worker sees nothing else, so keep it self-contained.

```
You are swarm worker <n> of <N>.

Goal: <the overall goal, in one or two sentences>

Your slice / race arm: <the exact files, questions, or approach this worker owns>
Out of scope: <what other workers own or what must not be touched>

Where you work: <worktree path and branch, or output folder>. Write only there.
Do not push, deploy, delete data, switch branches, or edit anything outside your slice.

Context to read first: <absolute paths of files, docs, or a shared brief>

How to verify: <the exact commands, and what a pass looks like>
<For measurements: the exact SHAs to compare, the method (sample count, what one sample is, order). Record both in your result.>

Done when: <the per-worker predicate>

Report (at most 60 lines): start with one word, PASS, ISSUES, or BLOCKED.
Then the evidence: commands run and their output, the SHAs and method if you measured,
every issue you can prove (not only the first), and what you noticed but did not change.
Leave out anything you did not run. No pasted code dumps.
```

For a race, send the identical brief to every arm and add the model or approach each arm must use. Name the selection rule (`first pass`, `rank all`, `best-of`) in your own notes, not in the brief.
