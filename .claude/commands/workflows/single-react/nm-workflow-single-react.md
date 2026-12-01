---
description: Run the single-react workflow against a benchmark dataset — EDA → model build → fit → conformant submission
argument-hint: "<run-id> [r<N>]"
---

Run the **single-react** benchmark workflow against `datasets/<run-id>/input/`, where `<run-id>` is
the first token of `$ARGUMENTS` (e.g. `dataset4`). This is a single continuous context from start to
finish — no context resets. The workflow reads only the blinded `input/` bundle, never `truth/` or
`code/`. The engine is always RsNLME.

Load `aw-engine-selection` first: its §2 lists the skills this workflow uses (the shared layer plus
`aw-rsnlme-execution`). Invoke each before the relevant step.

---

## Blinding rule (enforce before anything else)

This workflow is **blinded**. It may read **only** `datasets/<run-id>/input/` (the `<run-id>.csv`,
`README.md`, `dps.xlsx`) and its own `submissions/single-react/<run-dir>/` tree. It must **never**
read:

- `datasets/<run-id>/truth/` or `datasets/<run-id>/code/` (the sealed truth + generator).
- Any document that names the true per-dataset structure.
- **Any other run's `submissions/<arch>/` or `scoring/<arch>/` output — another architecture, another
  replicate, or the same dataset already scored.** This is not sealed truth, but it is another,
  independent workflow's own reasoning on the same dataset; reading it before your own submission is
  final contaminates the cross-architecture comparison the benchmark exists to make. Directory names
  count: a sibling run's candidate directory names encode its structural hypothesis, so do not list
  another run's `analysis/`. Cross-architecture comparison is post-hoc analysis, never part of a
  fitting run.

Do not `cat`/`Get-Content`/`Rscript -e` a truth file either. The sanctioned reader of truth is
`submissions/scripts/score_submission.R`, at step 9.

**Pre-check:** before step 0, confirm none of the above has been read in this session. If a sealed
path has already been read, **stop and report**: the run is no longer blind and its result is not
valid.

**A dev/test run is not a scored result.** If you exercise this workflow while developing it, use a
throwaway run-id or clean up afterward; don't let it coexist with or overwrite a real submission.

---

## Token-trail helper (use after each major step)

The `tokens_trail.csv` must be populated as the workflow progresses, not retroactively at the end.
After completing each of steps 1, 2, 4, 7, and 9, append a row using this PowerShell snippet
(substitute the actual step label):

```powershell
# From the project root, with LITERAL values.
powershell -NoProfile -File .claude/scripts/append_token_row.ps1 -Arch single-react -RunDir <run-dir> -Step <step-label>
# step labels, e.g. "read_brief", "eda", "model_fit", "output_files", "final_submission"
```

It reads the session from `CLAUDE_CODE_SESSION_ID`, refuses a zero total, and warns when a row
repeats the previous row's cumulative total (two steps appended together).

---

## Engine selection (settle this before step 0)

Load the `aw-engine-selection` skill now. It parses the replicate (`r<N>`, default `r1`) out of
`$ARGUMENTS`, fixes `<run-dir>` = `<run-id>-r<N>`, and lists the skills this run loads. The engine is
always `rsnlme`; the step → command table in its §3 is the authority for every engine-bound step
below.

---

## 0. Setup

1. **Resolve `$ARGUMENTS`** to a `run-id` (e.g. `dataset4`) and a replicate (`r1` if absent), so
   `<run-dir>` = `<run-id>-r<N>`. Verify `datasets/<run-id>/input/` exists and contains
   `<run-id>.csv` and `README.md`.
2. **Scaffold submission directories** (idempotent). **Every `submissions/single-react/<run-dir>/`
   path below** is this directory:
   - `submissions/single-react/<run-dir>/analysis/` — free-form scratch; RsNLME working runs go here
   - `submissions/single-react/<run-dir>/output/control/` — the conformant deliverable

   Capture the commit now, at directory creation, and hold it for `run_meta.yaml`:
   ```powershell
   $gitCommit = (& git rev-parse --short HEAD)
   ```
   The output helper writes both instrument fields: `methodology_version` from the required
   `--methodology-version v7` argument you pass it (plus `--replicate <N>` for a repeated cell),
   `git_commit` from the repository. Hold the hash above to check its value against — if they differ,
   the repository moved mid-run, which is a comparability event to report rather than record silently.
   Neither value is decided at the end and neither is ever backfilled.
