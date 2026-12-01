# Run findings: single-react / dataset1-r1

Scored 7/7 structural, 5/0/0 parameters, 9/30 fits. The run was clean. The items below are friction and quiet-failure risks seen while running it. None caused a scored miss.

## A — Architecture

### A1. Single-dose-level designs carry two conflicting instructions on whether to fit a saturable candidate
**Severity: medium — the same rung can get a different elimination panel depending on which rule a run follows.**

`aw-structural-candidate-panel` §1a says that on a single dose level a saturable model "is generally not identifiable… Do not fit one blindly", and that the run should record the axis as untestable. `aw-autonomous-execution` §2.4 says a named, single-fit probe declined on expected value should be fitted anyway when ≥ 25 % of the budget remains. This run fitted it (EDA trigger T2 named it; 9/30 budget). Within-subject concentrations span > 100-fold, so it is not entirely blind. The result was a marginal χ² pass (ΔOFV −6.45, 2 df) with unidentifiable Vmax/Km, and Km landed at 0.37 vs 20.5 from two starts. The panel §6 "two coherent stopping points" rule resolved it. A run that skipped the probe would have declared linear on assumption; one that read the χ² alone would have declared `mixed`.

**Suggested change:** state in §1a whether within-profile concentration range (as opposed to dose levels) makes the probe legitimate on a single-dose design. Also say that its outcome must go through the §6 identifiability rule, not χ² alone.

### A2. `EXPLORE.md`'s nonlinear-candidate provenance field has no value for a self-elected probe
**Severity: low — the provenance record is approximate.**

The four values (`panel_design`, `post_fit_requirement`, `diagnostic_recommendation`, `not_applicable`) don't cover "fitted as an autonomy §2.4 probe on a conditional EDA trigger with no positive cue". This run used `diagnostic_recommendation` and explained why in a line.

**Suggested change:** add a value such as `budget_probe`, or say which existing value §2.4 probes map to.

## B — Tooling

### B1. The 1000-replicate VPC overwrites the 200-replicate finalist screen of the same candidate
**Severity: medium — the QPC tie-break evidence is silently destroyed unless the run moves it by hand.**

`run_rsnlme.ps1 -Mode vpc` writes `<run>/vpc/<tag>_vpc_data.rds`, `vpc_stats_*.csv`, `manifest.csv` and `<run>/vpc_summary.yaml` with fixed names, whatever the replicate count. The finalist's 200-replicate screen (`write_qpc.R` → `<run>/vpc/qpc_stats.csv`) and the chosen model's 1000-replicate promoted VPC go to the same directory, so the second overwrites the first. This run moved the 200-replicate files to `base-1cmt-iv-prop/vpc200/` by hand first. The `EXPLORE.md` `qpc` value (0.170 at 200 replicates) and the promoted `output/vpc/qpc_stats.csv` (0.184 at 1000 replicates) now come from different files, as they should.

**Suggested change:** make the output directory or file names carry the replicate count (e.g. `vpc_r200/`), or have `-Mode vpc` refuse to overwrite an existing `vpc_summary.yaml` without `-Force`.

### B2. An old pandoc from a Strawberry Perl install shadows RStudio's, and `pandoc_available()` reports TRUE
**Severity: low — it fails loudly, but costs a render cycle.**

`<strawberry-perl>/bin/pandoc` is on PATH. `rmarkdown::pandoc_available()` returns TRUE (no version argument), and `render()` then fails with "pandoc version 2.8 or higher is required". A fallback that only checks availability never triggers. Fixed in-run by setting `RSTUDIO_PANDOC` to `C:/Program Files/RStudio/resources/app/bin/quarto/bin/tools`. `aw-submission-output` §4 already does this for the fit report; `aw-eda-pmx` §6 has no pandoc instruction.

**Suggested change:** add the same `RSTUDIO_PANDOC` line to `aw-eda-pmx` §6, or a shared render helper. Test with `pandoc_available("2.8")`.

### B3. The token-trail snippet fails under the default execution policy
**Severity: low — first call errors, re-run fixes it.**

`powershell -NoProfile -File .claude/scripts/append_token_row.ps1 …` exactly as the orchestrator gives it returned `UnauthorizedAccess` (script execution disabled). It needs `-ExecutionPolicy Bypass`, which `run_rsnlme.ps1` callers already need too.

**Suggested change:** add `-ExecutionPolicy Bypass` to the snippet in all four orchestrators.

### B4. `rsnlme_to_outputs.R` leaves `output/control/` empty, and seeds `n_vpc_candidates: 1`
**Severity: low — easy to miss, and validation catches it only if someone opens the directory.**

After the adapter ran, `output/control/` existed but was empty. `aw-rsnlme-execution` §5 asks for `<tag>.pml`, `<tag>.yaml` and the four diagnostic CSVs there, and the fit report reads them, so the run copied them by hand. The adapter also wrote `n_vpc_candidates: 1` although two candidates (A and F) had 200-replicate VPCs, each with a `vpc_summary.yaml` in its run directory. Corrected by hand to 2.

**Suggested change:** have the adapter copy the control set itself, and count `n_vpc_candidates` from `vpc_summary.yaml` (or `vpc*/`) under `analysis/`.

### B6. The session had no PowerShell tool, only Bash
**Severity: low — friction.**

CLAUDE.md §3 says to use the PowerShell tool and warns about launcher piping through Bash → PowerShell. Only Bash was available, so every launcher and R call went through `cmd //c "powershell …"` or `powershell -Command "& Rscript …"`. Bash's `"\\$t"` quoting turned one loop's paths into literal `$t`, which cost a no-op invocation (3 launches, all died before data load, none counted).

**Suggested change:** document the sanctioned Bash-only invocation form (single-quoted Windows path prefix + `cmd //c`) in `aw-run-r-locally`.

## C — Scoring and contract

### C1. The "never fitted → low" rule and the contract's own example disagree for axes fixed by the design
**Severity: medium — calibration inputs for design-fact axes depend on which reading a run takes.**

CONTRACT §3.1a says an axis with no fitted alternative is `low`. Its illustrative block rates `multi_analyte: high` and `cellular_kinetics: high`, presumably with nothing fitted on either. For an IV bolus into CMT 1 (README), `absorption: none` is a design fact, not a modelling default. This run rated it `high` and gave the reason in `basis:`. A strict reading of the rule gives `low` and puts a "correct but hedged" row into calibration that measures nothing.

**Suggested change:** add an explicit exemption to §3.1a for axes fixed by the documented design (route, analyte count, modality), or say they must be `low` and fix the example.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | candidate panel / autonomy | medium | Reconcile §1a "don't fit MM on one dose level" with §2.4 probe rule; route the outcome through §6 identifiability |
| A2 | EXPLORE template | low | Add a provenance value for §2.4 budget probes |
| B1 | run_rsnlme.ps1 -Mode vpc | medium | Replicate-count-specific VPC output dirs, or refuse to overwrite |
| B2 | EDA render | low | Set RSTUDIO_PANDOC in aw-eda-pmx; test `pandoc_available("2.8")` |
| B3 | orchestrators | low | Add `-ExecutionPolicy Bypass` to the token-trail snippet |
| B4 | rsnlme_to_outputs.R | low | Copy the control set; count n_vpc_candidates from analysis/ |
| B6 | environment docs | low | Document the Bash-only launcher invocation form |
| C1 | CONTRACT §3.1a | medium | Exempt design-fact axes from "never fitted → low", or fix the example |
