# Run findings: single-react / dataset4-r1

Recorded only; none of these were applied in-session. The scored-miss analysis is in `self-assessment.md`.

## A — Architecture

### A1. The panel settles the error model on the base and never re-tests it after the structure moves
**Severity: high, because it contributed to a residual FAIL and plausibly to the absorption miss.**

Build/fit loop: combined error was tested once, on `base-1cmt-oral-comb` (#2). The additive SD went
to 0.001 and the fit had no SEs, so the run froze proportional error for all 24 later fits,
including the lag-time candidates. Nothing in the single-react flow or
`aw-structural-candidate-panel` §6 requires the residual axis to be re-checked on the final
structure. §1 says "settle the structural model before refining the residual-error model", but
single-react's step 3 starts with an error choice, and nothing forces a return to it.

**Suggested change:** add a step to §6, before finalizing: "re-fit the winner with combined error
(1 fit) unless a combined variant of that exact structure is already in the table."

### A2. Lag-time candidates are fitted with an error model that guarantees zero-prediction records
**Severity: high, because the lag model was rejected without ever having a fair test.**

`1cmt-oral-tlag-prop` and its perturbed re-fit both converged at Tlag ≈ 0.21 h. Both came back
`usable: no` with an empty Stderr. Observations before Tlag have IPRED = 0, and under pure
proportional error that is the same degenerate-variance case §1 describes for TIME-0 records. The
skill presents that remedy (a fixed additive floor) only for TIME-0/dose-time records. It does not
extend it to the pre-lag window a lag model creates, and `aw-rsnlme-execution` §2's tlag notes don't
mention it either.

**Suggested change:** in the panel skill §1 and `aw-rsnlme-execution` §2, state that any `tlag: true`
candidate must use combined error (or a fixed additive floor shared across the panel). An
SE-gate failure on a lag model with proportional error should be read as an error-model artifact,
not as evidence against the lag.

### A3. A confidence of "high" was possible on an axis whose decisive alternative was unusable
**Severity: medium, because it produced a confident miss; the rule exists but is easy to apply to the wrong pair.**

Absorption was rated `high` because transit beat first-order cleanly. The real competitor, lag time,
never produced a usable fit. `aw-submission-output` §2's rule ("may not be rated high if the losing
alternative's own fit was degenerate") applies, but I read it against the wrong comparison.

**Suggested change:** reword the rule to cover any alternative on that axis that was fitted but
unusable, not only the one used for ranking.

## B — Tooling

### B1. The fit counter counts zero-iteration evaluations as estimation runs
**Severity: medium, because it inflates a contract field (`n_rsnlme_runs`) silently.**

`rsnlme_to_outputs.R` → `fit_count.R` counted `eval0-2cmt-transit8-{DVERK,MatrixExponent}`
(`num_iterations: 0`, `return_code: 0`) and reported `n_rsnlme_runs=28`. The definition exempts
`MAXEVAL=0`-equivalent evaluations, so the true count was 26, which I corrected by hand in
`run_meta.yaml` (with an `n_rsnlme_runs_note`).

**Suggested change:** in `fit_count.R`, skip runs whose spec has `engine.num_iterations: 0` (or
whose `fit_summary.yaml` has `return_code: 0` with zero iterations).

### B2. The engine's -2LL is reproducible only to about ±10 on an ODE transit model
**Severity: high, because ΔOFV decisions at the χ² 1-df threshold become unreliable.**

- `2cmt-transit8-prop-blockClV` (−636.81) and its perturbed re-fit (−645.52) differ by 8.7 at
  estimates within 3% of each other.
- `2cmt-transit8-prop` (−622.69) evaluated at its own final estimates with `num_iterations: 0` gave
  −611.94, a 10.7-point gap. Both solvers (DVERK, MatrixExponent) agree at −611.94, so this is not a
  solver defect. It is a final-iteration / 0-iteration -2LL inconsistency, likely in inner (eta)
  optimization on the transit chain.

Left alone, a 3.84-point LRT on such models is noise.

**Suggested change:** have `fit_candidate.R` (or a post-step) re-evaluate the final estimates at
`num_iterations: 0` and report both values in `fit_summary.yaml`. Flag `neg2ll_reproducibility` when
they differ by more than 1.

### B3. The SE gate fails nearly every ODE transit / 2-cmt candidate on a Hessian Cholesky failure
**Severity: medium, because 10 of 26 fits were `usable: no` and the ranking had to skip candidates
with better -2LL.**

`nlme7engine.log`: "Hessian based standard error computation failed in Cholesky factorization step
… Sandwich std error computation thus also fails". The pattern is often non-reproducible: the same
model was usable from one start and not from another (transit3 #5 vs #7, transit8 #12 vs #15). The
gate is doing its job, but the run spends budget re-fitting just to obtain SEs.

**Suggested change:** investigate whether the engine's score-based SE (the log says "Score based std
error successful") can be surfaced as a fallback precision source, or tighten ODE tolerances for the
Hessian step.

### B4. The EDA report cannot knit from an analysis directory under renv or without RStudio's pandoc
**Severity: low, a one-off cost already absorbed (3 failed knits).**

The project-root renv library lacks `rmarkdown` ("One or more packages recorded in the lockfile are
not installed"), and the system library lacks `here`. pandoc was found only at
`C:\Program Files\RStudio\resources\app\bin\quarto\bin\tools`. The house-style scaffold instructs
`here::here()`.

**Suggested change:** either install `here` in the system library, or have the eda-pmx §5.2 note say
to use relative `../../../../lib` paths with `--no-init-file` (as the fit-report template already
does). Also add the RSTUDIO_PANDOC step to the EDA instructions.

### B5. PowerShell scripts in the scratchpad need `-ExecutionPolicy Bypass`
**Severity: low, friction only.**

`powershell -File <scratchpad>.ps1` was refused ("running scripts is disabled on this system"). The
project scripts run because they are invoked the same way with Bypass.

**Suggested change:** add a note in `aw-run-r-locally`.

## C — Scoring and contract

### C1. Scoring a transit-parameterised submission against a lag + Ka truth
**Severity: low, a design question, not a defect.**

A transit chain and a lag + first-order input are alternative descriptions of a delayed onset. The
scorer reports Ka, ALAG1 and IIV-Ka as MISSING and MTT as unmapped, which is correct under
"declared, never inferred". This is a question for a contract-level decision: whether
`absorption: transit` vs `first_order + tlag` should be a distinct structural field (`tlag`), since
truth's lag is currently invisible in `structure.yaml` (no `tlag` key in the §3.1 schema).

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Panel / single-react step 4–6 | high | Require a combined-error re-fit of the final structure |
| A2 | Panel §1, rsnlme §2 | high | Lag candidates must use combined error / an additive floor |
| B2 | fit_candidate.R | high | Report a 0-iteration re-evaluation of -2LL and flag irreproducibility |
| A3 | aw-submission-output §2 | medium | "High" barred when any fitted alternative on the axis was unusable |
| B1 | fit_count.R | medium | Exclude `num_iterations: 0` runs from `n_rsnlme_runs` |
| B3 | RsNLME SE step | medium | Fallback precision source when Hessian Cholesky fails |
| B4 | eda-pmx §5.2 / renv | low | Relative lib paths + RSTUDIO_PANDOC in the EDA recipe |
| B5 | aw-run-r-locally | low | Document `-ExecutionPolicy Bypass` for ad hoc .ps1 |
| C1 | CONTRACT §3.1 | low | Decide whether `tlag` belongs in the structural schema |
