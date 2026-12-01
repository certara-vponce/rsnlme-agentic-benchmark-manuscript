# Artifact Contract

The interface between the three sides of the benchmark: the **datasets** (an input bundle plus a sealed
truth), the **workflows** (read the input bundle, write a submission), and the **scorer**
(`submissions/scripts/score_submission.R`: reads a submission and the sealed truth, writes a score report
and one leaderboard row).

Current instrument: methodology version `v7`, scorer version `1.20.0`, engine RsNLME 3.2.0. All
machine-readable artifacts are YAML or CSV.

---

## 1. Directory layout

```
datasets/<run-id>/
  input/                  # given to the workflow
    README.md             #   study design: molecule, dosing, sampling
    <run-id>.csv          #   analysis dataset
    dps.xlsx              #   column definitions, units, BLQ handling
  truth/truth.yaml        # sealed; read only by the scorer (section 4)

submissions/<architecture>/<run-id>-r<N>/
  analysis/               # scratch: candidate models and exploration; the scorer ignores it
  output/                 # the conformant set the scorer reads
    control/              #   final model (.pml, parameter and fit-summary files)
    structure.yaml        #   section 3.1
    parameters.csv        #   section 3.2
    run_meta.yaml         #   section 3.3
    fit-report.Rmd        #   section 3.4 (and the rendered .html)
    tokens_trail.csv      #   section 3.5
    vpc/                  #   VPC summaries of the final model

scoring/<architecture>/<run-id>-r<N>/   # score_report.md
leaderboard/leaderboard.csv
```

**Conformance:** a submission missing an `output/` file, or whose `structure.yaml`, `parameters.csv` or
`run_meta.yaml` fail validation, fails validation and is not patched.

