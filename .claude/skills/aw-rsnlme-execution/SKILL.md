---
name: aw-rsnlme-execution
description: How to fit a benchmark candidate with the Certara RsNLME / NLME engine on this Windows machine — the declarative spec grammar, the PowerShell launcher, the dataset-to-NLME data translation, exit codes including the plausibility gate, and the conformant-output adapter. Load this whenever a fitting workflow writes, runs, summarizes or simulates a candidate (engine `rsnlme`, methodology version `v7`), in any of the four architectures. The step → command table lives in `aw-engine-selection`.
---

# Fitting a benchmark candidate on RsNLME

Everything an architecture does — EDA, proposing a structural panel, ranking candidates, scoring
against sealed truth — is engine-independent in design. Only three verbs are engine-bound:
**write a model**, **run the engine**, **parse the result**. This skill covers those three.

Load it alongside the shared layer listed in `aw-engine-selection` §2 — EDA, the candidate panel,
the diagnostic thresholds, VPC methodology, output and scoring.

## 0. The pipeline

```
datasets/<run-id>/input/<run-id>.csv          (blinded, read-only)
  -> scripts/rsnlme/nm_to_nlme_data.R         translate dataset conventions -> NLME
  -> <tag>.yaml                               declarative candidate spec
  -> scripts/run_rsnlme.ps1                   the ONLY sanctioned way to invoke the engine
  -> fit_summary.yaml + theta.csv + omega.csv + Overall.csv + dmp.txt
  -> submissions/scripts/rsnlme_to_outputs.R  -> output/parameters.csv + run_meta.yaml
```

Never call `Certara.RsNLME::fitmodel()` directly from an ad hoc `Rscript -e`. The launcher holds
the R binary resolution, the renv bypass, the core clamp and the engine-version declaration; a
hand-rolled call silently loses all four.

## 1. Prepare the data

Translate first.

```powershell
Rscript --no-init-file scripts\rsnlme\nm_to_nlme_data.R `
  --in datasets\<run-id>\input\<run-id>.csv `
  --out <analysis-dir>\<run-id>.csv
```

This is **mandatory, not a convenience**. Five benchmark dataset conventions are wrong for the
NLME engine, and each one fails *silently* — the fit succeeds and the numbers are wrong:

| Convention | What the engine does with it |
|---|---|
| Dose row carries `DV = 0`, `MDV = 1` | Reads an observed concentration of zero at each dose time |
| Observation row carries `AMT = 0` | Reads a zero-dose event at every sample time |
| Repeated dosing compressed into `II` + `ADDL` | **Fits as though only the first dose were given** — RsNLME's column mapping has no `ADDL` or `II` term at all |
| Several analytes stacked in one `DV`, told apart by `DVID` | One `observe()` reads one column, so the analytes are **pooled into a single concentration** |
| Censored rows carrying an imputed `DV` (commonly `LLOQ/2`) | M3 reads the limit **from the observation column**, so it censors against the wrong limit |

The script blanks the first two, expands the third into explicit dose rows, pivots the fourth to
one column per analyte (`DV1`, `DV2`, …), and for the fifth writes the LLOQ into the observation
column. It records every change in `<stem>_translation.yaml`, so a reviewer can confirm the fitted
data and the shipped data are the same data.

### Censoring needs an explicit instruction

The LLOQ convention **cannot be inferred** — `LLOQ/2` is indistinguishable from a genuine low
measurement by inspection — so the translator refuses rather than guesses. Say which it is:

| Flag | Use when |
|---|---|
| `--lloq-col LLOQ` | the dataset carries a per-record limit (auto-detected from `LLOQ`/`LOQ`) |
| `--lloq 0.15` | one limit applies to every censored record |
| `--blq-dv-convention half-lloq` | `DV` already holds `LLOQ/2` and should be doubled |
| `--blq-dv-convention lloq` | `DV` already holds the limit itself |

Censored rows coded `MDV = 1` are **refused**: that is M1 (excluded), and un-excluding them is a
modelling decision, not a translation.

