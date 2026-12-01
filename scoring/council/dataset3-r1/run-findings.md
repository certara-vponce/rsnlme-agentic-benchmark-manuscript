# Run findings: council / dataset3-r1

Recorded, not applied (blinded-session rule). Cross-reference: `self-assessment.md` for the scored misses.

## A — Architecture

### A1. Stage-1 tie-break by raw first-place count re-introduces the popularity penalty mean-Borda removes
**Severity: medium — it decided which saturable candidate became a finalist.**

A and C tied on mean Borda (2.00). Cascade (a) "most 1st-place votes" gave A = 3, C = 2, but C (proposed by 3 advisors) was withheld from 3 of 5 reviewers and could collect at most 2 firsts; A (2 advisors) could collect 3. The rule `nm-council-review` stage 1 step 4 uses a raw count while step 3 explicitly forbids raw sums for the same reason. Here the extension probe on C made it moot (C lost by 357 on -2LL), but without spare budget the cascade would have silently eliminated the majority proposal on arithmetic.

**Suggested change:** make cascade (a) the first-place *rate* (firsts / n_reviewers who saw it); keep raw counts only as a later fallback.

### A3. Naive Fitter context payload is unworkable at this dataset size
**Severity: low — a deviation, recorded.**

`naive_fitter_context.md` (README + full raw CSV) was 150 KB. The Naive Fitter was given the README plus the raw rows of the first 3 subjects per study (`analysis/naive_fitter_subset.csv`) instead. Its proposal (transit n=4 + MM) still converged with the EDA-informed mechanistic advocate, so the EDA-groupthink probe still read, but on a reduced payload.

**Suggested change:** define the Naive Fitter payload as a bounded, rule-based raw subset (e.g. all rows of k subjects per study/dose) so the deviation becomes the protocol.

### A4. Mixed linear+MM recorded as a "deferred axis" has no mechanism to resurface except budget triggers
**Severity: low — handled by judgement here.**

