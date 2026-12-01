# Run findings: evaluator-optimizer / dataset4-r7

Recorded only, not applied: this session has seen the rung's score. Cross-reference: `self-assessment.md`.

## A — Architecture

### A1. The Evaluator treats "usable: no" from missing SEs as a structural rejection, so one engine artefact can steer the whole loop
**Severity: high — it redirected iteration 1 away from the structure that scored correct.**

Iteration 1 (1-cmt first-order + Tlag) converged with finite, plausible estimates. It was gated `usable: no` only because the sandwich step returned a non-pos-def numerical Hessian.

The Evaluator ranked this as deficiency #1 ("alone rules out ACCEPT") and attributed it to Ka/Tlag non-identifiability. The same failure later hit 5 of 8 fits, including no-lag transit models, and one of three restarts of an identical model recovered SEs (iter3 start b).

The architecture has no rule distinguishing "numerical SE failure" from "unidentifiable structure", so a fresh Generator plus a persistent critic both inherited the misreading.

**Suggested change:** in `nm-eo-evaluate.md`, when a fit fails only on missing SEs, have the critique require a perturbed-start refit of the *same* structure before it may demand a different mechanism. Alternatively, have the orchestrator run that refit before invoking the Evaluator.

### A2. The 1-cmt vs 2-cmt question was tested under one absorption model only
**Severity: high — the extra compartment may be absorbing misfit from the absorption choice (self-assessment n_cmt).**

The terminal-CWRES trigger was first seen on the lag model, then re-read and acted on under transit absorption. The sidecar compartment was never fitted with the first-order + lag input. The Evaluator explicitly noted the peripheral "may be partly picking up absorption-shape curvature" but accepted anyway, because its pre-committed rule had no clause for it.

**Suggested change:** when an iteration changes absorption *and* a later iteration adds a compartment, require the compartment comparison under both absorption models, or at minimum make it a named untested axis that caps n_cmt confidence at low.

### A3. The Evaluator's pre-committed adoption rule had no guard on "SEs come from a non-optimal start"
**Severity: medium — the accepted fit sits 4.86 -2LL above an optimum reached by two other starts.**

Rule (4) allowed "within ~5" of the sidecar. Start b was accepted at -611.36 while starts a/c reached -616.22 at near-identical estimates. The SEs therefore describe a point that is not the optimum. This is disclosed in notes, but the rule made it adoptable by construction.

**Suggested change:** when restarts disagree on -2LL at matching estimates, record it as a numerical-precision caveat on every reported SE, or try an alternative SE method at the true optimum (e.g. Hessian-based instead of Sandwich) before adopting the near-optimum.

### A4. One iteration silently held several fits, so "≤3 iterations" understates the search
**Severity: low — accounting clarity.**

Iteration 2 held 3 fits (n=3, n=6, 2-cmt sidecar) and iteration 3 held 4. That was legitimate under the Evaluator's instructions and within budget. But `iterations.csv` needs multiple rows per iteration, and the leaderboard's iteration count doesn't reflect it.

**Suggested change:** define in the workflow file that an iteration may contain multiple fits and that `iterations.csv` has one row per fit with an `iter` key.

## B — Tooling

### B1. The RsNLME sandwich step fails with "non.pos.def. numerical Hessian" on most fits of a small, well-behaved dataset
**Severity: high — the plausibility gate converts it into an automatic disqualification (`fit_candidate.R`, `aw-rsnlme-execution` §4b).**

Failures: iter1 (lag), iter2 transit3, iter2 2-cmt sidecar, iter3 starts a and c. Engine message in `err1.txt`: "Attempting LAGL standard error computation … standard error computation failed - non.pos. def. numerical Hessian of -2LL function".

Successes: transit6-1cmt (RetCode 3), start b (RetCode 1), transit9 (RetCode 3). There is no pattern by RetCode or structure. The optimum (-616.22) consistently fails, while a point 4.9 units away succeeds.

**Suggested change:**
- Investigate whether `stdErr = "Hessian"`, a different `numIterations`/tolerance, or a different finite-difference step recovers SEs at the optimum.
- Expose an SE-method fallback in the spec (e.g. `engine.std_err_fallback: Hessian`).
- Have the gate report "SE step failed (numerical)" as a distinct flag from implausible estimates, so architectures can apply A1.

### B2. `run_rsnlme.ps1 -Mode vpc` writes into the candidate's `vpc/` and overwrites the previous VPC of the same candidate
**Severity: low — worked around by copying the 200-replicate outputs into `analysis/eo/iter<N>/vpc/` before the 1000-replicate run.**

The RsNLME launcher has no `-out`, so the 200-replicate finalist VPC and the 1000-replicate promoted VPC collide in the same folder.

**Suggested change:** add an `-out` parameter to `-Mode vpc`, or suffix the output folder with the replicate count.

### B3. `rsnlme_to_outputs.R` writes `n_vpc_candidates: 1` regardless of how many finalists got a VPC
**Severity: low — corrected by hand to 2.**

The helper appears to count only the promoted run's VPC. Two finalists had 200-replicate VPCs, in different run directories.

**Suggested change:** count `vpc_summary.yaml` files across `analysis/` (as `fit_count.R` does for fits), or document that the field is manual.

### B4. The first knit of the EDA Rmd printed a spurious quarto/pandoc "Unknown command TMPDIR=…" error to stderr
**Severity: low — the output was complete; it only alarms a reader.**

`rmarkdown::render()` from `Rscript --no-init-file` printed `ERROR: Unknown command "TMPDIR=..."` (quarto CLI) but rendered successfully.

**Suggested change:** note it in `aw-eda-pmx` §6 / `aw-run-r-locally` as harmless, or set `RSTUDIO_PANDOC` as the fit-report render does.

## C — Scoring and contract

### C1. Transit MTT and IIV-MTT are reported as "could not be mapped" rather than as an absorption-family mismatch
**Severity: low — a reporting clarity question for a contract decision.**

The score report lists MTT as unmapped and Ka/ALAG1 as MISSING, independently. A reader cannot tell at a glance that the submission parameterised absorption differently (transit vs first-order + lag) instead of omitting parameters.

**Question for contract:** should the scorer group absorption-family parameters and report "absorption parameterisation differs from truth" once?

## Triage
| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture (Evaluator critique) | high | Require a same-structure refit before rejecting a fit that fails only on missing SEs |
| A2 | Architecture (loop) | high | Repeat the compartment test under each absorption model tried, or cap n_cmt confidence |
| B1 | Tooling (RsNLME SE step / gate) | high | Investigate SE-method fallback; flag numerical SE failure separately from implausible estimates |
| A3 | Architecture (adoption rule) | medium | Guard against adopting SEs from a non-optimal restart |
| A4 | Architecture (accounting) | low | Define multi-fit iterations and the per-fit `iterations.csv` schema |
| B2 | Tooling (VPC launcher) | low | Add `-out` to `run_rsnlme.ps1 -Mode vpc` |
| B3 | Tooling (output helper) | low | Count finalist VPCs for `n_vpc_candidates` |
| B4 | Tooling (render) | low | Document or silence the spurious quarto stderr line |
| C1 | Scoring | low | Consider grouping absorption-family mismatches in the score report |
