# Run findings: single-react / dataset4-r8

Recorded, not applied. This session has seen the rung's score.

## A — Architecture

### A1. A converged fit refused only for a failed SE step is dropped like a non-converged one, with no retry
**Severity: high — it removed the candidate class that the scored truth turned out to use (see self-assessment, n_cmt/absorption).**

Build/fit loop, panel step. `1cmt-oral-tlag-prop` (fit 3) converged (RetCode 1) with finite, plausible estimates (Tlag 0.214 h, Ka 4.8, ω²(Ka) 2.19). The launcher's plausibility gate (`usable: no`, "Stderr is empty for every parameter") refused it because the sandwich Hessian was non-PD. `aw-structural-candidate-panel` §4 says a failed candidate is not retried, and `aw-rsnlme-execution` §4b says unusable candidates are "reported, not promoted". Read together, the candidate dropped out of every later comparison. Its −2LL (−520.30) beat the usable first-order 1-cmt by 27, but it was never re-tried with a perturbed start, the CL–V block, or combined error. The compartment-count axis was then decided only under first-order or transit absorption.

**Suggested change:** in panel §4, separate "did not converge" from "converged, SE step failed". Allow one perturbed-start retry for the latter, and let its −2LL enter the ranking flagged `precision unconfirmed` rather than excluding it. When the winning absorption model changes, re-test the compartment axis under each competing absorption model.

### A2. Nothing in single-react checks the `confidence:` block against the degenerate-alternative rule before it is frozen
**Severity: medium — produced two confident misses (n_cmt high, absorption high) where the skill's own rule would have capped at medium.**

Final selection → output step. `aw-submission-output` §2 says an axis may not be rated `high` when the losing alternative's fit was degenerate. On 1-cmt, the lag alternative was degenerate (no SEs), which affects both absorption and n_cmt. I applied the rule to `residual` (rated medium) but not to these two axes. In a single context nobody re-reads the block.

**Suggested change:** add a mechanical pre-freeze checklist to the orchestrator's step 7. For each axis, list every candidate that varied it and whether its fit was usable, and cap the rating at medium if any competitor on that axis was unusable.

## B — Tooling

### B1. RsNLME sandwich SE fails on roughly a third of ODE fits, including re-fits of usable models at the same optimum
**Severity: high — usability (and so ranking eligibility) depends on the starting point, not only the structure.**

9 of 24 fits came back `usable: no` with "standard error computation failed — non.pos. def. numerical Hessian" in `err1.txt`, all on the generated-PML (ODE) path or `tlag`. Examples: `2cmt-oral-transit3-prop` was usable (−592.51), but its perturbed re-fit `-pert` reached −593.23 and was unusable. `1cmt-oral-transit3-prop` was unusable from two starts and with two solvers (MatrixExponent, DVERK) at the same −558.2 optimum. `2cmt-oral-transit10` was unusable while n = 8 and n = 15 were usable. This interacts with A1: a candidate can be excluded because of an unlucky SE evaluation.

**Suggested change:** in `fit_candidate.R`, when the sandwich step fails, retry the SE step alone (e.g. `stdErr = "Hessian"` or a finite-difference step change) at the converged estimates before setting `usable: no`. Record `se_method_fallback` in `fit_summary.yaml`.

### B2. `fit_summary.yaml` writes blank `condition_number` / `eps_shrinkage` on some usable fits while `Overall.csv` has the values
**Severity: low — quiet; any reader of the YAML alone sees "no condition number" on a fit that has one.**

`2cmt-oral-transit3-prop-blockClV/fit_summary.yaml` had `condition_number:` and `eps_shrinkage:` empty, while `Overall.csv` reported Condition 176.41 and EpsShrinkage 0.194. The same happened on several `block_params` fits (n1, n6, n15, the 1-cmt block). The output adapter read the right value for the final model (`run_meta.yaml` condition 1245), so the defect is confined to the per-candidate summary.

**Suggested change:** fix the YAML writer in `fit_candidate.R` for the mixed block/diag `ranef` case; add a test asserting `fit_summary.yaml` and `Overall.csv` agree.

### B3. `-Mode vpc` leaves a stale `vpc/qpc_stats.csv` in the candidate dir
**Severity: low — the promoted `output/vpc/qpc_stats.csv` is correct (0.163, 1000 rep); only the analysis copy misleads.**

After the 200-replicate finalist QPC, a 1000-replicate VPC of the same candidate overwrote the `.rds` but left the 200-replicate `qpc_stats.csv` (0.162) beside it, so the file no longer matches its data.

**Suggested change:** have `vpc_candidate.R` delete or regenerate `vpc/qpc_stats.csv` whenever it rewrites the `.rds`.

### B4. `rsnlme_to_outputs.R` does not populate `output/control/`
**Severity: low — easy to miss; the skill text says to put `.pml` + four CSVs there, the adapter stays silent.**

After the adapter ran, `output/control/` existed and was empty. I copied the `.pml`, `.yaml`, `residuals.csv`, `Eta.csv`, `omega.csv` and `theta.csv` in by hand.

**Suggested change:** have the adapter copy them (it already knows `--run`), or print an `ACTION REQUIRED` line naming them.

### B5. EDA §3.0's "modal nominal schedule" breaks on designs with protocol-allowed off-grid draws
**Severity: low — the skill's own sanity check caught it, at the cost of one extra knit.**

The modal schedule (0.5/1/1.5/2/4/6/8 h) plus order-preserving matching put draws from 0.25–1.75 h into the 0.5 h bin. 49 subjects carry extra 0.25/0.75/1.25 h draws, and the one-to-one match shifts everything after them. A 16-time grid fixed it.

**Suggested change:** in `aw-eda-pmx` §3.0, derive the grid as every time point carried by ≥ ~5% of subjects, not only the modal per-subject set.

## C — Scoring and contract

### C1. `structure.yaml` has no field for an absorption lag, so lag vs no-lag first-order is invisible to the structural score
**Severity: low — a contract-design question, not a defect.**

Truth here is first-order absorption with a lag (the report maps `theta_alag1`). A first-order submission with no lag and one with a lag score identically on `absorption`. The only trace of the lag is a MISSING parameter row, while a transit chain (a different way to model the same delay) scores a structural FAIL.

**Suggested change (contract-level decision):** consider an optional `tlag: bool` structural field, or a documented ruling on whether transit vs first-order+lag should be treated as distinct on the absorption axis.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Panel §4 / RsNLME §4b | high | Allow one retry for converged-but-SE-failed fits; keep their −2LL in the ranking |
| B1 | `fit_candidate.R` | high | Fall back to another SE method before declaring `usable: no` |
| A2 | Orchestrator step 7 | medium | Mechanical degenerate-alternative check before freezing `confidence:` |
| B2 | `fit_candidate.R` | low | Fix blank condition/shrinkage in `fit_summary.yaml` for block fits |
| B3 | `vpc_candidate.R` | low | Regenerate or remove stale `vpc/qpc_stats.csv` on re-simulation |
| B4 | `rsnlme_to_outputs.R` | low | Populate `output/control/` or warn |
| B5 | `aw-eda-pmx` §3.0 | low | Build the nominal grid from all common times, not the modal set |
| C1 | CONTRACT §3.1 | low | Decide whether a lag is a structural field |
