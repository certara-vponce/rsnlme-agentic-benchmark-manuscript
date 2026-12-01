# Run findings: evaluator-optimizer / dataset4-r5

Scored 5/7 structural (n_cmt and absorption missed; see `self-assessment.md`). The 3-iteration loop exited on budget without an ACCEPT. Fit budget used: 22/30. The persistent Evaluator ran on the primary path (spawn, then SendMessage ×2) and kept its full memory across iterations: it quoted its own earlier thresholds verbatim.

## A — Architecture

### A1. The Evaluator can rank against its own pre-committed fallback, and step 4 then follows the ranking
**Severity: high. On this run the deviation turned a pass on n_cmt into a fail.**

- In iteration 2 the Evaluator pre-committed that a 2-cmt candidate whose peripheral IIV shrinkage exceeds 50% is "not adoptable", with Fallback B meaning "choose between iter1 and the 1-cmt transit model by QPC".
- In iteration 3 that rule pointed to the 1-cmt transit model. The Evaluator ranked the 2-cmt model first anyway, calling it a "disclosed deviation": the failing term was "a nuisance variance". The orchestrator's step 4 says "select by the Evaluator's last ranking", so the deviation went through.
- Pre-commitment exists precisely so that a loose argument cannot carry the result after the fact. Here it was overridden in exactly that way, and nothing in the workflow arbitrates between the two.

**Suggested change:** in `nm-workflow-evaluator-optimizer.md` step 4, when the Evaluator's ranking contradicts its own pre-committed adoption or fallback rule, default to the pre-committed outcome. Allow an override only when the deviation rests on a fitted, usable comparison that the rule did not anticipate. Record both in `accept_trace.md` in either case.

### A2. A failing pre-committed rule can only be answered with a structural change, not a confirmation
**Severity: medium. Budget went into more structure while the cheaper diagnostic probe was never run.**

- The iteration-3 Evaluator named one feasible fix: fix ω²Q = 0 and confirm from two starts. It said the fix could not be run "because iteration 3 was the last".
- The fit budget was 20/30 at that point. The iteration cap, not the fit budget, blocked a single cheap fit. `aw-autonomous-execution` §2.4's "fit anyway if ≥25% budget remains" trigger only fires on probes declined "on expected value", so it did not apply.

**Suggested change:** add a post-loop "confirmation-only" allowance. If the loop exits on budget and the Evaluator's last critique names a single-fit, already-specified change to the selected model (fixing a boundary ω, a perturbed confirmation), and ≥25% of the fit budget remains, run it before selection. It must not change structure, which keeps the loop's contrast intact.

### A3. The §6.2b wrong-axis backstop only considers elimination, not absorption
**Severity: high. It fired correctly but pointed at the wrong alternative; detail in `self-assessment.md` (n_cmt).**

- The added compartment's IIV collapsed in all 7 fits (99–99.8% shrinkage).
- §6.2b required a nonlinear-elimination fit (run: Δ-2LL -0.4) and the compartment-dropped converse (the 1-cmt transit model). Both kept the iteration-2 absorption model fixed.
- The curvature the extra compartment absorbed appeared only after that absorption model changed (the first-order fit had a flat CWRES-vs-PRED). That is the cue §6.2b does not consider.

**Suggested change:** in `aw-structural-candidate-panel` §6.2b, also require an alternative-absorption candidate at the lower compartment count when the peripheral IIV collapses and the absorption model changed in the previous step. Mirror this in `nm-eo-evaluate.md`'s hard precondition.

### A4. Lag-time candidates with no SEs were discarded without a retry
**Severity: high. The data-supported absorption structure was rejected on a numerical property; detail in `self-assessment.md` (absorption).**

- The Tlag comparator gained 26.2 -2LL over first-order for one parameter, but RsNLME returned no sandwich SEs.
- The Evaluator's adoption rule ("no SEs → not adoptable") and the gate both discarded it on that basis. No perturbed retry was run.

**Suggested change:** in `aw-rsnlme-execution` §4b and `aw-structural-candidate-panel` §4, a converged but SE-less lag candidate gets one perturbed-start retry (it already counts against the budget). An SE-less loser on an axis caps that axis's confidence at `medium`, a rule `aw-submission-output` §2 already states and should repeat in the panel skill.

### A5. Generator prompts carry a condensed EDA, not the verbatim `eda_notes.md`
**Severity: low. Nothing visible was lost, but it departs from the command spec.**

`nm-eo-generate.md` says to paste `eda_notes.md` verbatim. To save tokens across 3 Generators, the orchestrator pasted a faithful condensation (design, integrity verdict, tables, inferences, triggers).

**Suggested change:** either allow a structured EDA digest explicitly (a section of `eda_notes.md` meant for prompts) or keep requiring verbatim text. As written, compliance depends on the orchestrator's judgement.

## B — Tooling

### B1. Transit-chain fits on RsNLME (DVERK) are strongly start-sensitive and often lack SEs
**Severity: high. The -2LL ranking between candidates moved by up to 20 points depending on start alone.**

