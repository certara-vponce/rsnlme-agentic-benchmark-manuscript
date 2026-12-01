# Run findings: orchestrator-workers / dataset3-r1

Recorded, not applied: this session has seen the dataset3 score.

## A — Architecture

### A1. A reviewer-named single-fit probe (n_transit) was left unfitted with half the budget left
**Severity: high — traces directly to the theta_mtt / omega_etalmtt FAILs.**
The step-4a review listed "n_transit fixed at 3" as item 1 and said a single fit could test it.
The coordinator (step-6 synthesis) tested only the transit-vs-first-order half (candidate J) and
finalized at 16/30 fits. `aw-autonomous-execution` §2.4's "fit it anyway if ≥ 25% budget remains"
applies to probes *declined on expected value*. A probe that is silently half-tested is not caught
by it, and nothing reviews the coordinator's disposition of the review items. This is the one
unchallenged stage in the architecture.
**Suggested change:** make step 4a's output a checklist that the coordinator must close item by
item in `synthesis.md` (fitted → candidate tag / untestable → reason). Any "single fit can test it"
item left open while budget remains is a hard stop before step 7.

### A2. The coordinator ran the finalist 1000-replicate VPCs and QPC itself
**Severity: low — no result changed, but it departs from the decomposition.**
The 200-replicate finalist VPCs came from diagnostics workers. The 1000-replicate VPCs for G and I
were launched and QPC'd by the coordinator, because the comparison had to be at equal replicate
counts (B4). Recorded in `run_meta.yaml:notes`.
**Suggested change:** step 2c should state that finalists are compared at 1000 replicates when the
200-replicate QPC gap is ≤ 0.02, and give the diagnostics worker a "VPC-only" dispatch shape.

### A3. Fitter workers backgrounded their launcher polls despite the dispatch instructions
**Severity: medium — workers returned while their fits were still running; harness token figures
arrived in several notifications and needed reconciliation.**
Several fitters polled with `run_in_background`, so the coordinator received interim results and
interim token counts (F was first recorded as 76,810 and corrected to 82,751). The final worker (K)
had to be stopped while its fit was still in the SE step, and its tokens are unrecorded
(`tokens_scope: partial`).
**Suggested change:** the fitter dispatch should give a polling loop with an explicit wall-clock
cap and an "SE step exceeded N minutes → report the converged estimates and stop" exit.

### A4. A mid-run `/session-handoff` makes a live run look abandoned
**Severity: medium — nearly caused an expensive rerun.**
The user ran `/session-handoff` while K was fitting. The command committed, cleared the blinding
marker, and its log described the run as "in progress / continuation vs restart to be ruled". The
run was in fact resumable in the same session (marker rewritten, `verify_guard.py` re-passed). No
skill documents continuing an unfinished blinded run, and the handoff commit changed `git_commit`
(a7f43c6 vs 620ddab) mid-run.
**Suggested change:** document a continuation path in `session-resume`/`session-handoff`: same
run-dir, new marker, verify guard, resume at the first incomplete step. Have the handoff warn when a
marker names a run with no `score_report.md`.

## B — Tooling

### B1. The RsNLME spec cannot express time-varying (induced) clearance or dose-dependent bioavailability
**Severity: high — the dataset3 data-generating mechanisms are inexpressible here.**
EDA flagged falling troughs (T1/T8) and every fit showed the signature (Day-1 troughs
under-predicted 8–14×, steady-state troughs over-predicted ~2×). The score report's MISSING list
(emax, ec50, kenz, femax, fed50) confirms both mechanisms. The best time-invariant surrogate (linear
+ low-Km MM) then won the elimination comparison against pure MM. The engine itself can express both
(PML `deriv` for an enzyme pool, covariate-free dose-dependent F).
**Suggested change:** a dev decision on whether `fit_candidate.R`/`pml_absorption.R` should gain an
`induction:` (enzyme turnover) and `bioavailability: dose-dependent` option, or whether dataset3 is
declared out of scope.

### B2. The VPC prepared .rds carries duplicated DOSE.x / DOSE.y columns
**Severity: medium — fails quietly for the obvious stratification.**
`vpc_render.R --strat DOSE` fails on the RsNLME-prepared `.rds`; workers had to use `DOSE.y`. The
cause is a merge in `vpc_candidate.R` that leaves both columns.
**Suggested change:** coalesce to one `DOSE` column in `vpc_candidate.R` before saving the `.rds`.

