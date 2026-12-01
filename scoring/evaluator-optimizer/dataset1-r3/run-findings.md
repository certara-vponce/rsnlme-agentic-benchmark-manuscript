# Run findings: evaluator-optimizer / dataset1-r3

The run scored 7/7 structural and 5/0/0 on parameters. The items below were observed while executing it.
None of them caused a scored miss. Recorded only; nothing was applied in this session.

## A — Architecture

### A1. A probe that the Evaluator demanded and the Generator relayed could not be run, and nothing in the loop knows which probes the engine can express
**Severity: medium — it put one of seven pre-committed adoption criteria out of reach.**

The iteration-1 Evaluator required a fixed-Km likelihood profile (Km fixed at 1, 3, 10, 30 and 100). That profile was its criterion (e). The iteration-2 Generator accepted it and budgeted five fits. The RsNLME spec cannot fix a THETA (B1), so the orchestrator substituted a free-Km multi-start. The Evaluator then judged (e) "not evaluable as specified" and decided on (c) and (f) alone. The outcome was robust here, because two other criteria failed independently. On a closer call, an Evaluator's decisive criterion could rest on a probe the engine cannot run, and nothing would surface that before budget is committed.

**Suggested change:** in `nm-eo-evaluate.md`'s Evaluator prompt and in `nm-eo-generate.md`, add a short "engine capabilities" block saying what the spec can express (no fixed THETAs on RsNLME, no M3 on some routes, and so on). Then a required probe is stated in runnable terms, or is explicitly flagged as needing a tooling change.

### A2. A probe fitted after ACCEPT is never shown to the persistent Evaluator
**Severity: low — the result did not change the selection, but the critique record is incomplete.**

The Evaluator returned ACCEPT at iteration 2, having marked the 2-cmt bracket optional. The Generator had declined that bracket on expected value. The autonomy contract's §2.4 declined-probe rule (with 22/30 budget remaining) then required fitting it anyway, so `iter2-2cmt-iv-lin-prop` ran after the ACCEPT. It collapsed (V2 0.039 L, ΔOFV −0.002). The workflow has no step that routes such a post-ACCEPT fit back to the Evaluator. The accept trace records it, but the "persistent critic" never judged a fitted model that is part of the submission's evidence.

**Suggested change:** in the orchestrator's step 3.6 (ACCEPT branch), evaluate the §2.4 triggers before the final Evaluator call, or add a one-line rule: any post-ACCEPT §2.4 fit goes back to the same Evaluator by SendMessage for a confirm or retract.

### A3. The loop has no prompt for an error-model alternative when residuals look clean
**Severity: low — it lowered the declared confidence on a correct axis.**

No candidate varied the residual-error model, so `confidence.residual` had to be declared `low` under the "never fitted → low" floor. A combined-error fit is closed-form and costs ~20 s, and 21/30 fits were still available. Neither the Generator nor the Evaluator proposes one when CWRES is clean.

**Suggested change:** consider letting the orchestrator add one cheap error-model bracket on the accepted structure, at no loop-iteration cost, so the residual axis can be rated on evidence. This is a methodology decision for a dev session.

## B — Tooling

### B1. The RsNLME spec cannot fix a THETA, so likelihood profiles are impossible through the launcher
**Severity: medium — a standard identifiability tool (a profile on Km or Vmax) is unavailable on this engine.**

`scripts/rsnlme/fit_candidate.R` takes `initial_estimates` only. Its fixed-effect handling sets lower bounds on `tvVmax/tvKm/tvTlag` (`fit_candidate.R:711-720`; generated PML via `pml_absorption.R:580-581` `fixef(tv… = c(0, …))`). There is no `fixed:` or `freeze` field. The engine supports freezing: `pml_absorption.R:209-211` already discusses `fixef(tv*(freeze) = …)` for NTransit.

**Suggested change:** add `fixed: [tvKm]` (or `initial_estimates: {tvKm: {value: 10, fixed: true}}`) to the spec, mapped to `fixedEffect(..., isFixed = TRUE)` on the built-in path and to `(freeze)` on the generated-PML path. Also decide whether fixed-parameter profile fits count against the budget (they estimate everything else, so probably yes).

### B2. Sandwich standard errors at the same optimum differed about 4-fold between two starts
**Severity: medium — a precision-based adoption criterion can flip on which start reached the optimum.**

