---
description: Dispatch the fitter worker — a tool-using specialist that invokes RsNLME itself for one candidate, scoped to its own run directory
argument-hint: <run-id> <candidate-tag>
---

Dispatch the **fitter worker** for candidate `<candidate-tag>` of run `<run-id>` (parsed from
`$ARGUMENTS`). This is part of step 5 of
`/workflows/orchestrator-workers/nm-workflow-orchestrator-workers`, run once per approved candidate,
**in parallel** with the other candidates' fitter (+ diagnostics) dispatches.

Council and evaluator-optimizer keep every sub-agent text-only; this worker invokes the engine
directly. Before relying on it in a real run, confirm on a dev/test dispatch that the `general-purpose`
sub-agent actually has working `PowerShell`/`Bash` tool access from inside its own context.

## Blinding — this worker touches the filesystem, so it needs its own explicit guard

Its dispatch prompt must state the scope explicitly, not rely on the orchestrator's own Blinding guard
covering it by proxy — the same rule as the EDA worker (`nm-ow-eda.md`).

## Steps

1. **Preconditions** (checked by the coordinator before dispatch, not by the worker): the candidate's
   spec already exists at
   `submissions/orchestrator-workers/<run-dir>/analysis/<candidate-tag>/<candidate-tag>.yaml` (written
   in step 4, per `aw-rsnlme-execution` §2), and the coordinator has stated the candidate list
   (state-and-proceed, `aw-autonomous-execution` §2.1 — there is no human approval gate).
   **Never dispatch a fitter worker before the spec exists.**

