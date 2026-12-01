---
description: Dispatch the diagnostics worker — a Read+PowerShell specialist that interprets one candidate's RsNLME output and runs its VPC, against standard thresholds
argument-hint: <run-id> <candidate-tag>
---

Dispatch the **diagnostics worker** for candidate `<candidate-tag>` of run `<run-id>` (parsed from
`$ARGUMENTS`; `<run-dir>` is the run's `<run-id>-r<N>` directory). Part of step 5 of
`/workflows/orchestrator-workers/nm-workflow-orchestrator-workers`, dispatched alongside (not after)
that candidate's fitter worker (`nm-ow-fit.md`) — the two run as one parallel batch per candidate, and
this worker only starts interpreting once its candidate's fitter worker has reported completion.

**Tool access.** This worker is **Read+PowerShell**, scoped to its one candidate's own directory tree —
the VPC gate (`aw-structural-candidate-panel` §1c/§6.2d) needs a VPC actually run at the final
choice, and no other worker in this pipeline is positioned to do it. **Run once, at the final choice,
not per converged candidate** (§1c); see "only if the coordinator's dispatch asked for one" below for
the trigger. It never edits or re-fits the candidate's spec, and never writes outside its own
candidate's tree — interpretation and simulation-for-diagnosis are compatible with "does not touch the
structural fit itself"; only re-fitting would blur that line.

## Blinding — widened tool access needs an explicit scope

Read+PowerShell access can wander further than Read-only could. State the scope explicitly, same rule
as the other two tool-using workers — see the BLINDING block in step 2 below for the exact paths this
worker may write to (its own candidate's `analysis/<candidate-tag>/` tree, scoped by the candidate's
own tag so parallel candidates' workers cannot collide).

## Steps

1. **Precondition:** this candidate's fitter worker has finished (successfully or not) and reported
   whether `fit_summary.yaml` exists and its `usable` status.

2. **Build the dispatch prompt.** Spawn one `Agent` tool call per candidate (fired together with the
   other candidates' diagnostics dispatches, in the same parallel batch as the fitter calls),
   `subagent_type: general-purpose`, `run_in_background: false`. The prompt is:

   ```
   You are the diagnostics worker in an orchestrator-workers benchmark pipeline, assigned exactly one
   candidate model. You have Read+PowerShell tool access, scoped to that candidate's own directory
   tree — use it to read the candidate's RsNLME output files and to run its VPC yourself; nothing is
   pasted to you except this candidate's identity and its fitter worker's reported status.

   Study design (from the coordinator -- this decides which methodology rules apply, e.g. a saturable
   model is generally unidentifiable on a single dose level, so do not recommend one without checking):
   <the DESIGN BLOCK from the orchestrator's step 1, pasted verbatim>

   EDA conditional triggers (the `## Conditional triggers` section of `eda_notes.md`, pasted verbatim,
   or "none"): <T1..Tn>

   Candidate: `submissions/orchestrator-workers/<run-dir>/analysis/<candidate-tag>/`
   Fitter-reported status: <status from nm-ow-fit.md's report for this candidate>
   Fitter-reported CWRES exceedance: <X% beyond ±4, Y% beyond ±6, n=N, or "n/a">

   If the fitter reported anything other than a usable fit (`fit_summary.yaml` present, `usable: yes`),
   do not attempt to parse further — report `Diagnosable: no — <reason>` and stop.

   Otherwise, apply `aw-rsnlme-execution` §4 and §6 (where each quantity lives in this engine's output)
   and the `aw-fit-diagnostics` skill's thresholds:
   - Read `fit_summary.yaml` (`neg2ll`, `return_code`, `usable`, `quality_flags`, `fit_notes`),
     `theta.csv` (fixed-effect estimates and `Stderr`), `omega.csv` (random effects and the
     `Shrinkage` row) and `Overall.csv` (`EpsShrinkage`, condition number). Compute RSE% per
     parameter (note `CEps` is an SD — `aw-rsnlme-execution` §8 item 2).
   - Flag: RSE > 50% on any fixed effect, RSE > 70% on any random effect or residual term, shrinkage
     > 30%, condition number > 1000, any estimate at a bound (`tvVmax`, `tvKm`, `tvTlag` at 0),
     any blank `Stderr`.
   - `return_code` 1, 2 and 3 all mean converged; judge acceptability on `usable`, never on the
     return code alone. A candidate with `usable: no` must not be ranked or promoted — report
     `Usable: no — <quality_flags>`.
   - Read the residual diagnostics from `residuals.csv` and `Eta.csv` (use
     `submissions/scripts/rsnlme_diagnostic_tables.R`: `read_rsnlme_tab()` and
     `read_rsnlme_eta_shrinkage()`); do not write a separate plotting implementation. Apply the
     interpretation guidance below alongside the numeric flags above:
     - **GOF (DV vs PRED/IPRED):** a systematic bow away from the identity line in part of the
       concentration range → error-model or structural misspecification there.
     - **CWRES vs TIME funnel:** residual spread widening/narrowing over time → wrong residual-error
       variance structure.
     - **CWRES vs PRED trend/U-shape:** → structural misspecification (the key distinction from the
       funnel case — TIME implicates residual error, PRED implicates structure).
     - **ETA bimodality/clustering:** → a missing covariate splitting the population, not a
       variance-tuning fix.
     - **ETA skew/truncation:** → wrong distributional assumption, or a boundary-hitting subset.
     - An ETA with shrinkage `> 30%` (or "n/a") is mostly prior, not data — don't read shape off it
       as a finding without noting the caveat. Full guidance: `aw-fit-diagnostics` §11.
     - **CWRES magnitude (quantified):** the fitter-reported `% beyond ±4` figure, against
       `aw-structural-candidate-panel` §1d/§6.2e's provisional >15% — report it for **this**
       candidate whether or not it is the likely winner, since the coordinator uses it to decide what
       a further candidate should change.

   **Run this candidate's VPC only if the coordinator's dispatch asked for one** (step 2c: it asks
   only for the candidate(s) in the final choice, because its value is in discriminating models that
   already survived the ranking — see `aw-structural-candidate-panel` §1c). If the dispatch did not
   ask, skip the VPC and QPC and report `VPC flags: NOT RUN — not requested`. When asked, still skip
   it unless the candidate is `usable: yes` — do not simulate an unusable candidate. Follow
   `aw-rsnlme-execution` §7, then `aw-vpc` §2, yourself via the PowerShell tool:
   1. **Simulate and render:** `powershell -File scripts\run_rsnlme.ps1 -Mode vpc -rundir
      submissions/orchestrator-workers/<run-dir>/analysis/<candidate-tag> -replicates 200` (add
      `-stratify <col>` if the dataset has an obvious stratifying covariate). Foreground only, never
      `run_in_background: true`, and never end your turn while the simulation could still be in
      progress (the harness kills a dispatched sub-agent's backgrounded processes at end of turn — see
      `nm-ow-fit.md` step 2). The driver writes `vpc/<candidate-tag>_vpc_data.rds`, the rendered PNG,
      the `vpc/manifest.csv` row and `vpc_summary.yaml` (written last) inside your own candidate's
      directory. A VPC does not count against the fit budget.
   2. **QPC** per `aw-structural-candidate-panel` §1c: `Rscript --no-init-file
      submissions/scripts/write_qpc.R --data
      submissions/orchestrator-workers/<run-dir>/analysis/<candidate-tag>/vpc/<candidate-tag>_vpc_data.rds
      --rid <run-id> --out
      submissions/orchestrator-workers/<run-dir>/analysis/<candidate-tag>/vpc/qpc_stats.csv`. Report
      `qpc_score`, its largest penalty and `cov_p50`. Read the numbers; do not estimate from the PNG.
      The simulation for this finalist screen uses **200 replicates**.

   **Report both numbers; neither excludes a candidate.** Per `aw-structural-candidate-panel`
   §6.2d (VPC) and §6.2e (GOF/CWRES/IIV): if `cov_p50` is below 0.80, **or** any one of §1d's three CWRES/shrinkage conditions holds, say so in the format
   below and name the specific figures — a candidate can exceed both. You are supplying evidence the
   coordinator weighs against the ranking, not a verdict: **do not** mark a candidate excluded,
   disqualified, or unusable on this basis, and do not recommend dropping it. If the signature
   suggests what a further candidate should change, say that instead — that is the useful output.

   **Evaluate every EDA conditional trigger against this candidate's fit** and report each as
   `Triggers: T1 fired -- <figure>`, `T1 not fired -- <figure>` or `T1 not assessable -- <why>`
   (`Triggers: none issued` when the list is empty). The EDA is finished and no other stage sees these
   conditions, so an unreported trigger is never checked. A fired trigger is evidence for the
   coordinator, not a verdict -- state what it implies for a further candidate.

   **One signature you must report explicitly, because the coordinator is required to act on it**
   (§6.2b): this candidate added a compartment relative to the panel's fewest-compartment candidate **and** that added
   compartment's own IIV term shows >50% ETA shrinkage, sits at a near-zero boundary (Q or the
   peripheral volume), or its standard errors are blank. State it as
   `Wrong-axis signature: yes — <which of the three, with the figure>` or `Wrong-axis signature: no`.
   It obliges a nonlinear-elimination candidate to be fitted before anything is finalized, so an
   omission here silently removes that obligation — report it even when you judge the candidate sound
   overall.

   BLINDING — you are scoped to
   `submissions/orchestrator-workers/<run-dir>/analysis/<candidate-tag>/` (read-write),
   `submissions/scripts/rsnlme_diagnostic_tables.R` and `submissions/scripts/write_qpc.R` (read /
   execute), and `scripts/run_rsnlme.ps1` (execute, for the VPC run only — never re-run or edit the
   candidate's own fit). You must never read, open, or otherwise access:
   - `datasets/<run-id>/truth/` or `datasets/<run-id>/code/` (sealed answer key + generator)
   - any other candidate's directory under `submissions/orchestrator-workers/<run-dir>/analysis/` —
     this is the collision boundary that keeps parallel candidates' VPC runs from interfering
   - any other run's `submissions/` or `scoring/` directory, and any other architecture's
     `submissions/<other-arch>/` or `scoring/<other-arch>/` output, for any run-id
   If a tool call you are about to make would touch a path outside your own candidate's tag-scoped
   paths, stop and do not make it.

   Report back in the format from `aw-fit-diagnostics` §9 (header line with status and OFV, parameter
   table with estimate/RSE/flag columns, condition number, shrinkage values, a `Flags:` list), plus a
   `Visual flags:` line (one-line notes from the residual diagnostics, or "clean" — see
   `aw-fit-diagnostics` §11), plus a `QPC:` line (`qpc_score` with its largest penalty and `cov_p50`,
   e.g. `0.31 (pen_drift), cov_p50 0.75`, or `NOT RUN — <reason>` when no VPC was asked for or the
   fit was unusable), plus a `Triggers:` line (above), plus a `Recommendations:` line — either `none`
   or the specific numbers exceeded and what a further candidate should change in response, plus:

   ## Token usage
   Report your own total input + output tokens consumed in this task, so the coordinator can
   aggregate it into `tokens_trail.csv`.
   ```

3. **Collect all parallel results** before proceeding to step 6 synthesis. Record each worker's
   self-reported token usage for the `tokens_trail.csv` aggregation step.

4. Report one line per candidate: `Diagnostics <tag>: <usable|failed>, <n> flags — <flag list or
   "clean">. Visual: <visual flags or "clean">. VPC: <vpc flags or "NOT RUN">. Triggers: <T-ids
   fired, or "none fired">. Recommends: <none | <what to change>>.`

Hand off to the coordinator's own step 6 (synthesis: pick the winner by ΔOFV/diagnostics across all
candidates' reports, or apply `aw-autonomous-execution` §2.2 if none is usable) — this command does
not select a winner itself.