**What is still refused, because no translation can fix it.** `nm_to_nlme_data.R` and
`fit_candidate.R` both stop (via `scripts/rsnlme/nlme_data_guard.R`) when dose rows carry a
**negative** `RATE`, or when dose rows go to more than one `CMT`. A negative `RATE` is a modelled
rate/duration code (`-2` = rate from `R1`, `-1` = duration from `D1`): the value lives in the model
code, not in the dataset, so there is nothing to map and it would fit as a bolus. Record it in
`EXPLORE.md` and halt as an unrecoverable error under `aw-autonomous-execution`. Never drop or edit
columns to get past it. Dose `CMT` is not checked against the candidate's route: an IV candidate on
depot-coded data is a legitimate hypothesis.

A **positive** `RATE` is supported — see "Infusion" in §2.

Expect the row count to grow a lot where dosing was compressed — a multiple-dose rung has gone from
roughly 2,800 rows to roughly 29,000, nearly all of the increase being expanded dose rows. That is
normal and is not a data-quality problem. Read the figure for *your* dataset out of
`<stem>_translation.yaml` rather than comparing against another rung's.

## 2. Write a candidate

The spec is the candidate definition: one YAML file per candidate, named `<tag>.yaml`, living in the
candidate's run directory. It is declarative on purpose — the vocabulary is the benchmark's own
(`first-order`, `michaelis-menten`), and `fit_candidate.R` translates it to `pkmodel()` arguments
through exhaustive maps. **An unrecognised value stops the run rather than falling back to a
default**, so a typo cannot quietly fit a different model than the one proposed.

```yaml
tag: base-1cmt-oral-prop          # must match the directory and the .pml the driver writes
data: <run-id>.csv                # resolved relative to the run directory
columns:                          # dataset column names, NOT engine term names
  id: ID
  time: TIME
  dose: AMT
  dv: DV
  # rate: RATE                    # infusion. Defaults to the RATE column when the data has
                                  #   one, so you only write this to RENAME it
  # duration: DUR                 # the same infusion coded as a LENGTH instead of a rate;
                                  #   defaults to DUR. Naming either one suppresses the
                                  #   search for the other — a dose point takes one
  # blq: BLQ                      # censoring indicator for M3 — see `residual.bql`
structure:
  n_cmt: 1                        # 1 | 2 | 3 — disposition compartments, excluding depot
  absorption: first-order         # intravenous | first-order | transit | zero-order |
                                  #   sequential
  n_transit: 0                    # REQUIRED when absorption: transit; whole number >= 1
  parameterization: clearance     # clearance | micro | macro | macro1
  elimination: linear             # linear | michaelis-menten | linear-plus-mm
  tlag: false
  closed_form: true               # see the cost model below — this is the expensive switch
residual:
  model: proportional             # additive | proportional | log-additive | combined | power
  sd: 0.2                         # NOTE: a standard deviation, not a variance
  # bql: true                     # censored (M3) likelihood; requires columns.blq
  # aql: 150                      # upper quantification limit, as a NUMBER not a flag.
                                  #   Fixed limits only and generated-PML routes only —
                                  #   see the trap below before reaching for it
iiv:
  params: [Cl, V, Ka]             # engine parameter names
  block: false                    # true = full covariance block over every params entry
  # block_params: [Cl, V]         # block over a subset, the rest diagonal (not with block: true)
  values: [0.09, 0.09, 0.09]      # omega variances, one per params entry, in params order
initial_estimates:
  tvCl: 5
  tvV: 50
  tvKa: 1
engine:
  method: FOCE-ELS                # the benchmark default
  num_iterations: 1000
  ode: MatrixExponent             # ignored when closed_form: true; DVERK for stiff nonlinear
  fast_optimization: InnerAD
  std_err: Sandwich               # standard-error step, set explicitly (the FOCE-ELS default)
```

Notes that cost a run if missed:

- **`columns:` takes dataset column names.** The driver resolves the engine's own term names from
  `modelVariableNames()` at build time, because the engine's casing is inconsistent (`id` and
  `time` are lowercase, while `A1`, `Aa` and `CObs` keep their case) and hardcoding either spelling
  breaks `colMapping`.
- **Supply an initial estimate for every structural parameter the structure implies.** A 2-cmt
  model has `tvV2` and `tvCl2`; Michaelis-Menten has `tvVmax` and `tvKm`. Anything omitted silently
  starts at the engine default of 1, which for `tvVmax`/`tvKm` is what sent a probe fit drifting to
  a negative Michaelis constant.