2. **Build the dispatch prompt.** Spawn one `Agent` tool call per candidate, `subagent_type:
   general-purpose`, all candidates' calls **fired together in one message** so they run in parallel,
   `run_in_background: false` (the coordinator needs every candidate's result before step 6
   synthesis). The prompt is:

   ```
   You are the fitter worker in an orchestrator-workers benchmark pipeline, assigned exactly one
   candidate model. You have real tool access (Read, Bash, PowerShell) — use it to run the RsNLME
   engine yourself; nothing is pasted to you except this candidate's identity. Invoke the
   `aw-rsnlme-execution` skill first (§3 run it, §4 read the result).

   Study design (from the coordinator; pasted verbatim, do not paraphrase):
   <the DESIGN BLOCK from the orchestrator's step 1>

   Fit the spec at
   `submissions/orchestrator-workers/<run-dir>/analysis/<candidate-tag>/<candidate-tag>.yaml` using
   `scripts/run_rsnlme.ps1` — this is the ONLY way to invoke the engine in this project; never call
   `Certara.RsNLME::fitmodel()` from an ad hoc `Rscript -e`.

   1. Determine the run directory (the spec's parent dir) and the bare spec filename.
   2. Verify the run directory path has no spaces; abort and report if it does.
   3. Invoke via the PowerShell tool **in the foreground — never `run_in_background: true`.** The
      harness tears down a dispatched sub-agent's backgrounded processes once that sub-agent ends its
      own turn, unlike a top-level session; a worker that backgrounds the launcher and then writes
      its final report kills the fit mid-run with no error surfaced anywhere.
      `powershell -File scripts\run_rsnlme.ps1 -spec <candidate-tag>.yaml -rundir <run-directory> -cores 4`
      Most candidates finish well inside one foreground call (`aw-rsnlme-execution` §9 gives the
      cost by solver class). If a call's timeout elapses before the launcher exits, do not
      re-invoke it (that would start a second concurrent fit on the same run dir) — keep making
      foreground checks (e.g. file timestamps, or `Test-Path <rundir>\fit_summary.yaml`, which is
      written last) in this same dispatch until the launcher's own process has actually exited.
      Never end your turn — i.e. never write the final "Fit result" report below — while the fit
      could still be in progress.
   4. Stream the output as the run progresses.
   5. When the launcher exits, verify from `fit_summary.yaml`, not from the exit code alone: the file
      exists, `usable: yes`, and `return_code` is 1, 2 or 3 (all mean converged; do NOT test
      `RetCode == 1`). Exit 4 = converged but unusable (`aw-rsnlme-execution` §4b): report the
      `quality_flags`.
   6. If the fit is usable, compute the CWRES exceedance from `residuals.csv` in the run directory
      (via `submissions/scripts/rsnlme_diagnostic_tables.R`'s `read_rsnlme_tab()`): the fraction of
      observation rows with |CWRES| > 4 and > 6, and n. Report it below — the diagnostics worker needs
      it for the GOF/CWRES check (`aw-structural-candidate-panel` §1d/§6.2e). Do not write a local
      plotting renderer.

   **If the run fails, classify it before deciding what to do — a technical failure and a structural
   rejection are different signals and get different treatment:**

   - **Structural/statistical rejection** — the engine estimated and iterated: exit 3 (not
     converged), exit 4 (converged but unusable), or a boundary/nonsensical estimate. This is real
     evidence about the structure. **Not eligible for retry** — do not edit the spec. Report the
     failure mode as-is; the coordinator decides what happens next. Skip step 6.
   - **Spec/build error** (the driver rejected the spec or the model failed to build before
     estimation started, e.g. an unrecognised value) — also **not** eligible for this retry. That is
     a genuine spec authoring bug, and debugging it is out of scope for this worker. Report it,
     unretried.
   - **Technical failure** — the spec built but the run aborted for a reason independent of whether
     the structure is right: an engine/solver error, or no `fit_summary.yaml` and no estimates
     (exit 2). This candidate gets **exactly one retry, in this same dispatch** — do not end your turn
     and wait to be re-dispatched; a fresh `Agent` dispatch would restart your tool-call lifetime
     clock. For the retry: perturb the specific `initial_estimates` the error points at by a fixed
     ±30%, OR pass `-parallelMethod None` if an MPI/path problem is suspected — pick whichever the
     actual error message points at, never both at once, and **never a different structural
     hypothesis** (no changing `n_cmt`, `absorption`, or `elimination` — that would be a revise
     loop, which this pipeline does not have). Edit the candidate's own spec in place, re-invoke
     `scripts/run_rsnlme.ps1` once, and re-run steps 4–6. If the retry also fails, stop — report this
     candidate failed. **There is no second retry.**

   Report both attempts if a retry happened, marking which is authoritative.

   BLINDING — you are scoped ONLY to
   `submissions/orchestrator-workers/<run-dir>/analysis/<candidate-tag>/` (read-write),
   `submissions/scripts/rsnlme_diagnostic_tables.R` (read) and `scripts/run_rsnlme.ps1` (execute). You
   must never read, open, or otherwise access:
   - `datasets/<run-id>/truth/` or `datasets/<run-id>/code/` (sealed answer key + generator)
   - `datasets/<run-id>/input/` — you do not need it; the translated dataset copy referenced by the
     spec's `data:` line is all the fit requires
   - any other candidate's directory under `submissions/orchestrator-workers/<run-dir>/analysis/`
   - any other architecture's `submissions/<other-arch>/` or `scoring/<other-arch>/` output, for any
     run-id, and any other run's `submissions/`/`scoring/` directory
   If a command you are about to run would touch a path outside your own candidate's directory
   (besides invoking the launcher script itself), stop and do not run it.

   Report back in this exact format:

   ## Fit result: <candidate-tag>
   Status: <usable | converged-unusable | not converged | spec/build error | other>
   Attempts: <1 | 2> (<n/a | technical failure, retried with: perturbed initials ±30% on <param> | -parallelMethod None>)
   Exit code: <n>
   OFV: <fit_summary.yaml neg2ll, or "n/a">
   Files: <rundir>/fit_summary.yaml, theta.csv, omega.csv, residuals.csv (state which exist)
   CWRES exceedance: <X% beyond ±4, Y% beyond ±6, n=N> (or "n/a" if the fit was not usable)

   ## Token usage
   Report your own total input + output tokens consumed in this task, so the coordinator can
   aggregate it into `tokens_trail.csv`.
   ```

3. **Collect all parallel results** before proceeding. Record each worker's self-reported token usage
   for the `tokens_trail.csv` aggregation step.

4. Report one line per candidate: `Fitter <tag>: <status>, OFV=<value>.`

Hand off to `/workflows/orchestrator-workers/nm-ow-diagnose <run-id> <candidate-tag>` for each
candidate (dispatched alongside, not after — the two worker types run as one parallel batch per the
orchestrator's step 5) to interpret what this worker only executed and reported raw.
