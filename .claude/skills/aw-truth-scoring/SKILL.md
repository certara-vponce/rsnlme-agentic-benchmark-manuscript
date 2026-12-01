---
name: aw-truth-scoring
description: Compare a fitted RsNLME run against the sealed `truth.yaml` for a benchmark dataset. Load this in the scoring step of any fitting workflow, asking "did the agent recover the simulating parameters?", or building a recovery-report card. Defines parameter mapping rules, bias and coverage metrics, pass/fail thresholds, the report layout used by `submissions/scripts/score_submission.R`, and the mandatory post-scoring self-assessment reflection written by the workflow itself.
---

# Truth scoring: recovering simulated parameters

The truth is written when the dataset is generated, into the sealed `datasets/<run-id>/truth/truth.yaml`. It is sealed and only read by the scoring engine, never by a fitting workflow. Truth-scoring asks: **how close did the fit get to the values that actually generated the data?** This is the metric `score_submission.R` reports in the benchmark's scoring step to decide if a model is "good enough".

## 1. What's in `truth.yaml`

Produced at dataset generation from the simulating model's `ini({...})` block plus the `residual_registry_override` block (the residual-error values actually applied). Fields:

| Field | Meaning |
|---|---|
| `run_id`, `seed`, `n_subj`, `time_unit` | Provenance — match against the run's expected dataset. |
| `fixed_effects_log_scale` | Parameters as written in `ini()` — names like `lka`, `lcl`, `lvc`. The `l` prefix marks log-scale entries. |
| `fixed_effects_natural` | The same parameters on the natural scale (`exp(log_value)` for entries beginning with `l`). **All THETA comparison happens here** — the estimate is brought onto this scale first, using the submission's declared `scale` (§3). |
| `omega_diagonal` | Map of `etalNAME -> variance` (diagonal omega entries). |
| `omega_blocks` | List of `{params, lower_tri}` for correlated omega blocks. `lower_tri` is row-major lower-triangular. |
| `residual_model` | Per-observation residual structure as the model declared it (`Cc: prop(propSd)`, etc.). |
| `residual_registry_override` | `prop_cv` / `add_sd` / `pd_add_sd_frac` — the residual-error values the generation report actually applied (overrides whatever was in `ini()`). **These are the targets for SIGMA**, not the `propSd` in `fixed_effects_*`. |

## 2. Parameter mapping (truth → submission)

The submission's parameters must be matched to truth names. In order of preference:

1. **Labels.** `rsnlme_to_outputs.R` writes a `label` for every `parameters.csv` row from
   `submissions/scripts/rsnlme_labels.R` (`V`, `CL`, `KA`, `VP`, `Q`, `IIV-CL`, …). Match labels
   case-insensitively against the truth's natural-scale keys (`v` ↔ `vc`, `cl` ↔ `cl`, `ka` ↔ `ka`).
   Common aliases:
   - `V`, `V1`, `VC`  → truth `vc`
   - `VP`             → truth `vp`
   - `CL`             → truth `cl`
   - `Q`              → truth `q`
   - `KA`             → truth `ka`
   - `F1`, `FDEPOT`   → truth `fdepot`
   - `IMAX`, `EMAX`   → truth `imax` / `emax`
   - `IC50`, `EC50`   → truth `IC50` / `EC50`
   - `KIN`, `KOUT`    → truth `kin` / `kout`
   - **Cellular-kinetics landmarks** — `CMAX`, `TMAX`, `ALPHA`, `BETA`, `FOLDX`, `FB` resolve by
     **normalized identity**, not through the alias table; it carries only the near-miss spellings
     (`CPEAK`, `TPEAK`, `FOLDEXP`, `FOLDEXPANSION`). Mechanistic rate constants (`KG`, `RHO`,
     `KGROWTH`, `KDEATH`, `KDEC`) are deliberately **not** aliased onto them: a growth rate is not a
     fold-expansion, and pairing the two would report a bias between different measurements. A
     rate-constant model is unmapped against landmark truth because it fitted different quantities —
     the decision that matters is made earlier, when the parameterization is chosen
     (`aw-structural-candidate-panel` §2).
