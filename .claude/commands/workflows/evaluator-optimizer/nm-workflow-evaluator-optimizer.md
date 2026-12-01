---
description: Run the evaluator-optimizer workflow against a benchmark dataset — shared EDA → generate/fit/evaluate critique loop (≤3 iterations) → conformant submission
argument-hint: "<run-id> [r<N>]"
---

Run the **evaluator-optimizer** benchmark workflow against `datasets/<run-id>/input/`, where
`$ARGUMENTS` is `<run-id> [r<N>]` (the engine is Certara RsNLME; the replicate defaults to `r1`).
This architecture answers the structural-model question with an **explicit critique loop**: a fresh
Generator proposes/refines a model each iteration, a **single persistent Evaluator** critiques the
*fitted* result and returns `ACCEPT` or `REVISE` with a required next probe, and the loop repeats
until `ACCEPT` or the iteration budget is spent. That self-correcting loop — a separate critic, not
context-splitting (orchestrator-workers) and not consensus (council) — is this architecture's
contrast axis. The workflow reads only the blinded `input/` bundle, never `truth/` or `code/`.

Load `aw-autonomous-execution` and `aw-engine-selection` first: `aw-engine-selection` §2 lists the
skills this workflow uses (the shared layer plus `aw-rsnlme-execution`). Invoke each before the
relevant step. This architecture has no candidate panel of its own, but uses
`aw-structural-candidate-panel` for its §1c/§1d thresholds.

---

## Blinding guard (enforce before anything else)

This workflow is **blinded**. It may read **only** `datasets/<run-id>/input/` (the `<run-id>.csv`,
`README.md`, `dps.xlsx`) and its own `submissions/evaluator-optimizer/<run-dir>/` tree. It must
**never** read any answer-key path:

- `datasets/<run-id>/truth/` or `datasets/<run-id>/code/` (the sealed truth + generator).
- **Any other architecture's `submissions/<other-arch>/` or `scoring/<other-arch>/` output, for any
  run-id — including one already scored.** This is not sealed truth, but it is another, independent
  workflow's own reasoning/decisions on the same dataset; reading it before your own submission is
  final contaminates the cross-architecture comparison the benchmark exists to make. This also covers
  other replicates of the same architecture. Cross-architecture comparison is a post-hoc analysis task,
  never part of a fitting run.

**Pre-check:** before step 0, confirm none of the above has been read in this session. If a sealed
path has already been read, **stop and report**: the run is no longer blind and its result is not
valid.

**A dev/test run is not a scored result.** If you exercise this workflow while developing it, use a
throwaway run-id or delete the output afterward; do not let it coexist with or overwrite a real
submission.

### Multi-agent blinding surface — hard rule

This workflow spawns sub-agents (one Generator per iteration, up to 3; one persistent Evaluator).
**The orchestrating session — the one following this file — is the only agent in the entire workflow
that ever touches the filesystem**, with one deliberate, bounded exception: the persistent Evaluator
has narrow, path-scoped `Read` access to that iteration's own rendered diagnostic PNGs only
(`nm-eo-evaluate.md`'s BLINDING block names the exact paths). This is not a return to general tool
access; the Generator remains fully text-only. Except for that one case, no sub-agent is ever given a
file path or told to "go read X." Every fact a sub-agent needs is pasted as literal text into its own
prompt (or `SendMessage` payload) by the orchestrator, which alone reads `datasets/<run-id>/input/`.
Sub-agents are otherwise pure text-in/text-out: they never call Glob/Grep/Bash/PowerShell, and they
never write to disk — the orchestrator is the sole writer of every `analysis/eo/...` and
`output/evaluator-optimizer/...` file, built from each sub-agent's returned text. The prompts in
`nm-eo-generate` and `nm-eo-evaluate` each carry their own explicit "do not attempt file-system
access" line as defense in depth. **The persistent Evaluator does not weaken this** — it accumulates
only text the orchestrator pasted into it.

---

## Token-trail helper (use after each major step)

The `tokens_trail.csv` must be populated as the workflow progresses, not retroactively. After steps
1, 2, each loop iteration (3), at output-files (5), and at scoring (7), append a row with the helper,
run from the project root in PowerShell (the step label is the only thing you supply):

```powershell
# From the project root, with LITERAL values (e.g. dataset1-r1), never an unexpanded variable.
powershell -NoProfile -File .claude/scripts/append_token_row.ps1 -Arch evaluator-optimizer -RunDir <run-dir> -Step <step-label>
# step labels: "read_brief", "eda", "iter1", "iter2", "iter3", "output_files", "final_submission"
```

It reads the session from `CLAUDE_CODE_SESSION_ID` (never the newest-transcript fallback, which
cross-attributes counts when several sessions share a project dir), refuses to write a zero total, and
**warns when an `iter<N>` row is appended with `iter<N-1>` missing** -- a dropped checkpoint cannot be
reconstructed after the session -- and when a row repeats the previous row's cumulative total (two
steps appended together).

