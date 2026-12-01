---
name: aw-submission-output
description: Write this benchmark's conformant `output/` file set for a completed fitting run — `structure.yaml`, `parameters.csv`, `run_meta.yaml`, `fit-report.Rmd`/`.html`, `tokens_trail.csv` — per `CONTRACT-v1.md` §3. Load this at every architecture's "write conformant output" and "validate conformance" steps; it holds the shared skeleton all four architectures use, so each orchestrator only states its own deltas (confidence caveats, run_meta counting method, any additive `output/<arch>/` folder) rather than repeating the whole procedure. Also covers the candidate-spec path convention and `EXPLORE.md` report template used earlier, during model-build/exploration.
---

# Writing the conformant submission

This is benchmark-specific plumbing — where files go and what schema they follow in *this* project's
`submissions/<arch>/<run-dir>/` layout. For the pop-PK judgment of *which* structure to fit and how to
rank candidates, see `aw-structural-candidate-panel`.

## 1. During exploration: candidate specs and `EXPLORE.md`

### The run directory name

A run directory is `<run-id>-r<N>` (`dataset4-r4`): the dataset id plus the analysis run number, first
run `-r1`. It sits at `submissions/<arch>/<run-id>-r<N>/` and `scoring/<arch>/<run-id>-r<N>/`. **Every
`<run-dir>` path in this skill means that directory name**; `<run-id>` is the bare dataset id
(`datasets/<run-id>/input/<run-id>.csv`).

**`run_meta.yaml` records the instrument, and both fields are fixed at directory creation:**

```yaml
methodology_version: v7       # the frozen instrument this run runs under
git_commit: <short hash>      # repository state the run executed against
engine: rsnlme                # written by rsnlme_to_outputs.R
replicate: 1                  # the run number N of <run-id>-r<N>
```

The helper in §3 writes them — `methodology_version` from a required flag you pass, `git_commit` read
from the repository. **Capture the hash yourself now, at directory creation**, so you can check the
helper's value against it later:

```powershell
$gitCommit = (& git rev-parse --short HEAD)
```

If they differ at §3, the repository moved during your run: report it and say so in the fit-report.

**Never decide either value at the end, and never backfill them onto a finished submission.** They
state what the run ran against, and a run that has already finished cannot say that honestly. Unlike
`rsnlme_version`, nothing in the output artifacts can be re-read to recover them, so a value written
later is a guess wearing a fact's clothes.

The `run_id` **inside** `run_meta.yaml` stays bare (`dataset4`) — it resolves the sealed truth, and
there is one truth per dataset however many times it is fitted.

### Candidate specs

Each structural candidate is a `<tag>.yaml` spec (`aw-rsnlme-execution` §2) in its own
`submissions/<arch>/<run-dir>/analysis/<tag>/` directory; the driver writes `<tag>.pml` beside it
(council/orchestrator-workers prefix `<tag>` with the candidate's letter, e.g.
`analysis/B-2cmt-iv-mm/`; evaluator-optimizer prefixes with the iteration, e.g.
`analysis/iter2-2cmt-iv-mm/`). `<tag>` is the short slug used in the panel comparison table (e.g.
`1cmt-oral-prop`, `2cmt-iv-prop-block`).

- The blinded dataset is translated once into `submissions/<arch>/<run-dir>/analysis/` by
  `aw-rsnlme-execution` §1; each spec's `data:` names that file relative to the candidate's run
  directory.
- Do **not** add covariates — out of scope for this benchmark.

When the panel is decided, write `submissions/<arch>/<run-dir>/analysis/EXPLORE.md`:

```
# Structural exploration: <run-id>
- Panel: <tag1>, <tag2>, ...
- Dataset: datasets/<run-id>/input/<run-id>.csv
- Runs: submissions/<arch>/<run-dir>/analysis/<tag>/<tag>.yaml

## Comparison
| tag | n_params | OFV | ΔOFV vs winner | AIC | BIC | cond# | max RSE | max η-shrink | flags | visual_flags | qpc |
|---|---|---|---|---|---|---|---|---|---|---|---|
| ... | ... |  ... | ... |

## Winner: <tag>
- Decision rule applied: <"χ² test 1cmt vs 2cmt: ΔOFV=42.1 > 3.84 → 2cmt wins" | "tie-break on BIC" | "user choice">
- Justification: <one-line>
- Nonlinear-elimination candidate: <panel_design | post_fit_requirement | diagnostic_recommendation | not_applicable>
  <one line: which trigger applied — an EDA cue, the §6.2b wrong-axis signature, a diagnostics/worker recommendation, or none>

## Open questions
- <e.g. "OMEGA block on CL+V not tested — dataset may support it; consider a follow-up if covariates fail">
```

