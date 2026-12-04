# Report formats

## Worker result

Starts with one word:
- `PASS`: the predicate holds, with evidence.
- `ISSUES`: the worker can prove one or more defects. It lists every one it can prove, each with the command and the output.
- `BLOCKED`: the worker could not proceed. It says what stopped it.

Then: SHAs and method when the brief asked for a measurement, the evidence, and what it noticed but did not change.
A result without what its brief asked it to record is dropped and the worker is respawned once.

## Consolidated report

1. **Goal and shape:** partition, race, or mixed. For a race, the selection rule declared up front.
2. **Result table:** one row per worker or slice with status (`PASS`, `ISSUES`, `BLOCKED`, or `GAP`) and a one-line finding.
3. **Issues:** one line per issue, each with its evidence and the worker that found it. Merge issues that share a root cause. Mark each as `verified by me` or `reported by worker`.
4. **Gaps and dropouts:** slices with no valid result. A gap is not a pass.
5. **Race outcome:** the winner or ranking, and the rule applied.
6. **Open:** what the user still has to decide.

Lead with what matters to the user. Short declarative sentences. Label claims as measured, inferred, or guess. No raw worker dumps.