Only one risk-section promotion is allowed; mixed (2 mentions) lost to linear (5). Several stage-1 reviewers then named it as the more identifiable saturable form. It was not fitted because Km located inside the observed range (panel §1a's stated condition). That reasoning is sound, but nothing in the workflow obliges the orchestrator to state the deferred axis's disposition.

**Suggested change:** require `EXPLORE.md` to close every deferred axis from `collapse.md` with fitted / not-fitted-because.

## B — Tooling

### B1. RsNLME spec cannot express time-varying clearance (autoinduction)
**Severity: high — guaranteed parameter misses on any rung with induction; see self-assessment.**

The EDA quantified autoinduction (day-8 AUC ×0.67; troughs ~10x below superposition) and every candidate showed occasion-structured CWRES, but `scripts/rsnlme/fit_candidate.R` has no enzyme-turnover / time-on-treatment / IOV option. The uninduced-only probe showed the consequence directly (Km 7.6 → 22.4 mg/L).

**Suggested change:** add an `elimination_modifier: {type: enzyme_turnover, on: Vmax|Cl}` (or an IOV-on-occasion option) generating PML via `pml_absorption.R`'s textual path; or sanction a custom-PML candidate route with the same plausibility gate.

### B2. Combined error is unusable on wide-range data: CEps lower bound 0.001 is fixed and residual parameters cannot be FIXed
**Severity: medium — forced a panel-wide data exclusion and error-domain change.**

Fit #1 (combined): CEps pinned at the 0.001 floor (`RESIDUAL_BOUNDS c(0.001, 0.0001, 0)` in `fit_candidate.R`), no SEs, `usable: no`. Observations reach 1e-4 mg/L, so the additive SD wants to go below the floor. The spec cannot FIX a residual parameter, which is the panel skill's own remedy for zero-prediction records ("a small fixed additive floor").

**Suggested change:** scale the additive-SD lower bound to the data (e.g. 1e-3 × min positive DV) and support `residual.fixed: [sd]`.

### B3. A lag time pinned at the earliest observation passes the plausibility gate with an artificially tiny RSE
**Severity: medium — a quietly non-identified parameter reads as the most precise one.**

B3: Tlag 0.45215 h vs earliest post-dose obs 0.4542 h, RSE 0.097%, condition number 10626, `usable: yes`. C reproduced it (0.4525). The gate checks SE presence and sign, not whether an estimate sits on a data edge.

**Suggested change:** add a gate flag when `tvTlag` is within ~1% of the minimum post-dose observation time; also flag cond > 10000 as a quality flag (it is reported but not flagged).

### B4. Sandwich SE fails on ODE MM fits; the Fisher-score fallback is undocumented
**Severity: medium — cost one extra fit and marks a sound model unusable.**

A3 (fit #5): `Cholesky factorization of numerical Hessian failed (infohess=2)` → all Stderr empty → `usable: no`, yet the engine log printed successful score-based SEs (all RSE ≤ 25%). Refitting with `std_err: Fisher-Score` (fit #7) gave a usable fit with identical estimates and OFV.

**Suggested change:** in `fit_candidate.R`, when Sandwich SEs are empty but the engine log reports "Score based std error successful", either retry the SE step with Fisher-Score or surface the score-based SEs with a flag; document this in `aw-rsnlme-execution` §4.

### B5. The VPC launcher's own render and the adapter's promotion use 6 bins, linear axes, no pc — with a >25%-bin warning
**Severity: medium — the promoted VPC is the one the launcher's warning says under-reports misfit.**

`run_rsnlme.ps1 -Mode vpc` renders `--bin-count` = obs/subject → 6 bins; one bin held 31% of observations (warning printed). `rsnlme_to_outputs.R` promoted that `_npc_tad.png` automatically. The 14-bin pcVPC was promoted by hand alongside it. Both renders also show a broken simulated 5th-percentile line (drops to ~0.05 at 6 h TAD) that looks like a binning artifact with dense nominal ties.

**Suggested change:** default the launcher render to `--pc TRUE`, log axes and a minimum bin count that keeps every bin under the 25% share; promote that render.

### B6. Background launches through `cmd //c` with a bash-variable path fail silently with exit 0
**Severity: low — cost one round trip; could lose a fit silently.**

`cmd //c "... -rundir ...\\$t ..."` printed "The system cannot find the path specified" and no fit.log, but the background task reported exit 0 because `echo` ran last. `start /b` inside `cmd //c` also launched nothing. Literal paths work.

**Suggested change:** document in `aw-rsnlme-execution` that the launcher should be invoked with literal paths, and check `fit.log` existence after launch.

### B7. Environment gaps: PKNCA and `here` not installed; `ggcertara` absent from the renv library; pandoc on PATH is 2.5
**Severity: low — workarounds applied.**

EDA used a hand-rolled linear-up/log-down NCA. `nm_diagnostic_plots.R` printed "ggcertara not installed — fallback" under the renv library, while the fit report needs ggcertara and rendered only with the user library (no `R_LIBS_USER` override). PATH pandoc (Strawberry Perl 2.5) is too old; `RSTUDIO_PANDOC` set to RStudio's quarto pandoc.

**Suggested change:** add PKNCA/here/ggcertara to renv or document the library precedence for each script.

### B8. `append_token_row.ps1` always records `subagents=0`
**Severity: low — the note is the real record.**

Every trail row reports `subagents=0`; the 16 dispatches (1,010,271 tokens) were tracked by hand in `tokens_trail_note.md`.

**Suggested change:** accept a `-SubagentTokens` argument or state in the trail header that the column is not populated.

## C — Scoring and contract

### C1. `run_meta.yaml` has no field for record exclusions
**Severity: medium — a data-handling choice that changes the likelihood is invisible to the leaderboard.**

101 pre-first-dose observations were excluded (rule stated in `EXPLORE.md`, `structure.yaml` notes and the fit report), but there is no contract field, so `n_observations: 2253` alone does not show that records were dropped.

**Suggested change:** add `n_obs_excluded` + `exclusion_rule` to CONTRACT §3.3.

### C3. Session-hygiene carry-over
**Severity: low.**

At session start, the injected git status showed untracked submission directories, and a previous session's handoff had been skipped, contrary to the CLAUDE.md rule to commit or remove candidate directories before a blinded run.

**Suggested change:** have `/session-resume` refuse a blinded run while untracked `submissions/*/*/analysis/` directories exist.

## Triage
| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | council stage-1 tie-break | medium | Use first-place rate, not raw count |
| A3 | Naive Fitter payload | low | Define a bounded raw-subset rule |
| A4 | deferred axes | low | Require EXPLORE.md to close each deferred axis |
| B1 | RsNLME spec | high | Add time-varying clearance (enzyme turnover / IOV) |
| B2 | RsNLME residual | medium | Data-scaled additive floor; allow FIXed residual |
| B3 | plausibility gate | medium | Flag Tlag at data edge and cond > 10000 |
| B4 | RsNLME SE step | medium | Fall back to Fisher-score SEs automatically |
| B5 | VPC render/promotion | medium | Default pc, log axes, bins under 25% share |
| B6 | launcher invocation | low | Literal paths; verify fit.log exists |
| B7 | environment | low | Install/document PKNCA, here, ggcertara, pandoc |
| B8 | token helper | low | Populate or drop the subagents column |
| C1 | contract | medium | Add exclusion fields to run_meta |
| C3 | session hygiene | low | Block blinded runs on untracked analysis dirs |
