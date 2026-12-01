# Run findings: evaluator-optimizer / dataset3-r1

Observed while executing the run (2026-11-08, claude-opus-5-5). Recorded only — nothing here was applied.
Cross-reference: `self-assessment.md` covers the scored misses (elimination, Vmax/Km, MTT, SIGMA).

## A — Architecture

### A1. The Evaluator can demand a surrogate for an unexpressible mechanism, and the declaration then records the surrogate as the mechanism
**Severity: high — produced this run's only structural miss.**

At iteration 1 the Evaluator correctly diagnosed time-dependent clearance (CWRES-vs-TIME +0.2/−0.4; Day-1 vs Day-7/8
troughs) and, told it was not expressible, demanded parallel linear+MM as "the best expressible stand-in for the
unexpressible autoinduction". That structure won on ΔOFV (−28) and was declared `elimination: mixed`. Nothing in
`nm-eo-evaluate.md`, `nm-workflow-evaluator-optimizer.md` §5 or `aw-structural-candidate-panel` §1a "Declaring what you
fitted" distinguishes a term added *to absorb an unexpressible mechanism* from a term evidenced in its own right.

**Suggested change:** in `nm-eo-evaluate.md` require the Evaluator to label any probe it demands as a surrogate, and
in the orchestrator's step 5 (structure.yaml) require that a surrogate-justified term not change the declared
mechanism field without independent evidence (or forces the axis to `low`).

### A2. The pre-committed adoption rule treated "no sandwich SE" as disqualifying when score-based SEs existed
**Severity: high — removed the pure-MM structure from contention on a numerical artefact.**

iter1 and iter1r both logged "Score based std error successful" (RSE ≤ 20%) but "Hessian based standard error
computation failed in Cholesky factorization … infohess from dpotrf = 2" (parameter 2 = Km), so sandwich failed and
`usable: no`. The Evaluator's rule (a) "usable with SEs" then excluded pure MM permanently; its own diagnosis
(collapsed ω²V) was wrong, which the retry proved. Per the score report this was the truth structure.

**Suggested change:** when the RsNLME gate fails only on a non-PD numerical Hessian with score SEs available, the
orchestrator should surface that distinction to the Evaluator and offer a `std_err: Fisher-Score`/`Auto-Detect`
technical retry (not a new loop iteration) before the structure is ruled out.

### A3. Three loop iterations of ODE fits cannot cover the EDA's named axes
**Severity: medium — two of the EDA's recommended axes (absorption form, compartment count) were never fit-tested.**