**KNOWN GAP -- this figure is MAIN-THREAD ONLY.** Task-tool sub-agents leave no records in the session
transcript, so the Generator/Evaluator turns are absent from it (same gap as council). ALSO record each
dispatch's harness-measured `subagent_tokens` (what the harness reports on completion, NOT a worker
self-report -- those were found unreliable in both directions) as you go and total it in
`output/tokens_trail_note.md`; it cannot be recovered after the session ends.

**A resumed agent reports cumulative usage.** The persistent Evaluator is one agent resumed by
`SendMessage`, so its successive completion notifications are running totals against the same task id
(e.g. 60,293 -> 88,231 -> 104,634). Count its **final** notification once; summing them inflates the
Evaluator's cost. Record which semantics you applied in `tokens_trail_note.md`.

---

## Engine (settle this before step 0)

Load `aw-engine-selection` now. It parses `<run-id>` and the replicate out of `$ARGUMENTS`, fixes
`<run-dir>` (`<run-id>-r<N>`, e.g. `dataset4-r4`), and maps each step below to its RsNLME command.
The engine is always `rsnlme`, the methodology version `v7`; both are recorded in `run_meta.yaml`,
never in a directory name.

**Tell the Evaluator the quality flags alongside the estimates** (`usable`, `quality_flags` from
`fit_summary.yaml`). An `ACCEPT` issued on a fit the plausibility gate marked unusable is a wasted
iteration out of three. The Evaluator may still demand a different *mechanism* — that is the point
of this architecture — but when the probe it requires is ODE-bound (saturable elimination), state
the ~70x cost against the remaining budget (`aw-rsnlme-execution` §9) before committing the iteration
to it.

---

## 0. Setup

1. **Resolve `$ARGUMENTS`** to a `run-id` (e.g. `dataset1`) and replicate (default `r1`), giving
   `<run-dir>`. Verify `datasets/<run-id>/input/` exists and contains `<run-id>.csv` and `README.md`.
2. **Scaffold submission directories** (idempotent). **`<run-dir>`** is `<run-id>-r<N>`, and **every
   `submissions/evaluator-optimizer/<run-dir>/` path below means that directory**:
   - `submissions/evaluator-optimizer/<run-dir>/analysis/eo/`
   - `submissions/evaluator-optimizer/<run-dir>/output/control/`
   (per-iteration `analysis/eo/iter<N>/` dirs are created as the loop runs.) Never overwrite an
   existing run directory — pick the next replicate number.

   Capture the commit now, at directory creation — before the loop starts, so a run spanning several
   iterations still records the state it began under:
   ```powershell
   $gitCommit = (& git rev-parse --short HEAD)
   ```
   The output helper writes both instrument fields: `methodology_version` from the required
   `--methodology-version v7` argument you pass it (plus `--replicate <N>` for a repeated cell),
   `git_commit` from the repository. Hold the hash above to check its value against — if they differ,
   the repository moved mid-run, which is a comparability event to report rather than record silently.
   Neither value is decided at the end and neither is ever backfilled.
