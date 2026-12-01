# Run findings: evaluator-optimizer / dataset4-r1

Recorded, not applied: this session has seen the rung's score, so it edits nothing that shapes fitting
decisions. Cross-reference: `self-assessment.md` (absorption, residual and IIV-V misses).

## A — Architecture

### A1. A converged fit with no SEs is treated as evidence against its mechanism, with no perturbed restart
**Severity: high — it drove the absorption miss on this rung.**

Iteration 1 (1-cmt, first-order + lag, IIV CL/V/KA) converged at RetCode 1 with plausible estimates
(tvTlag 0.214 h, tvKa 4.8 /h, ω²KA 2.19). The SE step failed (`non.pos. def. numerical Hessian`). The
Evaluator's critique attributed the failure to "a missing onset mechanism" and demanded transit
absorption. Its adoption rules then made "usable: yes" a hard gate, so the lag + KA-IIV structure was
never refitted from another start. By contrast, the 2-cmt model got a pre-registered perturbed restart
in iteration 3 (iter3e), which confirmed its optimum. The asymmetry came from the Generator's proposal,
not from any rule. `aw-structural-candidate-panel` §4 ("do not retry with different initials") and
`aw-rsnlme-execution` §4b both push a no-SE fit straight to "report and move on".

**Suggested change:** in `nm-eo-evaluate.md` (and panel skill §4/§5a), require one perturbed-start refit
of any converged candidate whose only flag is missing SEs, before its mechanism may be rejected. Make
"no SEs" a reason to repair the fit, not a structural finding.

### A2. The Evaluator's closed-form control changed two axes at once
**Severity: medium — it made the lag hypothesis look weaker than it was.**

The iteration-1 critique specified the control as "TLAG structure with combined error, with IIV moved
from KA to TLAG (leave KA without IIV if the two cannot coexist)". That changes the error model and the
IIV placement in one step. The control (iter2c) lost by 54 points to transit, and that comparison was
later the main basis for rating `absorption` `high`. The panel skill's "one variation per candidate"
rule (§1) is not restated in `nm-eo-evaluate.md`'s probe guidance.

**Suggested change:** add to `nm-eo-evaluate.md`: a control or companion probe must differ from its
reference on exactly one axis, or the critique must name each axis it changes.

### A3. Confidence `high` was assigned against a degenerate or weakened alternative
**Severity: medium — a confident miss in the calibration data.**

`aw-submission-output` §2 forbids `high` when the losing alternative's fit was degenerate. The
orchestrator cited the usable control and missed that the faithful form (iter1) was degenerate and the
control was weakened (A2). The rule as written checks "the losing fit", singular.

**Suggested change:** reword to: "the strongest fitted form of the alternative must be usable and
must differ from the winner on this axis only."

### A4. Persistent-Evaluator mechanics worked as designed
**Severity: low — positive observation, recorded for the sweep.**

`SendMessage` re-addressed the same Evaluator on iterations 2 and 3 without failure. Its cumulative
`subagent_tokens` were 69,895, then 90,778, then 117,514. It enforced its own pre-committed rule
against a diagnostically attractive 2-cmt fit, which kept `n_cmt` correct, and it openly declined to
apply one of its own fallbacks (Fallback 1) with a stated reason. No context degradation was observed.

## B — Tooling

### B1. Fisher-Score SE fit converged to a different optimum than the Sandwich fits from the same start
**Severity: medium — an SE-method switch silently changes the estimate.**

iter3g used the same spec as iter3d and was started at iter3d's estimates. The only change was
`std_err: Fisher-Score`. It ended at -2LL -603.264, against -610.234 for iter3d and iter3e. Estimates
moved too: Cl2 went from 15.45 to 14.25 and MTT from 0.552 to 0.541. Nothing in `fit_summary.yaml`
says the estimate itself depends on the SE setting.

**Suggested change:** investigate in `fit_candidate.R` whether `stdErr` alters the engine's estimation
path (e.g. the final iterations). Until then, document in `aw-rsnlme-execution` §4 that an SE-method
sensitivity fit is not an estimate-preserving operation.

### B2. Non-PD Hessian on every 2-cmt + transit fit, with plausible estimates confirmed from two starts
**Severity: medium — the engine gate cannot tell "unidentifiable" from "numerically awkward".**

All four 2-cmt fits failed the SE step: iter3, iter3c, iter3d and iter3e, the last two at an identical
optimum. On this design that may be genuine weak identifiability. But iteration 1, the generating
structure according to the score report, failed the same way. The gate's binary `usable` is then the
only signal the loop acts on.

**Suggested change:** have `fit_candidate.R` record the number and size of non-positive Hessian
eigenvalues, or try the engine's Hessian-free SE fallback automatically, and write both to
`fit_summary.yaml`. That lets a no-SE fit be judged as "near-singular in one direction" or
"globally flat".

### B3. `append_token_row.ps1` is blocked by execution policy as documented
**Severity: low — one failed call; fixed by adding `-ExecutionPolicy Bypass`.**

