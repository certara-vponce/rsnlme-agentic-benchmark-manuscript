# Run findings: single-react / dataset2-r1

Run summary: 11/30 estimation fits, 7/7 structural, params 4 PASS / 1 FAIL / 5 MISSING (see
`self-assessment.md` for the scored misses). Items below are what the run exposed about the
architecture, tooling and contract. None was applied in-session.

## A — Architecture / methodology

### A1. EDA and the candidate panel give opposite defaults for the residual-error domain, and the Jacobian comparison then contradicted the EDA's choice
**Severity: medium — the domain choice is decision-shaping and here was settled by tooling (B1), not by the stated rules.**

`aw-eda-pmx` §4 recommends LTBS once the DV spans more than 2–3 orders of magnitude (this rung:
6.86). `aw-structural-candidate-panel` §1 says "Start with proportional error on the natural scale",
with LTBS as the alternative. The run followed the EDA, fitted the panel in the log domain, then
fitted the winning structure in the natural domain. After the Jacobian correction
(2·Σlog DV = −339.29), natural-scale proportional was **12.2 OFV better** at equal parameter count
(−15.29 vs −3.06), and the structural estimates agreed within 10%. The skills give no rule for which
domain a run should *start* in when they disagree, and no rule for choosing between two domains of
the same class once both are fitted, apart from §5's Jacobian note.
**Suggested change:** reconcile the two skills on one default, and add to panel §6 an explicit
domain-selection rule (e.g. "same class, both fitted → Jacobian-corrected OFV decides unless
minimization fails").

### A2. The RsNLME cost model overstates the 2-cmt ODE cost by ~50×, which can talk a run out of the 2-cmt + MM candidate
**Severity: medium — the biologic panel row already discourages 2-cmt + MM, and an inflated cost estimate compounds that.**

`aw-rsnlme-execution` §9 lists "2-cmt, saturable elimination, ODE (DVERK) ~35–40 min".
Measured on this rung (40 subjects, 520 obs, serial on a path with spaces): `base-2cmt-iv-linmm-logadd`
took **41.1 s** and its perturbed re-fit a similar time. The 1-cmt MM fit took 18.9 s. The run
fitted D anyway under `aw-autonomous-execution` §2.4, and D turned out formally significant
(ΔOFV 14.2). A run that budgeted on wall clock would plausibly have skipped it.
**Suggested change:** restate §9 as a range with the dataset size it was measured on, or as
"seconds to minutes at ≤ 1000 obs".

## B — Tooling

### B1. A RetCode-3 fit confirmed from a perturbed start has no sanctioned path to VPC or output
**Severity: high — it changed which fitted model was submitted.**

`aw-rsnlme-execution` §3 (exit code 4): "when the banner says NEEDS CONFIRMATION … re-fit from a
perturbed start and rank the candidate if that fit agrees." `base-1cmt-iv-linmm-prop` (RetCode 3,
−2LL −15.28904) and its perturbed re-fit (RetCode 3, −15.2891) agree, so the candidate was rankable.
Both `fit_summary.yaml` files still say `usable: no`. Downstream:
- `run_rsnlme.ps1 -Mode vpc` refused it: "fit_summary.yaml reports usable: no … pass
  --allow-unusable-fit to document the failure."
- `rsnlme_to_outputs.R` would refuse it too (lines 105–125); its only override labels the
  submission a failed fit.
Nothing records "confirmed by perturbed start", so the skill's ranking permission has no effect on
the tools. In this run that pushed the submission to the log-domain fit even though the
natural-domain fit was better on Jacobian-corrected OFV (A1).
**Suggested change:** add a confirmation mechanism (e.g. `--confirmed-by <rundir>`, or a
`confirmed_by:` field the driver writes after comparing −2LL and estimates) that flips
`usable: yes` for the RetCode-3-only case. Accept it in `vpc_candidate.R` and `rsnlme_to_outputs.R`.

### B2. Orchestrator snippets invoke `.ps1` scripts without `-ExecutionPolicy Bypass` and fail on this machine
**Severity: low — it fails loudly on the first call.**

`powershell -NoProfile -File .claude/scripts/append_token_row.ps1 …` (verbatim from the workflow)
failed: "running scripts is disabled on this system". Every `.ps1` call in the run (the token helper,
`run_rsnlme.ps1`) needed `-ExecutionPolicy Bypass`.
**Suggested change:** add `-ExecutionPolicy Bypass` to the snippets in the orchestrators and in
`aw-rsnlme-execution` §3/§7.

### B3. The renv library for R 4.6 is nearly empty, so every R step ran against the user library
**Severity: medium — the reproducibility promise of renv is not in force for any run on this machine.**

With renv active: `PKNCA`, `ggplot2`, `dplyr`, `tidyr`, `ragg`, `rmarkdown` all `FALSE` ("One or
more packages recorded in the lockfile are not installed"). Every script (EDA knit,
`nm_diagnostic_plots.R`, `rsnlme_to_outputs.R`, scorer) ran with `--no-init-file` against
`C:/Users/…/R/win-library/4.6` + the system library. Package versions are therefore whatever that
library holds, unrecorded in the submission.
**Suggested change:** `renv::restore()` for R 4.6 on this machine, or record `sessionInfo()` package
versions in `run_meta.yaml`.

