# Self-assessment: council / dataset4-r4

Score: structural 4/7; parameters 3 PASS / 1 WARN / 1 FAIL, 3 MISSING. The submission is final, and this file does not revise it.

**Where the miss came from.** The correct proposal survived every vote. Stage-1 candidate A (1-cmt, first-order + lag, combined error) was a stage-1 finalist (Borda 2.00, first) and won the stage-2 vote 5/5. It was lost afterwards in two places:
- **Orchestrator's panel extensions.** Rules §2.4/§6.2e and EDA triggers T3/T5 put transit and 2-cmt models into the record.
- **Chairman's contested elimination.** Round 1 contested on the strength of those extension fits. The final round chose the 2-cmt + transit model, citing an n=15 optimum (−632.31) that later proved non-reproducible.

The aggregation steps were not the failure. The failure was the evidence fed into the Chairman: high-order transit fits whose RsNLME objective was start-dependent and better than the truth-structured lag model.

## n_cmt — FAIL (declared medium)
- **Evidence at decision time:** 2-cmt vs 1-cmt gained ΔOFV 21–35 for 2 df under three absorption forms, and removed a terminal CWRES trend (+0.4 at 8–9 h) that every 1-cmt fit showed. Against that: IIV on V2 had 97% shrinkage (H), and the EDA's flat segment half-lives argued 1-cmt.
- **Misread signal:** the positive terminal CWRES trend was read as a missing compartment. Panel §1d/§6.2e already warn that this signature is ambiguous with a *missing additive error component*. Combined error was tested only once, on finalist A, and its additive SD collapsed to 0.0011. Combined error was never re-tested on the transit/2-cmt structures, nor on the lag model with a non-degenerate start.
- **Classification:** `skill_gap`. The §6.2e branch "fit a combined-error candidate before or alongside the extra compartment" was satisfied only nominally, by a degenerate fit (boundary additive SD). That should not count as having tested the alternative.
- **Suggested fix (for a maintainer):** in aw-structural-candidate-panel §1d/§6.2e, require a non-degenerate combined-error fit before an added compartment is accepted on a terminal-trend signature. If the additive SD hits a boundary, re-start it from a floor-informed initial value (e.g. near the lowest observed concentrations).

## absorption — FAIL (declared high; a confident miss)
- **Evidence at decision time:** a 7-parameter transit model beat the 8-parameter lag model by 38 points, with both optima confirmed from perturbed starts. The lag fit had a non-PD Hessian (Sandwich SE failed) and ω²(Ka) 2.21.
- **What went wrong:** the lag model was the true structure (A estimated Tlag 0.214 h). Its fit on RsNLME FOCE-ELS was worse than a smooth transit chain's. The likely cause is the non-differentiable lag likelihood under FOCE-ELS, which also produced the failed Sandwich step. Transit can approximate a lag closely (high n, small spread), so the two are confounded. The very large true Ka IIV makes a lag + variable-Ka profile look like a smooth delay.
- **Classification:** `skill_gap` for the confidence rating. The panel skill's "high" criterion counts a fitted, non-degenerate alternative rejected on a clear margin. A lag fit whose covariance step fails at its optimum is closer to the "degenerate losing fit" exception, so the rating should have been medium at most. There is also an engine-behaviour question (lag vs transit under FOCE-ELS) for a maintainer.
- **Suggested fix:** in aw-submission-output §2 / aw-structural-candidate-panel, treat a losing lag-time fit with a failed covariance step as degenerate for confidence purposes. Add guidance that transit vs lag on a single-dose, ≤1-pre-Cmax-sample design is weakly identifiable on either engine.

## residual.model — FAIL (declared medium)
- **Evidence at decision time:** the combined-error fit (A as proposed) drove the additive SD to 0.0011 with no SEs. Proportional was then used everywhere.
- **Classification:** `skill_gap`, sharing its cause with the n_cmt entry. The degenerate combined fit was read as evidence against combined error. Under a misspecified structure, the additive term can collapse while the proportional term absorbs early-phase misfit. Once the structure changed, combined error was never re-tried. The residual axis was settled before the structure was, which reverses panel §1's "settle the structure before refining the residual model". It was also never revisited once the structure moved.
- **Suggested fix:** when the final structure differs from the one the residual model was chosen on, re-test the residual class on the final structure (one fit).

## theta_ka, theta_alag1, omega_etalka — MISSING
- These are a consequence of the absorption miss: transit has no Ka or ALAG.
- **Classification:** `skill_gap`, same cause as the absorption entry.

## omega_etalcl — WARN (+37%); omega_etalvc — FAIL (+165%)
- **Evidence:** the submitted CL–V block was rule-mandated (§1b) and won by χ² against the reproducible diagonal fit. V's IIV estimate (0.103) is inflated relative to truth. The likely cause is the structural misspecification: the 2-cmt and transit terms redistribute variability into V.
- **Classification:** `well_calibrated_miss`. This is a downstream consequence of the structural axes, with no independent signal at decision time.

## PASSes
theta_cl (−0.0%), theta_vc (−9.0%) and sigma_prop (+0.6%) passed, as did elimination (linear), tmdd, multi_analyte and cellular_kinetics. Elimination, tmdd and cellular_kinetics were declared low and correct, so they are hedged but not wrong.

## Naive Fitter / groupthink signal
The EDA-blind Naive Fitter proposed the same structure as two EDA-informed advisors (1-cmt first-order, proportional). It did not propose the lag, which was the truth feature. Two EDA-informed advisors did propose the lag, so on this rung the EDA *helped* rather than induced groupthink.