ODE fits took 24, 100, 35, 34, 27 min (iter2's 100 min). With one fitted candidate per iteration, the loop tested
elimination (twice) and residual error, and never first-order absorption, n_transit, or 2-cmt. The fit budget was
6/30 — the loop-iteration cap, not the fit cap, was binding. Parallel confirmation fits (iter1r, iter2p, iter2q)
were run alongside iterations and cost no loop budget.

**Suggested change:** allow the orchestrator to fit cheap, already-specified side-probes (one per open EDA axis) in
parallel within an iteration and hand them to the Evaluator as context, without consuming a loop iteration.

### A4. Same-spec refits disagree by 7.9 −2LL units; the loop has no rule for it
**Severity: medium — the "selected" fit depends on which start happened to be run.**

iter2 5317.048 (RetCode 3), iter2p 5316.108 (RetCode 2), iter2q 5309.166 (RetCode 2), identical spec; Km 1.14 / 0.81
/ 0.89. The ΔOFV −28 iter1→iter2 comparison is therefore only accurate to ~±8. The Evaluator's adoption thresholds
(ΔOFV ≤ −6, ≤ −3.84) are below this noise floor.

**Suggested change:** for ODE candidates, require ≥2 starts before any ΔOFV-threshold decision, and state the
observed same-spec spread next to every threshold.

### A5. Persistent-Evaluator persistence worked (positive finding)
**Severity: low — record only.**

SendMessage to the same agent id succeeded at iterations 2 and 3; the Evaluator cited its iteration-1 rule item by
item and admitted its own wrong diagnosis (nV). Cumulative tokens 69,993 → 94,157 → 109,158. No fallback needed.

## B — Tooling

### B1. PowerShell scripts fail under the default execution policy
**Severity: medium — every launcher/helper call failed until `-ExecutionPolicy Bypass` was added.**

`powershell -NoProfile -File .claude/scripts/append_token_row.ps1 …` → "running scripts is disabled on this system".
The orchestrator text and `aw-rsnlme-execution` §3 show `powershell -File scripts\run_rsnlme.ps1` with no bypass.

**Suggested change:** add `-ExecutionPolicy Bypass` to every documented invocation (or document the one-time
`Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`).

### B2. `vpc_render.R` ignores `--bin-breaks` unless `--bin-method breaks` is also passed — silently
**Severity: medium — a render with requested nominal bins came back on 6 eqcut bins with no warning.**

First call with `--bin-breaks 0,0.75,…` printed "Bins: 6 (eqcut, requested 6)". Only `--bin-method breaks` honoured it.

**Suggested change:** when `--bin-breaks` is given, imply `breaks` (or stop with a message).

### B3. Log-y VPC renders drop the percentile lines and most observations beyond TAD 12 h
**Severity: medium — the ~700 trough observations at TAD 24 h (31% of data) are invisible in the plot.**

`vpc_iter2_tad_nominal_logy.png` / `pcvpc_…png` (10 nominal bins) draw no observed/simulated percentile lines past
12 h and show only ~20 of the trough points; the stats CSV is unaffected.

**Suggested change:** investigate the log-y path in `vpc_render.R` for bins whose lower percentiles approach the
1e-4 floor (likely a non-finite log value dropping the whole bin's geom).

### B4. The default VPC/QPC binning puts 31% of observations in one bin on QD designs
**Severity: medium — QPC (`cov_p50` 0.667) is a 6-bin eqcut artefact as much as a model property.**

`run_rsnlme.ps1 -Mode vpc` and `write_qpc.R` use 6 eqcut bins on TAD; bin [23.8, 24) holds 704/2274 obs (pre-dose
troughs of every occasion pooled). On nominal breaks p50 coverage was 0.9. The renderer warns; the QPC does not.

**Suggested change:** have `write_qpc.R` record the max bin share and flag a QPC computed with a phase-spanning bin.

### B5. No `std_err` fallback and no ODE-tolerance controls are exposed in the spec
**Severity: medium — the Km-direction Hessian failure could not be addressed from the spec.** See A2.

`fit_candidate.R` passes only `stdErr`; `engineParams` tolerances (rtolODE/atolODE, stdErr step) are not mapped.

**Suggested change:** expose `engine.ode_rtol/ode_atol` and document `std_err: Fisher-Score` as a sanctioned retry.

### B6. Combined error exists only in the natural domain on the generated-PML route
**Severity: medium — the Evaluator's log-domain combined probe could not be fitted as specified.**

`pml_absorption.R::.residual_pml` offers `combined` only as `C + CEps*sqrt(1 + C^2*(CMultStdev/sigma())^2)`; the
natural-domain fit's additive SD went to its 0.001 lower bound (EPS_STD_DEV bound) and SEs aborted.

**Suggested change:** add a log-domain combined form (`log(C) + eps*sqrt(prop^2 + (add/C)^2)` equivalent), and
consider lowering/documenting the 0.001 EPS_STD_DEV lower bound, which is in DV units and too high for mg/L data
spanning to 1e-4.

### B7. The 1e-4 DV floor is undocumented and indistinguishable from data
**Severity: low — dataset/README observation, not a code defect.**

160 observations equal exactly 1e-4 (80 pre-first-dose, 80 at washout/trough times) while the README says no BLQ.

**Suggested change:** a maintainer should confirm whether this is a deliberate floor in the generator; if so the
README should say so (it changes the M3 vs exact-data decision).

### B8. `rsnlme_to_outputs.R` writes `n_vpc_candidates: 1` regardless of how many candidates got a VPC
**Severity: low — corrected by hand to 3 (iter2, iter2p, iter2q).**

**Suggested change:** count `vpc_summary.yaml` files under `analysis/`, as `fit_count.R` does for fits.

## C — Scoring and contract

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture | high | Label surrogate probes; a surrogate term must not set the declared mechanism |
| A2 | Architecture | high | Distinguish non-PD-Hessian-with-score-SEs from no SEs; offer Fisher-Score retry before ruling a structure out |
| A3 | Architecture | medium | Allow parallel side-probes per iteration for open EDA axes |
| A4 | Architecture | medium | Require ≥2 starts for ODE ΔOFV decisions; report same-spec spread |
| A5 | Architecture | low | (positive) SendMessage persistence worked — no action |
| B1 | Tooling | medium | Add `-ExecutionPolicy Bypass` to documented PowerShell invocations |
| B2 | Tooling | medium | `--bin-breaks` should imply `--bin-method breaks` |
| B3 | Tooling | medium | Fix log-y VPC render dropping bins near the floor |
| B4 | Tooling | medium | Flag QPC computed with a phase-spanning bin |
| B5 | Tooling | medium | Expose ODE tolerances / sanctioned SE-method retry in the spec |
| B6 | Tooling | medium | Add log-domain combined error; review the 0.001 EPS SD lower bound |
| B7 | Tooling | low | Document (or remove) the 1e-4 DV floor in the dataset3 bundle |
| B8 | Tooling | low | Count VPC candidates from `analysis/` |
