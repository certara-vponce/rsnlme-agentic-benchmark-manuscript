# Run findings: evaluator-optimizer / dataset4-r10

Recorded only; nothing was applied in this session. Scored misses are in `self-assessment.md`; the items here are what the run exposed about the architecture, the tooling and the scorer.

## A — Architecture

### A1. The Evaluator turned an SE failure into a demand for a different mechanism
**Severity: high. This decided the structural outcome.**

At iteration 1, the first-order + tlag fit converged to a reproducible optimum (−2LL −515.785 from 2 starts) but had no SEs. The Evaluator ranked "unusable" as deficiency 1 and "ω²Ka 2.16 = misfit absorbed into IIV" as deficiency 2, then required a transit chain. No probe tried to recover precision for the same structure: a different Hessian method, a profile over fixed tlag, or tlag IIV. The fresh Generator had no history to push back from, so it complied, as the architecture intends. Nothing in the loop asks whether the failure is a precision problem or a mechanism problem. (Self-assessment: absorption, n_cmt.)

**Suggested change:** Add a rule to `nm-eo-evaluate.md`'s criteria. When a fit is unusable only through missing SEs at a reproducible optimum, the next probe must first try to recover precision for the same structure. A change of mechanism is allowed only if that attempt fails or the diagnostics independently name a mechanism.

### A2. The Evaluator's criteria omit the EDA skill's warning about large ω²Ka
**Severity: medium. A known heuristic trap goes unguarded in the only agent with authority to change structure.**

`aw-eda-pmx` §1c-ii says a large OMEGA(KA) does not by itself indicate a defect, and that 100–300% absorption CVs occur in real oral PK. The `nm-eo-evaluate` prompt has no equivalent, and the Evaluator read ω²Ka 2.16 (CV about 275%) as "implausible".

**Suggested change:** Copy that caveat into the Evaluator's GOF/CWRES/IIV criterion.

### A3. The hard ACCEPT precondition can be met by a probe that never tests the added compartment
**Severity: medium. A 2-cmt model with no identifiable peripheral IIV passed the gate.**

The §6.2b-style precondition ("added compartment with no IIV, so a nonlinear candidate is required") was satisfied by fitting MM. MM collapsed to linear in all 3 starts, and IIV on V2 was unidentifiable (shrinkage about 100%). Neither result bears on whether the second compartment is real. The positive late-CWRES drift that justified the compartment was already present on the iteration-1 structure, which had one compartment.

**Suggested change:** The precondition should also require that the simpler model's terminal signature persists under the alternative absorption structure. Here that means 1-cmt + first-order + tlag versus 2-cmt + transit.

### A4. The Generator's edge rule was overridden by an orchestrator cheap-probe extension that has no stopping rule
**Severity: low. The cost was absorbed (about 10 cheap fits), but the decision path was improvised.**

The Generator allowed one extra grid point (n = 9). Under autonomy §2.4 the orchestrator then added n = 14 and n = 20, three common-start refits and a perturbed refit. Nothing fixes in advance when a profile over a structural integer stops.

**Suggested change:** State a profile-extension rule in `aw-structural-candidate-panel`: double n until −2LL worsens by more than 3.84 twice, with a cap.

### A5. Evaluator persistence held for all three iterations
**Severity: low. Recorded so a sweep can count it.**

SendMessage to the same agent worked for iterations 2 and 3. The Evaluator referred back to its earlier demands and its pre-committed rules, and it judged against them mechanically. Harness running totals were 67,451, 88,034 and 103,075. The fallback was never needed.

**Suggested change:** None.

## B — Tooling

### B1. RsNLME FOCE-ELS optimizer optima do not reproduce for transit (ODE) models
**Severity: high. ΔOFV comparisons the loop relied on were the same size as same-model noise.**

The same model from different starts ended far apart:

| Model | −2LL across starts |
|---|---|
| 1-cmt transit, n = 9 | −594.16, −583.17 (restarted from its own best estimates), −535.13 |
| 2-cmt transit, n = 9 | −634.82 (no SEs), −621.15, −618.28, −580.52, −578.46 |

All fits were flagged converged (RetCode 1–3). Only n = 6 reproduced (−578.05 / −578.07). The runs differ in tvMTT (0.46–0.58) and the proportional/additive split; CL and V are stable. Restarting from the best optimum's own estimates did not return that optimum (−594.16 became −583.17), so the optimizer stops early rather than finding distinct local minima. A single-start ΔOFV on this engine can be off by tens of points, and it reads as a clean converged result.

**Suggested change:**
- Investigate in a dev session: the ODE solver tolerance on the generated-PML transit path, `num_iterations`, InnerAD and the MPI setup. Run `-parallelMethod None` on the same spec to test for nondeterminism.
- Until resolved, document in `aw-rsnlme-execution` §4 that ODE-path optima need at least 3 starts before ranking.

### B2. The engine reports RetCode 3 / "converged" for fits that stopped short
**Severity: medium. The convergence field cannot be trusted to mean an optimum on this path.**

Several RetCode 2 and 3 fits sat 10–60 points above a reachable optimum for the same model (B1). `aw-rsnlme-execution` §4a treats 1–3 as success.

