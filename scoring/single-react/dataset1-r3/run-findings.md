# Run findings: single-react / dataset1-r3

Clean scored run (7/7 structural, 5/5 parameters PASS, 11/30 fits). The findings below are tooling and
architecture friction seen while executing it. None caused a scored miss.

## A — Architecture

### A1. Single-react has no shared EDA implementation, so each replicate writes its EDA from scratch
**Severity: medium — replicate-to-replicate variation in the EDA feeds straight into which candidates get fitted.**

`aw-eda-pmx` §6 says "there is no dedicated EDA script", so this run wrote a ~400-line
`analysis/eda-report.Rmd` from nothing (three render iterations: an NCA estimability-guard trip, a
duplicate-page autoprint bug, then an added chunk). The structurally decisive cue here was a mildly
concave day-1 log profile (median-profile t½ 11.6 h over 0–6 h vs 7.6 h over 6–24 h). The first-pass
phase split (0–2 h vs 4–24 h) **missed it**: both windows read ~8 h because the 0–2 h window is
noise-dominated. It was caught only by eyeballing `04b-day1-log` and adding a curvature chunk. A
replicate that does not happen to look would not cue the nonlinear candidate at panel-design time. On
this run the panel would then have relied on §6.2b, which does not fire because the winner adds no
compartment. Across the 5+ replicates of this cell, that makes the `Nonlinear-elimination candidate:`
provenance partly a property of ad hoc EDA code, not of the architecture.

**Suggested change:** ship a shared, parameterised EDA Rmd (or at least the §1c integrity block, the
§3.0 binning, the §3.7 NCA and a monotone-profile curvature screen) under `aw-eda-pmx/scripts/`, so
replicates differ in interpretation, not in what was computed.

### A2. No standard linearity cue for single-dose-level designs
**Severity: low — the panel skill already demands a nonlinear candidate when cued; the gap is in producing the cue.**

With one dose level, block C (dose normalisation) is skipped and §4's elimination-linearity bullet
says "untestable". But within-subject concentration-dependence of the log slope (concave vs convex
day-1 profile, and trough accumulation vs the first-interval λz, §3.7a) is still observable and is the
only cue that separates "saturable" from "+1 compartment" here. §3.3b's phase-slope decomposition is
scoped to non-monotone profiles only.

**Suggested change:** add a monotone-decline curvature screen to `aw-eda-pmx` §3.3. Per-subject
`log DV ~ t + t²` over the first rich interval, with counts of concave and convex subjects and
significant ones. Read it beside §3.7a.

## B — Tooling

### B1. The orchestrator's token-trail snippet fails under the default execution policy
**Severity: medium — the very first trail append (`-Init`) errors, and a run that does not notice would ship `tokens_scope: partial`.**

`powershell -NoProfile -File .claude/scripts/append_token_row.ps1 …` (single-react orchestrator,
"Token-trail helper") failed with *"running scripts is disabled on this system"*. It worked only with
`-ExecutionPolicy Bypass` added. The same applies to `scripts/run_rsnlme.ps1` invoked via
`powershell -File` (the `aw-rsnlme-execution` §3 command), which this run also had to call with
`-ExecutionPolicy Bypass`.

**Suggested change:** add `-ExecutionPolicy Bypass` to every `powershell -File` snippet in the
orchestrators and engine skills, or document the required machine policy in `scripts/check_setup.ps1`.

### B2. `pandoc_available()` returns TRUE for a pandoc that `render()` then refuses
**Severity: medium — the EDA render fails at the last step, and the EDA skill gives no remedy.**

PATH resolves `<strawberry-perl>/bin/pandoc` (version 2.5).
`rmarkdown::pandoc_available()` printed TRUE, but `rmarkdown::render()` failed: *"pandoc version 2.8
or higher is required"*. `scripts/check_setup.ps1` tests only `pandoc_available()`, so it passes on
this machine. `aw-submission-output` §4 carries the `RSTUDIO_PANDOC` fix (RStudio's
`resources/app/bin/quarto/bin/tools`), but `aw-eda-pmx` §6, the first render in every run, does not.
Also, the renv project library is incomplete (`One or more packages recorded in the lockfile are not
installed`; `rmarkdown`, `dplyr`, `PKNCA` are missing there). Every R call therefore needed
`--no-init-file`.

**Suggested change:** make `check_setup.ps1` test `pandoc_available("2.8")`, and add the
`RSTUDIO_PANDOC` line to `aw-eda-pmx` §6. Separately, flag the renv/lockfile drift for a maintainer
`renv::restore()`.