3. **Copy and translate the dataset** into `submissions/evaluator-optimizer/<run-dir>/analysis/`
   (`aw-rsnlme-execution` §1: copy, then translate with `scripts/rsnlme/nm_to_nlme_data.R`).
   **Build the source path absolute, and run the copy on its own.** A bare relative `datasets/...`
   source can be refused by the harness's working-directory guard even though the path is inside the
   project, and unrelated statements chained after a refused one silently do not run.
   ```powershell
   $csv = Join-Path (Get-Location) "datasets/<run-id>/input/<run-id>.csv"
   Copy-Item $csv "submissions/evaluator-optimizer/<run-dir>/analysis/"
   ```
4. **Start `tokens_trail.csv`** in `submissions/evaluator-optimizer/<run-dir>/output/`:
   ```powershell
   powershell -NoProfile -File .claude/scripts/append_token_row.ps1 -Arch evaluator-optimizer -RunDir <run-dir> -Init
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
column set (C, ID, TIME, DV, AMT, EVID, MDV, CMT, DVID, RATE, ADDL, II + covariates). Keep this
README text — it is pasted into the Generator's prompt in step 3, so no sub-agent reads it.

**→ Append token-trail row** (step label `"read_brief"`).

---

## 2. EDA (shared, once)

Load the `aw-eda-pmx` skill. Perform the standard EDA on the dataset — `aw-eda-pmx` produces **two**
deliverables from one computation: `submissions/evaluator-optimizer/<run-dir>/analysis/eda_notes.md`
(agent-facing, no page budget) and `analysis/eda-report.html` (human-facing), exactly as single-react
and council do. Do **not** look at `truth/`. This EDA text is pasted into every iteration's Generator
prompt (and is available to the Evaluator only as the Generator relayed it).

**→ Append token-trail row** (step label `"eda"`).

---

## 3. The critique loop (generate → build → fit → evaluate)

Run up to **3 iterations**. Maintain a small ledger in memory: for each iteration, the proposed
structure, the candidate tag, the fit diagnostics, and the Evaluator's verdict. `N` starts at 1.

For iteration `N`:

1. **Generate.** Invoke `/workflows/evaluator-optimizer/nm-eo-generate <run-id> <N>`. It spawns a
   **fresh** Generator (iteration 1: brief + EDA; iteration ≥ 2: also the previous
   `critique.md` + `diagnostics.md`, which you paste in) and writes `analysis/eo/iter<N>/proposal.md`.

2. **Build.** Convert the proposal into a candidate spec `analysis/iter<N>-<tag>/iter<N>-<tag>.yaml`
   (`aw-rsnlme-execution` §2), naming it `iter<N>-<tag>` (e.g. `iter1-1cmt-iv-prop`) so the iteration
   stays traceable in `analysis/`. Use the proposal's initial estimates. Check the spec cheaply with
   `scripts/run_rsnlme.ps1 -DryRun` before estimating.

3. **No approval gate — state and proceed.** This run is autonomous (`aw-autonomous-execution` §2.1).
   Print the iteration's tag, structure summary, solver class (closed form or ODE), fixed effects with
   initial values, IIV terms and error model, then fit it. Autonomy removes the pause, not the
   disclosure. A hard ceiling of **30 estimation runs** applies across all iterations
   (`aw-autonomous-execution` §3); if no iteration converges, apply §2.2's recovery-then-best-effort
   policy rather than escalating.

4. **Fit.** Run it with `scripts/run_rsnlme.ps1 -spec iter<N>-<tag>.yaml -rundir <dir>`
   (`aw-rsnlme-execution` §3), then read `fit_summary.yaml`, `theta.csv` and `omega.csv` (§4) and
   write the summary — convergence, `usable`/`quality_flags`, OFV (`neg2ll`), per-parameter estimate
   and RSE, condition number, ETA/EPS shrinkage — to `analysis/eo/iter<N>/diagnostics.md`. Render
   the GOF/CWRES/ETA-panel PNGs (`gof_dv_pred.png`, `cwres_panel.png`, `eta_panel.png`) to
   `analysis/eo/iter<N>/diagnostics/` from `residuals.csv`, `Eta.csv` and `omega.csv`
   (`aw-rsnlme-execution` §6; `submissions/scripts/rsnlme_diagnostic_tables.R` reads them). Note the
   three PNG paths separately — step 5 passes them to the Evaluator as actual images, not just a
   description of them. Accept a candidate on `usable: yes`, not on the return code alone. If the fit
   fails or is unusable, apply the same targeted-modification-then-stop-at-3 rule single-react uses
   (edit the spec, re-run), counting against the fit-budget ceiling (`aw-autonomous-execution` §3)
   — but prefer to let the **Evaluator** drive the next structural move rather than hand-patching,
   since routing failures back through the critique is the whole point of this architecture.

   **VPC — at the final choice only, and only if the fit is `usable: yes`.** A VPC costs a simulation,
   and its value is in confirming the model the loop is about to settle on, not in scoring every
   iteration (`aw-structural-candidate-panel` §1c). Run it when this iteration is the last the
   budget allows, or when the Evaluator's previous critique makes an `ACCEPT` likely on this one —
   otherwise skip it and tell the Evaluator `VPC: NOT RUN — not at the final choice`. On the
   iterations in between, the GOF/CWRES/ETA panel carries the diagnostic load. When you do run it, the
   Evaluator is text-only and cannot run it itself, so run it here, inline in this step, with
   `scripts/run_rsnlme.ps1 -Mode vpc -rundir <dir> -replicates 200` (`aw-rsnlme-execution` §7, then
   `aw-vpc` §2), output scoped under `analysis/eo/iter<N>/vpc/` (render to that directory explicitly
   — do not rely on a shared-directory default, since a later iteration's VPC must not overwrite an
   earlier one's). Use **200 replicates** here, and compute the iteration's QPC per
   `aw-structural-candidate-panel` §1c (`write_qpc.R` → `analysis/eo/iter<N>/vpc/qpc_stats.csv`):
   `qpc_score` with its largest penalty, and `cov_p50` — and note the rendered PNG path(s) alongside
   the GOF/CWRES/ETA paths above — step 5 passes this to the Evaluator too, as both a numeric flag
   and an actual image.

5. **Evaluate.** Invoke `/workflows/evaluator-optimizer/nm-eo-evaluate <run-id> <N>`. The persistent
   Evaluator returns `ACCEPT` or `REVISE` + ranked deficiencies + a required next probe, written to
   `analysis/eo/iter<N>/critique.md`; `accept_trace.md` gets its per-iteration line and (on iteration
   1) the recorded persistence mechanism.

6. **Decide:**
   - `ACCEPT` → exit the loop; go to step 4 (selection) with this iteration as the accepted model.
   - `REVISE` and `N < 3` → `N = N + 1`, return to sub-step 1 (fresh Generator, critique fed forward).
   - `REVISE` and `N == 3` → **budget exhausted**; exit to step 4 with no ACCEPT (a recorded
     operational fact, not a failure to hide).

**→ Append a token-trail row after each iteration** (step label `"iter<N>"`).

Never write to `output/` during the loop — all working runs stay in `analysis/iter<N>-<tag>/`.

---

## 4. Final model selection

- **If the loop ended on `ACCEPT`:** the accepted iteration's fitted model is the submission. State
  the rationale in one paragraph, drawing on the Evaluator's accepting critique — do not re-decide
  independently.
- **If the loop exited on budget (no `ACCEPT`):** select the best model across the ≤3 iterations by
  the **Evaluator's last ranking**, broken by the standard ΔOFV rule among `usable: yes` candidates
  (prefer the simpler model unless ΔOFV > 3.84 per added df). Record that the loop **exited on
  budget without an ACCEPT** — this goes in `structure.yaml:notes`, `accept_trace.md`, and the fit
  report. Do not present a budget exit as if it were an accepted model. **If the selected iteration's
  last critique named an exceeded VPC or GOF/CWRES/IIV number** (§1c/§6.2d, §1d/§6.2e —
  see `nm-eo-evaluate.md`), name the specific gate and figures in that same `notes`/`accept_trace.md`/
  fit-report text as a disclosed caveat — the budget-exhausted rule lets the loop stop, it does not
  make the gate's finding go away, and a silent budget exit reads as a clean model that just ran out
  of iterations.

Copy the selected iteration's run artifacts into
`submissions/evaluator-optimizer/<run-dir>/output/control/` (`aw-rsnlme-execution` §5):

```powershell
$src = "submissions/evaluator-optimizer/<run-dir>/analysis/iter<N>-<tag>"
$dst = "submissions/evaluator-optimizer/<run-dir>/output/control"
foreach ($f in "iter<N>-<tag>.pml","iter<N>-<tag>.yaml","residuals.csv","Eta.csv","omega.csv","theta.csv") {
  Copy-Item "$src/$f" "$dst/$f"
}
```

**Promote the selected iteration's VPC.** Step 3's Fit sub-step ran a VPC at the final choice, at
`analysis/eo/iter<N>/vpc/`; per `aw-vpc` §5, promoting the *selected* iteration's VPC to
`output/vpc/` (PNG + matching `manifest.csv` row) is required, not optional, once one was performed
for it.

---

## 5. Write conformant output files

> **R invocation.** Run `Rscript` as `Rscript --no-init-file` (resolve the binary by glob, never by
> version number) so the renv autoloader does not fail on an unrestored library.

Invoke `aw-submission-output` §§2-6 for the full procedure; the output helper is
`submissions/scripts/rsnlme_to_outputs.R` (`aw-rsnlme-execution` §5). Use `--arch evaluator-optimizer`
throughout. This architecture's deltas from that skill's generic version:

- **`structure.yaml` `notes:`** — summarize the loop, e.g. *"Selected at iteration 2 of 3 (Evaluator
  ACCEPT); iteration 1 (1-cmt IV linear) rejected by the Evaluator for rising dose-normalized
  exposure → saturable elimination demanded."* If the loop exited on budget, say so explicitly.
- **Evaluator-optimizer-specific `confidence:` rule**, sharper than the generic one: the Evaluator may
  have **demanded a mechanism the Generator never actually fit** (e.g. saturable elimination demanded
  on the last iteration, but the budget ran out before a nonlinear candidate was fitted). An axis
  *raised in critique but never fit-tested* is **`low`, not `high`** — a demand is not a finding —
  and `basis:` should name the iteration that raised it (e.g. `elimination: low  # demanded iter3,
  never fitted (budget)`). Conversely, an axis where the loop actually fit and rejected an alternative
  earns `high` — that is exactly the evidence this architecture is built to produce.
- `n_rsnlme_runs` — written by the output adapter (`fit_count.R`; pinned definition in
  `CONTRACT-v1.md` §3.3). Check it against your fit log across all iterations.
- `n_vpc_candidates` — the number of candidates that actually received a VPC (step 3's Fit sub-step
  runs one only at the final choice).
- **`output/evaluator-optimizer/` — critique-loop record (additive, non-contractual)**, distilled
  from `analysis/eo/`:
  ```
  output/evaluator-optimizer/
    iterations.csv    # iter, structure_summary, tag, ofv, converged, usable, condition_number,
                      #   rse_flags, shrinkage_flags, verdict
    critiques.md      # each iteration's full Evaluator critique (verdict + ranked deficiencies + next probe)
    accept_trace.md   # how the loop terminated (ACCEPT at iter N, or budget-exhausted), the persistence
                      #   mechanism used (SendMessage vs pasted-history fallback), and the per-iteration trace
  ```
  Not read by `score_submission.R` — exists for the fit-report's Evaluator–optimizer loop section
  (fill in that section of `fit-report.Rmd`) and for human review.
- **`tokens_total`** — the `"output_files"` trail row's `cumulative_tokens` **plus** each sub-agent's
  own reported usage (Generator + Evaluator turns), polled as the loop proceeded.
  **`tokens_trail_note.md` is required for this architecture, not optional** — one row per polled
  turn, grand total at the end; it cannot be reconstructed after the fact. A declared total with no
  note behind it has turned out to be internally impossible before — write it as you go.
- `tokens_scope` — `complete` only if every sub-agent turn was polled and recorded in the note;
  otherwise `main_thread_only` if none were, or `partial` if some were but the note doesn't fully
  reconcile.

Write `structure.yaml`'s `confidence:` block before step 7 (scoring), and never revise it afterward.

**Three fields come from the spec and model of the iteration you selected — not from any Generator
proposal, and not from an earlier iteration.** The loop produces several models and several proposals
describing them, and the selected one may be iteration 2 while the last thing written was iteration 3's
critique:

- **`n_cmt`** — the dosed parent species' disposition compartments, excluding depot and transit.
  Recount against the selected iteration's `.yaml`/`.pml`. Add `n_cmt_per_analyte` if the species
  differ.
- **`residual.model` and `residual.domain`** — read the selected iteration's error model. The class is
  the variance structure on the natural scale, so additive error on a log-transformed DV is
  `proportional` + `domain: log`. A Generator that changed only the domain between iterations did not
  change the class, and `notes:` should not present that as a structural revision.
- **`parameters.csv`'s `scale` column** — read the selected iteration's `.pml`, one fixed effect at a
  time. Undeclared or invalid means that parameter is not scored.

Check the iteration number on every file you read here. Reading these off the wrong iteration is the
specific failure this architecture invites, because the loop leaves several plausible-looking
candidates on disk.

If you set `multi_analyte.present: true`, fill `analytes:` in the entry form — `name` + `role` +
`label_qualifier` per analyte (`aw-submission-output` §2, `CONTRACT-v1.md` §3.1b). A bare list of
names leaves every per-species parameter unmappable, so parameter recovery is not scored at all.
Take each `role` from what the model's error term actually predicts for that observation, not from
the analyte's name.

## 6. Validate conformance

Run `aw-submission-output` §8's checklist — including its field-by-field table (`n_cmt`,
`residual.model`/`residual.domain`, the `scale` column on every row, `methodology_version`/
`git_commit`) — plus:
- **Confirm the iteration.** `output/control/`'s `.pml`/`.yaml` must be the selected iteration's, and
  the `n_cmt` / `residual.*` / `scale` values must have been read from *those* files. Check the stem
  against `accept_trace.md`: an off-by-one-iteration declaration describes a real fitted model, so
  nothing downstream will flag it.
- `tokens_trail_note.md` — required for this architecture (see step 5's note above); its grand total
  plus the trail's final `cumulative_tokens` must equal `run_meta.yaml:tokens_total` exactly. Verify:
  ```powershell
  $trail = "submissions/evaluator-optimizer/<run-dir>/output/tokens_trail.csv"
  $rows  = Import-Csv $trail
  "last step recorded : " + $rows[-1].step        # MUST be 'final_submission' after step 7
  "cumulative         : " + $rows[-1].cumulative_tokens
  ```
  A trail whose last row is `output_files` means the run ended before step 7's row was appended —
  that is `tokens_scope: partial`, not `complete`. A declared total with no note behind it, or one
  that doesn't reconcile against the trail, has shipped before — this checklist item exists so
  validation catches it before scoring.
- `output/evaluator-optimizer/*` is additive and not part of the required-file checklist itself, but
  its absence means the fit-report's Evaluator–optimizer loop section has nothing to render — check
  it exists, and confirm any exceeded number on the selected iteration is named there as a
  disclosed caveat rather than silently (§4).

---

## 7. Score

```powershell
# Resolve Rscript by glob -- never hardcode the installed R version.
$rscript = (Get-ChildItem "C:\Program Files\R\R-*\bin\Rscript.exe" |
            Sort-Object FullName -Descending | Select-Object -First 1).FullName
& $rscript --no-init-file submissions/scripts/score_submission.R `
  --submission submissions/evaluator-optimizer/<run-dir>/output `
  --truth      datasets/<run-id>/truth/truth.yaml `
  --out        scoring/evaluator-optimizer/<run-dir>
```

This writes `scoring/evaluator-optimizer/<run-dir>/score_report.md` and appends a row to
`leaderboard/leaderboard.csv` (keyed architecture × run-id × model × methodology_version —
`architecture` reads `evaluator-optimizer`). Print the overall verdict and the structural match %.

**→ Append final token-trail row** (step label `"final_submission"`).

---

## 7a. Self-assessment (post-scoring reflection)

Invoke the `aw-truth-scoring` skill §8 if not already loaded. Read the `score_report.md` step 7 just
wrote (already-sanctioned content — not a new truth read) and write
`scoring/evaluator-optimizer/<run-dir>/self-assessment.md` per §8's format: one entry per WARN/FAIL
axis (declared confidence, evidence available at decision time, and a `well_calibrated_miss` /
`skill_gap` / `data_limitation` classification), or a one-line all-PASS note if there is nothing to
flag. Where relevant, name whether the miss survived because the Evaluator never demanded the right
probe, or because the loop exited on budget before a demanded probe could be fit-tested — this
architecture's critique loop makes that distinction meaningful in a way a single-pass architecture's
self-assessment cannot.

**This step must not touch `output/`.** The submission is already final as of step 6's validation —
do not resume the loop, refit, or edit `structure.yaml`/`parameters.csv` in response to what the
score report shows.

---

## 7b. Run findings (architecture + tooling improvements)

Invoke the `aw-run-findings` skill and write `scoring/evaluator-optimizer/<run-dir>/run-findings.md` —
the improvements to **this architecture** and to the **project's tooling** that this run surfaced, as
items a dev session can act on.

This is a different question from the self-assessment above. That one explains why a *scored axis*
missed; this one captures everything else the run exposed — a helper that emitted a plausible wrong
number, a stage whose output nothing reviews, a critique that could not be acted on, a script default
that is unsafe. **Most items will not have caused a scored miss**, and a clean 7/7 run can still
produce a long list. These observations exist only in the session transcript and are unrecoverable
once it closes, which is why they get written now rather than noted for later.

Write it even if the run was clean — a one-line file saying so is informative when someone later
sweeps the ladder, whereas a missing file cannot be told from a skipped step.

Attribute each architecture finding to a specific stage: the Generator's proposal, the Evaluator's
critique, the cross-iteration persistence mechanism, or the budget/exit rule. Two are especially
worth reporting because they are properties of the loop rather than of either agent: a critique whose
required probe the loop had no budget left to fit-test, and any degradation in the Evaluator's
persistence across iterations (a critic that has silently lost its earlier context is no longer the
persistent critic this architecture is built around).

**Record, do not apply.** A fitting session that has seen its dataset's score is no longer blind for
that dataset, so do not edit skills, workflow files, or scripts that shape fitting decisions — write
the finding and stop. A change with no bearing on any fitting decision (a report-rendering bug, a
wrong reference table, a helper that fails to populate a field) may be fixed only if the user asks
for it directly; record it here as fixed-in-session, with what changed.

**This step must not touch `output/` either.**

---

## 8. Wrap up

State the final result:
- Architecture: evaluator-optimizer
- Run: `<run-dir>`
- Structural match %
- Parameter recovery verdict (PASS / WARN / FAIL)
- **Declared confidence** — overall + the mechanism summary as the scorer echoed them, and whether any
  mechanism flag rated `high` turned out wrong
- **Loop outcome** — accepted at iteration N, or exited on budget; how many iterations ran; and — the
  headline for this architecture — **whether the Evaluator's critiques changed the structure across
  iterations** (did a REVISE actually catch a mechanism the first proposal missed, or did iteration 1
  already ACCEPT?)
- The persistence mechanism used (SendMessage vs pasted-history fallback), from `accept_trace.md`
- Final OFV
- n_rsnlme_runs, tokens_total + tokens_scope
- `scorer_version` from the score report (CONTRACT-v1.md §5.5)
- Any open issues or deviations from the contract

Do **not** look at `truth/` at any point before step 7.