- **`tvVmax`, `tvKm` and `tvTlag` have a lower bound of 0**, set by the driver on both build paths.
  An estimate sitting at 0 is a boundary hit; read it as evidence against that term, not as a value.
- **Infusion is derived from the data, not asked for.** If the dose rows carry a positive `RATE`
  (or a positive `DUR`), the driver turns it on and maps it; you cannot forget it. This is
  deliberate — a dose term with no rate mapping is a *bolus*, which converges, reports a plausible
  `Cl`, and biases `V`. Measured on a 1-hour infusion: `V` +10 %, OFV 665 points worse, no warning
  (`scripts/rsnlme/tests/infusion_rate_recovery.R`).
  Three traps follow. **(a)** On the built-in path the infusion is **not visible in the `.pml`** —
  it lives in the column mapping, so the provenance file shows a bare `dosepoint(A1)` while
  `cols1.txt` shows `dose(A1<-"AMT", "RATE")`. Check `fit_summary.yaml`'s `infusion:` field, not
  the `.pml`. **(b)** `absorption: zero-order` and `sequential` are **refused** with a rate column,
  because their dose point already spends its `duration` slot on an estimated `DurZero`, and PML
  allows rate or duration, not both. That is a real modelling conflict, so the driver names it
  rather than dropping one silently. **(c)** A **rate and a duration are the same fact written two
  ways**, and the engine takes one: `pkmodel(isDuration=)` creates `A1_Rate` *or* `A1_Duration`,
  never both. Naming either `columns.rate` or `columns.duration` selects it and stops the search
  for the other, so a dataset carrying both columns is fine once the spec has said which. Only
  when the spec names *neither* and both columns carry values is it refused — nothing has said
  which the study used, and precedence would silently fit the wrong regimen wherever they
  disagree. The two spellings fit identically when both are correct: Cl and V agree to four
  decimals on the same study (`scripts/rsnlme/tests/duration_aql_support.R`).
- **`residual.bql: true` silently changes the estimation method, and that outlives the run.**
  `observe(..., bql)` is a censored normal CDF — not Gaussian — so the FO family cannot evaluate
  it. The driver switches `FOCE-ELS` to `Laplacian`, prints a `NOTE`, and records both
  `method_requested` and `method_override` in `fit_summary.yaml`. **An M3 fit's `-2LL` is not
  comparable with a non-M3 fit's**, so never rank a censored candidate against an uncensored one
  on OFV. Expect the residual error to drop sharply when M3 replaces an imputed `LLOQ/2` — in the
  driver's own end-to-end check `CEps` went from 0.236 to 0.096 on the same data. That is the
  imputation bias leaving, not a better model.
- **The UPPER limit (`aql`) is not the mirror image of `bql`, and writing it as though it were
  produces a model that looks censored and is not.** Three measured facts, all on RsNLME 3.2 /
  TDL5 26.9.1.1. **(a)** A bare `observe(..., aql)` parses and builds, but the model exposes **no
  mappable indicator term** — its mapping list stays `CObs, A1, time, id`, where the `bql`
  equivalent gains `CObsBQL`. `colMapping()` rejects `CObsAQL`, `CObsUQL` and `AQL` alike, so a
  **per-record** upper limit cannot be expressed at all. **(b)** `residualError()` has no `isAQL`
  argument — `isBQL`, `staticLLOQ` and the per-endpoint `{Obs}BQL` arguments are the whole
  censoring surface — so the **built-in `pkmodel()` path cannot censor from above at any limit**.
  **(c)** Bare `aql` nonetheless clears `allowgaussianfit`, exactly as `bql` does. Put together,
  that is a trap rather than a limitation: write `aql` meaning "censor these flagged rows" and
  you get a clean build that costs you the FOCE family and censors nothing. The driver therefore
  refuses `columns.aql` outright, requires `residual.aql` to be a **number**, and refuses it on
  the `pkmodel()` routes; only a fixed limit on a generated-PML route is passed through, as a
  literal in the PML. The spelling is `aql`, never `uql`.
