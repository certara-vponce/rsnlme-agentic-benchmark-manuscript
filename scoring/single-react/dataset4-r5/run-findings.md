# Run findings: single-react / dataset4-r5

Recorded only. None of these were applied in this session. Cross-reference: the scored misses are explained in `self-assessment.md`.

## A — Architecture

### A1. The orchestrator has no step that re-tests the residual model on the final structure
**Severity: high — contributed to a scored structural miss (residual), and the methodology already says to do it.**

Single-react's step 4 reads the GOF diagnostics as it goes, which in practice fits the residual-error alternative early (here on the 1-cmt first-order base, where additive SD → 0.001 with no SEs). Step 6 never returns to it. Methodology says to settle structure first and residual second (`aw-structural-candidate-panel` §1), but nothing in the orchestrator's step 6 checklist enforces the second half. This run finished with 2 of 30 fits unused, and the full-data sensitivity fit had already estimated an additive SD of 0.0185 on the final structure.

**Suggested change:** add a mandatory item to step 6: "fit one combined-error variant of the chosen structure before finalizing (counts against budget)". It should be identical in all four orchestrators.

### A2. The §6.2b converse is evaluated only under the absorption model leading at the time
**Severity: high — the compartment axis was decided under one of two live absorption hypotheses.**

The compartment-dropped model was fitted under transit-8 + block only (`1cmt-oral-transit8-prop-blockClV`). The competing first-order + lag absorption was carried at 2-cmt only, and its 1-cmt counterpart (`1cmt-oral-tlag-prop`, diagonal IIV, no SEs) was never re-fitted. Single-react has no mechanism that keeps a pairwise grid over two live axes. The panel's "one variation per candidate" rule pushes the run toward a single chain of modifications.

**Suggested change:** in `aw-structural-candidate-panel` §6.2b, require the converse under each absorption hypothesis still within the decision set. List absorption misspecification next to saturable elimination as a source of the degenerate-peripheral signature.

## B — Tooling

### B1. RsNLME transit-chain −2LL is not reproducible across starts, sometimes at near-identical estimates
**Severity: high — quiet; it produced large ΔOFVs that the panel then ranked on.**

Evidence (same spec, different starts; all under `analysis/`):
- `2cmt-oral-transit8-prop-blockClV`: −636.81 (RetCode 1, SEs) vs −645.48 in `-pert`. Estimates were nearly identical: Cl 25.84/25.74, Cl2 11.03/11.07, MTT 0.539/0.543.
- `2cmt-oral-transit12-prop-blockClV`: −589.39, then −665.81 (`-pert`), then −634.90 (`-v2`, started **at** the −665.81 estimates).
- `2cmt-oral-transit8-prop`: −612.91 vs −622.69 (`-pert`).

All of these used the generated-PML path (`pml_absorption.R`) with `ode: MatrixExponent`, FOCE-ELS and InnerAD. A −2LL that moves by 30–76 at fixed structure makes every ΔOFV inside that range meaningless, and nothing flags it. Each fit reports its own number with full confidence, and `fit_summary.yaml` carries no indication of the noise. Possible causes, untested: the matrix-exponent solver on a 10-state chain with Ktr ≈ 17 /h, or inner-optimisation tolerances. Compare DVERK, which the skill reserves for nonlinear systems.

**Suggested change:** (1) Add a reproducibility test to `scripts/rsnlme/tests/`: fit a transit-8 model twice from its own optimum and assert |Δ−2LL| < 0.5. (2) Report the result in `aw-rsnlme-execution` §2's transit notes and recommend a solver. (3) Consider a `fit_candidate.R` option that re-evaluates −2LL at the final estimates and records `neg2ll_reeval`.

### B2. RsNLME cannot do the §5 fixed-parameter reconciliation
**Severity: medium — the methodology's prescribed remedy for solver-confounded comparisons is not runnable on this engine.**

`aw-structural-candidate-panel` §5 requires reconciling closed-form vs ODE candidates at one fixed parameter vector. `run_rsnlme.ps1` and `fit_candidate.R` have no evaluate-only mode, so this run had no way to check whether the transit vs lag ΔOFV (~57) was structural or a solver artifact. See `self-assessment.md` (absorption).

