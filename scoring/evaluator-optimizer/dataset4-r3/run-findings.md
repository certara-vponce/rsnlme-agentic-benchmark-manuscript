# Run findings: evaluator-optimizer / dataset4-r3

Recorded, not applied. This session has seen the rung's score.

## A — Architecture

### A1. The Evaluator turned an engine-wide standard-error failure into a structural REVISE of the correct model
**Severity: high — it removed the correct absorption mechanism.**

**What happened.**
- Iteration 1 (first-order + Tlag) was REVISEd. The top-ranked deficiency was "no standard errors", attributed to
  Ka/Tlag non-separability and a non-smooth Tlag likelihood.
- The same signature then appeared on 7 of 11 fits across three structures: the smooth transit model, and every
  perturbed start. The signature is `Score based std error successful` followed by `Hessian based standard error
  computation failed in Cholesky factorization step … infohess = 9/3/4/2`.
- The Evaluator revised its diagnosis at iteration 2 ("numerical conditioning, not non-identifiability"), but by
  then the structural decision had already been made.

**Gap in the payload.** Nothing in the iteration-1 payload told the Evaluator to distinguish a technical SE
failure from an identifiability failure.

**Suggested change.** In `nm-eo-evaluate` (and the orchestrator's diagnostics step), when Stderr is blank,
include the engine-log SE lines in the payload. If the score SEs exist and only the Hessian Cholesky failed, the
orchestrator should first run one technical re-fit (perturbed start, or `std_err: Fisher-Score`) before the
Evaluator may use "no SEs" as a structural deficiency.

### A2. The rejected iteration got no perturbed-start confirmation, so a 38-point non-nested ΔOFV was compared against a possibly local optimum
**Severity: medium — the comparison that rejected the true structure was unconfirmed.**

**What happened.**
- §5a re-fits ran on iterations 2 and 3 only. Iteration 1, with a non-smooth Tlag likelihood, was compared once
  at -516.02.
- The Evaluator's pre-committed fallback (IIV on Tlag, Ka IIV reduced) was never fitted, because transit passed
  its adoption screen.

**Suggested change.** In the orchestrator step 3.4, a REVISEd iteration whose structure the next iteration
replaces on a non-nested comparison should get its §5a confirmation before the comparison is read. Separately,
"fallback if probe fails" should not be the only path that fits the alternative refinement of the current
structure.

### A3. The compartment axis was tested on only one absorption base
**Severity: medium — two axes changed across iterations and their interaction was never separated.**

**What happened.**
- Iteration 3 tested 2-cmt on the transit base only.
- The late CWRES drift that motivated it was already present on the iteration-1 fit, which carried the true
  structure.

**Suggested change.** In the iteration-3 adoption rule (or the orchestrator, budget permitting — 19/30 runs
were unused), a compartment addition that resolves a residual trend should also be fitted on the earlier
absorption base before it is declared. This costs one closed-form fit.

### A4. The orchestrator applied §2.6 to an at-dose observation and changed the accepted residual class after ACCEPT
**Severity: high — it directly produced the residual-class FAIL.**

**What happened.**
- The EDA labelled ID 33's TIME=0 observation a "localised record defect". I then made the defect-excluded
  re-fit the primary submission.
- The accepted combined-error model's additive SD hit its bound on the excluded set, so I submitted proportional
  error. That overrode the Evaluator's ACCEPTed combined model.

**What the rules do and don't cover.**
- `aw-autonomous-execution` §2.6 requires the exclusion fit to use "the accepted structure", but it does not
  say whether a component that collapses on the reduced set may be dropped.
- `aw-eda-pmx` §1c frames an at-dose observation as a fitting hazard, with combined error as the remedy. It does
  not frame it as a defect.

**Suggested change.**
- §2.6: the sensitivity re-fit keeps the accepted model verbatim; a boundary collapse is reported, not adopted.
- `aw-eda-pmx`: an at-dose observation is a "localised defect" only with independent evidence of a timing
  error.

### A5. EDA trigger T2 ("Ka IIV > ~100% CV → lag/transit") was written by me and acted on by the Evaluator, against the EDA skill's own warning
**Severity: medium — it pushed the loop off a correct structure.**

**What happened.** `aw-eda-pmx` §1c-ii says a large OMEGA(KA) does not by itself indicate misspecification, but
the conditional-trigger section has no guard against writing such a trigger. The Evaluator cited T2 as firing
on a model that already contained a lag.

**Suggested change.** In `aw-eda-pmx` §5.1's "Conditional triggers" guidance, a trigger may not use an IIV
magnitude alone as its condition.

## B — Tooling

### B1. RsNLME sandwich SEs fail quietly from a non-positive-definite finite-difference Hessian, and the gate message hides the cause
**Severity: high — the generic flag reads as non-identifiability.**

**What happened.**
- The plausibility gate printed only `no standard errors: Stderr is empty for every parameter` on fits whose
  score-based SEs were complete and small (θ RSE 2.5–12.5%).
- The cause (`infohess from dpotrf = k`) is visible only in `nlme7engine.log`.
- 7 of 11 fits were affected. The failing minor moved between runs.

**Suggested change.** In `fit_candidate.R`, parse the engine log and write `se_failure: hessian_cholesky
(minor k); score_se: ok` into `fit_summary.yaml` and the gate message. Optionally retry the SE step once with
`Fisher-Score` and record it as a deviation.

### B2. Perturbed-start fits report a lower -2LL that cannot be reproduced from their own estimates
**Severity: medium — read literally, §5a would rank on an artefact.**

**What happened.** Twice:
- iter3: -590.775 vs -587.990.
- prop-excl: -594.894 vs -592.517.

Each time the perturbed start reported a -2LL 2.4–2.8 lower, with no SEs. A warm re-fit started at those exact
estimates returned the original value with SEs.

**Suggested change.** `aw-structural-candidate-panel` §5a (RsNLME note) and `aw-rsnlme-execution` §4: when a
perturbed start is lower but has no SEs, warm-start re-evaluate it before treating it as a better optimum. The
FOCE-ELS objective carries inner-ETA state.

### B3. The `.ps1` helpers as documented fail in this environment
**Severity: low — about 2 minutes lost.**

**What happened.**
- The session had no PowerShell tool.
- `powershell -NoProfile -File .claude/scripts/append_token_row.ps1` failed with "running scripts is disabled".
  Every launcher call needed `-ExecutionPolicy Bypass`.

**Suggested change.** Add `-ExecutionPolicy Bypass` to the documented invocations in the orchestrators and
skills.

### B4. The EDA render picks up the bundled pandoc 2.5 before RStudio's
**Severity: low — one failed render.**

**What happened.** `rmarkdown::render` failed with "pandoc version 2.8 or higher is required" because
`find_pandoc()` resolved `<strawberry-perl>/bin`. `aw-submission-output` §4 documents
`RSTUDIO_PANDOC` for the fit report, but `aw-eda-pmx` §6 does not.

**Suggested change.** Add the same `RSTUDIO_PANDOC` line to `aw-eda-pmx` §6.

## C — Scoring and contract

### C1. A Savic transit submission can never map to Ka/lag truth, so an absorption-class miss becomes three MISSING parameters
**Severity: low — this is by design; flagged for awareness.**

**What happened.** `theta_ka`, `theta_alag1` and `omega_etalka` were reported MISSING rather than compared. This
is correct under the rule that different quantities are not aliased.

**Question for a contract-level decision.** Should the leaderboard distinguish "MISSING because of a structural
miss" from "MISSING because of a labelling failure"?

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Evaluator / orchestrator diagnostics | high | Surface the engine SE log; require a technical SE retry before "no SEs" may drive a structural REVISE |
| A4 | §2.6 application | high | Exclusion re-fit keeps the accepted model verbatim; at-dose observation ≠ defect without timing evidence |
| B1 | fit_candidate.R gate | high | Report the Hessian-Cholesky vs score-SE status in fit_summary and the gate message; optional Fisher-score retry |
| A2 | Loop / §5a | medium | Confirm a REVISEd iteration's optimum before a non-nested comparison retires it |
| A3 | Loop design | medium | Test a compartment addition on the earlier absorption base too |
| A5 | aw-eda-pmx triggers | medium | Disallow IIV-magnitude-only conditional triggers |
| B2 | §5a on RsNLME | medium | Warm-start re-evaluate a lower-but-SE-less perturbed optimum |
| B3 | Docs | low | Add `-ExecutionPolicy Bypass` to the `.ps1` invocations |
| B4 | aw-eda-pmx §6 | low | Document `RSTUDIO_PANDOC` for the EDA render |
| C1 | Scorer | low | Consider distinguishing structural MISSING from labelling MISSING |