- **OMEGA blocks.** `block: true` correlates every `iiv.params` entry. For a block over a subset,
  e.g. CL–V only, use `block_params: [Cl, V]`; the other etas stay diagonal, and the test is on
  1 df instead of 3. `values` is one variance per `params` entry either way, and block covariances
  start at a correlation of 0.1. A full block also accepts the engine's native lower triangle,
  row-wise (6 values for 3 parameters). Any other count stops the run and names the expected one.
  `block_params` needs `values`, because an unset eta would start at a variance of 1.0.
  `fit_summary.yaml` reports the contract's `iiv_structure` (`diagonal` / `block` / `mixed`);
  copy that into `structure.yaml`, not `omega_block`, which is `no` for a subset block.
- **`elimination: linear-plus-mm`** is parallel linear + Michaelis–Menten,
  `Cl·C + Vmax·C/(Km + C)`. It is the nonlinear candidate nested with linear (at `Vmax = 0`), so
  compare it with linear by LRT. `michaelis-menten` is pure MM and is not nested with linear. The
  engine's `pkmodel()` can't build the mixed form, so it is generated as PML (the same path as
  transit). Available with `intravenous`, `first-order`, `transit`, `zero-order` and `sequential`
  absorption, clearance parameterization only, without `tlag`. It needs initial estimates for
  `tvCl`, `tvVmax` and `tvKm`, and it forces the ODE solver. With `michaelis-menten` or
  `linear-plus-mm` and no `engine.ode`, the driver uses DVERK, because `MatrixExponent` solves
  linear systems only.
- **`fit_summary.yaml` reports `elimination` in the contract's spelling** (`linear` /
  `michaelis_menten` / `mixed`), with the spec value as `elimination_engine`. Copy the contract
  value into `structure.yaml`, because the scorer string-matches it.
- **`tlag: true` and `elimination_comp: true` are refused on every generated-PML route**
  (transit, zero-order, sequential, linear-plus-mm). The generator emits neither, and it used
  to drop the flags silently.
- **No covariate section exists, by design.** Covariates are out of benchmark scope.
- **Transit, zero-order and sequential absorption are all available**, and none of them goes
  through `pkmodel()` — that constructor has no option for any of the three. `fit_candidate.R`
  routes them to `textualmodel()` with PML generated by `scripts/rsnlme/pml_absorption.R`, using
  explicit `deriv()` chains and `dosepoint(..., duration =)`. Nothing about
  declaring them differs: same spec file, same launcher, same outputs.
  - **`absorption: transit`** is a real Savic chain, written as explicit ODEs, and needs
    `n_transit:`. It emits `n_transit + 1` compartments in series — the transit compartments plus
    an absorption compartment — all emptying at `Ktr = (n_transit + 1) / MeanDelayTime`, with
    **no `Ka`**. That is Savic's parameterisation exactly, so the fitted `MeanDelayTime` is a mean
    transit time in hours. Verified against the engine's own `transit()` built-in: the two agree
    to 0.0004 %, and the explicit chain fits ~1.5× faster.
    - `n_transit` **must be a whole number ≥ 1**, and counts **transit compartments**, as in the
      paper — the emitted chain is one compartment longer. Fractional counts are refused: the
      chain is emitted as `deriv()` statements, so there is nothing to interpolate.
    - `estimate_n_transit: true` is **refused**. The stage count is the number of emitted ODEs,
      so it is structural. Fit `transit3` / `transit5` as separate candidates and compare them on
      OFV.
    - Do **not** put an eta on the stage count, and do not expect it in `theta.csv` — it is a
      literal in the emitted `Ktr`, not a parameter. Put the IIV on `MeanDelayTime`.
    - Use the Savic convention above and state it in `structure.yaml`'s `notes:`. Never compare
      your `MTT` with another submission's: a fitting run reads only its own run directory.
  - **`absorption: zero-order`** infuses straight into the central compartment over `DurZero`,
    with **no depot** — so the structure has no `Ka`, and the dose maps to `A1`, not `Aa`.
  - **`absorption: sequential`** fills the depot at a constant rate over `DurZero`, and the depot
    then empties first-order at `Ka`. The **whole dose, with no split** — that is the benchmark's
    definition of `sequential`, so do not fit a split/parallel model and call it sequential.
  - **`DurZero` is a model parameter, so these need NOTHING added to the dataset.** Do not go
    looking for a `RATE` column and do not conclude a zero-order structure is unfittable because
    the blinded CSV has no rate information. Give `tvDurZero` an initial estimate on the scale of hours.
  - All three force the **ODE solver**, so budget them like any other ODE candidate, not like a
    closed-form one.
  - Supported with `parameterization: clearance`, `n_cmt` 1–3, linear, Michaelis-Menten or
    linear-plus-mm elimination, no `tlag`, and additive / proportional / combined / log-additive
    residual error. Anything
    outside that refuses with a message naming what is supported — it does not silently fall back.
  - **A duration that collapses toward zero is a finding, not a bug.** Fitted against bolus-like
    data, `tvDurZero` runs to the boundary (measured: 0.065 h on zero-order, 1.7e-08 with `tvKa`
    at 48 on sequential — both degenerating to a bolus, within 0.2 of each other on −2LL). The
    plausibility gate then refuses the fit for having no standard errors, which is correct. Read
    that as evidence against the structure, and do not report it as a converged zero-order model.