**Suggested change:** Add a note to §4a that RetCode 2/3 on generated-PML ODE models should be confirmed with a restart.

### B3. The lag-time fit on the built-in `pkmodel` path loses all SEs
**Severity: medium. The gate correctly refuses the fit, but the scored-correct structure became unusable on this engine.**

`iter1-1cmt-oral-tlag-comb`: the sandwich (LAGL) step failed with "non.pos. def. numerical Hessian", the FOCE Hessian fallback also produced nothing, and the perturbed start gave the same result. No alternative SE path or a smooth-lag parameterisation is available through the spec grammar.

**Suggested change:** Expose `engine.std_err` alternatives (Hessian, Fisher score) and document the tlag/SE interaction in `aw-rsnlme-execution` §2.

### B4. `rmarkdown` auto-detects the quarto CLI as pandoc
**Severity: low. The EDA HTML render printed an error but finished; the report was produced.**

The EDA knit printed `ERROR: Unknown command "TMPDIR=..." Did you mean command "serve"?`, which is quarto's CLI being called as pandoc. Setting `RSTUDIO_PANDOC` to `C:/Program Files/RStudio/resources/app/bin/quarto/bin/tools` (pandoc 3.6.3) did not stop the message on the EDA render, but the fit-report render with the same setting was clean. The HTML was complete both times.

**Suggested change:** Pin `RSTUDIO_PANDOC` in a shared render helper, and check `rmarkdown::find_pandoc()` output in `aw-eda-pmx` §6.

### B5. The adoption-rule loess metrics had no shared helper
**Severity: low. A bespoke script was written mid-run (`analysis/eo/adoption_metrics.R`).**

The Evaluator's rules named windowed CWRES-vs-TIME loess bands and a DV-vs-IPRED loess deviation. `nm_diagnostic_plots.R` prints only max |loess|, so the orchestrator wrote its own script. This means the Evaluator's thresholds are judged with an ad hoc span (0.75), which may differ from what the PNG loess shows. The iteration-1 0–2 h values from the script ([0.02, 0.04]) did not match the visual read of about −0.3.

**Suggested change:** Make `nm_diagnostic_plots.R` print windowed loess values (early / late), with the same span as the rendered panel.

### B6. Spec assembly in an orchestrator here-string silently dropped a newline
**Severity: low. Cost one failed launch of 7 arms, not counted against the budget.**

YAML specs built by concatenating PowerShell here-strings lost the newline after `dv: DV`, and every launch exited 1 at `yaml.load`. This is an orchestrator bug, but there is no "validate spec" step before launching a batch.

**Suggested change:** Recommend `run_rsnlme.ps1 -DryRun` (or a fast `yaml::read_yaml` check) on generated specs before a batch.

## C — Scoring and contract

### C1. The confidence rule forces `low` on axes that cannot be fitted for this modality
**Severity: low. It produces "correct but hedged" noise in calibration.**

tmdd and cellular_kinetics were declared low by rule ("never fitted → low") for an oral small molecule, and the score report flags both as "correct but hedged". The same applies to residual, where combined was the only class fitted.

**Suggested change:** A contract-level question: should a modality-inapplicable mechanism get an explicit `not_applicable` confidence instead?

### C2. ΔOFV-based rules need a notion of optimizer reproducibility
**Severity: medium. Adoption and ranking rules assume one reproducible optimum per model.**

On this engine (B1), "best of starts versus best of starts" was improvised by the Evaluator. The contract and the panel skill rank on single-fit OFV.

**Suggested change:** Add an optional `ofv_starts` / `ofv_spread` field to `run_meta.yaml`, and a panel-skill rule for multi-start ranking on RsNLME ODE models.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | nm-eo-evaluate | high | SE-only unusable fit at a reproducible optimum: require a precision-recovery probe before a change of mechanism |
| A2 | nm-eo-evaluate | medium | Add aw-eda-pmx §1c-ii's large-ω²Ka caveat to the Evaluator criteria |
| A3 | nm-eo-evaluate / panel §6.2b | medium | Precondition must test the added compartment, not only elimination |
| A4 | panel skill | low | Stopping rule for profiling a structural integer (n_transit) |
| A5 | EO persistence | low | None: SendMessage persistence worked across 3 iterations |
| B1 | RsNLME ODE path | high | Investigate non-reproducible optima; require ≥3 starts before ranking |
| B2 | aw-rsnlme-execution §4a | medium | RetCode 2/3 on ODE models: confirm with a restart |
| B3 | RsNLME tlag / SE | medium | Expose alternative SE methods; document the tlag Hessian failure |
| B4 | report rendering | low | Pin pandoc in a shared render helper |
| B5 | nm_diagnostic_plots.R | low | Print windowed CWRES / IPRED loess metrics |
| B6 | orchestrator spec assembly | low | Dry-run or YAML-validate generated specs before a batch |
| C1 | contract confidence | low | Consider `not_applicable` for modality-inapplicable axes |
| C2 | contract / panel ranking | medium | Multi-start OFV reporting and ranking on the RsNLME ODE path |
