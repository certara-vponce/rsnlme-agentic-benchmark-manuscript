# Run findings: single-react / dataset4-r6

Scored misses are explained in `self-assessment.md`. This file covers architecture, tooling and contract observations. A1 and A2 also appear there, seen from the "why it missed" angle.

## A — Architecture / methodology

### A1. An EDA-cued structural alternative that returns RetCode 3 with no SEs is ranked out on its single-start OFV
**Severity: high — it decided the absorption axis on this run.**

Candidate B (1-cmt first-order + tlag), the alternative the EDA explicitly cued (`eda_notes.md`: flat-then-rise onset, "recommend … absorption lag (tlag)"), came back `usable: no` with RetCode 3 and a blank `Stderr` column. Because it also lacked SEs, the launcher set `needs_perturbed_confirmation: no`, so nothing prompted a second start. The panel skill's §4 ("do not retry with different initials") and §5a ("re-fit every *surviving* candidate") together meant it was never re-fitted. 9 of 30 budget slots went unspent.

Consequence: the absorption call was made against a degenerate single start, and the run then rated the axis `high`.

**Suggested change:** in `aw-structural-candidate-panel` §4, exempt EDA-cued alternatives from the no-retry rule. One perturbed re-fit is owed before an unusable RetCode-3 fit on a cued axis is ranked out, mirroring the existing ODE/KM exception. Separately, `fit_candidate.R` should set `needs_perturbed_confirmation: yes` whenever RetCode is 3, even when other flags are present.

### A2. §6.2b's coverage requirement only points toward nonlinear elimination, never toward the absorption axis
**Severity: high — on an extravascular rung the competing axis is often absorption.**

M (2-cmt + IIV on V2) fired §6.2b: ω²(V2) went to 2.7e-6 with 99.9% shrinkage. The rule then required a nonlinear-elimination candidate (Q, which collapsed to linear) and the compartment-dropped model (H). Every 1-vs-2-cmt comparison in the panel was made under transit absorption, and none under the EDA-cued lag absorption. The added compartment can absorb absorption-model misspecification in exactly the way §1a describes for saturable elimination.

**Suggested change:** in §6.2b, when the dataset is extravascular, the compartment-dropped re-fit is done under each EDA-cued absorption form, not only the current winner's.

### A3. Chain-length scans spend budget on an axis the panel skill gives no stopping rule for
**Severity: low — the budget was not binding here.**

7 of 21 fits (C, E, F, H, K, I/J, L, T) scanned `n_transit` over 1–20 across two compartment counts. The surface was flat for n=6–10 (5.6 points) and multimodal: I at n=10 converged 30 points below its nested 1-cmt counterpart. The panel skill says to fit n values "as separate candidates and compare on OFV", but gives no bracket or stopping rule.

**Suggested change:** add a default bracket (e.g. n ∈ {1, 3, 6, 10}, then refine around the best) and require that a flat n-surface be reported as `n_transit` uncertainty in `confidence.basis`.

## B — Tooling

### B1. The plausibility gate accepts an optimum that is worse than a nested sub-model's
**Severity: medium — a plausible wrong number with `usable: yes`.**

`I-2cmt-transit10-comb` returned RetCode 2, `usable: yes`, cond 355 and all SEs, at -2LL -582.35. Yet its nested 1-cmt counterpart H (same absorption, n=10) reached -600.13. A perturbed start (J) found -612.30. Nothing in `fit_summary.yaml` flagged it. Only a manual nested-consistency check caught it.

**Suggested change:** a small panel-level helper (e.g. in `panel_table`-style tooling) that flags any candidate whose -2LL is worse than a nested simpler candidate already on disk. This is a cheap, deterministic local-minimum detector.

### B2. "No standard errors" hides the engine's specific reason
**Severity: low — diagnosis costs a log dig.**

For N and R (Cl–V block), `quality_flags` said only "Stderr is empty for every parameter". The actual cause, in `out.txt`, was "Hessian based standard error … numerical Hessian of -2LL function [not PD] … Sandwich std error computation thus also fails". That distinguishes a saddle/flat direction from a computational failure.

**Suggested change:** have `fit_candidate.R` grep `out.txt` for the Hessian/sandwich failure line and append it to the quality flag.

### B3. `rsnlme_to_outputs.R` writes `n_vpc_candidates: 1` regardless of how many finalists got a VPC
**Severity: low — a contract field silently under-counted, then hand-corrected.**

Three finalists (T, G, H) had 200-rep VPCs. The helper wrote 1, and I corrected it to 3 by hand.

**Suggested change:** count `analysis/*/vpc_summary.yaml` (distinct candidates) the way `fit_count.R` counts fits.

### B4. A re-run VPC overwrites the 200-replicate finalist VPC in place
**Severity: low — the QPC evidence for the selection can be lost.**

`run_rsnlme.ps1 -Mode vpc -replicates 1000` on T wrote over `T/vpc/` and `vpc_summary.yaml`. I copied the 200-rep folder to `vpc200/` by hand first. Without that, the finalist QPC that entered the decision (0.266) would no longer be on disk; only the 1000-rep 0.216 would be.

**Suggested change:** suffix the VPC directory or files with the replicate count, or refuse to overwrite a `qpc_stats.csv` that `EXPLORE.md` cites.

### B5. EDA outlier-detector guidance is not executable at 6–8 samples per subject
**Severity: low.**

`aw-eda-pmx` §3.3a prescribes loess degree 2, span ~0.5 within subject. With 6–8 points per subject that span is not fittable. Span 1 nearly interpolates (flag rate 0%, residual SD 0.047 log10), so the detector is uninformative by construction.

**Suggested change:** for < ~10 points per subject, fit the smooth within cohort on normalized time, or state that the detector is not applicable.

## C — Scoring / contract

### C1. A lag time is not a structural field, so a lag-vs-transit miss is scored only through `absorption`
**Severity: medium — contract-design question.**

Truth carries an absorption lag (score report: `theta_alag1` MISSING), but `structure.yaml` has no `tlag` field. A submission declaring `first_order` without a lag would PASS `absorption` while missing the lag mechanism. Conversely, a transit chain (the usual continuous stand-in for a lag) is scored a flat FAIL with no partial credit for detecting the delay.

**Question for a contract decision:** should `structure.yaml` carry `tlag: bool`, or should `absorption` gain a `first_order_lag` value?

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | panel §4 / fit_candidate.R | high | Owe one perturbed re-fit for an EDA-cued alternative that is unusable on RetCode 3; set needs_perturbed_confirmation on any RC3 |
| A2 | panel §6.2b | high | Re-fit the compartment-dropped model under each EDA-cued absorption form on extravascular data |
| A3 | panel §1 | low | Default n_transit bracket + report flat n-surface in confidence basis |
| B1 | panel tooling | medium | Flag any candidate worse than a nested simpler candidate (local-minimum detector) |
| B2 | fit_candidate.R | low | Surface the engine's Hessian/sandwich failure reason in quality_flags |
| B3 | rsnlme_to_outputs.R | low | Count finalist VPCs for n_vpc_candidates |
| B4 | run_rsnlme.ps1 -Mode vpc | low | Don't overwrite a finalist's 200-rep VPC/QPC when the 1000-rep runs |
| B5 | aw-eda-pmx §3.3a | low | Outlier-detector fallback for sparse per-subject profiles |
| C1 | CONTRACT §3.1 | medium | Decide whether lag time gets a structural field |
