# Run findings: evaluator-optimizer / dataset4-r2

Recorded, not applied: this session has seen the rung's score. For why the scored axes missed, see
`self-assessment.md`; the items below are architecture, tooling and contract observations.

## A — Architecture

### A1. The usability gate drove the structural search away from a converged model on plausible estimates
**Severity: high. It changed the selected structure.**

- Iteration 1 (`iter1-1cmt-oral-lag-comb`) converged (RetCode 2) with plausible estimates:
  - CL 26.5, V 104.6, Ka 4.8, Tlag 0.21.
  - The only quality flag was "no standard errors" (numerical Hessian failure).
- The Evaluator's first-ranked deficiency was "unusable fit — not adoptable". Every later iteration
  was constrained to find a *usable* model.
- The structure that finally produced SEs (transit absorption) was chosen partly *because* it was
  numerically tractable.
- In this architecture the gate is not a final filter but an input to the critic, so a tooling
  property (SE failure on lag models) becomes a structural argument.

**Suggested change:**
- In `nm-eo-evaluate.md`, tell the Evaluator to separate "SE step failed on plausible estimates"
  from "estimates implausible".
- For the former, the required next probe should be a *numerical* remedy on the same structure
  (alternate SE method, Tlag with IIV, Ka IIV fixed) before any structural revision.

### A2. The wrong-axis guard prescribes only one alternative, so the Evaluator waived it rather than test the right one
**Severity: high. The guard fired correctly, then was waived, and the extra compartment survived.**

- Iteration 2's peripheral IIV collapsed (omega2 V2 0.007, 96% shrinkage). That is exactly the
  `nm-eo-evaluate` hard-precondition / panel §6.2b signature.
- The only probe the guard allows is nonlinear elimination. The Evaluator correctly judged MM
  implausible: the late slope flattens and there is a single dose level.
- So it waived the guard ("justify on other evidence"). The evidence it used was ΔOFV against 1-cmt
  fits whose absorption block was itself misspecified.
- The 1-cmt sibling at the final absorption model (transit n=4) was never fitted; only the n=2
  1-cmt was.

**Suggested change:**
- In `aw-structural-candidate-panel` §6.2b and `nm-eo-evaluate.md`'s precondition, add a second
  mandatory probe when the guard fires: the fewer-compartment parent refitted with every concurrent
  non-disposition change carried over.
- Require the compartment comparison to be made at matched absorption structure.

### A3. A terminal CWRES trend was read as disposition evidence in a fit whose absorption block was broken
**Severity: medium. It is the original misreading the loop then held to.**

- Iteration 1's CWRES vs TIME rise (+0.45 at 7–9 h) came from a fit with omega2 Ka 2.16 and no SEs.
- The Evaluator's criterion text says a terminal positive trend may be a missing additive component.
  It does not say it may be an absorption-model artefact when absorption IIV is extreme.
- Persistence then carried that reading through all three iterations. The Evaluator scored "terminal
  trend resolved" as met by the 2-cmt model.

**Suggested change:** add to `nm-eo-evaluate.md`'s GOF bullet that a terminal CWRES trend in a fit
with omega2(Ka) > 1 or a failed covariance step is ambiguous between disposition and absorption, so
the probe should vary absorption first.

### A4. The loop has no rule for profiling a fixed structural integer, and "lowest usable" truncation was improvised
**Severity: medium. It set the declared `n_transit` and the absorption confidence.**

- −2LL fell monotonically over n = 2, 3, 4, 5, 6, 8 (−576 → −629). n ≥ 5 was unusable (no SEs).
- I profiled n ad hoc under `aw-autonomous-execution` §2.4.
- The Evaluator adopted "largest usable n" as the selection rule. A monotone profile toward large n
  is a recognisable signature that the input is a pure lag. No skill says to read it that way or to
  fit lag + transit.

**Suggested change:**
- In `aw-structural-candidate-panel`, add a note that an unbounded n-profile points to a discrete
  lag, so refit lag + first-order / lag + short transit.
- Make the lag + transit combination available on the RsNLME route (see B2).

### A5. Persistence worked mechanically; the Evaluator's cumulative token reports were consistent
**Severity: low. Observation that the primary path is reliable.**

SendMessage resumes succeeded at iterations 2 and 3. The cumulative `subagent_tokens` were 68,838,
then 81,618, then 103,804, monotone as documented. No fallback was needed.

**Suggested change:** none. Record as a positive data point for the primary persistence mechanism.

## B — Tooling

### B1. `run_rsnlme.ps1` / `fit_candidate.R` have no SE-step fallback, so a numerical-Hessian failure makes a plausible fit "unusable"
**Severity: high. A quiet tooling property became a structural decision (A1).**

Five fits failed only the SE step, all with plausible estimates:
- `iter1`, with Tlag.
- `iter2`, with Tlag and a collapsed omega.
- Transit n = 5, 6 and 8.

The engine log says: "Hessian based standard error ... failed in Cholesky factorization step;
Sandwich std error computation thus also fails." Only the score-based SE for one parameter was
produced. The driver offers no retry with a different `stdErr` method or step size.