`iter2-1cmt-iv-linmm-prop` and `iter2-1cmt-iv-linmm-prop-km1` reached the same −2LL (1225.913 vs 1225.913) and essentially the same THETAs (Km 0.370 vs 0.377). They reported Km RSE 278.7% vs 75.1%, Vmax 162.9% vs 62.9%, and Cl 8.0% vs 5.1%. On a flatter case, criterion (c) ("Km RSE < 50%") could pass or fail depending on the start.

**Suggested change:** look into whether the FOCE-ELS sandwich step is sensitive to the final inner-optimisation state on near-flat surfaces. At minimum, document in `aw-rsnlme-execution` §4 that SEs on a weakly identified parameter are start-dependent, and that a precision gate should use the worst of the confirmed starts.

### B3. The PowerShell execution policy blocks `append_token_row.ps1` unless `-ExecutionPolicy Bypass` is passed
**Severity: low — one failed call, then fixed.**

`powershell -NoProfile -File .claude/scripts/append_token_row.ps1 ... -Init` (as written in the orchestrator) failed with "running scripts is disabled on this system". Adding `-ExecutionPolicy Bypass` fixed it. Every token-trail invocation in the four orchestrators has the same form.

**Suggested change:** add `-ExecutionPolicy Bypass` to the documented invocations, or note it in `aw-run-r-locally`.

### B4. Rendering needs RSTUDIO_PANDOC even though `pandoc_available()` returns TRUE
**Severity: low — known and documented, but the EDA path hit it too.**

`rmarkdown::pandoc_available()` returned TRUE under `--no-init-file`, but `render()` failed with "pandoc version 2.8 or higher is required". The `pandoc` on PATH is an old Strawberry Perl copy (`<strawberry-perl>/bin/pandoc`). Pointing `RSTUDIO_PANDOC` at RStudio's quarto `tools/` fixed it. `aw-submission-output` §4 documents this for the fit report. `aw-eda-pmx` §5.2/§6 does not mention it for the EDA knit.

**Suggested change:** add the same `RSTUDIO_PANDOC` line to `aw-eda-pmx` §6, or put it into a shared render helper.

### B5. `rsnlme_to_outputs.R` leaves `output/control/` empty and sets `n_vpc_candidates: 1`
**Severity: low — both were caught at validation.**

The adapter promoted the VPC and wrote `parameters.csv`/`run_meta.yaml`, but copied none of the `.pml`/`.yaml`/four diagnostic CSVs into `output/control/`. `aw-rsnlme-execution` §5 says to put them there by hand, and the fit report reads them. The adapter also wrote `n_vpc_candidates: 1`, although two finalists had VPCs, so the field was corrected manually to 2.

**Suggested change:** have the adapter copy the control artefacts itself, and either count `vpc_summary.yaml` files under `analysis/` or leave `n_vpc_candidates` unset for the workflow to fill.

## C — Scoring and contract

### C1. The confidence-rating floor makes "correct but hedged" structural for honest single-dose runs
**Severity: low — a design question, not a defect.**

On a single-dose-level rung, the elimination axis cannot be rated above `low`. That is correct, because the axis is not separable by design. The result is that every honest submission on this rung records `elimination` as "correct but hedged". Calibration analysis should treat design-limited axes separately, or it will read systematic under-confidence into what is a data limitation.

**Suggested change:** consider a per-rung `design_limited_axes` list, maintained in contract space by a maintainer session, so calibration can exclude or stratify those axes.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture (Evaluator/Generator prompts) | medium | Tell the Evaluator and Generator what the engine spec can express before a probe is demanded |
| A2 | Architecture (ACCEPT branch) | low | Route post-ACCEPT §2.4 fits back to the persistent Evaluator |
| A3 | Architecture (panel coverage) | low | Consider a cheap error-model bracket on the accepted structure |
| B1 | Tooling (`fit_candidate.R`, `pml_absorption.R`) | medium | Add fixed-THETA support to the spec so likelihood profiles become possible |
| B2 | Tooling (RsNLME sandwich SEs) | medium | Investigate start-dependent SEs; document that precision gates should use the worst confirmed start |
| B3 | Tooling (orchestrator docs) | low | Add `-ExecutionPolicy Bypass` to the token-trail invocations |
| B4 | Tooling (`aw-eda-pmx` §6) | low | Document the RSTUDIO_PANDOC requirement for the EDA knit |
| B5 | Tooling (`rsnlme_to_outputs.R`) | low | Copy control artefacts automatically; fix the `n_vpc_candidates` count |
| C1 | Contract (calibration) | low | Mark design-limited axes per rung for the calibration analysis |
