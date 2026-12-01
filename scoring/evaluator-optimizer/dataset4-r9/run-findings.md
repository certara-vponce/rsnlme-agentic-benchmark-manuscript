# Run findings: evaluator-optimizer / dataset4-r9

These are recorded, not applied. Nothing in skills, workflows or scripts was edited in this session.

## A — Architecture

### A1. The Evaluator can pre-commit an adoption rule that rejects a usable, better-fitting candidate on an IIV-magnitude threshold
**Severity: high. It decided the run's only structural miss.**

Stage: Evaluator critique, iteration 1, then the adoption rule applied at iteration 2.
- At iteration 1 the Evaluator wrote criterion (c), "ω²(Ka) < 1.0 or ETA(Ka) shrinkage ≤ 30%".
- At iteration 2 it applied that criterion to the first-order + Tlag-with-IIV companion and rejected it: ω²Ka was 1.67 and shrinkage 37.7%.
- The companion beat the adopted transit model by ΔAIC −42.8. It was usable: condition number 265, every THETA RSE ≤ 13.5%.

The threshold came from an EDA trigger written as a cue to probe ("ω²(Ka) > 1 → fit Tlag or transit"), not as a quality bound. `nm-eo-evaluate` lets the Evaluator write any pre-commitment, and nothing checks it against the panel skill's ranking order, which puts diagnostics, then minimization/RSE, then OFV/AIC/BIC. A shrinkage limit meant to caution against *reading* an ETA was used to *reject a model*.

This is detail on the self-assessment's item 1, seen from the architecture side.

**Suggested change:** in `nm-eo-evaluate`, require that every adoption-rule criterion be one of the panel skill's quality gates: usable, RSE, condition number, the §6 identifiability rule, the χ² rule, and the §1d diagnostics. State that shrinkage > 30% and a large ω are reasons to caveat ETA-based reads, not grounds for rejection. Optionally, have the orchestrator flag any pre-committed criterion that has no source in the panel skill.

### A2. A demand to replace a mechanism, rather than repair it, removed the axis from the comparison
**Severity: medium. It shaped the absorption search at the first step.**

- Iteration 1 (1-cmt + fixed Tlag) failed only on a non-positive-definite Hessian, which is a precision failure. Its −2LL (−515.8) and diagnostics were otherwise sound.
- The Evaluator's required probe was "replace Tlag with transit". The repair, Tlag with IIV, was relegated to an "optional companion" that "is the fallback, not the adoption candidate".
- That asymmetry was set before either was fitted, and it decided which absorption family could win.

**Suggested change:** when a candidate fails on precision alone, `nm-eo-evaluate` should require that the next iteration test the repair of that candidate as a co-equal alternative to any replacement mechanism, ranked by the same rule.

### A3. The loop's three-iteration cap ended the run while 23 of 30 fits were unused and a named single-fit probe was outstanding
**Severity: medium. An identifiability probe went untested for a reason that had nothing to do with the fit budget.**

- The final critique named an exact next probe: 2-cmt transit with the additive SD fixed at 0.013.
- `aw-autonomous-execution` §2.4 says to fit such a probe when ≥ 25% of the fit budget remains.
- The orchestrator's step 4 says the loop exits on the iteration budget and selects from ≤ 3 iterations. I followed the orchestrator, but the two rules conflict.
- Iterations also carried companions and restarts (7 fits across 3 iterations), so "iteration" and "fit" budgets diverge sharply.

**Suggested change:** settle in `nm-workflow-evaluator-optimizer` whether §2.4's extension trigger applies after a budget exit. For example: one post-loop fit of the Evaluator's named probe, judged by its own pre-committed rule. Record the decision either way.

### A4. Persistence worked; the cumulative token semantics were handled as documented
**Severity: low. Recorded as a positive data point.**

- `SendMessage` resumed the same Evaluator on iterations 2 and 3. It cited its own iteration-1 criteria item by item, so no degradation was observed.
- Harness totals were 66,793 → 87,294 → 113,983, and only the final figure was counted.

## B — Tooling

### B1. The RsNLME transit model has no Ka, so first-order absorption is not nested in it
**Severity: medium. It constrains every RsNLME run where the absorption axis matters.**

- `pml_absorption.R` emits a Savic chain in which every stage empties at Ktr. Transit vs first-order(+Tlag) is therefore always a non-nested comparison on this engine. Transit with N = 1 is not first-order with an independent Ka.
- The Evaluator demanded "MTT with Ka" and "estimate N". The Generator correctly declined both as engine limitations.

