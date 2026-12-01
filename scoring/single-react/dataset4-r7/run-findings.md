# Run findings: single-react / dataset4-r7

Scored misses are explained in `self-assessment.md`. This file covers architecture and tooling observations, recorded only and not applied.

## A — Architecture

### A1. The lag-time axis is unrankable on RsNLME, so the panel silently drops it
**Severity: high — it removed the true absorption structure from the ranking on this run.**

All three tlag candidates returned `usable: no` with an all-blank Stderr column: C (1-cmt FO+tlag, −2LL −520.3), M (2-cmt FO+tlag + Tlag IIV, −368.0), plus the plausibility-gate refusal. The candidate-panel skill (§4) says not to retry a failed candidate, and §6.1 filters unusable fits before ranking. The lag hypothesis therefore never entered the comparison table, while the transit family (which RsNLME emits as explicit ODEs and which estimates SEs) went through. On this engine a missing sandwich SE for a tlag model is a known numerical property of the non-differentiable lag, not evidence against the structure.

**Suggested change:** aw-rsnlme-execution §2/§4 should state that `tlag: true` fits often return no SEs, and say how to rank them: on −2LL with an `unusable (no SE)` caveat, or re-run with a different `std_err` setting. aw-structural-candidate-panel §6.1 should distinguish "unusable because there are no SEs" from "unusable because the estimates are implausible".

### A2. A transit chain whose −2LL improves monotonically with n is not read as a delay cue
**Severity: medium — on this run it steered the absorption call toward the wrong family.**

The −2LL fell with the stage count: transit-3 −592.5 → 6 −610.2 → 10 −626.2/−630.1 → 15 −640.7 (2-cmt, same start). That pattern means the input is converging on a pure delay followed by fast first-order uptake. Nothing in the panel skill names this pattern; I kept extending n instead of re-testing a lag model.

**Suggested change:** add to aw-structural-candidate-panel §1 (absorption axis): "if the best transit n keeps rising, or MTT ≫ 1/Ktr, fit lag + first-order (with combined error) as a direct competitor".

### A3. Error-model and absorption axes were tested in different structure families
**Severity: medium — this kind of confound can manufacture an extra compartment.**