`powershell -NoProfile -File .claude/scripts/append_token_row.ps1 …` (the exact form in the
orchestrator) failed with `UnauthorizedAccess` on this machine.

**Suggested change:** add `-ExecutionPolicy Bypass` to the command in all four orchestrators.

### B4. EDA knit needs `RSTUDIO_PANDOC`, but `aw-eda-pmx` does not say so
**Severity: low — one failed knit.**

`rmarkdown::render` found the Strawberry Perl pandoc 2.5 on PATH and refused it ("2.8 or higher required").
`aw-submission-output` §4 documents the RStudio pandoc path; `aw-eda-pmx` §6 does not.

**Suggested change:** copy the `RSTUDIO_PANDOC` note into `aw-eda-pmx` §6.

### B5. `rsnlme_to_outputs.R` wrote `n_vpc_candidates: 1` although two candidates had VPCs
**Severity: low — corrected by hand to 2.**

The 2-cmt candidate's 200-replicate VPC (run with `-AllowUnusableFit`) was not counted. The adapter
also has no field for §2.6's mandatory record-set statement, so `data_exclusion_rule`,
`n_observations_full_data` and `sensitivity_fit` were added by hand.

**Suggested change:** count `vpc_summary.yaml` files under `analysis/` the same way `fit_count.R`
counts fits. Add an optional `--data-exclusion` argument that writes the §2.6 fields.

### B6. A 1000-replicate VPC left the 200-replicate `qpc_stats.csv` behind in the same `vpc/` directory
**Severity: low — stale file removed by hand before promotion.**

`write_qpc.R` was pointed at `<run>/vpc/qpc_stats.csv` for the 200-replicate finalist check. The
promotion VPC reuses `<run>/vpc/`, so the old QPC sat next to the new `.rds`. The adapter recomputed
QPC correctly (0.271), but a reader of `analysis/` could take the stale 0.293 for the promoted value.

**Suggested change:** have `vpc_candidate.R` clear `vpc/` (or write into `vpc_<nrep>/`) at the start of
a VPC.

### B7. `cmd /c` launch with redirect intermittently failed with "The system cannot find the path specified"
**Severity: low — re-run via `powershell -File` directly.**

The same `cmd //c "powershell … > …\launcher_stdout.txt 2>&1"` form worked for iteration 1 and failed
for both iteration-2 dry runs.

**Suggested change:** in `aw-rsnlme-execution` §3, recommend `powershell -NoProfile -File … > log 2>&1`
from the Bash tool over the `cmd /c` wrapper.

## C — Scoring and contract

### C1. A transit submission against first-order + lag truth leaves three truth parameters MISSING and MTT unmapped
**Severity: low — the scorer behaves correctly; recorded as a contract question.**

KA, ALAG1 and ω²KA are MISSING; MTT and IIV-MTT are unmapped. This is the right behaviour (different
quantities, no alias). It does mean an absorption-axis miss costs three parameter rows on top of the
structural field.

**Suggested change:** none to the scorer. Consider whether the leaderboard should separate "MISSING
because of a structural miss" from "MISSING on a correct structure".

### C2. The generating absorption structure may not be estimable with SEs on this design under FOCE-ELS
**Severity: medium — a contract-level question.**

The fit closest to truth (iteration 1) produced no SEs. Under the RsNLME usability gate, an
architecture that finds the generating structure still cannot submit it as `usable: yes`. A lag time
makes the likelihood non-smooth, which is a known Hessian hazard.

**Suggested change:** a maintainer should check, outside a blinded run, whether the generating model
refitted at truth yields SEs on RsNLME FOCE-ELS. If it does not, decide how the gate should treat a
lag-time model on this rung.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture (Evaluator / panel §4) | high | Require a perturbed restart before rejecting a no-SE fit's mechanism |
| A2 | Architecture (Evaluator probe design) | medium | Controls/companions vary one axis, or name every axis changed |
| A3 | Contract (confidence rule) | medium | `high` needs the strongest form of the alternative fitted usable |
| A4 | Architecture (persistence) | low | None; SendMessage persistence worked |
| B1 | Tooling (`fit_candidate.R`) | medium | Investigate why `stdErr` changes the optimum |
| B2 | Tooling (`fit_candidate.R` gate) | medium | Record Hessian eigen-diagnostics or a Hessian-free SE fallback |
| B3 | Tooling (orchestrators) | low | Add `-ExecutionPolicy Bypass` to the token-row command |
| B4 | Tooling (`aw-eda-pmx`) | low | Document `RSTUDIO_PANDOC` |
| B5 | Tooling (`rsnlme_to_outputs.R`) | low | Count all VPC'd candidates; add §2.6 exclusion fields |
| B6 | Tooling (`vpc_candidate.R`) | low | Clear `vpc/` per run, or per-replicate subdirectory |
| B7 | Tooling (launch idiom) | low | Prefer `powershell -File` over `cmd /c` |
| C1 | Scoring | low | Consider separating MISSING-by-structure in reporting |
| C2 | Contract (RsNLME gate) | medium | Check SE estimability of the generating model on this rung |