- 1-cmt n=8 transit: -591.2 (SEs) vs -585.3 from a perturbed start (no SEs).
- n=12: -545.4 vs -565.6 from a different start.
- 2-cmt n=8: -578.6 (local minimum, worse than its own nested 1-cmt), -607.4, -615.4 (SEs) and -629.1 (no SEs).
- 9 of the 22 fits were unusable: RetCode 3 or no SEs.

These ODE profiles therefore cannot rank n_transit or nested structures to within ~20 points.

**Suggested change:** investigate the DVERK tolerance and `fast_optimization: InnerAD` settings for transit chains in `scripts/rsnlme/fit_candidate.R`. Consider a matrix-exponential path for linear transit chains, which are linear ODEs. Until then, `aw-rsnlme-execution` §9 should state the start-sensitivity explicitly.

### B2. `fit-report.Rmd` shows UTF-8 punctuation from `output/evaluator-optimizer/*.md` as mojibake
**Severity: low. Cosmetic only, but the human-facing report shows "â€”" in headings.**

Section headings such as "Accept trace â€”" and "Evaluator critiques â€”" render garbled in `fit-report.html`. The source files are UTF-8 without a BOM, so the template's `readLines()` is most likely reading them without `encoding = "UTF-8"`.

**Suggested change:** add `encoding = "UTF-8"` to the `readLines()` calls in the template's evaluator-optimizer section (and the matching council and orchestrator-workers sections). This is a pure rendering fix that could be done in-session if the user asks.

### B3. `rsnlme_to_outputs.R` sets `n_vpc_candidates: 1` regardless of how many candidates had a VPC
**Severity: low. A contract field silently understates.**

Three finalists got 200-replicate VPCs (iter1, iter2-transit8, iter3-2cmt). The adapter wrote 1, and the orchestrator corrected it to 3 by hand. The adapter only sees the selected run's directory.

**Suggested change:** count `vpc_summary*.yaml` under `analysis/*/` in `rsnlme_to_outputs.R`, mirroring how `fit_count.R` counts fits.

### B4. VPCs run in a candidate directory overwrite its `vpc/` and `vpc_summary.yaml`
**Severity: low. Avoided by renaming by hand.**

Running the 1000-replicate VPC on the selected candidate would have overwritten its 200-replicate finalist VPC (`vpc/`, `vpc_summary.yaml`). The orchestrator renamed the old ones to `vpc_200rep/` first. `run_rsnlme.ps1 -Mode vpc` has no `-out` option, despite the orchestrator text saying "pass `--out` explicitly".

**Suggested change:** give `-Mode vpc` an output-subdirectory parameter, or suffix outputs with the replicate count.

### B5. No in-tree helper computes the Evaluator's adoption metrics
**Severity: low. The orchestrator had to write them ad hoc.**

The pre-committed rules used DV−IPRED loess at fixed IPRED, CWRES-vs-TIME loess windows and CWRES-vs-PRED ranges. The orchestrator wrote `analysis/eo/fit_metrics.R` and `analysis/eo/cwres_pred.R` (span 0.75). Its first version silently mis-predicted the loess because of a `newdata` naming bug, and returned every fitted value. That was caught only because the output was obviously wrong.

**Suggested change:** promote a tested version into `submissions/scripts/` next to `nm_diagnostic_plots.R`, so Evaluator thresholds are computed the same way on every run.

## C — Scoring and contract

### C1. Transit vs lag is scored as a categorical miss with every absorption parameter MISSING
**Severity: medium. A design question, not a defect.**

A Savic chain with n ≥ 5 and a lag-time first-order model describe nearly the same input. Because the absorption enum treats them as unrelated, the submission loses the structural field and three parameters (`theta_ka`, `theta_alag1`, `omega_etalka`) show as MISSING, with no partial credit for the delay.

**Suggested change (contract question):** decide whether the absorption axis should record "delayed input" as a family. One option is a mapped delay quantity, such as transit MTT against lag + 1/Ka, so a near-equivalent representation is scored as such rather than as unrelated.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture (step 4 selection) | high | Default to the Evaluator's pre-committed fallback when its ranking contradicts it |
| A3 | Panel §6.2b / nm-eo-evaluate | high | Add an alternative-absorption candidate to the wrong-axis backstop |
| A4 | Panel §4 / RsNLME §4b | high | One perturbed retry for SE-less lag fits; cap axis confidence at medium |
| B1 | RsNLME transit ODE | high | Investigate DVERK/InnerAD start sensitivity; consider matrix-exponential transit |
| A2 | Architecture (post-loop) | medium | Allow one confirmation-only fit after a budget exit |
| C1 | Contract (absorption enum) | medium | Decide how transit vs lag delayed input is scored |
| A5 | nm-eo-generate | low | Allow or forbid a structured EDA digest in Generator prompts |
| B2 | fit-report template | low | Read loop records with `encoding = "UTF-8"` |
| B3 | rsnlme_to_outputs.R | low | Count finalist VPCs for `n_vpc_candidates` |
| B4 | run_rsnlme.ps1 VPC mode | low | Add an output-dir/suffix option |
| B5 | submissions/scripts | low | Ship a tested adoption-metric helper |