### B3. `nm_diagnostic_plots.R` exits 1 under PowerShell even when every PNG is written
**Severity: low — misreads as a failure.**
An S3-method-overwrite message on R stderr makes PowerShell surface a NativeCommandError and a
non-zero exit.
**Suggested change:** wrap the offending library load in `suppressPackageStartupMessages()`.

### B4. QPC moves strongly with replicate count, so finalists at 200 and the winner at 1000 are not comparable
**Severity: medium — can flip a tie-break.**
For the same model G, QPC was 0.388 at 200 replicates and 0.296 at 1000. That shift is far larger
than the 0.02 tie margin, which was calibrated across seeds at a fixed replicate count.
**Suggested change:** `aw-structural-candidate-panel` §1c should require every finalist compared on
QPC to use the same replicate count, and state the replicate count next to every QPC number.

### B5. `append_token_row.ps1` fails under the default execution policy
**Severity: low.** It needs `-ExecutionPolicy Bypass`, which the orchestrator's helper snippet
omits.
**Suggested change:** add the flag to the snippet in the orchestrator command.

### B6. A degenerate ODE fit can sit in the sandwich SE step for hours after converging
**Severity: medium — burns wall-clock and blocks fit counting.**
K converged at iteration 30 (V2 → 0.028 L) around 03:00 and was still computing standard errors
past 05:25, with four MPI workers at ~100% CPU. The launcher has no SE-step timeout and no way to
emit the converged estimates without SEs.
**Suggested change:** `run_rsnlme.ps1` option `-seTimeoutMin`, and on timeout write `fit_summary.yaml`
with `usable: no`, `quality_flags: [se_timeout]` and the converged estimates.

### B7. `fit_count.R` does not count a fit that converged but has no `fit_summary.yaml`
**Severity: low — undercounts `n_rsnlme_runs`.**
It reported 15; K had a finite −2LL at its optimum. Corrected to 16 by hand, with a note.
**Suggested change:** count runs whose `progress.xml`/`launcher_stdout.txt` show a finite −2LL
iteration line, flagged as `estimating`.

### B8. `rsnlme_to_outputs.R` seeds `n_vpc_candidates: 1` regardless of history
**Severity: low.** It reads only the winner's `vpc_summary.yaml`. Set to 3 by hand.
**Suggested change:** count `analysis/*/vpc*/vpc_summary*.yaml` files.

## C — Scoring and contract

### C1. Truth estimates a non-integer transit stage count; RsNLME can only fix integer n
**Severity: medium — contract-level question.**
The score report maps theta_nn (23.8) and an IIV on it. RsNLME refuses an estimated or fractional
`n_transit`, so an RsNLME submission recovers MTT only if it happens to fix n near the truth value,
and IIV on n is always MISSING. Even with n bracketed (A1), MTT recovery depends on the chosen
integer.
**Suggested change:** decide whether MTT should be scored against a stage-count-adjusted target
when n differs.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | coordinator synthesis / step 4a | high | Close every review item explicitly; open fittable items block step 7 |
| B1 | RsNLME spec | high | Decide on induction + dose-dependent F support, or scope dataset3 out |
| A3 | fitter dispatch | medium | Bounded foreground polling, with an SE-step exit |
| A4 | session-resume/handoff | medium | Document mid-run continuation; warn on handoff of an unscored marked run |
| B2 | vpc_candidate.R | medium | Coalesce DOSE.x/DOSE.y |
| B4 | panel skill §1c | medium | Compare finalists' QPC at equal replicate counts |
| B6 | run_rsnlme.ps1 | medium | SE-step timeout that emits converged estimates |
| C1 | scorer / truth mapping | medium | Rule on scoring MTT / theta_nn when n cannot be estimated |
| A2 | orchestrator step 2c | low | VPC-only diagnostics dispatch at 1000 replicates |
| B3 | nm_diagnostic_plots.R | low | Suppress the startup message that sets exit 1 |
| B5 | orchestrator token snippet | low | Add -ExecutionPolicy Bypass |
| B7 | fit_count.R | low | Count converged-but-SE-pending fits |
| B8 | rsnlme_to_outputs.R | low | Count n_vpc_candidates from analysis/ |
