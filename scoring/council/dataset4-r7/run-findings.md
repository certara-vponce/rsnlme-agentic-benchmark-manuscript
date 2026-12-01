# Run findings: council / dataset4-r7

Recorded, not applied: this session has seen the rung's score. The scored-miss analysis is in `self-assessment.md`, cross-referenced below where relevant.

## A — Architecture

### A1. The risk-harvest promotion plus the fit-informed vote can overturn a unanimous correct proposal, and nothing makes the promoted challenger clear a higher bar
**Severity: high — this is the path by which this run's only structural miss entered.**

All 5 stage-1 advisors proposed 1-cmt; the EDA-blind Naive Fitter agreed. Each one, writing its "Biggest risk" section, named 2-cmt. Step 4's harvest rule ("2 or more advisors name the same unproposed alternative → promote automatically") turned five *hedges* into a candidate. Stage 2 then compared the two on ΔOFV (18.4, 2 df), clean CWRES and QPC. All 5 reviewers voted for the challenger with near-identical justifications, and the Chairman concurred. No stage asked whether the challenger's extra parameters were *needed*, as opposed to merely precise. The only identifiability warning (peripheral IIV at boundary, 100% shrinkage) appeared in the dossier as a caveat. Nowhere in the vote or the chairman prompt is it a decision input.

A risk mention is the cheapest thing an advisor writes. Promotion is the right move: it is coverage. But once promoted, the challenger competes on equal terms against the consensus, and in a nested comparison the more flexible model almost always wins on ΔOFV. The aggregation therefore biases toward the more complex structure whenever every advisor dutifully hedges in that direction.

**Suggested change:** in `nm-workflow-council.md` step 4/6 and `nm-council-review.md` stage 2, label a promoted candidate in its dossier as a *risk-harvest challenger* and state the parsimony bar it must clear (e.g. ΔOFV ≥ 10 per added parameter, or no boundary/unidentifiable term on its added structure). Have the chairman prompt require an explicit statement of whether that bar was met. See also the `skill_gap` entry in `self-assessment.md` (n_cmt).

### A2. Stage-2 reviewers given identical dossiers produce near-identical votes, so 5 votes carry little more information than 1
**Severity: medium — the vote reads as strong consensus (5/5) when it is a single reading of one table.**

