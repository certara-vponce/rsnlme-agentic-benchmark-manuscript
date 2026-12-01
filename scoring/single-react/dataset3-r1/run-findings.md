# Run findings: single-react / dataset3-r1

These findings are recorded only. Nothing here was applied in-session. Scored misses are explained in
`self-assessment.md`; this file covers architecture, tooling and contract.

## A — Architecture

### A1. A time-varying-CL signal that EDA localises has no route to a fitted candidate
**Severity: high — the run's dominant misfit was diagnosed in EDA and then could only be stated, never tested.**

- EDA measured strong autoinduction: MAD day-8/day-1 AUC 0.72, trough ratio 0.12 against a
  superposition prediction of 1.01, and t½ 3.6 → 2.3 h.
- Every one of the 22 fits kept the same CWRES-vs-TIME signature. Even so, the panel axes (absorption,
  elimination, n_cmt, error, IIV) offer nothing to address it, and the saturable term absorbed it
  instead (see self-assessment).
- The single-react workflow has no step that says "the EDA's top finding is unfittable, so declare
  what each fitted parameter will be contaminated by". The run did this ad hoc.

**Suggested change:**
- Add an engine/contract decision on whether time-varying CL (an enzyme-turnover induction model)
  becomes a spec axis.
- Until it does, have aw-structural-candidate-panel require that a localised time-varying signature
  downgrade `elimination` confidence to `low` whenever the saturable term is the only nonlinear term
  available.

### A2. "AUC/dose rising with dose" is mapped to a single mechanism
**Severity: medium — it narrows the panel before fitting.**

- aw-eda-pmx and panel §1a read this cue only as saturable elimination.
- Dose-dependent bioavailability gives the same cue and is distinguishable on day-1 SAD terminal
  slopes. Induction confounds the multiple-dose slopes, so the SAD slopes are the clean test.

**Suggested change:** list dose-dependent F as an alternative explanation in both skills, and add the
matched-time terminal-slope check as the discriminator.

## B — Tooling

### B1. Fits on a path with spaces ran serially, and `-cores` was never raised
**Severity: medium — roughly 10 h of wall clock across the early fits.**

- Before commit b1995b2 (2026-11-06 22:36), the launcher forced `parallelMethod None` with 1 core on
  this project root because of the space in "OneDrive - Certara".
- J2 alone took 6.9 h serially. After the commit, L, L2, K2, M and N ran with LOCAL_MPI×4 (N took
  76 min).
- The orchestrator never passed `-cores`, so it defaulted to 4 on a machine with 22 logical cores.

**Suggested change:**
- Raise the default (for example to min(logical−1, 8)), or make aw-rsnlme-execution §3 state the
  expected setting for a 400-subject ODE fit.
- Note in the skill that pre-b1995b2 runs were serial.

### B2. Tooling semantics changed mid-run
**Severity: low — no estimate changed, but provenance is mixed.**

- Commits b1995b2, 93fa0bb and 66eca34 landed during the run. RetCode 3 changed from a quality flag
  to a successful convergence, so the earlier fits A2, E2b and G read `usable: no` under the old rule.
- `git_commit` in run_meta records only 66eca34.

**Suggested change:** freeze the tooling for the duration of a blinded run, or record every commit
range the run spanned in run_meta.

### B3. No helper compares −2LL across a log-domain and a natural-domain candidate
**Severity: medium — a naive comparison is wrong by ~2900 points in either direction.**

- RsNLME's log-additive −2LL is the likelihood of log(DV), with no Jacobian.
- L reported 4699.78 and N reported 2123.66. They become comparable only after adding
  2·Σlog(DV) = −2937.75 to L, giving 1762.03, about 362 points better than N.
- The panel skill requires fitting both domains, yet nothing computes this term, and EXPLORE's OFV
  column sorts them together silently.

**Suggested change:**
- Have rsnlme_to_outputs.R / fit_summary.yaml emit `neg2ll_natural_scale` (with the Jacobian term
  and n) for log-additive fits.
- Document the convention in aw-rsnlme-execution §4.

### B4. A VPC rerun overwrites `<rundir>/vpc/`
**Severity: low — it caused a wrong promotion once in this run, caught and fixed.**

- `run_rsnlme.ps1 -Mode vpc` writes to a fixed `vpc/` directory.
- The 200-replicate finalist VPC was overwritten by the 1000-replicate VPC. I had to copy it to
  `vpc200/` by hand, and the first `rsnlme_to_outputs` run promoted the 200-replicate files.

**Suggested change:** write to `vpc_r<replicates>/`, or take an `-outdir` argument.

### B5. The CWRES loess-vs-PRED maximum is dominated by the sparse low-PRED edge
**Severity: low — it misleads the `visual_flags` column.**

- For L the reported maximum is 1.94, while the plotted curve stays within ±0.4 over the bulk of the
  data.
- The excursion statistic in nm_diagnostic_plots.R has no trimming.

**Suggested change:** report the maximum over the 5th–95th PRED quantile range, or annotate n per
region.

### B6. Smaller items
**Severity: low — friction only.**

- The outlier detector flagged nothing informative.
- The spaghetti-plot facet labels were cosmetically broken.
- Rendering needs a manual `RSTUDIO_PANDOC` pointing at the RStudio/quarto pandoc.
- `append_token_row.ps1` needs `-ExecutionPolicy Bypass`.

**Suggested change:** document the pandoc path and the execution-policy flag in aw-run-r-locally.

## C — Scoring and contract

### C1. run_meta has no field for a §2.6 data exclusion
**Severity: medium — autonomous-execution §2.6 requires the statement, but the schema does not define it.**

I added ad hoc keys: `data_exclusion`, `data_exclusion_n_dropped` and `data_exclusion_script`.

**Suggested change:** define this field (or fields) in CONTRACT §3 so the leaderboard can carry it.

### C2. Truth parameterisations the RsNLME spec cannot express
**Severity: medium (question for a contract decision) — guaranteed MISSING rows on this engine.**

- Transit followed by a separate Ka, an estimated stage count, time-varying CL and dose-dependent F
  have no spec axis.
- On this rung, 10 of 16 truth parameters are MISSING for any submission that follows the RsNLME
  methodology.

**Question for a contract decision:** should MISSING parameters that no engine axis can express be
reported separately from parameters the workflow chose not to fit?

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture | high | Decide on a time-varying-CL axis; until then, force low elimination confidence when the time signature is localised |
| A2 | Architecture | medium | Add dose-dependent F as an alternative for the AUC/dose cue, with the SAD terminal-slope check |
| B1 | Tooling | medium | Raise the default `-cores`; note serial runs before b1995b2 |
| B2 | Tooling | low | Freeze tooling during blinded runs, or record the commit range |
| B3 | Tooling | medium | Emit a Jacobian-corrected −2LL for log-additive fits |
| B4 | Tooling | low | Make the VPC output directory replicate-specific |
| B5 | Tooling | low | Trim the loess-excursion statistic to the bulk PRED range |
| B6 | Tooling | low | Document the pandoc path and execution-policy flag |
| C1 | Contract | medium | Add data-exclusion fields to run_meta |
| C2 | Contract | medium | Separate engine-inexpressible MISSING rows from unfitted ones |