1a. **Peripheral compartments are labelled by role, not by number.** The mapper has no
   compartment-number aliases for `V2`/`V3`, so the adapter writes `VP`, `VP2`, `Q`, `Q2`
   (`rsnlme_labels.R`), which resolve to truth `vp`, `vp2`, `q`, `q2`. A compartment number with
   nothing to anchor it stays unmapped rather than becoming a guess.
   - ⚠️ `rsnlme_labels.R` and `param_mapping.R` must move together: a name added to one and not the
     other is scored as a wrong answer when it is only a spelling the matcher never learned.
1b. **Base + species, on a multi-analyte dataset.** When truth names the same physical parameter once
   per measured species (`cl_sg`, `cl_pl`, `cl_tab`) and so does the submission (`CLC`, `CLP`,
   `CLA`), an alias hit on the base alone is ambiguous — and landing on the wrong species reports a
   bias between two unrelated quantities. So **both halves must resolve independently**: the base
   through the table above, and the species through a qualifier the submission itself **declared**
   (`structure.yaml`'s `multi_analyte.analytes`, or a `mapping.yml` `analytes:` block —
   `CONTRACT-v1.md` §3.1b). Either half failing leaves the row unmapped.
   - **Never read a species off a label's shape.** Absent a declaration, `CLC` is a label that ends
     in C, not `CL` + `C`. This is the same rule that keeps `V2`/`V3` out of the flat alias table
     above — resolved by convention per §1a, never by the number alone.
   - The role vocabulary is what makes a mismatch visible: two roles naming different measurements
     do not match, so declaring `payload` cannot capture a `conjugate` truth key.
   - **One pair is equivalent: `naked_antibody` ↔ `total_antibody`.** On a linked model whose
     total-antibody prediction is the **sum** over the conjugated and unconjugated compartments,
     the volume dividing that sum *is* the volume the total-antibody observations were fitted
     against, and the clearance paired with it likewise. So the two map, but only as a **fallback**
     — an exact role match always wins, so the equivalence can rescue a row that would otherwise
     be unmapped and can never take a key from the role that truly names it. Every match made
     across the pair is named in the report's Caveats, because the pairing is defensible on a
     summed prediction and indefensible if the model did not sum, and only a reader can tell which.
     A species truth has and the model does not (an unfitted peripheral) is still an honest miss.
   - Truth's suffix spellings are **per-dataset**, so the suffix → role table in `param_mapping.R` is a
     dataset vocabulary, not a general rule. An unlisted suffix leaves the truth name whole, which
     then matches nothing and reports `unmapped`.
2. **Ask the user once** if the labels give no clean mapping. Cache the answer in `submissions/<arch>/<run-dir>/analysis/mapping.yml` so subsequent scoring runs don't re-ask. That file takes per-row pins (`theta:`/`omega:`/`sigma:`, keyed by the `parameters.csv` `name`) and an `analytes:` block supplying the step-1b declaration for a submission that wrote none. **Pin only what the submission's own artifacts already say** — a pair needing a judgement about which fitted quantity is close enough to a truth quantity is left unmapped, with the reason recorded in the file. Mapping to improve a score is falsifying the measurement.

For OMEGA: map label-first, the same as THETA — the adapter labels each eta `IIV-<label of the same parameter>`; strip truth's `etal<name>` prefix (e.g. `etalcl` → `cl`) and match the remainder against the same alias table.

## 3. Metrics

Per parameter:

- **Estimate:** `theta_hat`, the `estimate` column of `parameters.csv` (from the run's `theta.csv` / `omega.csv`).
- **Scale:** the `scale` column of the submission's `parameters.csv` — `natural` | `log`. A `log` row
  is exponentiated (`theta_hat = exp(theta_hat)`, `se` propagated) before anything below is computed;
  a `natural` row is used as-is. See "Scale is declared, never inferred" below.
- **SE:** `se`, the `se` column of `parameters.csv`; a blank standard error is "not estimated".
- **RSE%:** `100 * se / |theta_hat|`.
- **Truth:** the mapped value from `truth.yaml` (natural scale for THETAs; variance for OMEGAs; variance for SIGMA).
- **Bias%:** `100 * (theta_hat − truth) / |truth|`.
- **Z-score:** `(theta_hat − truth) / se`. A well-calibrated fit has `|Z| < 2` ~95% of the time.
- **Covered:** does the symmetric 95% Wald interval `theta_hat ± 1.96·se` contain `truth`? Boolean.

For SIGMA — the proportional component is scored against `prop_cv^2`, and the additive component (if combined error) against `add_sd^2`. The model's `propSd` in the `ini()` block is **not** the right target when `residual_registry_override` is set (it is in these datasets).

**A residual-error term is scored as a variance, so the target is `prop_cv^2` — always, and never
whichever of `prop_cv` and `prop_cv^2` sits closer to the estimate.** The engine's `CEps` is a
standard deviation; the adapter squares it into the SIGMA row (`aw-rsnlme-execution` §8). Picking
between two candidate targets by which one scores better is the same defect as inferring a
parameter's scale: the comparison consults the answer to decide what to compare against. A submission
that parameterized its residual error some other way is reported as such, not accommodated by moving
the target.

For OMEGA blocks, score each independently-identifiable element: diagonals are variances; off-diagonals are covariances. Convert to correlations (`cov / sqrt(var_i * var_j)`) for readability in the report.

### Scale is declared, never inferred

**A THETA's scale comes from the submission's own `scale` declaration and from nowhere else.** Truth
is compared on the natural scale, and a log-scale estimate means nothing against it
until it is exponentiated — but the estimate itself does not say which case a row is, so the submitting
workflow declares it (`rsnlme_to_outputs.R` writes `natural`, since the engine's typical values are natural-scale).

**A row with no usable declaration** — absent, empty, the literal `undetermined`, or anything other
than `natural`/`log` — is reported as **`scale undetermined`** and **excluded from the scored set**: no
bias, no Z, no coverage. Its verdict is `UNSCORED` (§4), it is counted in `n_unscored`, and it is named
in the COVERAGE WARNING like any other family that could not be scored — so the gap is visible in the
counts rather than absorbed into them.

**Do not resolve a missing declaration by trying both scales and keeping whichever matches truth more
closely.** That is a measurement that consults the answer to decide how to measure, and it can only
move in the submission's favour: it converts a units mistake into a PASS and reports a bias that was
selected for being small. Do not resolve it by reading the model file either — that is the same
inference with an extra step, and it silently relieves the workflow of a declaration the contract
requires it to make. `scale undetermined` is the correct output, and it is a conformance failure
belonging to the submission, not a scoring problem to work around.

An OMEGA or SIGMA row is a variance on its own scale and is compared as-is; a log-normal IIV's OMEGA
is the variance of the normal on the log scale, which is exactly what `omega_diagonal` holds.

### The structural `residual` field is scored on class only

Separate from the SIGMA *values* above: the structural comparison of `structure.yaml`'s `residual`
against truth's compares **`residual.model`** — the error class — and nothing else. The companion
`residual.domain` (`natural` | `log`) is a required declaration but is **never compared**: it names
the scale the error model is written on, which is a convention, not a structural claim.

This is why the class must be read as the variance structure implied on the natural scale. Additive
error on a log-transformed DV and proportional error on the natural scale are the same class in two
domains; scoring the domain, or reading the class off the error-model algebra, penalizes a correct model
for how it was written.

## 4. Pass / fail thresholds

| Quantity | PASS | WARN | FAIL |
|---|---|---|---|
| THETA bias% | \|bias\| < 20% | 20–50% | > 50% |
| OMEGA bias% | \|bias\| < 30% | 30–80% | > 80% |
| SIGMA bias% | \|bias\| < 25% | 25–60% | > 60% |
| Coverage (truth in 95% CI) | True | — | False (and \|Z\| > 1.96) |

**`UNSCORED` is a fourth verdict, not a band.** A parameter that was mapped to a truth value but could
not be compared — under the current schema, a THETA whose `scale` was not declared (§3) — gets the
verdict `UNSCORED`. It has no bias, so it cannot fall in a band, and it must not be folded into WARN
(which means "compared, and off") or into PASS (which would be a fabricated result). Report it as its
own value in the parameter table's Verdict column.

Each parameter gets its own verdict from these bands or `UNSCORED`; the report then carries the
**counts** (`n_pass` / `n_warn` / `n_fail` / `n_unscored`) and the **single worst** `|bias|`
(`max_abs_bias_pct`), computed over the scored parameters only. There is no collapsed per-submission
verdict: the old worst-of-family `param_verdict` was retired in scorer 1.7.0 because one bad parameter
among ten read identically to ten bad ones.

**`n_unscored` exists because the other three counts cannot express an exclusion.** `4/0/0` reads the
same whether four parameters passed out of four or out of twelve, and the eight that were never
compared are the more important fact. So the exclusion is surfaced in **four places**, not inferred
from any of them: the parameter table's `UNSCORED` rows, the header's verdict counts, the COVERAGE
WARNING naming what could not be scored, and the Caveats' scale line. An empty comparison set is
likewise never silence — it is stated in words, since three zeros look at a glance like nothing went
wrong.

These bands are looser than the asymptotic-RSE bands in `aw-fit-diagnostics` on purpose: this is a finite-sample sanity check ("did we recover the simulating value within an order of magnitude?"), not a publication-grade calibration. Pediatric / sparse-sampling runs tend to live in the WARN band even for well-specified models — that is information, not failure.

## 5. Report layout

`submissions/scripts/score_submission.R` writes a Markdown report to `scoring/<arch>/<run-dir>/score_report.md` with this structure:

```
# Parameter recovery: <run-id>
- Truth source: datasets/<run-id>/truth/truth.yaml  (run_id=<x>, seed=<s>, n_subj=<n>)
- Fit:          submissions/<arch>/<run-dir>/output/parameters.csv
- Mapping source: <labels | user>
- Parameter verdict counts: <n_pass> PASS / <n_warn> WARN / <n_fail> FAIL / <n_unscored> UNSCORED
- Worst |bias|: <max_abs_bias_pct>%

## Fixed effects (THETA)
| THETA | Label | Scale | Truth | Estimate | SE | RSE% | Bias% | Z | 95% CI covers truth | Verdict |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | V  | natural | 31.5  | 30.2 | 1.1  | 3.6 | -4.1 | -1.18 | yes | PASS |
| 2 | CL | log     | 2.72  | 2.66 | 0.07 | 2.6 | -2.2 | -0.86 | yes | PASS |
| 3 | KA | undetermined | 1.10 | —  | —    | —   | —    | —     | —   | UNSCORED |
...

`Estimate` is shown on the natural scale — a `log` row's estimate after exponentiation, so the
column is readable against `Truth` in one glance. An `UNSCORED` row shows the truth value, its
undeclared scale, and nothing else — never an estimate, since there is no scale on which to state one.

## Random effects (OMEGA)
| OMEGA | Param | Truth (var) | Estimate | SE | RSE% | Bias% | Verdict |
|---|---|---|---|---|---|---|---|
| (1,1) | etalka | 0.09 | 0.083 | 0.020 | 24 | -7.8 | PASS |
...

## Residual (SIGMA)
| SIGMA | Component | Truth (var) | Estimate | Bias% | Verdict |
|---|---|---|---|---|---|
| (1,1) | prop (Cc) | 0.040 | 0.038 | -5.0 | PASS |
...

## Flags
- <one line per FAIL or WARN, citing the parameter and the magnitude>
- (empty if everything PASSed)

## Caveats
- Mapping confidence: <high | medium | low — "low" if any THETA was matched by position only>
- Scale: <"all THETAs declared" | "<n> rows scale undetermined — excluded from the scored set">
- Shrinkage: η-shrinkage > 30% on <ETA list> — interpret OMEGA recovery with caution.
- Condition number: <value>  <good | moderate | ill-conditioned>
```

When run via `score_submission.R`, it also prints a one-line summary to stdout: `Recovery: PASS  (4/4 THETAs, 3/3 OMEGAs, 1/1 SIGMA)` so the user can see the result without opening the file, and appends a row to `leaderboard/leaderboard.csv`. Since scorer `1.4.0` that row also carries `mapping_confidence` — the per-parameter `[mapping: label|convention|override]` tags above, collapsed to their minimum (most-hedged), `NA` if nothing in the submission mapped by label/convention/override (a submission whose scored parameters are all `missing`).

## 6. Edge cases

- **No sealed `truth.yaml` for this run.** The fit was not run against a benchmark dataset — refuse to score.
- **Mismatched run.** Compare `run_meta.yaml`'s `run_id` to `truth.run_id`. If they don't match, warn loudly and either ask the user to confirm or abort.
- **No usable fit.** If `run_meta.yaml` records an unusable or non-converged fit (`aw-rsnlme-execution` §4), recovery cannot be meaningfully computed; report the failure reason instead of a score.
- **OMEGA block size in truth ≠ block size in fit.** Score diagonals where they overlap; mark off-diagonals as "not in fit" rather than failing.
- **Covariate THETAs in fit, no covariate in truth.** Score the structural THETAs as usual; report the covariate THETA with `Truth: —` and `Verdict: extra` (a comment, not a failure — the fit just modelled something the simulator didn't).
- **Truth THETA not in fit.** Mark `Estimate: —` and `Verdict: missing`. Counts as a WARN for the overall verdict (model is under-specified relative to truth).
- **`parameters.csv` has no `scale` column at all** (a submission predating the requirement, or a
  helper that dropped it). Every THETA row is `scale undetermined`, so the THETA family is unscored
  and named in the COVERAGE WARNING. Do not fall back to inferring the scale for the whole file — an
  entirely unscored fixed-effects family is the honest report, and it is a conformance failure to
  raise against the submission.

## 7. Why not just compare to RSE?

The fit diagnostics (`aw-fit-diagnostics`) report RSE — the precision of the estimate. Truth-scoring reports bias — the accuracy of the estimate. They answer different questions, and a model can have tight RSEs but be systematically biased (e.g., wrong structural model with a single dominant ETA shrunk to zero). The benchmark exists precisely to make this distinction visible.

## 8. Self-assessment — post-scoring reflection

After `score_submission.R` writes `score_report.md`, every workflow's own final steps read it back
(sanctioned — it is generated content, not the sealed `truth.yaml` itself) and write a companion
`scoring/<arch>/<run-dir>/self-assessment.md`. Its purpose is not to relitigate the submission — it is
already final by this point, and this step must not touch `output/` — but to turn a scored miss into
a durable, attributable finding at the source, rather than relying on an ad hoc note to carry it.

### What to write

For each axis the score report marks WARN or FAIL (a structural field or a parameter), one entry:

- **Axis** — the specific flag/parameter the report names.
- **Declared confidence going in** — what `structure.yaml`'s `confidence:` block said for this axis,
  before the score was known.
- **Evidence available at decision time** — what EDA/panel signal existed for or against the axis
  that was ultimately declared (cite the candidate/EDA finding, not the truth value).
- **Classification** — one of:
  - `well_calibrated_miss` — evidence was genuinely ambiguous, or the axis was already declared `low`
    confidence and turned out wrong. This is the benchmark working as intended, not a defect.
  - `skill_gap` — the candidate panel, a diagnostic threshold, or a tool choice should have
    caught this and didn't; name the specific skill and section.
  - `data_limitation` — the study design cannot identify this axis at all (e.g. a single dose level
    for a saturable-elimination test), independent of workflow quality.
- **If `skill_gap`:** a one-line suggested fix, phrased as a finding for a maintainer session to
  triage — do not edit the skill yourself. That is out of scope for a blinded fitting session (the
  blinding rule) regardless of architecture, since fixing a skill from inside a session that has just
  seen this run's truth-derived score would mean editing shared guidance from a session that is no
  longer blind for this dataset.

If every axis PASSed, still write a one-line file saying so explicitly — `self-assessment.md` should
exist for every scored run, not just the misses; a clean PASS is itself informative when a maintainer
later sweeps the datasets for patterns.

### What NOT to write

- Do not restate `truth.yaml` values beyond what `score_report.md` already quotes (bias%, verdict,
  the mapped truth value in its own tables) — this file reflects on the *comparison*, it is not a
  second channel for sealed content.
- Do not use this step to revise `output/`. The calling workflow's own instruction says the same
  thing; this skill states it again because it is the load-bearing rule for the whole step.

### How it gets used

Nothing reads this file automatically. A maintainer session periodically sweeps
`scoring/*/*/self-assessment.md` across datasets — the same kind of cross-run review a project
should already be doing whenever multiple runs share a skill or workflow — and folds recurring
`skill_gap` entries into the relevant skill or workflow file. Making the artifact mandatory and
uniformly named is meant to make that sweep routine rather than incidental.