**Suggested change:** add `-Mode evaluate` (num_iterations 0, or the engine's equivalent) that writes `fit_summary.yaml` with `estimated: no`, excluded from `fit_count.R`.

### B3. Ranking columns record no solver class
**Severity: medium — the comparison table makes a solver-confounded ΔOFV look like a structural one.**

`EXPLORE.md`'s §5b columns, `fit_summary.yaml` and `collect`-style summaries do not state closed form vs ODE. `fit_summary.yaml` has `closed_form` in the spec but no `solver:` field in its output.

**Suggested change:** add `solver: closed_form | ode:<method>` to `fit_summary.yaml` and a `solver` column to the §5b table template.

### B4. The perturbed-confirmation re-fit routinely loses its standard errors
**Severity: low — expected behaviour, but the flag text is misleading.**

7 of 9 `-pert` fits returned `usable: no` with "no standard errors", while their −2LL agreed with or improved on the original (e.g. `2cmt-oral-transit8-prop-blockClV-pert`). The gate then also blocks a VPC on the better optimum. The `needs_perturbed_confirmation` banner gives no instruction for the case where the confirmation fit itself is gated.

**Suggested change:** in `aw-rsnlme-execution` §3/§4, state that a confirmation fit is judged on −2LL and estimate agreement, not on `usable`. Then re-fit once from the confirmed optimum to recover SEs, or say explicitly that this is not required.

### B5. `rsnlme_to_outputs.R` leaves `output/control/` empty
**Severity: low — a required deliverable step depends on the agent remembering it.**

The adapter promoted the VPC artifacts but did not copy `<tag>.pml`, the spec or the four diagnostic CSVs into `output/control/`. They were copied by hand. `aw-rsnlme-execution` §5 says to put them there, but the adapter already knows the run directory.

**Suggested change:** have the adapter copy `<tag>.pml`, `<tag>.yaml`, `fit_summary.yaml`, `residuals.csv`, `Eta.csv`, `omega.csv` and `theta.csv` into `output/control/`.

### B6. Passing an array to `-File` PowerShell scripts silently ran a non-existent tag
**Severity: low — a one-off cost already absorbed (one wasted launcher call, no fit counted).**

`powershell -File run_tags.ps1 -Tags a,b,c` binds the whole comma string as one element, so the launcher was invoked with the rundir `a,b,c`. This was a session helper, not project tooling. It is noted because `append_token_row.ps1` and the launchers are also `-File` scripts.

**Suggested change:** none required; document "pass lists as one string and split" if a list parameter is ever added.

### B7. No `$DATA IGNORE` equivalent in the RsNLME spec
**Severity: low — the §2.6 exclusion needed a hand-written derived CSV.**

The defect-excluded record set was produced by `analysis/make_excl_data.R`, and the rule was restated in `run_meta.yaml`'s `record_set` block, which the contract does not define.

**Suggested change:** add an optional `exclude:` filter to the spec (e.g. `exclude: "EVID == 0 & TIME <= 0"`), echoed into `fit_summary.yaml`. Contract item C1 covers where it is recorded.

## C — Scoring and contract

### C1. No contract field for the §2.6 record-set exclusion
**Severity: medium — `aw-autonomous-execution` §2.6.3 makes the statement mandatory, but CONTRACT §3.3 has no field for it.**

This run added an ad hoc `record_set:` block to `run_meta.yaml`. Another architecture will choose different keys, and the leaderboard cannot tell an excluded-record run from a full-data one.

**Suggested change:** add `record_set: {exclusion_rule, n_observations_full, n_observations_fitted}` to CONTRACT §3.3, and a leaderboard column `n_obs_excluded`.

### C2. A lag-time + first-order truth makes a transit declaration lose both the absorption axis and three parameters
**Severity: low — a scoring-design question, not a defect.**

A transit chain at high n approximates a pure delay plus fast input. In this fit MTT was 0.54 h, while the rejected lag model estimated 0.21 h. Declaring transit scores `absorption` FAIL and leaves Ka, lag and ω²Ka MISSING with no partial credit. Whether a "delayed first-order" family should be distinguishable from "transit" at the contract level is a decision for the contract, not for a run.

**Suggested change:** a contract-level question: should truth carry `tlag` as a structural field, so the axis reads as "delay present: yes/no" separately from "delay shape"?

## Triage
| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture (step 6, all orchestrators) | high | Mandatory combined-error re-test on the final structure |
| A2 | Panel skill §6.2b | high | Run the compartment converse under every live absorption hypothesis |
| B1 | RsNLME transit / ODE path | high | Reproducibility test for transit −2LL; recommend a solver; record re-evaluated −2LL |
| B2 | `run_rsnlme.ps1` / `fit_candidate.R` | medium | Add an evaluate-only mode for §5 reconciliation |
| B3 | `fit_summary.yaml`, EXPLORE template | medium | Record solver class; add a solver column to the ranking table |
| B4 | `aw-rsnlme-execution` §3–4 | low | Clarify how a perturbed confirmation that loses its SEs is judged |
| B5 | `rsnlme_to_outputs.R` | low | Copy the model and diagnostic CSVs into `output/control/` |
| B6 | Session helper | low | None (noted) |
| B7 | RsNLME spec | low | Optional `exclude:` filter |
| C1 | CONTRACT §3.3 / leaderboard | medium | Define a `record_set` field and an `n_obs_excluded` column |
| C2 | Contract design | low | Decide whether lag presence is scored separately from delay shape |