**The `Nonlinear-elimination candidate:` line is a provenance record, not a judgment — fill it from what
happened, not from what you would have done.** Four values, and the distinction between the first three
is the whole point of recording it:

- `panel_design` — a nonlinear candidate was in the panel from the start, because the exploratory
  findings cued saturable elimination or left the compartment cue ambiguous
  (`aw-structural-candidate-panel` §1). The candidate was chosen on the evidence.
- `post_fit_requirement` — it was added later, because §6.2b's wrong-axis signature appeared after the
  added-compartment model was fitted. A rule, not the evidence, put it in the panel.
- `diagnostic_recommendation` — no EDA cue and §6.2b did not fire, but a nonlinear candidate was
  fitted under §6.2a because a worker's or diagnostic's recommendation named it. Tested on evidence
  from the fits, not on a rule or a panel-design cue.
- `not_applicable` — neither trigger fired: no cue in the exploration, and the winner did not add a
  compartment (so §6.2b never applied).

Do not write a counterfactual here — "would have fitted it anyway" is unfalsifiable and not what the
field is for. Read across runs, these three values say how often the elimination axis gets tested on the
evidence versus only when a rule compels it, which is not answerable from the fitted models alone.

Also print to stdout: `Explore: winner = <tag>  (OFV=<x>, AIC=<y>, flags=<n>)`.

### What stays in `analysis/`

`analysis/` is scratch and the scorer never reads it. Rendered output is regenerable and should not be
committed: `eda-report.html` and the EDA panel PNGs, per-candidate `diagnostics/*.png` and `vpc/*.png`,
and the prepared `vpc/*_vpc_data.rds` caches. Keep what nothing regenerates: every candidate
`<tag>.yaml` and `<tag>.pml`, each candidate's `fit_summary.yaml`, `theta.csv` and `omega.csv`, the
deliberation record, `EXPLORE.md`, `eda_notes.md`, every `.md`/`.csv` finding, and any bespoke analysis
script written during the run. The deliverable report lives in `output/`.

## 2. `structure.yaml`

