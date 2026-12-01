---
name: aw-vpc
description: Visual predictive check (VPC / pcVPC) methodology for RsNLME fits — when a VPC runs, how many replicates, how to bin, how to render and stratify with tidyvpc (vpc_render.R), what to promote into a submission's output/vpc/, what a VPC cannot show, and how to read the plot. Load this whenever a fitting workflow runs a VPC on a fitted candidate (the final choice per the candidate-panel skill, or on request). The simulation step is §7 of `aw-rsnlme-execution`.
---

# Visual predictive check (VPC / pcVPC)

A VPC runs on an already-fitted model: at the final choice between the remaining candidates
(`aw-structural-candidate-panel` §1c), or when a VPC is requested. It never refits, and it
does **not** count against the fit budget (`aw-autonomous-execution` §3).

**Simulate once, prepare once, render many times.** Changing the stratification or the pcVPC flag
never requires repeating the simulation.

## 1. The pipeline

| Phase | Tool |
|---|---|
| Simulate | `scripts/run_rsnlme.ps1 -Mode vpc` — `vpcmodel()` in place (`aw-rsnlme-execution` §7) |
| Prepare | `scripts/rsnlme/vpc_candidate.R` → `<run>/vpc/<tag>_vpc_data.rds` |
| Render + stats | `vpc_render.R` (§2), called by `vpc_candidate.R` and re-runnable by hand |

Binning, x-axis, stats file, PNG and `manifest.csv` all come from `vpc_render.R`, so every
re-render in §2 works on the prepared `.rds`.

## 2. Render a plot (cheap, repeat as needed)

```
Rscript .claude/skills/aw-vpc/scripts/vpc_render.R --data <the prepared _vpc_data.rds> --strat DOSE --pc TRUE
```

Reads only the prepared `.rds` — no dataset, no engine re-run. Call again with a
different `--strat`/`--pc`/binning for another plot from the same data. The `tidyvpc` pipeline lives
in `references/vpc_template.R`, which is sourced and never opened.

Flags: `--data` (required), `--strat` (comma-separated columns, e.g. `"DOSE,SEXF"`; omit for
unstratified), `--pc` (default `FALSE`), `--dvid` (required iff the data has >1 `DVID`),
`--bin-method` (default `eqcut`; also `ntile`, `breaks`, `centers`, any `classInt` method),
`--bin-count` (default: observations per subject, clamped to 4–20), `--bin-breaks` (with
`--bin-method breaks`), `--max-bin-share` (default 0.25), `--xvar` (`auto` default: `TAD` when a subject has more than
one dose, else `TIME`; or force `TIME`/`TAD`),
`--log-x`/`--log-y`, `--xlab`/`--ylab`, `--out`, `--title`.

- **`TAD` for multi-occasion dosing** (the `auto` default picks it). Absolute `TIME` superimposes every dosing interval's
  profile; two candidates 1235 OFV points apart looked indistinguishable that way. `TAD` is computed when the
  data are prepared; rows with no prior dose are dropped from a `TAD` render.
- **`eqcut`, never `jenks`, is a correctness choice.** `jenks` minimises within-bin variance of the
  time values, so on dense-early / sparse-late sampling it folds the whole absorption phase into one
  bin (measured: 309 of 593 observations), where early over- and under-prediction cancel. The bias
  always under-reports misfit (`median_miss` 0.375 under `jenks` vs 0.625 with design breaks on the
  same fit). A bin holding more than `--max-bin-share` of a stratum triggers a loud warning — read it
  before quoting any misfit number.
- Default `--out` and `.rds` names carry the model stem, so candidates sharing `analysis/vpc/` cannot
  overwrite each other.

Each call appends a row to `analysis/vpc/manifest.csv` and prints a confirmation card (PNG path,
stratification, replicates, bin method, actual bin count, bin × stratum cells, N, DVID, x variable,
axis scales, any over-full-bin warning).

## 3. Replicate count and binning

| Situation | Guidance |
|---|---|
| First pass / sanity check | 100 replicates |
| Finalist screen — QPC for selection (`aw-structural-candidate-panel` §1c) | **200**, on the launcher's default seed for every finalist |
| Default, and the chosen model's promoted VPC | **1000** |
| Deliberately cheaper intermediate look | 300, stated as reduced |
| Sparse, trough-only sampling | Breaks at the nominal times rather than an automatic method |
| Dense-early / sparse-late PK (typical PK designs) | `eqcut`, or breaks at nominal times. Never `jenks` |
| Time axis spanning > 2 decades | `--log-x`; binning is unaffected |
| LTBS fit (DV on the log scale) | Set `--ylab` — nothing else says the axis is log-DV |
| Multi-occasion dosing | `TAD` (the `--xvar auto` default) |

**Why 1000.** Sufficient for most purposes, and since the simulation never refits, model complexity
is no reason to use fewer (Byon et al., *Population Pharmacokinetic Analysis Guidance*, CPT:PSP
appendix). Fewer matters most where the tails carry the question. State the count used.

**Percentiles follow observations per bin** (same source). At 10–20 per bin, an 80 % interval
(10th–90th) is more informative than 90 %; 90 % needs > ~100 per bin, 95 % > ~200. Below those
counts, "no points outside the band" carries little information.

**Binning rules** (same source): bins contiguous; each nominal sampling time near the middle of its
bin; never one bin across the absorption phase. Too few bins dilutes the comparison, too many empties
them. For trough-only data consider another independent variable (e.g. time since first dose).

## 4. Common tidyvpc failure modes