**Suggested change:** add the limitation to `aw-rsnlme-execution` §2 and to the Evaluator/Generator engine notes. Consider an optional `transit_ka: true` that adds a separate absorption rate on the last stage.

### B2. The plausibility gate passes fits whose sandwich covariance is near-singular
**Severity: medium. Under a looser adoption rule, a fit like this could have been reported as precise.**

`iter3-2cmt-transit3-comb` returned:
- `usable: yes`
- condition number 5681
- additive-SD RSE 1644%
- every pairwise θ correlation between 0.94 and 0.9997

The gate checks only non-finite values, non-positive structural parameters, magnitudes and all-blank SEs. A perturbed restart of the same model landed on the same optimum and returned **no** SEs, so the SE vector is fragile.

**Suggested change:** add a `quality_flags` entry, without changing `usable`, for condition number > 1000 or any θ RSE > 100%, so the flag travels into `run_meta.yaml`.

### B3. Building a spec by concatenating here-strings silently produced invalid YAML
**Severity: low. Caught at parse time; cost two exempt launches.**

- A PowerShell here-string has no trailing newline. Concatenating a `$common` block with a body produced `dv: DVstructure:`.
- The launcher failed with `exit 1` before estimation, so the fit budget was unaffected.
- Separately, my multi-fit loop printed `Get-Content` errors for the missing outputs instead of stopping at the first exit code.

**Suggested change:** add a one-line note in `aw-rsnlme-execution` §2: write each spec with the Write tool, or join here-strings with an explicit newline.

### B4. `rsnlme_to_outputs.R` writes `n_vpc_candidates: 1` regardless of how many finalists got a VPC
**Severity: low. A contract field was silently wrong until hand-corrected.**

- Two finalists (iter2 and iter3) received 200-replicate VPCs. The helper seeded `n_vpc_candidates: 1`, and I corrected it to 2.
- The adapter presumably counts only `vpc_summary.yaml` in the selected run dir.

**Suggested change:** count `vpc_summary.yaml` files under `analysis/*/`, matching how `fit_count.R` counts fits.

### B5. The iter3b companion converged to a local optimum 53 points worse than its own nested sub-model
**Severity: low. The fit was correctly discarded, but only because a human-style check compared it to iter2b.**

- 2-cmt + Tlag (12 parameters): −2LL −548.0
- 1-cmt + Tlag (10 parameters): −2LL −601.2

Nothing in the tooling flags a nested super-model that is worse than its sub-model.

**Suggested change:** add a nested-sanity check to the summarize step: when a candidate nests a fitted one and its −2LL is worse by > 1, flag a local optimum and recommend a restart from the sub-model's estimates.

## C — Scoring and contract

### C1. A transit-chain absorption has no parameter mapping to a first-order + lag truth, so absorption-shape IIV goes MISSING
**Severity: low. Design question, not a defect.**

- MTT and IIV-MTT were reported as unmapped.
- Ka, Tlag and ω²Ka were reported MISSING.

That is correct behaviour (different quantities). It does mean a structural miss on absorption costs three parameter rows as well. Contract-level question: should the report state this coupling explicitly, as it already does for landmark versus rate-constant coordinates?

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture (Evaluator) | high | Restrict pre-committed adoption criteria to panel-skill quality gates; large ω or shrinkage caveats reads, it does not reject models |
| A2 | Architecture (Evaluator) | medium | On a precision-only failure, require the repaired candidate to be tested co-equally with any replacement mechanism |
| A3 | Architecture (budget/exit) | medium | Decide whether §2.4's named-probe trigger fires after an iteration-budget exit with fit budget left |
| A4 | Architecture (persistence) | low | None; SendMessage persistence verified working |
| B1 | Tooling (RsNLME transit) | medium | Document no-Ka transit and non-nesting; consider `transit_ka` option |
| B2 | Tooling (plausibility gate) | medium | Add quality_flags for condition number > 1000 / RSE > 100% |
| B3 | Tooling (spec authoring) | low | Note here-string newline trap in aw-rsnlme-execution §2 |
| B4 | Tooling (rsnlme_to_outputs.R) | low | Count VPC'd finalists across analysis/ for n_vpc_candidates |
| B5 | Tooling (summarize) | low | Flag a nested super-model worse than its sub-model as a local optimum |
| C1 | Scoring | low | Consider stating absorption-parameterization coupling in score report |