**Run id:** `dataset<k>` (`dataset1` to `dataset4`, the manuscript's dataset numbers). The CSV file name
equals the run id.

**Submission directory name:** `<run-id>-r<N>` (`dataset4-r4`), where N is the analysis run number (1 to n)
within that dataset and architecture, as numbered in the manuscript. The `run_id` inside `run_meta.yaml`
is the bare dataset id, because it resolves the truth; its `replicate` equals N. The methodology version
(`v7`) and engine are recorded in `run_meta.yaml`, not in the directory name.

---

## 2. Blinding

- A workflow reads only `datasets/<run-id>/input/`.
- `truth/` is read only by the scorer, which finds the truth through `run_meta.yaml:run_id`.
- A fitting run is fully autonomous: once an architecture and a run id are chosen it reaches a scored
  submission with no human input. The limit is a fit budget of 30 estimation runs per analysis run.

---

## 3. Submission artifacts (`output/`)

### 3.1 `structure.yaml`

The declared model structure, compared field by field with the `structure:` block of `truth.yaml`
(same schema).

```yaml
schema_version: 1
model:
  n_cmt: 1                    # disposition compartments of the dosed parent species,
                              #   excluding depot and transit; not the ODE state count
  n_cmt_per_analyte: ~        # optional {analyte: int}, when species differ; not scored
  absorption: first_order     # none | first_order | zero_order | sequential | transit
  n_transit: 0                # only meaningful when absorption is transit; not scored
  elimination: linear         # linear | michaelis_menten | mixed
  tmdd:
    present: false
    approximation: none       # none | full | qss | wagner | mm | irreversible; not scored
  multi_analyte:
    present: false
    analytes: []              # when present: one entry per analyte (below)
  cellular_kinetics:
    present: false
  iiv:
    terms: [KA, CL, VC]
    structure: diagonal       # diagonal | block | mixed
  residual:
    model: proportional       # additive | proportional | combined | log_additive (scored class)
    domain: natural           # natural | log (declared, not scored)
confidence:                   # all required; high | medium | low
  overall: medium
  elimination: low
  tmdd: low
  multi_analyte: high
  cellular_kinetics: high
  n_cmt: medium
  absorption: low
  residual: medium
  basis: ""                   # optional free text
notes: ""
```

**`n_cmt`** counts the disposition compartments of the dosed parent species, excluding depot and
transit compartments, on both the submission and the truth side.

**`residual`:** the class (`model`) names the variance structure on the natural scale; the `domain` is the
scale the error acts on. Additive error on a log-transformed DV is `proportional` with `domain: log`.
`log_additive` is treated as equivalent to `proportional` when `domain: log`. Only the class is scored.

**`confidence`:** the workflow's own certainty, written before scoring and never revised after it.
`high` means an alternative on that axis was fitted and rejected on a clear margin; `medium` means the
declared value is better supported but the margin is modest or the diagnostics mixed; `low` means the data
cannot separate the alternatives, or no candidate exercising that axis was fitted. An axis that was never
tested is `low`. A missing or malformed block gives a conformance warning in the score report.

**`multi_analyte.analytes`** (required when `present: true`) has one entry per analyte:

```yaml
analytes:
  - name: conjugated_adc      # the submission's own name
    role: conjugate           # conjugate | payload | total_antibody | naked_antibody | parent | metabolite
    label_qualifier: C        # token used in this submission's parameter labels
```

The role names the quantity the model predicts for that observation. The scorer matches species-qualified
parameters only through a declared `label_qualifier`; without one, those parameters are reported
`unmapped`.

### 3.2 `parameters.csv`

One row per estimated or fixed parameter.

| Column | Type | Notes |
|---|---|---|
| `param_type` | enum | `theta` \| `omega` \| `sigma` |
| `index` | int | 1-based within type |
| `name` | string | parameter name |
| `label` | string | label used for mapping to truth; may be empty |
| `estimate` | num | final estimate |
| `scale` | enum | required on every theta row: `natural` \| `log`, the scale `estimate` is on |
| `se` | num | standard error; empty if no covariance step |
| `rse_pct` | num | 100 * se / abs(estimate); empty if no `se` |
| `fixed` | bool | `TRUE` if the parameter was fixed in the fit |

`scale` is the workflow's declaration, never the scorer's inference. Truth is compared on the natural
scale, so a `log` estimate is exponentiated before comparison. A theta row whose `scale` is missing or not
one of the two values is reported `scale undetermined`, is not scored, and is counted in `n_unscored`.
Omega and sigma rows carry `natural` (variances are compared as they are). Only non-fixed parameters are
scored.

### 3.3 `run_meta.yaml`

```yaml
schema_version: 1
run_id: dataset4               # required: resolves datasets/<run_id>/truth/truth.yaml
architecture: council          # single-react | council | orchestrator-workers | evaluator-optimizer
model: claude-opus-5-5         # model that drove the fitting agent
rsnlme_version: RsNLME 3.2.0   # engine version
methodology_version: v7        # set at directory creation, must agree with the directory suffix
git_commit: "d066cd0"          # repository state the run executed against
engine: rsnlme
replicate: 2                   # 1 unless the cell is repeated; agrees with the -r<N> suffix
wall_clock_sec: 3191
n_rsnlme_runs: 25              # estimation runs that counted against the fit budget
tokens_total: 86568291         # including cache reads and sub-agents
tokens_scope: complete         # complete | main_thread_only | partial | unrecorded
converged: yes
minimization_problems: no
covariance_step: successful    # successful | aborted | omitted | unknown
condition_number: 502.7        # empty if the covariance step failed
vpc_performed: yes
n_vpc_candidates: 4
final_ofv: -641.27
final_ofv_definition: neg2ll_rsnlme
engine_return_code: 3
fit_tag: A-2cmt-transit15-comb-pert
quality_flags: []
eta_shrinkage_pct: {nCl: 6.41, nV: 10.21}
dv_ipred_corr: 0.9747
n_observations: 476
n_subjects: 74
vpc_replicates: 1000
vpc_seed: 1234
vpc_pred_correction: none
vpc_band_estimator: tidyvpc
```

- `engine_return_code` 1, 2 and 3 all mean the engine converged. A converged fit can still be unusable
  (for example a negative Michaelis constant with no standard errors); accept a fit on the `usable`
  flag in `fit_summary.yaml`, not on the return code.
- `converged` alone is not a quality statement; `covariance_step` and `minimization_problems` qualify it.
- `tokens_scope`: a fan-out architecture may record `complete` only if it added in every sub-agent's
  reported usage; otherwise record `main_thread_only`.
- `methodology_version` and `git_commit` are set when the directory is created and never backfilled.

### 3.4 `fit-report.Rmd`

A human-readable R Markdown report (not machine-scored). Contents: run and data provenance, parameter table with RSE, GOF
diagnostics, VPC if produced, convergence and shrinkage notes, session info. The `.Rmd` source and its
rendered `.html` are both shipped.

### 3.5 `tokens_trail.csv`

Columns `step`, `input_tokens`, `output_tokens`, `cumulative_tokens`.

---

## 4. Sealed truth (`datasets/<run-id>/truth/truth.yaml`)

```yaml
schema_version: 1
run_id: runNN
modality: small_molecule_iv
time_unit: hour
n_subj: 0
structure:                    # same schema as the model: block of structure.yaml
  n_cmt: 1
  absorption: none
  n_transit: 0
  elimination: linear
  tmdd: {present: false, approximation: none}
  multi_analyte: {present: false, analytes: []}
  cellular_kinetics: {present: false}
  iiv: {terms: [CL, VC], structure: diagonal}
  residual: {model: proportional}   # class only
fixed_effects_natural:        # canonical parameters the thetas are compared against
  cl: 0.0
  vc: 0.0
omega_diagonal:               # IIV variances
  etalcl: 0.0
  etalvc: 0.0
omega_blocks: []
residual_registry_override:   # sigma targets
  prop_cv: 0.0
  add_sd: ~
```

The example values are placeholders. Without a `structure:` block the scorer reports structural recovery
as not scorable.

---

## 5. Scoring

### 5.1 Structural recovery

Fraction of these seven fields of `structure.yaml:model` equal to the truth: `n_cmt`, `absorption`,
`elimination`, `tmdd.present`, `multi_analyte.present`, `cellular_kinetics.present`, `residual.model`.
Exact match per field; no partial credit. IIV terms, `residual.domain`, `n_cmt_per_analyte`, `n_transit`,
`tmdd.approximation` and `multi_analyte.analytes` are not compared.

### 5.2 Parameter recovery

Per parameter: relative bias `100 * (estimate - truth) / abs(truth)`, RSE, and 95% Wald CI coverage.
Parameters are matched to truth by label first, then by a positional convention, and
through a cached `analysis/mapping.yml` where one exists; the mapping method is reported.

| Family | PASS | WARN | FAIL |
|---|---|---|---|
| theta | abs(bias) < 20% | < 50% | else |
| omega | abs(bias) < 30% | < 80% | else |
| sigma | abs(bias) < 25% | < 60% | else |

A proportional-error sigma is compared with `prop_cv^2`. Truth parameters with no counterpart in the
submission are counted in `n_missing`; parameters excluded from scoring are counted in `n_unscored`. An
empty comparison set is reported in words ("no parameter was compared against truth; this is not a pass"),
never as a pass.

### 5.3 Leaderboard row

`leaderboard/leaderboard.csv`, one row per analysis run, keyed on **architecture x run-id x model x
methodology_version x rsnlme_version x replicate**. Columns:

- identity: `architecture`, `run_id`, `model`, `rsnlme_version`, `submission_path`, `scorer_version`,
  `methodology_version`, `git_commit`, `engine`, `replicate`
- structure and parameters: `structural_pct`, `confidence_overall`, `confidence_struct`, `n_pass`, `n_warn`,
  `n_fail`, `n_unscored`, `n_missing`, `n_params`, `mapping_confidence`
- fit quality (never scored): `max_abs_bias_pct`, `max_rse_pct`, `max_abs_shrink_pct`, `gof_r2`, `gof_slope`,
  `converged`, `covariance_step`, `minimization_problems`, `final_ofv`
- VPC: `vpc_performed`, `n_vpc_candidates`, `vpc_cov_p05`, `vpc_cov_p50`, `vpc_cov_p95`
- QPC (never scored): `qpc_score` and its six penalties `qpc_pen_cov_med`, `qpc_pen_cov_tail`,
  `qpc_pen_mae`, `qpc_pen_drift`, `qpc_pen_sharp`, `qpc_pen_interval`
- cost: `wall_clock_sec`, `n_rsnlme_runs`, `tokens_total`, `tokens_scope`
- `mechanism_recog`, `confidence_mech`, `param_verdict` and `n_agent_turns` are retired and written as `NA`.

Missing source artifacts give `NA`, never 0. `submission_path` records which directory produced each row;
the scorer refuses to overwrite a row recorded from a different directory unless `--run-id <id>` (file
under its own key) or `--allow-key-reuse` is given. The scorer takes an advisory lock on the leaderboard
file and aborts without writing if it cannot.

**QPC:** the Quantitative Predictive Check summarises one prediction-corrected, unstratified VPC of the
final model as a weighted sum of penalties (`tidyvpc::qpcstats()`; lower is better), read from
`output/vpc/qpc_stats.csv`. From `v7` it also breaks ties among finalists during model selection, so it is
not an independent check of the chosen model.

### 5.4 `scorer_version`

Constant in `score_submission.R`, written into every row and score report. Current: `1.20.0`. The scorer,
not `run_meta.yaml`, owns this field. The scorer checks that the engine matches the one declared for the
instrument version (`v7/rsnlme` = RsNLME 3.2) and refuses a mismatch unless `--allow-engine-mismatch` is
given.

**Methodology version:** a change to a required field, or to what a candidate panel proposes, starts a new
`methodology_version`; rows from different versions are not compared.