### B3. A second VPC on the same candidate silently overwrites the finalist-screen VPC
**Severity: medium — the 200-replicate QPC that decided the finalist comparison is destroyed unless the agent copies it out first.**

`run_rsnlme.ps1 -Mode vpc -replicates 1000` on the chosen model writes to the same `<run>/vpc/`
filenames (`*_vpc_data.rds`, `vpc_stats_*`, `manifest.csv`, `qpc_stats.csv` via `write_qpc.R`) and the
same `vpc_summary.yaml` as its earlier `-replicates 200` run. The panel skill §1c requires both runs
on the winner. This run preserved the 200-rep artifacts only by copying them by hand to
`analysis/base-1cmt-iv-prop/vpc200/`. Otherwise `EXPLORE.md`'s `qpc` column (0.169) would have no
backing file.

**Suggested change:** put the replicate count in the VPC artifact names (or in a `vpc_<n>/` subdir),
and have `write_qpc.R` default its `--out` to match.

### B4. `rsnlme_to_outputs.R` writes `n_vpc_candidates: 1` when two finalists were VPC'd
**Severity: low — a contract field is wrong by default and must be hand-corrected.**

Both finalists (`base-1cmt-iv-prop`, `1cmt-iv-linmm-prop-km3`) carry a `vpc_summary.yaml`, but the
adapter seeded `n_vpc_candidates: 1`. This run corrected it to 2 by hand. The adapter already scans
`analysis/` for `fit_summary.yaml` (`fit_count.R`), so it could count `vpc_summary.yaml` files the
same way.

**Suggested change:** derive `n_vpc_candidates` from the distinct candidate directories under
`analysis/` that hold a `vpc_summary.yaml`.

### B5. Linear+MM fits land on different optima depending on the Km start, and the first one fails the gate
**Severity: low — handled by the panel's ODE retry rule, but that rule's trigger ("Km far from the observed range") did not obviously apply.**

Km start 7 mg/L gave Km → 20.5, −2LL 1228.13, no SEs (exit 4). Km start 3.4 gave Km 0.375,
−2LL 1225.91, usable; a perturbed start reproduced it. A start of 7 is within the observed range
(0.03–19 mg/L), so the retry was only defensible as "near the median". The flat Km likelihood is
itself the finding, but a run that read §4 strictly would have recorded the saturable candidate as
unusable and never ranked it.

**Suggested change:** in `aw-structural-candidate-panel` §4, make one Km-at-median retry standard
for any saturable candidate that fails the gate, whatever its initial Km.

## C — Scoring and contract

### C1. "Never fitted → low" conflicts with axes fixed by the documented design
**Severity: low — affects calibration statistics, not scores.**

`absorption` on an IV-bolus dataset (README: "IV bolus, CMT=1, no depot") was never fitted as an
alternative, because no alternative is meaningful. Read literally, `aw-submission-output` §2 forces
`low`. This run declared `high` and stated the design fact in `basis:`. The same question arises for
`multi_analyte`/`cellular_kinetics` on a single-DVID small molecule. Different runs will resolve it
differently, which adds noise to the `confidence_struct` calibration.

**Suggested change:** a contract-level ruling. Either allow `high` when the axis value is fixed by the
README/design (with a required `basis:` citation), or make the scorer treat design-fixed axes as
uncalibrated.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | EDA (single-react, all archs) | medium | Ship a shared EDA Rmd so replicates differ in reading, not in computation |
| A2 | EDA skill §3.3 | low | Add a monotone-profile curvature screen for single-dose-level designs |
| B1 | Orchestrator snippets / launcher | medium | Add `-ExecutionPolicy Bypass` to every `powershell -File` snippet |
| B2 | Env check / EDA skill | medium | `check_setup.ps1`: require pandoc ≥ 2.8; add `RSTUDIO_PANDOC` to `aw-eda-pmx` §6; renv restore |
| B3 | `run_rsnlme.ps1 -Mode vpc` / `write_qpc.R` | medium | Name VPC artifacts by replicate count so the 1000-rep run doesn't overwrite the 200-rep screen |
| B4 | `rsnlme_to_outputs.R` | low | Count VPC'd candidates from `vpc_summary.yaml` files |
| B5 | Panel skill §4 | low | Make one Km-at-median retry standard for a gate-failed saturable fit |
| C1 | Contract §3.1a | low | Rule on confidence for design-fixed axes |