Write `submissions/<arch>/<run-dir>/output/structure.yaml` per `CONTRACT-v1.md` §3.1, using the
**fitted** model that was actually selected — not what was originally proposed if the fit changed
anything. `notes:` gets at least one line naming the runner-up and its OFV; each architecture adds
whatever else is specific to how it reached its decision (a contested-elimination note for council, a
loop summary for evaluator-optimizer, an excluded-candidate note for orchestrator-workers — see each
orchestrator's own step for the exact wording it adds here).

**If the fitted model FIXes a stoichiometric/unit-conversion constant** (or a rate-constant
coordinate stands in for a landmark parameterization — see `aw-structural-candidate-panel`
§2), `notes:` must name every parameter that is conditional on it. Both are the same failure mode: a
coordinate choice defensible for fitting makes an entire arm's parameters scale with an assumed value
rather than with truth, so a uniform bias on just those parameters should read as the coordinate
artifact it is, not as a failed fit.

### `n_cmt` — what it counts

**`n_cmt` is the number of disposition compartments of the dosed parent species** — the species that
receives the dose — **excluding depot and transit compartments.** It is not the ODE state count, and
not the number of compartments in the generated model.

On a linked multi-analyte model those numbers diverge sharply. A parent with central + peripheral
feeding two downstream species is `n_cmt: 2`, whatever the total state count is. Truth states the same
quantity the same way, which is the only reason the field is comparable at all.

**When the species differ in their own disposition compartments, add the optional
`n_cmt_per_analyte`** map — one entry per analyte, using the same names as `multi_analyte.analytes`.
`n_cmt` stays the dosed parent's count; the map is extra detail, not a replacement, and is not scored.

```yaml
  n_cmt: 2
  n_cmt_per_analyte: {conjugated_adc: 2, free_payload: 1, naked_antibody: 1}
```

You will have declared this count in a pre-fit proposal already, under the same definition. If the
number here differs from the proposal's, it is because the *fitted* model differs — say so in
`notes:`; do not quietly recount the same model a different way.

### `residual` — class and domain

Two required fields:

```yaml
  residual:
    model: proportional       # the CLASS — additive | proportional | combined | log_additive
    domain: log               # the SCALE it acts on — natural | log
```

**The class names the variance structure the model implies on the natural scale.** Only the class is
scored; `domain` is declared so the class can be read correctly.

| Spec `residual.model` | `model` | `domain` |
|---|---|---|
| `additive` | `additive` | `natural` |
| `proportional` | `proportional` | `natural` |
| `combined` | `combined` | `natural` |
| `log-additive` | `proportional` | `log` |

The last row is the one to get right. **Additive error on the log scale is constant-CV, so its class
is `proportional`, not `additive`** — the same variance structure a natural-scale proportional model
has. Declaring `additive` there describes the algebra of the error block instead of the error model,
and reads as a wrong answer for a model that was right.

Prefer `proportional` + `domain: log` over `log_additive`; the latter names the same variance
structure and survives only for compatibility. And `domain: log` asserts that the DV you fitted is on
the log scale — your own spec has to bear that out.

**If you declared `multi_analyte.present: true`, the analyte list is required** (`CONTRACT-v1.md`
§3.1b) and must be the entry form, not a bare list of names. One entry per analyte, each carrying:

- `name` — your own name for the species (free text).
- `role` — one of `conjugate` | `payload` | `total_antibody` | `naked_antibody` | `parent` |
  `metabolite`.
- `label_qualifier` — the literal token your parameter labels use for that species (the `C` in
  `CLC`, `V1C`, `IIV-V1C`).

```yaml
  multi_analyte:
    present: true
    analytes:
      - {name: conjugated_adc, role: conjugate,      label_qualifier: C}
      - {name: free_payload,   role: payload,        label_qualifier: P}
      - {name: naked_antibody, role: naked_antibody, label_qualifier: A}
```

Without this, **parameter recovery on a multi-analyte dataset is not poor, it is unmeasurable.** Truth
names the same physical parameter once per species and so did you; a base-name match alone is
ambiguous, so every species-qualified row is reported `unmapped` and nothing gets compared. The
scorer will not infer a species from a label's shape — a trailing `C` is just a letter until you say
otherwise.

**Two rules on `role`, and both bite:**

- **Declare what the model actually predicts for that observation, not the assay's name for it.**
  Read your own model (`.pml`). If the total-antibody DV is predicted as a *sum* over two compartments,
  declare that species as `naked_antibody` (or whatever the compartment actually is) — that is what
  your parameters belong to. **You do not lose the comparison by saying so:** the scorer treats
  `naked_antibody` and `total_antibody` as equivalent on exactly this case, because the volume
  dividing a summed prediction is the volume the total-antibody data was fitted against. The match
  is made as a fallback (an exact role always wins) and is named in the report's Caveats, so the
  reader can see the pairing and judge it. Declare the compartment honestly; the equivalence is the
  scorer's job, not yours.
- **Pick the role for the quantity, not for the score.** The enum exists so a genuine difference is
  visible instead of papered over — declaring `payload` for a conjugate still matches nothing, and a
  species truth carries that your model does not fit is still an honest miss. Only the one
  antibody pair above is equivalent, and only when your prediction really is a sum.

**The `confidence:` block is required** (`CONTRACT-v1.md` §3.1a): `overall`, plus one rating for each
of `elimination`, `tmdd`, `multi_analyte`, `cellular_kinetics`, `n_cmt`, `absorption`, `residual`,
each `high` | `medium` | `low`. Optionally add `basis:` — one or two lines on what drove the rating.

- `high` — an alternative on that axis was **fitted** and rejected on a clear margin, diagnostics sound.
- `medium` — better supported than the alternatives, but a modest margin or mixed diagnostics.
- `low` — the data cannot separate the alternatives, **or nothing exercising that axis was ever fitted.**

**An axis may not be rated `high` if the losing alternative's own fit was degenerate** (a boundary
estimate, an infinite-limit parameter such as KA running away, or a refused covariance step): it was
never a fair test of its hypothesis, so rejecting it on ΔOFV measures nothing. Rate `medium` or lower
and name the degenerate fit in `basis:`.