### B4. The `pandoc` on PATH (Strawberry Perl, 2.5) is too old for rmarkdown; the EDA skill does not say where a usable one is
**Severity: low — it fails loudly.**

`rmarkdown::render` failed with "pandoc version 2.8 or higher is required" using
`<strawberry-perl>/bin/pandoc` (2.5). It succeeded with
`RSTUDIO_PANDOC = C:/Program Files/RStudio/resources/app/bin/quarto/bin/tools`. `aw-submission-output`
§4 documents the RStudio search, but `aw-eda-pmx` §5.2/§6 (the first knit of a run) does not.
**Suggested change:** move the `RSTUDIO_PANDOC` recipe into `aw-eda-pmx` and reference it from both.

### B5. `-Mode vpc` reuses the same output filenames per candidate, so a 200-replicate render sits beside a 1000-replicate `.rds`
**Severity: low — `manifest.csv` carries `n_replicates`, but the PNG name does not.**

Running the 200-replicate finalist VPC and then the 1000-replicate final VPC in the same run
directory overwrote `<tag>_vpc_data.rds` and `vpc_stats_*`. It left
`vpc_<tag>_overall_npc.png` from the 200-replicate run next to the 1000-replicate data. The
200-replicate QPC survived only because it was written to a separate filename by hand
(`qpc_stats_200.csv`; outputs copied to `vpc200/`).
**Suggested change:** include the replicate count in VPC artifact names, or write per-replicate-count
subdirectories.

### B6. The §1c-ii jitter test cannot discriminate on a slow-declining (mAb, days-scale) profile
**Severity: low — it returned an honest null, but the skill reads it as a verdict.**

Within-bin ρ(log DV, deviation) = −0.004 (p = 0.95) at nominal ≤ 4 d. With a terminal t½ of
5–9 days and ≤ 10% relative jitter, the expected within-bin signal is far below the 17% residual
noise, so the test has no power either way. `aw-eda-pmx` §1c-ii presents the test as decisive.
**Suggested change:** add a power pre-check (expected Δlog DV = slope × deviation vs residual SD)
and report "uninformative" when it fails.

## C — Scoring and contract

### C1. A full-TMDD truth on a free-drug-only design guarantees 5 MISSING parameters for any methodology-compliant submission
**Severity: medium — the parameter-recovery axis on this rung measures the truth's parameterization, not the workflow.**

`aw-structural-candidate-panel` §1a item 3 says not to fit a full target-mediated model on
free-drug-only data (not identifiable), and the contract accepts `tmdd.approximation: mm`. The
score report lists `theta_t0`, `theta_kdeg`, `theta_kint`, `theta_kon`, `theta_koff` as MISSING,
and VMAX/KM as unmapped. A submission following the prescribed methodology cannot score any of
these. The leaderboard then reads "5 of 10 MISSING" as if the run had under-modelled.
**Suggested change (contract-level decision):** either (a) derive MM-equivalent truth quantities
(e.g. the Vmax and Km implied by the truth TMDD parameters at its own baseline) for rungs that declare
`approximation: mm` acceptable, or (b) mark these truth parameters `not_identifiable_by_design` so
they are excluded from MISSING counts.

### C2. SIGMA recovery against the simulation value penalizes any reduced-model submission
**Severity: low — it is a design question, not a defect.**

`sigma_prop_1` FAIL (+68.9%). Any approximation of the true structure (here MM for full TMDD,
with IIV only on CL/V) moves unexplained variability into residual error. The natural-domain fit
gave nearly the same SD (0.251 vs 0.260), so this is not a domain artifact.
**Suggested change:** consider reporting SIGMA bias as informational (not PASS/FAIL) on rungs whose
truth structure is outside the identifiable model class, consistent with C1.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| B1 | Tooling (RsNLME driver/adapter/VPC) | high | Add a perturbed-confirmation mechanism that makes a confirmed RetCode-3 fit usable for VPC and output |
| A1 | Methodology (EDA vs panel skill) | medium | One default residual domain plus an explicit same-class domain-selection rule |
| A2 | Tooling docs (`aw-rsnlme-execution` §9) | medium | Re-measure and restate the 2-cmt ODE cost (41 s, not 35–40 min) |
| B3 | Environment (renv) | medium | Restore the renv library for R 4.6, or record package versions in run_meta |
| C1 | Contract/scorer | medium | Decide how full-TMDD truth is scored against an MM-reduced submission |
| B2 | Orchestrator snippets | low | Add `-ExecutionPolicy Bypass` to the `.ps1` invocations |
| B4 | House-style / EDA skill | low | Document the RSTUDIO_PANDOC path where the first knit happens |
| B5 | VPC driver | low | Put the replicate count in VPC artifact names |
| B6 | EDA skill §1c-ii | low | Power pre-check before reading the jitter test |
| C2 | Scorer | low | SIGMA bias informational when the truth is outside the identifiable class |
