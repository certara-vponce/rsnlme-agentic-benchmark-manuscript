# Self-assessment: single-react / dataset4-r8

Scorer 1.20.0. Structure 4/7; parameters 3 PASS / 1 WARN / 1 FAIL, 3 MISSING. Written after scoring; `output/` untouched.

## n_cmt — FAIL (declared 2, confidence **high**: a confident miss)
- Evidence at decision time: 2-cmt beat 1-cmt by 23.4 (first-order, diagonal), 34.2 (transit3, diagonal) and 25.2 (transit3, CL–V block), each on 2 df. 3-cmt made the fit worse. Peripheral THETAs had RSE 14–26%, but IIV on V2 collapsed (97% shrinkage) and the final model's condition number was 1245.
- What was never fitted: a **1-cmt model with first-order absorption plus a lag** in a usable state. The only one (`1cmt-oral-tlag-prop`, fit 3) reached Tlag 0.214 h and ω²(Ka) 2.19, but its sandwich Hessian was non-PD. The usability gate refused it, and under panel §4's no-retry rule it was never refitted (perturbed start, CL–V block, combined error). Every 1-cmt vs 2-cmt comparison afterwards used first-order or transit absorption. So the second compartment's gain was measured only under absorption models that may have left early-phase misfit for a peripheral compartment to absorb. The §6.2b "compartment dropped" check also stayed on transit absorption.
- Classification: **skill_gap** (`aw-structural-candidate-panel` §4 + `aw-rsnlme-execution` §4b). A converged fit refused only for a non-PD Hessian is treated like a non-converged failure and excluded with no retry, even when its estimates are plausible. The compartment and absorption axes were then compared only on surviving absorption models, so they were confounded. The `high` rating also ignored that the lag alternative was degenerate on 1-cmt (`aw-submission-output` §2's degenerate-alternative rule should have capped `n_cmt` and `absorption` at medium).
- Suggested fix (for maintainer triage): when a candidate is unusable *only* because the SE step failed (finite estimates, converged RetCode), allow one perturbed-start retry and keep its −2LL in the ranking as "unconfirmed precision". And when the absorption axis changes the winner, re-test the compartment axis under each surviving absorption model, including one that is unusable on SEs alone.

## absorption — FAIL (declared transit, confidence **high**: a confident miss)
- Evidence: transit (n = 3) beat first-order by 65 (1-cmt) and 76 (2-cmt). It beat the lag only on 2-cmt (−51 on −2LL), because the 1-cmt lag fit was unusable. The transit n profile kept improving up to n = 6. A steep transit chain mimics a lag followed by fast absorption, so it can stand in for a lag, which is the classic way the two get confused.
- Classification: **skill_gap**. Same root cause as n_cmt: the only clean lag-vs-transit comparison was made inside a 2-cmt model, and the 1-cmt lag fit was discarded on the SE gate. Notably, the unusable 1-cmt lag fit's Tlag landed on the scored truth value, and its large ω²(Ka) was in the same range. The degenerate-alternative rule should have kept this axis at medium.
- Suggested fix: as above. Also note in the panel skill that a transit chain whose best n keeps rising is a lag signature, so a usable lag fit is owed before transit is declared.

## residual.model — FAIL (declared proportional, confidence **medium**)
- Evidence: combined error was fitted twice (on 1-cmt transit3 and 2-cmt transit3 block). Both times the additive SD collapsed to 0.001 with no SEs, giving identical −2LL. The EDA's DV span (1.88 log10) did not argue for an additive floor.
- Classification: **well_calibrated_miss** with a partial skill_gap. It was rated medium because the alternative was degenerate. The combined fits ran under the transit structures, and the additive term may only be identifiable once the absorption phase is right. No perturbed start was tried for the additive SD.

## omega_etalvc — FAIL (+184%), omega_etalcl — WARN (+33%); theta_vc PASS (−17%)
- Evidence: in the 2-cmt block model, central V is smaller (93.7 L) and part of the distribution goes to a peripheral volume. IIV on V and CL rose and became correlated (r 0.71) to absorb between-subject profile shape that the truth model attributes to absorption (large Ka IIV).
- Classification: consequence of the structural misses above (**skill_gap**, same root cause), not a separate defect.

## MISSING theta_ka, theta_alag1, omega_etalka
- The submitted parameterisation (transit MTT, no Ka, no Tlag) has no counterpart, so it follows directly from the absorption miss.