**An axis that was never actually fitted is `low`, not `high` — regardless of how the search process
arrived there.** A default is not a finding, and this holds no matter which architecture produced it:
a panel that skipped the axis, a unanimous multi-advisor vote where none of the advisors' candidates
tested it, a one-pass batch that never included it, or an Evaluator that demanded it but ran out of
budget before it was fit-tested are all the same underlying fact from the scorer's point of view.
Rate the *data that was actually fitted*, not the confidence of the process that produced the winner.
Write this block before scoring and never revise it afterward — it is the calibration analysis's only
input and cannot be reconstructed later.

## 3. `parameters.csv` and `run_meta.yaml`

Run the R helper from the project root (PowerShell):

```powershell
Rscript --no-init-file submissions\scripts\rsnlme_to_outputs.R `
  --run   submissions\<arch>\<run-dir>\analysis\<final-tag> `
  --out   submissions\<arch>\<run-dir>\output `
  --rid   <run-id> `
  --arch  <arch> `
  --model <your-own-model-id> `
  --methodology-version v7
  # add `--replicate <N>` for replicate N >= 2 (run directory <run-id>-r<N>)
```

Pass `--model` as **your own model id, self-known** (e.g. `claude-sonnet-5`) — do not guess or look it
up; the agent running this workflow always knows what model it is. This is what keeps
`leaderboard.csv`'s architecture × run-id × model × methodology_version key meaningful across cross-model comparisons
(`CONTRACT-v1.md` §5.3).

Pass `--methodology-version` as the frozen instrument you are running under — **`v7`**. The engine is
not part of the version: the helper writes `engine: rsnlme` itself. **It is required and has no
default**, on purpose: a default would write a plausible-looking instrument tag that nobody actually
declared, which is the whole defect the field exists to prevent. `git_commit` needs no flag; the helper
reads it from the repository itself.

This writes `output/parameters.csv` and seeds `output/run_meta.yaml` with what it can read from the
run's `fit_summary.yaml`, `theta.csv` and `omega.csv`. It **refuses to write anything** for a fit that
is not `usable` (`aw-rsnlme-execution` §5).

**Do not hand-edit `rsnlme_version`.** It is read from `fit_summary.yaml` (`RsNLME <version>`,
`CONTRACT-v1.md` §3.3). If it is wrong or missing, the fit did not finish — investigate that, don't
type a version in. Same rule for `covariance_step`/`minimization_problems`: derived by the helper,
never hand-set.

**A missing `--methodology-version` is a hard failure, and the failure is the point.** The helper
validates the flag *before* writing anything, so an omitted, blank, or placeholder value (`NA`, `~`,
`unknown`, `undetermined`, `TBD`) leaves **no half-formed `output/` at all** rather than a submission
carrying a blank instrument tag. If you hit it, read the error and re-run with the flag. **Do not work
around it by adding the field to `run_meta.yaml` by hand afterwards** — a tag typed in after the fact
is precisely the backfill this field exists to rule out, and it is indistinguishable in the file from a
tag that was declared up front.

**`git_commit` is read from the repository, not passed in.** If it looks wrong, investigate the repo
state; do not type a hash in.

An `ACTION REQUIRED` block from the helper names fixed effects that have no benchmark label (they are
passed through verbatim and the scorer maps label-first, so they will not match truth). Report it;
labels are the adapter's job (`submissions/scripts/rsnlme_labels.R`), never renamed by hand.

### The `scale` column — required on every THETA row

`parameters.csv` carries a **`scale`** column, `natural` | `log`, saying which scale each `estimate` is
on. `rsnlme_to_outputs.R` writes **`natural`** on every row: the engine's `tvCl`, `tvV`, … are the
natural-scale typical values (`Cl = tvCl * exp(nCl)`), so no exponentiation is needed. Leave it alone.
OMEGA and SIGMA rows are variances compared as-is; the column carries no information there and is
filled only so that a blank means `undetermined` and nothing else.