| Symptom | Likely cause | Remedy |
|---|---|---|
| Jagged / erratic bands | Too few replicates | More replicates; re-simulate |
| A bin empty for a stratum | Empty stratum × bin cell | Coarser `--bin-count`, or `--bin-breaks` |
| A stratum with very few subjects | Small-N stratum, not misfit | Note the instability; don't over-interpret |
| Degenerate / non-monotonic bin edges | Sparse or irregular schedule | `--bin-breaks` at the nominal schedule (`input/README.md`) |
| ">1 DVID values ... `--dvid` was not given" | Multi-analyte data | Pass `--dvid <analyte>`; never combine analytes |
| "pcVPC requested but ... no PRED column" | `--pc TRUE` without `PRED` | Re-run the VPC (`-Mode vpc`) on the correct fitted run |

## 5. Output convention and promotion

- **Scratch:** `submissions/<arch>/<run-dir>/analysis/vpc/` — the prepared `.rds`, every PNG, and
  `manifest.csv` (one row per render: file, model, strat, pc, dvid, n_obs, n_replicates, bin_method,
  n_bins, n_bin_cells, log_x, log_y, cov_p05/p50/p95, stats_file, caption). `n_bins` is the per-stratum
  count actually produced; `n_bin_cells` is bins × strata. An architecture that runs a VPC per
  candidate uses `analysis/<tag>/vpc/`. PNG and `.rds` are gitignored, CSVs tracked, on both paths.
- **Naming:** `vpc_<model>_<strat>_<npc|pc>[_dvid<n>][_tad].png`, `<strat>` = `overall` or the
  lowercased stratification columns joined by `-`. On multi-`DVID` data `_dvid<n>` is appended
  automatically; with an explicit `--out`, put the analyte in the name yourself.
- **`vpc_stats_*.csv` carries `strat_by` and `strat_level`**, which is what makes the panel skill's
  "confined to a single small-N stratum" carve-out answerable from the file.
- **Promotion is required once a VPC was performed for the model being finalized:** copy the
  representative PNG(s) into `output/vpc/`, the matching `manifest.csv` row(s) into
  `output/vpc/manifest.csv`, **and the `vpc_stats_*.csv` those rows name** — the scorer pools the
  stats file for the `vpc_cov_p05/p50/p95` leaderboard columns; the manifest is only its fallback.
  **Never promote the prepared `.rds`** (a multi-megabyte cache). Set `run_meta.yaml`'s
  `vpc_performed: true` (`CONTRACT-v1.md` §3.3). The fit report's VPC section renders only when
  `output/vpc/` exists. On RsNLME, `rsnlme_to_outputs.R` keys `vpc_performed` off `vpc_summary.yaml`.
  This rule governs what happens once a VPC was performed; whether one is required on every
  submission is a separate requirement (`vpc_performed` is still optional in CONTRACT §3.3).

## 5a. QPC — `output/vpc/qpc_stats.csv`, written in-run

Every submission with a VPC of its final model carries `output/vpc/qpc_stats.csv`: the Quantitative
Predictive Check (`tidyvpc::qpcstats()`), one row per analyte. The rules are fixed in
`submissions/scripts/qpc.R`, not chosen per run: prediction-corrected, **unstratified**, `eqcut` bins
counted from the blinded input, `TIME` for single-dose and `TAD` for multi-dose designs. So it is
computed from the prepared `.rds`, never from a render, and the render's own pc/strat/bin choices do
not affect it.

- **Automatic:** the output adapter (`rsnlme_to_outputs.R`) writes it when the final model's
  `<stem>_vpc_data.rds` exists in `<run>/vpc/` or `analysis/vpc/`, and prints a
  `QPC not written: …` note otherwise.
- **By hand**, if the final VPC ran after the adapter:
  ```
  Rscript --no-init-file submissions/scripts/write_qpc.R `
    --data <the final model's _vpc_data.rds> --rid <run-id> `
    --out submissions/<arch>/<run-dir>/output/vpc/qpc_stats.csv
  ```
- Compute it on the **1000-replicate** VPC of the model you submit, never on another candidate's.
- It is operational, never scored (CONTRACT §5): it lands on the leaderboard, and moves no verdict.

## 6. What a VPC does not do

- **Rank or choose candidates by itself.** It builds, runs and plots; its QPC enters the choice
  last, as the tie-breaker among finalists — the panel skill's §1c/§6.
- **Detect over-parameterization — it actively misleads about it.** More parameters give a better
  VPC, so an ill-conditioned model can look excellent (Byon et al.). Condition number, correlations
  and RSE (`aw-fit-diagnostics` §3–§5) are the only checks; a good VPC never answers a
  condition-number flag.
- **Give a predictive distribution for a future trial.** Parameters are fixed at the estimates, so
  uncertainty is not propagated (same source).
- **Handle BLQ censoring** (`tidyvpc::censoring()`) — out of scope; inputs are used as-is.
- **Modify the fitted model, or read `truth/`** — the simulation always writes a new file, and stays
  inside the blinding boundary.

## 7. Reading the plot

Acceptance is a comparison, not a threshold (Byon et al.):

- Observed and simulated **median / trend** resemble each other bin by bin — the structural read.
- Roughly **(100 − x) %** of observations fall outside the x % interval — the variability read. Far
  fewer means variability is overstated; far more, understated.
- Outside points are **balanced** above and below.
- Outside points are **scattered in time**, not clustered in one bin — a cluster is local misfit even
  when the count looks right.

A VPC is good at showing a model is inadequate and poor at localizing which component is wrong, and
it shows covariate misspecification only when stratified on that covariate. Use `--pc TRUE` when the
model carries covariate effects, or when stratifying enough to answer the question would leave too
few observations per cell; it costs the original concentration scale on the y axis.
