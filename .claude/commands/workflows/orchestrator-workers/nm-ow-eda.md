---
description: Dispatch the EDA worker — a tool-using specialist sub-agent that runs the standard exploratory analysis in its own context
argument-hint: <run-id> [r<N>]
---

Dispatch the **EDA worker** for run `$ARGUMENTS` (`<run-id> [r<N>]`; `<run-dir>` is `<run-id>-r<N>`).
This is step 2 of `/workflows/orchestrator-workers/nm-workflow-orchestrator-workers`. Unlike
council/evaluator-optimizer's text-only sub-agents, this worker has **real tool access** and executes
its own subtask end-to-end inside its own context — the coordinator does not do the EDA itself and
does not paste data into the worker's prompt (there is no data to paste; the worker reads it directly).

## Blinding — this worker touches the filesystem, so it needs its own explicit guard

Text-only sub-agents (council, evaluator-optimizer) structurally cannot breach blinding — they have
nothing to read. This worker can, so its dispatch prompt must carry the guard explicitly, not rely on
the orchestrator's own Blinding guard covering it by proxy.

## Steps

1. **Build the dispatch prompt.** Spawn one `Agent` tool call, `subagent_type: general-purpose`,
   `run_in_background: false` (the coordinator needs the result before dispatching structure-proposer).
   The prompt is:

   ```
   You are the EDA worker in an orchestrator-workers benchmark pipeline. Run the standard
   pharmacometric exploratory analysis on one dataset and write the standard report. You have real
   tool access (Read, Bash, PowerShell) — use it to do this yourself; nothing is pasted to you.

   Invoke the `aw-eda-pmx` skill for the exact plot panel, summary stats, and report layout. Run R via
   the PowerShell tool with `Rscript --no-init-file`, resolving the binary by glob
   (`Get-ChildItem "C:\Program Files\R\R-*\bin\Rscript.exe" | Sort-Object FullName -Descending |
   Select-Object -First 1`); rxode2 segfaults under the Bash tool. Write all outputs to
   `submissions/orchestrator-workers/<run-dir>/analysis/` (the panel scales with subjects × analytes —
   expect on the order of 10–20+ PNGs, not a fixed count — plus `eda_notes.md` and the human-facing
   `eda-report.html`), using
   `datasets/<run-id>/input/<run-id>.csv` and `datasets/<run-id>/input/README.md` as your only data
   sources.

   BLINDING — you must never read, open, or otherwise access any of the following, even indirectly
   (e.g. via a shell glob that happens to match them):
   - `datasets/<run-id>/truth/` or `datasets/<run-id>/code/` (sealed answer key + generator)
   - any dataset directory other than `datasets/<run-id>/input/` for this specific run-id
   - any other run's `submissions/` or `scoring/` directory, and any other architecture's
     `submissions/<other-arch>/` or `scoring/<other-arch>/` output, for any run-id
   Stay scoped to `datasets/<run-id>/input/` (read-only) and
   `submissions/orchestrator-workers/<run-dir>/analysis/` (read-write). If a tool call you are about
   to make would touch a path outside those two, stop and do not run it.

   When done, report back in this exact format so the coordinator does not need to re-derive it:

   ## EDA summary
   <the one-line summary from aw-eda-pmx §6 step 6: "EDA: <run-id> — N=<n>, obs=<n>, postdose
   BLQ=<x%>, phases <1|2|3+|mixed>, suggests <1-cmt | 2-cmt | inconclusive>, elimination <linear |
   saturable | untestable>">

   ## Files written
   - submissions/orchestrator-workers/<run-dir>/analysis/eda_notes.md
   - <list of plot files>

   ## Token usage
   Report your own total input + output tokens consumed in this task, as best you can determine
   (e.g. from your own context-usage awareness) — the coordinator aggregates this into
   `tokens_trail.csv` since sub-agent tokens do not otherwise appear there.
   ```

2. **Read `eda_notes.md` yourself** (the coordinator's own Read, not the worker's) after the worker
   returns — you need its full text to paste into the structure-proposer worker's prompt in the next
   step (structure-proposer is text-only; it does not read files itself).

3. **Record the worker's self-reported token usage** for the `tokens_trail.csv` aggregation step (see
   the orchestrator's token-trail helper).

4. Report a one-line summary: `EDA worker: <the worker's one-line EDA summary>.`

Hand off to `/workflows/orchestrator-workers/nm-ow-propose $ARGUMENTS` next, pasting the `eda_notes.md`
text you just read plus the README text into its prompt.