A THETA row whose `scale` is blank, `undetermined` or anything other than `natural`/`log` is reported
**`scale undetermined`** by the scorer and **not scored at all**: verdict `UNSCORED`, counted in the
leaderboard's `n_unscored`. An unresolved row is worse than a modelling error — the parameter is not
mis-estimated, it is unmeasured. The check in §8 finds any such row.

Manual fields to fill in:
- `wall_clock_sec` — `[int]($(Get-Date) - $startTime).TotalSeconds`.
- `n_rsnlme_runs` — **written by the output adapter** (`submissions/scripts/fit_count.R`); check it
  against your own fit log and correct it only if a counted fit lives outside `analysis/`.
  The definition: **estimation invocations that counted against the fit budget**
  (`aw-autonomous-execution` §3; pinned in `CONTRACT-v1.md`): every run whose `fit_summary.yaml` holds a
  finite `neg2ll`, including perturbed-start re-fits, technical retries and the recovery candidate.
  **Not counted:** VPC runs, and fits that died before producing estimates. The rule is the same for
  every architecture. `n_fit_attempts` (orchestrator-workers only) is the raw count of invocations
  including exempt ones and retries, so it can legitimately be larger. Worked example: 12 estimation
  fits (one a retry), one fit that died before producing estimates and four VPC runs →
  `n_rsnlme_runs: 12`, i.e. 12 of the 30 budget.
- `vpc_performed` — written by the helper from `vpc_summary.yaml`; it is `true` iff a VPC was
  promoted to `output/vpc/` for the selected model (`CONTRACT-v1.md` §3.3).
- `n_vpc_candidates` — the helper writes 1; raise it by hand if more candidates/iterations got a VPC
  before the winner's was promoted.