Combined error was tried once, on 1-cmt transit-3 (F), where the additive term collapsed. Lag + first-order was tried only with proportional error. The terminal positive CWRES trend (§1d's ambiguous signature) was then resolved by adding a compartment. The panel's "one variation per candidate" rule produced a path-dependent search: each axis was tested only in whatever family was current when it was tested.

**Suggested change:** when §1d's terminal-trend branch fires, require the combined-error candidate to be fitted on the *current best* structure as well as the base. Record both results in EXPLORE.md.

### A4. The §2.6 defect-exclusion rule misfires on a zero-prediction observation
**Severity: high — it removed evidence for the additive error component the truth has.**

ID 33 has DV 0.0322 at TIME 0, after the dose record. The EDA (aw-eda-pmx §1c) frames this only as a "fitting hazard" with two remedies: exclusion or a fixed additive floor. aw-autonomous-execution §2.6 then made the exclusion mandatory as a "localised defect". A non-zero assay reading where the model predicts 0 is exactly what additive assay noise produces, so it is not an impossible record.

**Suggested change:** aw-eda-pmx §1c and aw-autonomous-execution §2.6 should require a magnitude test before treating such a record as a defect (e.g. DV ≫ the low tail of the observed DV range, or ≫ plausible LLOQ-scale noise). Below that test, the record should trigger a combined-error candidate on full data instead.

## B — Tooling

### B1. FOCE-ELS optima on transit candidates are strongly start-dependent
**Severity: medium — single-start rankings were wrong by up to 68 −2LL units.**

The same structure landed on different optima depending on the start. U (block, transit-15): −593.0 / −660.8 / −592.1 across three starts. Q (diagonal): −631.7 / −640.7 / −576.0. L (transit-20): −580.0 / −577.5 / −631.9. The §5a "one perturbed re-fit" was decisive here, and one perturbation was not always enough. The 29-of-30 budget was mostly spent re-locating optima.

**Suggested change:** record in aw-rsnlme-execution §9 that ODE transit candidates on FOCE-ELS are multimodal. Consider a cheap multi-start helper, or recommend starting the perturbed fit from large OMEGA (×4), which found the best optimum in all three structures here.

### B2. `fit_many.ps1` workaround: launching parallel fits needs a bespoke wrapper
**Severity: low — about 2 minutes lost to two wrapper bugs.**

There is no sanctioned way to launch several `run_rsnlme.ps1` fits concurrently. My first wrapper failed twice: a `[string[]]` parameter arrived as one comma string under `-File`, and `$args` is an automatic variable, which produced "Access is denied". The working version is at `submissions/single-react/dataset4-r7/analysis/fit_many.ps1`.

**Suggested change:** add `-Tags`/batch support to `run_rsnlme.ps1`, or ship a `scripts/run_rsnlme_batch.ps1` with the same exit-code reporting.

### B3. EDA has no Rmd scaffold for the §1c / §3.0 computations
**Severity: low — about 40 lines of bespoke R per run, plus a `cur_data()` failure on the first knit.**

The nominal-time DP assignment, the jitter Spearman test and the detector calibration are prescribed in prose only, so every run rewrites them.

**Suggested change:** add a helper (e.g. `submissions/scripts/eda_helpers.R`) with `assign_nominal()`, `jitter_test()`, and the loess outlier and secondary-peak sweep.

### B4. `rsnlme_to_outputs.R` leaves `n_vpc_candidates: 1` when two finalists had VPCs
**Severity: low — a contract field under-counted unless it is hand-corrected.**

The adapter counts only the promoted VPC. The two 200-rep finalist VPCs in `analysis/*/vpc/` were not counted, and I corrected the field to 2 by hand.

**Suggested change:** count `vpc_summary.yaml` files under `analysis/` the same way `fit_count.R` counts fits.

### B5. The 1000-rep VPC re-run leaves a stale 200-rep `qpc_stats.csv` in the candidate's `vpc/`
**Severity: low — a misleading file in analysis/.**

`write_qpc.R` output from the 200-rep pass stays in `analysis/U-…-pert/vpc/` after `-Mode vpc -replicates 1000` overwrites the `.rds` beside it. The adapter correctly recomputes QPC (0.201) for `output/vpc/`. I copied the 200-rep set to `vpc200/` by hand to keep it.

**Suggested change:** have `-Mode vpc` write to `vpc-<replicates>/`, or delete a stale `qpc_stats.csv` when it re-simulates.

## C — Scoring and contract

### C1. A transit submission against lag truth scores the absorption parameters as MISSING, not mis-specified
**Severity: low — design question only.**

MTT and IIV-MTT are reported "unmapped", and `theta_ka`, `theta_alag1` and `omega_etalka` are reported MISSING. That is correct by the mapping rules. But the three MISSING items and the absorption FAIL count the same structural error twice.

**Suggested change:** contract-level decision on whether parameters belonging to a failed structural axis should be reported separately from genuinely missing parameters.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | RsNLME tlag / panel ranking | high | Document no-SE tlag fits; let them be ranked on −2LL with a caveat |
| A4 | EDA §1c / autonomy §2.6 | high | Magnitude test before calling a zero-prediction DV a defect; else fit combined on full data |
| A2 | Candidate panel §1 | medium | Monotone n_transit gain → fit lag + FO (combined) competitor |
| A3 | Candidate panel §1d | medium | Re-test combined error on the current best structure, not only the base |
| B1 | RsNLME multimodality | medium | Note multimodality; recommend large-OMEGA perturbation / multi-start helper |
| B2 | Launcher | low | Batch launch support for `run_rsnlme.ps1` |
| B3 | EDA helpers | low | Ship helper functions for §1c / §3.0 / §3.3a |
| B4 | Output adapter | low | Count finalist VPCs in `n_vpc_candidates` |
| B5 | VPC launcher | low | Avoid a stale `qpc_stats.csv` after re-simulation |
| C1 | Scorer design | low | Decide how parameters of a failed structural axis are reported |