- **No Gamma, Weibull or inverse-Gaussian absorption.** The engine has them (`delayInfCpt()`
  distributed delays), but the contract's `absorption` values have no entry to score them, so the
  spec refuses them. A Savic transit chain is `absorption: transit`.

## 3. Run it

```powershell
powershell -File scripts\run_rsnlme.ps1 -spec <tag>.yaml -rundir <run-directory> -cores 4
```

- `-spec` is the **bare filename**, resolved inside `-rundir`.
- `-cores` defaults to 4 and is clamped to `logical - 1`.
- `-parallelMethod` defaults to `LOCAL_MPI`; pass `None` to isolate a suspected MPI/path problem.
  On a run directory with spaces the launcher switches to serial (`None`, 1 core) by itself —
  MPI cannot take the path, and the core count never changes the estimates.
- `-DryRun` builds the model and writes the PML without estimating — use it to check a spec
  cheaply before spending 37 minutes.

The driver writes `<tag>.pml` (the human-readable model, this engine's reviewable artifact) and
writes `fit_summary.yaml` **last**, so its absence means the fit did not finish even on exit 0.

**Stopping your own run.** The driver writes its R process ID to `<rundir>\.rsnlme.pid` at start,
for both fits and VPCs. Use `taskkill /PID (Get-Content <rundir>\.rsnlme.pid) /T /F`, which also
ends the engine processes it spawned. Never use a path-glob process filter: it can kill another
architecture's concurrent run.

### Exit codes

| Code | Meaning | What to do |
|---|---|---|
| 0 | Converged and passed the plausibility gate | Proceed |
| 1 | Execution failure (spec error, build failure, engine error) | Report the failure mode; read `out.txt`, `err1.txt`, `compilelog.txt` |
| 2 | Reported success but `fit_summary.yaml` is missing | Treat as failed |
| 3 | Non-converged return code (engine `RetCode` 4 or 5+, **not** 2 or 3 — see §4a) | Report it. A different set of initial estimates is a legitimate second attempt |
| 4 | **Converged but unusable** — see §4b | Report the candidate as unusable; do not promote it. RetCode 3 never causes exit 4 — it is a successful convergence, recorded under `fit_notes` only |

These codes only reach you because the launcher routes failures through its `Fail` helper.
`Write-Error` under `$ErrorActionPreference = "Stop"` raises a *terminating* error, so the script
aborts before its `exit <code>` and PowerShell returns **1 for everything** — which silently
collapsed 3, 4 and "spec not found" into one indistinguishable code. If you add a failure path to
`run_rsnlme.ps1`, use `Fail "<message>" <code>`, never `Write-Error`.

**Do not read the exit code through a PowerShell wrapper that sets `$ErrorActionPreference =
"Stop"`.** The engine writes ordinary progress chatter to stderr (`Using MPI host with 16 cores`),
which PowerShell turns into a `NativeCommandError`; under `Stop` your *wrapper* aborts at that line
and reports **1**, discarding the launcher's real code. Measured: the same two fits that report 1
through such a wrapper actually exit **0** (usable) and **4** (gate). A `1` you did not expect is
more likely your own wrapper than a launcher failure — confirm by reading `fit_summary.yaml`'s
`usable:` field, or re-run via `cmd /c "powershell -NoProfile -File ... > nul 2>&1"`.

## 4. Read the result — converged and usable

`RetCode` misleads in **both** directions.

### 4a. `RetCode` 1, 2 and 3 all mean converged

`Overall.csv`'s `RetCode` is the optimizer's UNCMIN termination code, and the engine's own
`nlme7engine.log` states the mapping outright: **"1,2,3 = probable success, 4 = maxiterations
reached"**.

| Code | Meaning | Converged? |
|---|---|---|
| 1 | Relative gradient ≈ 0 | yes — cleanest |
| 2 | Successive iterates within step tolerance | **yes** |
| 3 | Last global step found no lower point | **yes** — usable like 1 and 2; noted in `fit_notes`, never a quality flag |
| 4 | Iteration limit exceeded | no |
| 5+ | Diverging / unbounded | no |

**Do not test `RetCode == 1`.** That reads 2 and 3 as failures, and the cost is real: a fit with CV%
of 3–6% on every theta, a condition number of 13 and the engine printing "Convergence achieved" was
reported as non-converged. On an earlier scored run the architecture discarded a structural
candidate outright on this misreading, and spent further fits re-trying a candidate that had
converged the first time. `fit_candidate.R` uses `CONVERGED_CODES <- 1:3` and `rsnlme_to_outputs.R` matches it; if you add a third reader,
match it too.

### 4b. A converged fit is still not necessarily a usable one

**`RetCode 1` is not a statement that the estimates are usable.** A saturable-elimination probe once
returned `RetCode 1` while reporting a *negative* Michaelis constant, a central volume of
45,325 L, a residual-error term of 7.06e+59, a blank standard error for every parameter and
`Condition = NA`.

So `fit_candidate.R` records the engine's verdict (`converged`) **and a separate usability verdict
computed from the estimates** (`usable`, `quality_flags`): non-finite values, non-positive
structural parameters, magnitudes above 1e6, and an all-blank `Stderr` column (the covariance step
failed).

**Read `usable`, not `converged`, before you rank or promote a candidate.** A flagged candidate is
reported as unusable; it is not silently re-parameterised or re-fitted, because that is a modeling
call (failed runs are reported, not silently fixed).

Where to read each quantity:

| You want | RsNLME |
|---|---|
| Objective function | `fit_summary.yaml: neg2ll`, `Overall.csv: -2LL` |
| Final estimates | `theta.csv` (fixed), `omega.csv` (random) |
| Standard errors | `Stderr` column of `theta.csv`, `omega_stderr.csv` |
| Convergence | `return_code` **in 1–3**, and `usable` |
| Shrinkage | `Overall.csv: EpsShrinkage`, `Eta.csv` |
| Individual predictions | `residuals.csv`, `posthoc.csv` |

## 5. Write conformant output

```powershell
Rscript --no-init-file submissions\scripts\rsnlme_to_outputs.R `
  --run <candidate-run-dir> --out <output-dir> --rid <run-id> `
  --arch <architecture> --model <your-own-model-id> --methodology-version v7
  # add --replicate <N> for replicate N >= 2 of a repeated cell
```

`--model` is **the LLM's own model id** (e.g. `claude-opus-5-5`), not the candidate tag — it is
part of the leaderboard key. It **refuses to write anything** for a fit whose `usable` is false or
whose `fit_summary.yaml` predates the plausibility gate; `--allow-unusable-fit` overrides that for
the one legitimate case — deliberately submitting a documented failure so the leaderboard records
that the architecture failed this rung — and the flags travel into `run_meta.yaml` either way.

The remaining `output/` files (`structure.yaml`, `fit-report.Rmd`, `tokens_trail.csv`) are written
exactly as `aw-submission-output` describes. Put the `<tag>.pml` into `output/control/` — **and
alongside it `residuals.csv`, `Eta.csv`, `omega.csv` and `theta.csv`**, which are what the fit
report's diagnostics read (§6).

**Copy `structure.absorption` from `fit_summary.yaml` verbatim into `structure.yaml`.** Three
vocabularies are in play and they disagree: the spec says `zero-order`, the engine says
`ZeroOrder`, and the sealed truth says `zero_order`. The scorer compares this axis with a **raw
string match** — no canonicalizer — so the engine spelling scores a miss on an axis you got right.
`fit_summary.yaml` therefore reports the **contract** spelling in `absorption`, keeping the engine
name beside it in `absorption_engine` for provenance only. Never put `absorption_engine` in
`structure.yaml`, and never translate the spelling yourself.

## 6. Diagnostics sources

The engine computes every quantity the diagnostics need and writes them to:

| Report needs | Source |
|---|---|
| DV / PRED / IPRED / CWRES / IWRES | `residuals.csv` (time is `IVAR`, **not** `TAD`) |
| Per-subject ETAs | `Eta.csv` (named `nCl`, `nV`, …) |
| Eta shrinkage | `omega.csv` `Shrinkage` row |
| Model file | `.pml` |

`submissions/scripts/rsnlme_diagnostic_tables.R` loads those into a table with columns ID, TIME, DV,
PRED, IPRED, CWRES, IWRES and ETA1..n (`read_rsnlme_tab()`) and the shrinkage vector
(`read_rsnlme_eta_shrinkage()`). `source()` it and plot from those two objects, both for
per-candidate panels during selection (`aw-structural-candidate-panel` §1d) and in the fit report.

**Eta shrinkage.** The engine's `omega.csv` `Shrinkage` row is SD-scale, `1 − sd(ηᵢ)/√ωᵢᵢ` with
the population SD (divide by n). `read_rsnlme_eta_shrinkage()` recomputes the same formula from
`Eta.csv` and keeps the engine row in the `engine_reported` attribute as a cross-check.

## 7. VPC simulation

No second model is written: the fitted model is re-simulated in place by
`Certara.RsNLME::vpcmodel()`. Replicates, binning, promotion and how to read the plot are in the
`aw-vpc` skill.

```powershell
powershell -File scripts\run_rsnlme.ps1 -Mode vpc -rundir <candidate-run-dir> `
  [-replicates 1000] [-seed 1234] [-bins 0] [-stratify DOSE] [-predCorrection none]
```

The driver writes `vpc/<tag>_vpc_data.rds` (ID, TIME, REP, DV, DVSIM, PRED, DOSE, DOSE_TIME, TAD,
time-constant covariates), then renders it with `vpc_render.R` (`aw-vpc`): `eqcut` bins (`-bins 0` = the
design's observations per subject, clamped 4–20), TAD on multi-dose data, prediction correction
when `-predCorrection` is not `none`, stratification on `-stratify`. Re-render with other choices
straight from the `.rds` (`aw-vpc` §2) — no new simulation. The same `.rds` feeds the in-run QPC
(`aw-vpc` §5a), which `rsnlme_to_outputs.R` writes to `output/vpc/qpc_stats.csv`.

A VPC is a **post-fit** step: `-Mode vpc` needs no `-spec` and fails if the run directory holds no
`fitmodel_*.rds`. It writes `vpc_summary.yaml` last, so that file's presence means the VPC finished;
`rsnlme_to_outputs.R` keys `vpc_performed` off it.

**Four traps, all of which produce a plausible-looking and entirely wrong VPC.** Every one is
handled by `scripts/rsnlme/vpc_candidate.R`; the point of listing them is that a hand-rolled
`vpcmodel()` call hits all four silently.

1. **A fitted model object does not carry its own results.** `vpcmodel()` simulates from the
   estimates the *model* holds, and the saved fit's `model` element still holds the **initial**
   estimates. Observed in practice: a saved model still reporting its round-number starting guesses
   for `tvCl`, `tvV` and `tvKa` while the fit itself had moved every one of them substantially — so
   the VPC would have been of the starting guess, not of the fit. The driver re-applies the fitted
   thetas, `CEps` and omegas, **reads them back, and
   refuses to simulate if any did not take**; the applied values are recorded in `vpc_summary.yaml`.
2. **`binningMethod` defaults to `"none"`**, which makes every distinct observation time its own
   bin — the first run of this driver returned 593 bins with `Bin_Min == IVAR == Bin_Max`.
3. **`quantilesSecondaryValues` defaults to empty**, which returns `QE = "--"`: observed percentiles
   with no simulated interval around them, i.e. **no VPC bands at all**.
4. **`outputPRED` defaults to `FALSE`**, so `PRED` and `COR_FACTOR` come back as `"."` and a
   prediction-corrected VPC cannot be computed downstream.

Bands are computed by `vpc_render.R` **from `predcheck0` (observed) + `predout` (replicate-level
simulated)**, not read out of the engine's `predcheck1`/`predcheck2` tables. The engine simulates
unstratified and uncorrected; binning, stratification and prediction correction all happen at render
time. `predout` is `n_replicates` stacked copies of `predcheck0` carrying a `REPLICATE` column; tidyvpc matches by **position**, so the driver
sorts on `REPLICATE` and asserts replicate 1 aligns with the observed records by time before
building anything.

Cost: **~15–45 s for 100 replicates** on a closed-form fit of a small rung — cheap enough to run on
the selected model as a matter of course. An ODE candidate scales like its fit.

A VPC does **not** count against the fit budget (`aw-autonomous-execution` §3 exempts it). It is a
diagnostic on an already-selected model, like rendering GOF plots.

## 8. Output-adapter conventions

1. **`-2LL` is this engine's objective function.** `run_meta.yaml` records
   `final_ofv_definition: neg2ll_rsnlme`. Compare ΔOFV only between candidates of the same run.
2. **`CEps` is a standard deviation.** The output adapter squares it into a variance and propagates
   the error by the delta method (`se(var) = 2·|sd|·se(sd)`), which doubles the reported RSE. On a
   combined model the proportional SD `tvCMultStdev` is a fixed effect in the engine but goes into
   `parameters.csv` as a SIGMA labelled `prop-err`, next to `CEps` as `add-err`.
   **Parameter labels are the adapter's job** (`submissions/scripts/rsnlme_labels.R`). Peripheral
   compartments are labelled by role (`VP`, `VP2`, `Q`, `Q2`), not by number. Never rename them by hand.
3. **`methodology_version` is `v7`, `engine` is `rsnlme`, and `rsnlme_version` is
   `RsNLME <version>`.** The scorer checks the engine version against its canonical map, and
   `rsnlme_version` is part of the leaderboard dedup key.
4. **Shrinkage** is SD-scale (population SD), as in §6.

## 9. Cost model and what counts against the fit budget

Budget before you propose a panel.

Measured across benchmark rungs ranging from ~40 to ~400 subjects, at 8–16 MPI cores. Deliberately
stated by **solver class rather than by rung**, so that budgeting here cannot double as a hint about
any particular rung's candidate panel:

| Candidate class | Solver | Wall clock |
|---|---|---|
| 1-cmt, linear elimination, any route | closed form | **~30–45 s** |
| VPC, 100 replicates, on a closed-form fit | closed form | **~15–45 s** |
| 1-cmt, saturable elimination | ODE | **~2–6 min** |
| 2-cmt, saturable elimination | ODE (DVERK) | **~35–40 min** |

Note what the spread does **not** track: **dataset size is not the driver at this scale** — a rung a
sixth the size of another took slightly *longer* on a comparable closed-form candidate. Compartment
count matters only via the solver it forces: the 1-cmt and 2-cmt nonlinear candidates differ by
~10x, but both are ODE, while a closed-form candidate on the same data is ~70x faster than the
2-cmt ODE one. The boundary that costs is **closed-form vs ODE**. Set
`closed_form: true` wherever the structure admits it. Saturable elimination and other genuinely
nonlinear structures force the ODE solver and cost accordingly — fit them when the panel reasoning
calls for them, with the time cost stated up front rather than discovered.

### What counts against the fit budget on this engine

The ceiling is **30 estimation runs** (`aw-autonomous-execution` §3). The unit is an **estimation
run, not a candidate**, so one candidate can consume several slots. One `fitmodel()` call = one
estimation run. Counting rules:

| | Counts |
|---|---|
| Each candidate's `fitmodel()` call | **yes** |
| A retry after a failure or termination | **yes** |
| The all-candidates-failed recovery candidate | **yes** |
| Each perturbed-start confirmation re-fit | **yes** |
| A fit that converged somewhere bad, hit a bound, or tripped the plausibility gate | **yes** — if `theta.csv` holds final estimates, it estimated |
| `vpcmodel()` | no — post-fit simulation |
| A fit that dies before completing iteration 0 (no estimates written) | no |

`rsnlme_to_outputs.R` writes the count itself (`submissions/scripts/fit_count.R`): every
`fit_summary.yaml` under `analysis/` with a finite `neg2ll`. Check it against your own fit log.

**The trap is the fifth row.** This engine returns `RetCode 1` for fits with a
negative Michaelis constant and no standard errors (§4), so a run that the plausibility gate
correctly refuses as `usable: no` still **produced estimates and still counts**. "Unusable" is not
"free". Log every attempt in `EXPLORE.md` either way — exempt from the cap is not exempt from the
record.