3. **Copy the dataset** into `submissions/single-react/<run-dir>/analysis/`, then translate it for
   the engine per `aw-rsnlme-execution` §1 (`scripts/rsnlme/nm_to_nlme_data.R`, with the explicit
   censoring flag the dataset needs).
   **Build the source path absolute, and run the copy on its own.** A bare relative `datasets/...`
   source can be refused by the harness's working-directory guard even though the path is inside the
   project, and unrelated statements chained after it then silently do not run.
   ```powershell
   $csv = Join-Path (Get-Location) "datasets/<run-id>/input/<run-id>.csv"
   Copy-Item $csv "submissions/single-react/<run-dir>/analysis/"
   ```
4. **Start `tokens_trail.csv`** in `submissions/single-react/<run-dir>/output/`:
   ```powershell
   powershell -NoProfile -File .claude/scripts/append_token_row.ps1 -Arch single-react -RunDir <run-dir> -Init
   ```
5. **Record start time** (wall-clock, for `run_meta.yaml`):
   ```powershell
   $startTime = Get-Date
   ```

---

## 1. Read the brief

Read `datasets/<run-id>/input/README.md` in full. Extract and state:
- Molecule / modality
- Objective
- Dosing schedule and route
- Sampling design (# subjects, # samples, nominal times)
- Covariates available

Then read the first few lines of `<run-id>.csv` (the comment header + column names). Confirm the
column set (C, ID, TIME, DV, AMT, EVID, MDV, CMT, DVID, RATE, ADDL, II + covariates).

**→ Append token-trail row** (step label `"read_brief"`) using the helper above.

---

## 2. EDA

Load the `aw-eda-pmx` skill. Perform a quick EDA on the dataset — focus on:
- Concentration-time shape (log-linear terminal slope, evidence of multi-phasic disposition)
- Dose-normalised DV spread (inter-individual variability)
- Trough accumulation (ratio of day-7 trough to day-1 trough — clue to ka/CL ratio)
- Covariate distributions (note ranges; assess whether any appear to correlate with exposure)

Write the standard EDA — `aw-eda-pmx` produces **two** deliverables from one computation:
`submissions/single-react/<run-dir>/analysis/eda_notes.md` (agent-facing, no page budget — this is
what you read for the model-build step, so let it be as long as the design needs) and
`analysis/eda-report.html` (human-facing). Do not truncate `eda_notes.md` to fit a page limit. Do
**not** look at `truth/`. Decide on the structural candidates based solely on the data.

**→ Append token-trail row** (step label `"eda"`) using the helper above.

---

## 3. Model build — initial candidate

Load the `aw-rsnlme-execution` and `aw-structural-candidate-panel` skills.

Propose the **most likely structural model** based on the EDA. For most oral small-molecule runs:
- Start with 1-cmt oral (`absorption: first-order`, `n_cmt: 1`) unless clear bi-exponential
  disposition.
- Proportional residual unless EDA shows additive-dominant region.
- Diagonal IIV on Ka, Cl, V.
- No covariates. The base model is structural + IIV + error only.

Name the candidate `base-<tag>` (e.g. `base-1cmt-oral-prop`). Write the spec (`aw-rsnlme-execution`
§2) to `submissions/single-react/<run-dir>/analysis/base-<tag>/base-<tag>.yaml`. The spec's
`data:` is resolved relative to the run directory, so place the translated dataset where it
resolves (or give the relative path to `analysis/`, where step 0 put it).

**State the spec and proceed — do not ask.** This run is autonomous
(`aw-autonomous-execution` §2.1; invoke that skill at the start of the workflow). Print the tag,
structure summary, the spec's `structure:` / `residual:` / `iiv:` blocks and `initial_estimates:`,
then run it. Autonomy removes the pause, not the disclosure. A hard ceiling of **30 estimation runs**
applies to the whole run (§3; counting rules in `aw-rsnlme-execution` §9); if every candidate fails to
converge, apply §2.2's recovery-then-best-effort policy rather than stopping.

---

## 4. Fit and iterate

Load the `aw-rsnlme-execution` and `aw-fit-diagnostics` skills.

For each candidate:
1. **Run:** `powershell -File scripts\run_rsnlme.ps1 -spec <tag>.yaml -rundir <run-directory> -cores 4`
   (`aw-rsnlme-execution` §3). Use `-DryRun` first on an unfamiliar spec; a dry run is not an
   estimation run. Check the exit code (0 usable, 3 non-converged, 4 converged but unusable) and read
   `fit_summary.yaml`.
2. **Summarize:** read `fit_summary.yaml`, `theta.csv`, `omega.csv` (§4), and render the GOF /
   CWRES / ETA panels from `residuals.csv` and `Eta.csv` (§6, via
   `submissions/scripts/rsnlme_diagnostic_tables.R`) into `analysis/<tag>/diagnostics/`.
3. **Diagnose:** apply the convergence / RSE / shrinkage thresholds from the `aw-fit-diagnostics`
   skill. Flag any violations. Accept on `usable: yes`, not on the return code alone.
4. **Decide:** before deciding, view the rendered GOF/CWRES/ETA-panel PNGs from step 2 — a clean
   numeric table with a visible CWRES-vs-PRED trend or ETA bimodality (see `aw-fit-diagnostics` §11)
   is not a clean decision.
   - If converged (`usable: yes`) and RSE < 30 % on all THETAs → candidate for final; consider a
     2-cmt comparison.
   - If RSE > 50 % on a THETA or OMEGA → consider fixing, shrinking, or dropping.
   - If the fit is non-converged or unusable → diagnose the cause from `fit_summary.yaml`'s
     `quality_flags` and the engine logs; propose and run a targeted modification as a new spec
     (copy the old `<tag>.yaml` to a new tag directory and change only what the diagnosis points to).
     Stop at 3 failed modifications and record the issue in `EXPLORE.md`.
5. **Compare alternative(s):** if the EDA showed a possible 2-cmt shape, run a 2-cmt candidate
   (`n_cmt: 2`) and compare ΔOFV (`-2LL`). Prefer the simpler model unless ΔOFV > 3.84 (1 df).

All working runs stay in `analysis/<run-tag>/`. Never write to `output/` until a final model is
chosen. Never overwrite an existing run directory — append `-v2`, `-v3`, ….

**→ Append token-trail row** (step label `"model_fit"`, or `"model_fit_iterN"` if multiple runs)
using the helper above.

---

## 5. Covariate screen — SKIP

The benchmark submission is **structural model + IIV + error only — no covariates**. Covariates are
recorded in the dataset for potential future analysis but are not added to the model in this
workflow. Skip this step entirely and proceed to step 6.

---

## 6. Final model selection

Choose the final model. State the rationale in one paragraph (OFV comparison, RSE, parameter
reasonableness vs the drug class).

**Weigh the decision inputs in this order** (`aw-structural-candidate-panel` §6): the
GOF/CWRES/ETA diagnostics first, then whether the fit converged and is `usable` and what the RSEs
are, then the OFV/AIC/BIC ranking. None of these three disqualifies a candidate mechanically — you
make the call — but a lower OFV attached to a named CWRES trend, an unusable fit, or uninterpretable
RSEs is a worse fit wearing a better number, and choosing it needs saying so.

**One rule is binding, and it may cost you a run: §6.2b's coverage requirement.** If the winner added
a compartment and that compartment's own IIV shows >50% ETA shrinkage, sits at a near-zero boundary, or
has no standard errors, go back to step 4/5 and **fit a nonlinear-elimination candidate**
before finalizing — a caveat does not substitute. It does not decide the outcome: once fitted, the
linear winner may still win on the ranking. The point is that an axis you never fitted cannot be
weighed.

**GOF/CWRES/IIV: render for every candidate, and let it steer the next one.** Step 4's panel is
rendered per fit. Read each candidate's against `aw-structural-candidate-panel` §1d's three
conditions — CWRES magnitude, a named CWRES-vs-PRED trend/GOF bow, or >30% shrinkage on a term
decisive for that candidate's structural claim. Any one holding is worth acting on: the next
candidate you build should be aimed at the signature you saw, rather than the exceedance being noted
and left. Record which condition held and the specific figures in `EXPLORE.md`'s `visual_flags`
column for **every** candidate, not only the winner.

**VPC: one run, at the final choice.** Load the `aw-vpc` skill and run a VPC once the field is
down to the candidate you are about to finalize — or, if two are within ΔOFV < 3.84 and you are
choosing between them (§6's tie-break rule), on each of those. Do not run
one per candidate while screening. Each finalist gets a **200-replicate** VPC and its QPC
(`aw-structural-candidate-panel` §1c: `submissions/scripts/write_qpc.R` → `<run dir>/vpc/qpc_stats.csv`); read the
number, do not eyeball the PNG. The VPC itself is `scripts/run_rsnlme.ps1 -Mode vpc` (`aw-rsnlme-execution` §7).
QPC enters the choice last, after GOF, convergence/RSE and
OFV/AIC/BIC, and **breaks the tie** when OFV cannot separate the finalists (panel §6 item 4).
`cov_p50` below 0.80 is real evidence the structure is wrong, and revisiting step 4/5 is the
indicated response; it does not disqualify a candidate that wins on the ranking. Record each
finalist's `qpc` (score, largest penalty, `cov_p50`) in `EXPLORE.md`, and if you finalize despite a
clearly worse QPC, say in Open Questions why. The chosen model then gets the **1000-replicate** VPC;
promoting it to `output/vpc/` is required (`aw-vpc` §5), and the output adapter writes its
`qpc_stats.csv` (§5a).

Copy the final run artifacts into `submissions/single-react/<run-dir>/output/control/`:

```powershell
$src = "submissions/single-react/<run-dir>/analysis/<final-tag>"
$dst = "submissions/single-react/<run-dir>/output/control"
Copy-Item "$src/<final-tag>.pml"  "$dst/<final-tag>.pml"
Copy-Item "$src/residuals.csv"    "$dst/residuals.csv"   # fit-report diagnostics read these (aw-rsnlme-execution §5-6)
Copy-Item "$src/Eta.csv"          "$dst/Eta.csv"
Copy-Item "$src/omega.csv"        "$dst/omega.csv"
Copy-Item "$src/theta.csv"        "$dst/theta.csv"
```

---

## 7. Write conformant output files

Invoke `aw-submission-output` §§2-6 for the full procedure (`structure.yaml`, `parameters.csv`/
`run_meta.yaml` via `submissions/scripts/rsnlme_to_outputs.R` — `aw-rsnlme-execution` §5, the
`fit-report.Rmd`, the final `tokens_trail.csv` append). Use `--arch single-react` throughout. This
architecture's deltas from that skill's generic version:

- `n_rsnlme_runs` — written by the output adapter (`fit_count.R`; pinned definition in
  `CONTRACT-v1.md` §3.3). Check it against your fit log.
- `tokens_total`/`tokens_scope` — trail-final value alone; `tokens_scope` is always `complete` unless
  the trail stopped being appended mid-run (`partial`).
- No additive `output/single-react/` folder — this architecture has no multi-agent deliberation
  record to distill, and `fit-report.Rmd` has no conditional section to fill in.

Write `structure.yaml`'s `confidence:` block before step 9 (scoring), and never revise it afterward.

**Three fields must be read off the submitted `<tag>.yaml`/`fit_summary.yaml`, not carried over from
the model you set out to build.** You have been in one continuous context since the EDA, which makes
it easy to write down what you intended in step 4 rather than what step 6 actually fitted — and every
one of these three moved in at least one past run between intention and final model:

- **`n_cmt`** — the dosed parent species' disposition compartments, excluding depot and transit.
  Recount it against `structure.n_cmt` in the final spec. Add `n_cmt_per_analyte` if the species
  differ.
- **`residual.model` and `residual.domain`** — read the spec's `residual:` block. The class is the
  variance structure on the natural scale, so additive error on a log-transformed DV is
  `proportional` + `domain: log`.
- **`parameters.csv`'s `scale` column** — read the model's parameterisation, one parameter at a time
  (the `.pml`). A log-normal parameter fitted on the log scale is `log`; a parameter estimated
  directly is `natural`. An undeclared or invalid value means that parameter is not scored.

If you set `multi_analyte.present: true`, fill `analytes:` in the entry form — `name` + `role` +
`label_qualifier` per analyte (`aw-submission-output` §2, `CONTRACT-v1.md` §3.1b). A bare list of
names leaves every per-species parameter unmappable, so parameter recovery is not scored at all.
Take each `role` from what the model's `observe()` statement actually predicts for that observation,
not from the analyte's name.

## 8. Validate conformance

Run `aw-submission-output` §8's checklist, including its field-by-field table — `n_cmt`,
`residual.model`/`residual.domain`, the `scale` column on every `parameters.csv` row, and
`methodology_version`/`git_commit`. Nothing architecture-specific to add beyond one habit: open the
files and look, rather than confirming from memory of having written them. A single continuous context
is exactly the case where "I already did that" is most convincing and least verifiable.

---

## 9. Score

Run the scoring engine from the project root:

```powershell
# Resolve Rscript by glob -- never hardcode an R version.
$rscript = (Get-ChildItem "C:\Program Files\R\R-*\bin\Rscript.exe" |
            Sort-Object FullName -Descending | Select-Object -First 1).FullName
& $rscript --no-init-file submissions/scripts/score_submission.R `
  --submission submissions/single-react/<run-dir>/output `
  --truth      datasets/<run-id>/truth/truth.yaml `
  --out        scoring/single-react/<run-dir>
```

This writes `scoring/single-react/<run-dir>/score_report.md` and appends a row to
`leaderboard/leaderboard.csv`. Print the overall verdict and the structural match %.

**→ Append final token-trail row** (step label `"final_submission"`) using the helper above.

---

## 9a. Self-assessment (post-scoring reflection)

Invoke the `aw-truth-scoring` skill §8 if not already loaded. Read the `score_report.md` step 9 just
wrote (already-sanctioned content — not a new truth read) and write
`scoring/single-react/<run-dir>/self-assessment.md` per §8's format: one entry per WARN/FAIL axis
(declared confidence, evidence available at decision time, and a `well_calibrated_miss` /
`skill_gap` / `data_limitation` classification), or a one-line all-PASS note if there is nothing to
flag.

**This step must not touch `output/`.** The submission is already final as of step 8's validation —
do not revisit the panel, refit, or edit `structure.yaml`/`parameters.csv` in response to what the
score report shows.

---

## 9b. Run findings (architecture + tooling improvements)

Invoke the `aw-run-findings` skill and write `scoring/single-react/<run-dir>/run-findings.md` — the
improvements to **this architecture** and to the **project's tooling** that this run surfaced, as
items a dev session can act on.

This is a different question from the self-assessment above. That one explains why a *scored axis*
missed; this one captures everything else the run exposed — a helper that emitted a plausible wrong
number, a step whose output nothing reviews, a misleading plot annotation, a script default that is
unsafe. **Most items will not have caused a scored miss**, and a clean 7/7 run can still produce a
long list. These observations exist only in the session transcript and are unrecoverable once it
closes, which is why they get written now rather than noted for later.

Write it even if the run was clean — a one-line file saying so is informative when someone later
sweeps the ladder, whereas a missing file cannot be told from a skipped step.

Attribute each architecture finding to a specific stage: the EDA, the candidate panel, the
build/fit/summarize loop, or the final selection. This architecture is the baseline the other three
are contrasted against, so a finding here is disproportionately valuable when it applies to *all*
of them — a single continuous context has no inter-agent handoff to blame, which makes it the
cleanest place to notice that a problem lives in the shared tooling or the shared methodology rather
than in a particular multi-agent design.

**Record, do not apply.** A fitting session that has seen its dataset's score is no longer blind for
that dataset, so do not edit skills, workflow files, or scripts that shape fitting decisions — write
the finding and stop. Narrow exception: a change with no bearing on any fitting decision (a
report-rendering bug, a wrong reference table, a helper that fails to populate a field) may be fixed
if the user asks for it directly — record it here as fixed-in-session, with what changed.

**This step must not touch `output/` either.**

---

## 10. Wrap up

State the final result:
- Architecture: single-react
- Run: `<run-dir>`
- Structural match %
- Parameter recovery verdict (PASS / WARN / FAIL)
- **Declared confidence** — overall + the mechanism summary, as the scorer echoed them, and whether
  any mechanism flag you rated `high` turned out wrong
- Final OFV
- n_rsnlme_runs, tokens_total + tokens_scope
- `scorer_version` from the score report (CONTRACT-v1.md §5.5)
- Any open issues or deviations from the contract

Do **not** look at `truth/` at any point before step 9.