**Suggested change:**
- In `fit_candidate.R`, when `Stderr` is all-blank but the estimates pass every other plausibility
  check, re-run the covariance step only. Use `fitmodel` with estimates fixed, `numIterations = 0`,
  and `stdErr = "Hessian"` or a central-difference variant.
- Record a new flag, `se_step_retried`.
- Report `usable: se_only_failure` as distinct from implausible estimates.

### B2. Tlag is refused on every generated-PML transit route, so lag + transit cannot be fitted
**Severity: medium. It blocked the probe the n-profile pointed at (A4).**

Per `aw-rsnlme-execution` §2, "`tlag: true` ... refused on every generated-PML route". The generator
emits no lag. After a monotone n-profile, the natural next candidate (Tlag + a short chain) was
unavailable on this engine.

**Suggested change:** add `dosepoint(Aa, tlag = Tlag)` support to `pml_absorption.R`'s transit
generator, with the same positive bound the built-in path uses.

### B3. The Bash → `cmd /c` → PowerShell launcher invocation fails silently on variable-built paths
**Severity: low. It cost three launch attempts, none counted against the budget.**

`cmd //c "powershell ... -rundir $R"` with a bash variable holding backslashes returned
"The system cannot find the path specified" with exit 1 and no R start. Literal paths and a `.ps1`
wrapper both worked. The session has no PowerShell tool, only Bash.

**Suggested change:** ship a `scripts/run_rsnlme_many.ps1` that takes a list of tags under one
run dir (as `run_confirm.ps1` did ad hoc in this session's scratchpad). Document it in
`aw-rsnlme-execution` §3 for Bash-only harnesses.

### B4. `append_token_row.ps1` needs `-ExecutionPolicy Bypass` on this machine
**Severity: low. One-off friction.**

The first `-Init` call failed with `UnauthorizedAccess` (script not digitally signed). Every workflow
file shows the command without `-ExecutionPolicy Bypass`.

**Suggested change:** add `-ExecutionPolicy Bypass` to the documented command in all four
orchestrators.

### B5. The EDA render needs `RSTUDIO_PANDOC`, which `aw-eda-pmx` §6 does not mention
**Severity: low. The first knit failed; the fix was known from `aw-submission-output` §4.**

`rmarkdown::render` failed with "pandoc version 2.8 or higher is required". The pandoc on PATH, at
`<strawberry-perl>/bin/pandoc`, is too old.

**Suggested change:** copy the `RSTUDIO_PANDOC` snippet into `aw-eda-pmx` §6.

### B6. `rsnlme_to_outputs.R` writes `n_vpc_candidates: 1` when two candidates had VPCs
**Severity: low. The field was corrected by hand.**

VPCs ran on `iter3A` and `iter3D` (both have `vpc_summary.yaml`). The adapter seeded 1, apparently
counting only the selected run. The orchestrator text says to count every candidate that got a VPC.

**Suggested change:** count `vpc_summary.yaml` files under `analysis/`, the same way `fit_count.R`
counts fits.

## C — Scoring and contract

### C1. Transit-vs-lag absorption is scored as a categorical miss with three MISSING parameters, even when the delay is captured
**Severity: medium. It is a scoring-design question for a contract decision.**

- The submission's transit MTT (0.51 h) is a mean delay comparable in role to a lag-plus-absorption
  input. It is reported unmapped, and `theta_ka`, `theta_alag1` and `omega_etalka` are reported
  MISSING.
- That is correct under the current contract.
- Whether a smooth-delay parameterisation of a lagged input should earn partial absorption credit
  (e.g. a derived mean absorption time) is a contract-level question.

**Suggested change:** decide whether CONTRACT §3.1/§4 should add a derived "mean input time"
comparison for absorption-delay models. Otherwise keep the current behaviour and state it explicitly
in the scorer's Caveats.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture (Evaluator criteria) | high | Separate "SE step failed on plausible estimates" from "unusable"; demand a numerical remedy before a structural revision |
| A2 | Architecture (§6.2b guard) | high | When the added compartment's IIV collapses, also refit the parent with the concurrent absorption change carried over |
| A3 | Architecture (Evaluator GOF reading) | medium | Terminal CWRES trend + omega2 Ka > 1 or a failed covariance step: vary absorption first |
| A4 | Architecture (panel) | medium | Monotone n-profile toward large n → fit lag + first-order / lag + transit |
| A5 | Architecture (persistence) | low | None. SendMessage persistence reliable; cumulative tokens as documented |
| B1 | Tooling (`fit_candidate.R`) | high | Covariance-only retry with an alternate SE method; flag `se_only_failure` |
| B2 | Tooling (`pml_absorption.R`) | medium | Allow Tlag on generated transit routes |
| B3 | Tooling (launcher invocation) | low | Batch-launch `.ps1` for Bash-only harnesses |
| B4 | Tooling (token helper docs) | low | Add `-ExecutionPolicy Bypass` to the documented command |
| B5 | Tooling (`aw-eda-pmx` §6) | low | Document `RSTUDIO_PANDOC` for the EDA knit |
| B6 | Tooling (`rsnlme_to_outputs.R`) | low | Count `n_vpc_candidates` from `vpc_summary.yaml` files |
| C1 | Contract | medium | Decide on partial credit or explicit caveats for transit-vs-lag absorption |