**Leave `tokens_total` and `tokens_scope` at their seeded values until §5 below** — filling them in
here always reads a `tokens_trail.csv` row that predates the fit-report render and is stale by
construction. This is a recurring defect class across every architecture (a main-thread snapshot
mistaken for the trail's final row): treat "not yet" as the default until the final append exists.

## 4. `fit-report.Rmd`

Write a plain R Markdown report, `submissions/<arch>/<run-dir>/output/fit-report.Rmd`, with the
contents `CONTRACT-v1.md` §3.4 lists: run and data provenance (run-id, architecture, dataset, final
model tag), parameter table with RSE, GOF diagnostics, VPC if produced, convergence and shrinkage
notes, session info. The diagnostics read the tables copied into `output/control/`
(`aw-rsnlme-execution` §6, via `submissions/scripts/rsnlme_diagnostic_tables.R`). If this
architecture has a deliberation record, add its section (council: Council Deliberation;
orchestrator-workers: Orchestrator-workers decomposition; evaluator-optimizer: Evaluator–optimizer
loop; single-react has none).

Render with a BOM-free helper script. PowerShell 5.1's `Out-File -Encoding utf8` and `Set-Content
-Encoding utf8` both add a BOM, as does `[System.Text.Encoding]::UTF8`; **the rule is one safe
writer** — `new UTF8Encoding(false)` as below, or the `Write`/`Edit` tools.

```powershell
$root   = (Get-Location).Path
$outDir = "$root\submissions\<arch>\<run-dir>\output"
$helper = "$outDir\render_report.R"

# rmarkdown needs pandoc, and pandoc is NOT on PATH outside RStudio -- a bare
# rmarkdown::render() fails with "pandoc version 1.12.3 or higher is required". RStudio
# ships one; point RSTUDIO_PANDOC at its directory (not at the .exe).
$pandocDir = (Get-ChildItem "C:\Program Files\RStudio" -Recurse -Filter pandoc.exe `
              -ErrorAction SilentlyContinue | Select-Object -First 1).DirectoryName
$script = @"
Sys.setenv(RSTUDIO_PANDOC = "$($pandocDir -replace '\\','/')")
rmarkdown::render('fit-report.Rmd')
"@
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($helper, $script, $utf8NoBom)

$rscript = (Get-ChildItem "C:\Program Files\R\R-*\bin\Rscript.exe" |
            Sort-Object FullName -Descending | Select-Object -First 1).FullName
Push-Location $outDir
& $rscript --no-init-file "render_report.R"
Pop-Location
Remove-Item $helper -Force -ErrorAction SilentlyContinue
```

`--no-init-file` bypasses the renv autoloader, which otherwise fails an ad hoc `Rscript` call
against a lockfile the current library does not satisfy.

## 5. `tokens_trail.csv`, `tokens_total`, `tokens_scope` — the final append

The trail should already have been populated incrementally through earlier steps. After every other
output file is written, append the final checkpoint (step label `"output_files"`) using
`.claude/scripts/append_token_row.ps1`.

**Now, and only now, set `run_meta.yaml`'s `tokens_total` and `tokens_scope`:**
- `tokens_total` — the `"output_files"` row's `cumulative_tokens`, **plus every sub-agent's
  harness-measured `subagent_tokens`** if this architecture spawns sub-agents (record it as each
  dispatch completes, not after the fact — it cannot be reconstructed later). An architecture that
  spawns no sub-agents (single-react) uses the trail-final value alone.
- **Use the harness-measured figure, not the worker's own self-report.** Every dispatched agent's
  completion carries a harness-reported `subagent_tokens` value (arrives with the dispatch's own
  completion, independent of anything the worker states in its reply) — this is a measurement, not an
  estimate. A worker's own `## Token usage` self-report (if its dispatch prompt asks for one) is a
  secondary sanity check only; do not sum self-reports into `tokens_total`. Self-reports are unreliable
  in both directions — understating a text-only worker's usage ~5x and overstating a long-polling
  tool-using worker's ~2-4x, with the error's *sign* depending on dispatch shape, so no correction
  factor helps.
- **A resumed agent's `subagent_tokens` is cumulative.** An agent resumed by `SendMessage`
  (the evaluator-optimizer's persistent Evaluator) reports a running total on each completion against
  the same task id. Count its **final** notification once, never the sum of them.
- `tokens_scope` — `complete` if every sub-agent (or, for single-react, the whole run) was accounted
  for; `main_thread_only` if sub-agent totals were never recorded; `partial` if some were recorded but
  the accounting doesn't fully reconcile.
- **For any architecture with sub-agents, `tokens_trail_note.md` is required, not optional** — one
  row per dispatch, its harness-measured `subagent_tokens` (and the worker's own self-report beside
  it, if one was requested, for comparison), grand total at the end. It is the only thing that makes
  the `tokens_total` figure auditable after the session ends; a declared total with no note behind it
  has turned out to be internally impossible before. Write it as you go.

This is the last time `tokens_total`/`tokens_scope` are touched — validation and scoring still lie
ahead and cost a little more, which the `"final_submission"` trail row records for the audit trail,
but the score report is read from `run_meta.yaml` before that row exists, so it isn't fed back in.
That residual gap is small and unavoidable (you cannot know the cost of scoring before scoring).

## 6. Additive per-architecture folder (non-contractual)

An architecture with a multi-agent deliberation record (council, orchestrator-workers,
evaluator-optimizer) writes its own `output/<arch>/*` folder distilled from its `analysis/` artifacts
— e.g. council's `candidates.csv`/`stage1_scoreboard.csv`/`verdict.md`, evaluator-optimizer's
`iterations.csv`/`critiques.md`/`accept_trace.md`. This folder is **not** read by
`score_submission.R` (which opens only the named contractual files) — it exists for the fit-report's
own deliberation section and for human review. Each orchestrator's own workflow file defines its
exact schema; there is nothing shared to consolidate here since the schema is inherently
architecture-specific.

## 7. `drug.yml` sidecar (for `aw-clinical-pharm-review`)

Optional file at `submissions/<arch>/<run-dir>/analysis/drug.yml`, read by the clinical-pharmacology
review to identify the molecule (name, class, route, typical values) before applying class-specific
checks — see `aw-clinical-pharm-review` for the resolution order and what it does when the file is
absent (it degrades gracefully, never blocks the review). All fields optional; richer is better:

```yaml
# submissions/<arch>/<run-dir>/analysis/drug.yml — optional metadata for the clinical review
name: examplinib              # drug name (preferred — enables web lookup)
class: small-molecule         # small-molecule | mab | onco-sm | onco-mab | peds | other
route: IV                     # IV | oral | SC | IM | other
elimination: hepatic CYP3A4 (~70%), renal (~20%)
target: kinase X              # primary target (especially useful for mAbs)
population: adult oncology    # adult-healthy | adult-patient | pediatric | mixed
typical_cl: 4 L/h             # reference value from prior knowledge (if known)
typical_v:  60 L
similar_to: imatinib          # comparator molecule(s)
notes: |
  Free-text notes from the modeler or pulled from web sources.
  Reviewer can append findings here.
```

If a web lookup or user answer fills in a field, write it back to this file so a later review
doesn't re-fetch or re-ask.

## 8. Validate conformance

Before scoring, confirm every required file exists in `output/`:

```
output/
  control/<tag>.pml                         ✓
  control/residuals.csv, Eta.csv, omega.csv, theta.csv   ✓  (aw-rsnlme-execution §5)
  structure.yaml        ✓
  parameters.csv        ✓
  run_meta.yaml         ✓
  fit-report.Rmd        ✓
  fit-report.html       ✓
  tokens_trail.csv      ✓
  vpc/qpc_stats.csv     ✓  (when a VPC of the final model was performed — aw-vpc §5a)
```

Open `structure.yaml`, `parameters.csv`, `run_meta.yaml` and confirm every required field is
populated. Check each of these by opening the file, not from memory of having written it:

| File | Field | Must be |
|---|---|---|
| `structure.yaml` | `n_cmt` | the dosed parent's disposition compartments (§2) — recount it against the spec |
| | `n_cmt_per_analyte` | present iff the species differ in disposition compartments |
| | `residual.model` | the class — `additive`/`proportional`/`combined`/`log_additive` |
| | `residual.domain` | `natural` or `log`, and consistent with the spec's `residual.model` |
| | `confidence:` | `overall` + one rating per axis (§2) |
| | `multi_analyte.analytes` | entry form with `role` + `label_qualifier`, if `present: true` |
| `parameters.csv` | `scale` | `natural` or `log` on **every** row — no `undetermined`, no blanks. The helper fills OMEGA/SIGMA with `natural`; leave them |
| `run_meta.yaml` | `methodology_version` | `v7` |
| | `engine` / `replicate` | written by the helper; `engine: rsnlme`, `replicate` equals the `-r<N>` of the directory |
| | `git_commit` | the hash you captured at directory creation |
| | `tokens_total`/`tokens_scope` | filled at §5, not before |

**Check the `scale` column mechanically, not by eye** — one unresolved row is one unscored parameter,
and it is easy to miss in a long file:

```powershell
Import-Csv submissions/<arch>/<run-dir>/output/parameters.csv |
  Where-Object { $_.scale -notin @("natural","log") } |
  Select-Object param_type, index, name, scale
```

**No `param_type` filter, and that is the point** — every row now declares a scale, so anything this
returns is a real gap. It used to need a `theta`-only filter, because variance rows were blank and an
unfiltered check reported every one of them as a failure on a correctly-generated file.

Any row returned is a genuine conformance failure — the adapter writes `natural` on every row, so
re-run it (§3) rather than editing the file by hand. **A row this check does *not* return needs nothing
done to it**, whatever its `param_type`.

`residual.domain` is the easiest field to leave at a default that happens to be wrong. Verify it
against the spec you actually submitted. Also
confirm `EXPLORE.md`'s `qpc` column is populated for every finalist and, if
`vpc_performed: true`, that `output/vpc/` actually exists; and that `EXPLORE.md`'s `visual_flags`
column names the specific figures §1d of `aw-structural-candidate-panel` calls for — CWRES %
beyond ±4, the named pattern, the shrinkage % and term — for **every** candidate, not only the
finalized one, since that column is what shows how each fit informed the next. A terse
"clean"/"flagged" label does not meet it. Any missing or under-filled file is **failed at
validation, not patched** — `CONTRACT-v1.md` §1's conformance rule.
