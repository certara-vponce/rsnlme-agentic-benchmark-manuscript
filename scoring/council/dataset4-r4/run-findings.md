# Run findings: council / dataset4-r4

Recorded, not applied. This session has seen the rung's score.

## A — Architecture

### A1. Autonomy-rule panel extensions have no defined entry point into the council's stage-2 / Chairman protocol
**Severity: high — the extension evidence decided the outcome through a path the protocol does not describe.**

The binding rules forced 12 extension fits after the two finalists were fitted: aw-autonomous-execution §2.4, panel §6.2b/§6.2e, and EDA triggers T3/T5. The council protocol votes only on 2 finalists and gives the Chairman a contested-elimination path for "a stage-1-eliminated candidate or an unfitted alternative". Neither covers *already-fitted, non-finalist* models. The orchestrator improvised:
- pasted the extensions as "context only" evidence into the stage-2 and Chairman prompts;
- let the Chairman contest with an already-fitted model brought forward as a third dossier.

All 5 stage-2 voters then voted for A while writing that the extensions beat both finalists, and the Chairman overrode the 5/5 vote. The truth-structured finalist A lost (see self-assessment).

**Suggested change:** decide at contract level how §2.4/§6.2 extensions interact with council finalists. One option: run the extensions *before* stage-2 and let them replace or augment a finalist's dossier. Another: forbid extension models from entering the binding round unless their objective has been re-evaluated from their final estimates (see B1).

### A2. Stage-1 risk-section promotion is capped at one, so ties are broken by the orchestrator
**Severity: medium — the orchestrator's tie-break shaped which axis got a candidate.**

Two alternatives were named in 5/5 risk sections: a 2nd compartment and a transit delay. The rule allows one promotion. The orchestrator picked the compartment axis, and the transit axis re-entered only through extensions.

**Suggested change:** state a deterministic tie-break for promotion (e.g. the earliest-listed axis in panel §1, or allow one promotion per scored axis).

### A3. A finalist's targeted modifications changed its declared residual class with no record in the vote
**Severity: low — the dossier said so, but candidates.csv and stage-2 diagnostics show the as-proposed structure.**

A was proposed with combined error and fitted as proportional after the additive SD collapsed. The `candidates.csv` schema has no column for "as fitted".

**Suggested change:** add an `as_fitted_structure` column to `output/council/candidates.csv`.

## B — Tooling

### B1. RsNLME −2LL on high-order transit chains is start-dependent and not reproducible at fixed parameters
**Severity: high — a numerically artifactual optimum drove the binding verdict.**

At n=15, three starts gave −575.95, **−632.31** and −577.37, with near-identical THETAs (they differ mainly in residual SD, 0.177 vs 0.200). Re-estimating from the −632.31 run's own final estimates gave −575.07 at iteration 1 and converged to −575.96 (`B-2cmt-transit15-prop/ConvergenceData.csv`). n=10 (−611.8 / −620.5) and n=6 (−603.3 / −610.2) showed the same start dependence; their re-evaluation was not checked.

Panel §5a's "rank on the better optimum" rule then *selects the artifact*. A lower −2LL that cannot be reproduced at the same parameters is not a better optimum.

**Suggested change:** add a reproducibility check to panel §5a and to `fit_candidate.R`. Before ranking on a perturbed start's lower optimum, re-evaluate the objective at its final estimates (an RsNLME iteration-0 / `numIterations = 0` evaluation) and require agreement within ~1 point. Flag `objective_nonreproducible` in `fit_summary.yaml` otherwise. Investigate the cause, likely inner ETA-mode multiplicity with stiff high-n chains.

### B2. Plausibility gate marks RetCode-3-only fits `usable: no`, which blocks VPC and output even after confirmation
**Severity: medium — forces `-AllowUnusableFit` on VPCs and would mark a confirmed fit as FAILED in run_meta.**

A-fisher (confirmed from a perturbed start, Δ0.34) and L-pert still reported `usable: no`, and `run_rsnlme.ps1 -Mode vpc` refused them. `rsnlme_to_outputs.R` would have required `--allow-unusable-fit` and written `minimization_problems: TRUE` for a fit whose only flag was confirmed. `needs_perturbed_confirmation: yes` exists, but nothing consumes a completed confirmation.

**Suggested change:** add a `--confirmed-by <run-dir>` path, or a `confirmation:` field the gate reads, so a confirmed RetCode-3 fit becomes usable.

### B3. Sandwich SEs fail at every lag-time optimum; no guidance on the Fisher-score fallback
**Severity: medium — the lag model looked worse-identified than it was, which fed the confidence call.**

Both lag fits (A-prop, A-prop-pert) failed with `non.pos. def. numerical Hessian` (err1.txt). Fisher-score on the same model gave every THETA RSE ≤ 27%. aw-engine-selection §4 fixes Sandwich as the unified setting and is silent on what to do when it fails at a non-smooth optimum.

**Suggested change:** document the Fisher-score fallback for lag models in aw-rsnlme-execution §4. Record the SE method in `run_meta.yaml` for later comparison.

### B4. Blinding guard blocks the session from deleting a stray file it created outside its run directory
**Severity: low — a stray `submissions/council/round2_placeholder_DO_NOT_CREATE.md` (content "x") is left untracked.**

A Write-tool path typo created the file. The guard correctly refused `Remove-Item` because the path names `submissions/council/` outside the run directory. The Write tool was not blocked from creating it, so creation and deletion are guarded asymmetrically.

**Suggested change:** a maintainer should delete the file. Consider guarding Write/Edit to non-own `submissions/` paths too.

### B5. `nm_to_nlme_data.R` translated output uses a different column set and quoting than the source
**Severity: low — friction only.**

The translated CSV drops `C` and quotes the header. A record-exclusion filter had to be written in R against the translated file (`analysis/make_excl_data.R`), because the spec has no `IGNORE`/`ACCEPT` equivalent.

**Suggested change:** add an `exclude:` / `accept:` field to the RsNLME spec so §2.6 sensitivity fits are declarative.

## C — Scoring and contract

### C1. Confidence rule "a fitted alternative rejected on a clear margin = high" does not account for engine-specific degeneracy of the loser
**Severity: medium — produced a confident miss on absorption.**

The lag alternative was fitted and lost by 38 points, but its Hessian was non-PD at the optimum. Under the letter of the rule it qualified for `high`. In substance it was the "degenerate losing fit" exception.

**Suggested change:** clarify in aw-submission-output §2 that a losing fit whose default covariance step failed counts as degenerate for rating purposes.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture | high | Define how §2.4/§6.2 extension fits enter council stage-2 / Chairman |
| B1 | Tooling | high | Re-evaluate the objective at final estimates before ranking a perturbed-start optimum; flag non-reproducible -2LL |
| A2 | Architecture | medium | Deterministic tie-break (or per-axis cap) for risk-section promotion |
| B2 | Tooling | medium | Let a completed perturbed-start confirmation clear the RetCode-3 gate |
| B3 | Tooling | medium | Document the Fisher-score SE fallback for lag models; record the SE method in run_meta |
| C1 | Contract | medium | A losing fit with a failed covariance step counts as degenerate for confidence |
| A3 | Architecture | low | `as_fitted_structure` column in council candidates.csv |
| B4 | Tooling | low | Maintainer: delete the stray placeholder file; consider guarding Write to sibling paths |
| B5 | Tooling | low | `exclude:`/`accept:` record-set field in the RsNLME spec |