All five stage-2 votes cited the same four numbers (ΔOFV 18.38 vs 5.99, BIC -500.09 vs -494.03, Q/V2 RSE 15.2/10.5%, A's +0.35 terminal loess) in nearly the same order. The persona lens line at the top of each prompt changed nothing visible. A 5/5 tally is recorded in `structure.yaml:notes` and the leaderboard narrative as if it were independent agreement.

**Suggested change:** either give each stage-2 persona a distinct mandatory question (e.g. the Skeptic must argue the identifiability case against the leader, and the Minimalist must apply the 10/param convention), or record the stage-2 vote as advisory with a note that the reviewers saw identical evidence.

### A3. The orchestrator does not say whether stage-2 refinements (lag, OMEGA block) should be applied to both finalists before the vote
**Severity: medium — the dossier contents decide the vote, and this run had to improvise them.**

Stage 1 proposed bare structures. Panel rules (§1b block, §2.4 named-probe trigger) then added a lag and a CL–V block. This session applied both to both finalists, so the vote compared like with like (A\*-tlag-blk vs B\*-tlag-blk; 4 extra fits). Nothing in `nm-workflow-council.md` step 5 says to do this. A run that refined only the leader would have shown the vote a confounded comparison.

**Suggested change:** add to step 5 that any refinement adopted for one finalist is fitted on the other before dossiers are built, and the dossier states the matched ladder.

## B — Tooling

### B1. On RsNLME, lag-time fits often converge without standard errors, and perturbed starts find lower optima than the reported fit
**Severity: medium — a reported optimum can be local, and the flag is easy to miss.**

Lag-family fits: A-tlag (-515.78, no SEs) and its perturbed re-fit (-515.79, no SEs). B-tlag (-536.07, usable) vs its perturbed re-fit (-537.33, **lower**, no SEs). B-tlag-blk (-573.56) vs its perturbed re-fit (-574.07, lower, usable; this became the submitted fit). In two of four confirmations the perturbed start beat the original, by 0.5–1.3. That is a flat Ka/Tlag ridge, and a single-start run would have ranked on a non-global optimum.

**Suggested change:** in `aw-rsnlme-execution` §4, note that `tlag: true` candidates should treat the §5a perturbed re-fit as mandatory, not budget-conditional. Consider recording `neg2ll` of the best unusable start alongside the usable one in `fit_summary.yaml`.

### B2. The generated-PML route refuses `tlag`, so the mandatory nonlinear-elimination coverage candidate cannot be matched to the finalists' absorption
**Severity: medium — the §6.2b coverage fit is structurally confounded on any lagged model.**

C (1-cmt, parallel linear+MM) had to drop the lag that both finalists carried, so it could only be compared against the bare 1-cmt base (-489.59), not the lagged finalist. It collapsed to linear, so the outcome was unaffected here. On a rung where saturable elimination is real, a lagged finalist against a lag-less MM candidate would mix two axes in one ΔOFV.

**Suggested change:** add `tlag` support to `scripts/rsnlme/pml_absorption.R` (a `dosepoint(..., tlag = Tlag)` clause), or document the confound in `aw-structural-candidate-panel` §6.2b for RsNLME.

### B3. `rsnlme_to_outputs.R` writes `n_vpc_candidates: 1` even when two finalists received VPCs
**Severity: low — a contract field is silently wrong unless hand-corrected.**

Both finalists had 200-replicate VPCs (`<run>/vpc/qpc_stats.csv`); the adapter reported 1. It was corrected by hand to 2. Relatedly, re-running `-Mode vpc` with 1000 replicates writes into the same `<run>/vpc/` folder as the 200-replicate finalist VPC. The 200-rep artifacts were preserved only because this session renamed the folder to `vpc200/` first.

**Suggested change:** count finalist VPCs from every `*/vpc*/qpc_stats.csv` under `analysis/`. Give `-Mode vpc` a `-tag` or replicate-suffixed output folder so a promotion VPC cannot overwrite the selection VPC.

### B4. EDA order-preserving nominal-time binning misassigns samples when subjects follow different schedules, which contaminates the jitter test
**Severity: low — caught and worked around in this run, but the §1c-ii verdict would otherwise have rested on misassigned bins.**

dataset4 has 73 distinct sampling times. Some subjects carry off-grid schedules (1.25/1.75/2.25 h …). The §3.0 matching against a single grid put a 1.75 h sample into the 0.5 h bin (max |log(actual/nominal)| 1.25). The unrestricted jitter test therefore partly measured schedule differences. A restricted re-test (samples within 20% of nominal) was added ad hoc.

**Suggested change:** in `aw-eda-pmx` §3.0/§1c-ii, run the jitter correlation only on samples within a stated relative distance of their nominal time. Report how many were excluded as off-schedule.

### B5. Token-trail rows for skipped steps duplicate the previous cumulative total and raise a warning
**Severity: low — cosmetic, but it reads as a bookkeeping error.**

`council_stage1_review` was skipped by rule (exactly 2 candidates) but still appended, as the orchestrator requires. The helper then warned that it had the same total as the previous row.

**Suggested change:** add a `-Skipped` switch to `append_token_row.ps1` that records the step with a note and suppresses the duplicate warning.

## C — Scoring and contract

### C1. Confidence guidance conflicts for design-determined axes (multi_analyte, cellular_kinetics)
**Severity: low — a calibration-input question, not a defect.**

`aw-submission-output` §2 says an axis whose alternative was never fitted is `low`. The CONTRACT §3.1 example rates multi_analyte/cellular_kinetics `high` without fitting. This run followed the example (single DVID, small molecule) and rated both `high`.

**Suggested change:** state explicitly in CONTRACT §3.1a that an axis determined by the design (number of measured analytes, modality) may be rated `high` without a fitted alternative.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture | high | Make a risk-harvest challenger clear a stated parsimony bar in the stage-2 dossier and chairman prompt |
| A2 | Architecture | medium | Differentiate stage-2 persona questions, or mark the vote as one reading of identical evidence |
| A3 | Architecture | medium | Require refinements adopted for one finalist to be fitted on the other before dossiers |
| B1 | Tooling | medium | Make the perturbed re-fit mandatory for RsNLME `tlag` candidates |
| B2 | Tooling | medium | Support `tlag` on the generated-PML route, or document the §6.2b confound |
| B3 | Tooling | low | Count finalist VPCs correctly; stop promotion VPCs overwriting selection VPCs |
| B4 | Tooling | low | Restrict the EDA jitter test to near-nominal samples |
| B5 | Tooling | low | Add a `-Skipped` switch to `append_token_row.ps1` |
| C1 | Contract | low | Allow `high` confidence on design-determined axes explicitly |
