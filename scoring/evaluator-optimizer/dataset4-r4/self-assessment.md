# Self-assessment: evaluator-optimizer / dataset4-r4

Score: structural 5/7 (71%). Parameters: 3 PASS / 1 WARN / 2 FAIL, 3 MISSING. Scorer 1.20.0.

Both structural misses trace back to a single decision: the iteration-1 candidate was rejected because its standard-error step failed. That candidate had the scored absorption form (first-order + lag), the scored compartment count (1) and the scored error class (combined). Every later step moved away from it.

## Structural axes

### `absorption`: FAIL (declared transit; scored first_order)
- **Declared confidence:** medium. The basis already noted that the first-order + Tlag alternative "was degenerate (no SEs), so not a fair test".
- **Evidence at decision time:**
  - Iteration 1 (1-cmt, first-order + Tlag, combined) converged (RetCode 2) to plausible estimates: CL 26.5, V 105, Ka 4.8, Tlag 0.21 h, ω²Ka 2.16.
  - Its numerical Hessian was not positive definite, so the plausibility gate marked it `usable: no`.
  - The Evaluator ranked unusability as deficiency #1 and attributed it to the Tlag discontinuity. It demanded a transit chain instead.
  - The transit fits then beat iteration 1's -2LL by 38 to 84 points. However, iteration 1's optimum came from **one start only**. Later fits showed the surface was multimodal by up to 60 points at a fixed structure, so that ΔOFV compared a single-start optimum against best-of-many-starts.
- **Classification: `skill_gap`.**
  - The decisive candidate failed only the SE step. It never received what later candidates got:
    - a perturbed-start re-fit (`aw-structural-candidate-panel` §5a — skipped because the fit was "unusable");
    - a Hessian-method SE re-check, which the Evaluator granted the 2-cmt model in iteration 3.
  - The asymmetry decided the axis: the SE re-check rescued a near-singular 2-cmt fit, while the same remedy was never tried on the lag model.
- **Suggested fix (for maintainer triage):**
  - `aw-rsnlme-execution` §4b / `aw-autonomous-execution` §2: when a fit is unusable *only* because the SE step failed (finite, plausible estimates, no other flag), and especially for lag-time models whose -2LL is non-smooth in Tlag, require one SE re-check (alternative SE method and/or a perturbed start) before the structure is rejected.
  - `nm-eo-evaluate`: an SE-only failure is a precision problem, not a structural verdict.
  - Rank non-nested absorption alternatives only on confirmed optima.

### `n_cmt`: FAIL (declared 2; scored 1)
- **Declared confidence:** medium. The basis noted that the peripheral shrinkage limb was unevaluated and that the sandwich covariance was near-singular.
- **Evidence at decision time:**
  - A late positive CWRES-vs-TIME drift (+0.44 to +0.5 at 8–9 h) appeared in **every** 1-cmt fit, including iteration 1's (the scored structure). The Evaluator read it as a disposition signal, because it also appeared in the no-lag model.
  - The 2-cmt was fitted on the *transit* absorption base, and it removed the drift with ΔOFV of -27.7 or more.
  - Warning signs that went unheeded:
    - The 2-cmt n5 sandwich condition number was 1422, and its SE step failed on 2 of 3 starts.
    - The Hessian re-estimate moved -2LL by 6 to 9 points.
    - V moved from about 108 L (1-cmt) to 91 L.
- **Classification: `skill_gap`.** Two parts:
  1. The terminal CWRES trend that triggered the 2-cmt was already present on a fit with the scored disposition structure. A trend that the correct structure also shows is not evidence for an extra compartment. It points to the absorption or error specification, or to FOCE-ELS CWRES behaviour on sparse late samples.
  2. The compartment was tested only on the transit base, never on first-order + lag. So it could absorb absorption-shape misfit. This is the converse of the §6.2b wrong-axis trap: here the absorption axis was the competing explanation, not elimination.
  - `aw-structural-candidate-panel` §1d already calls a terminal-only positive trend ambiguous (compartment vs. additive error). It does not name absorption misspecification as a third reading.
- **Suggested fix:**
  - `aw-structural-candidate-panel` §1d / §6.2b: when an added compartment is accepted on a terminal-phase CWRES trend, require that the trend be shown absent from at least one alternative absorption base, or that the 2-cmt be fitted on the best alternative absorption base as well.
  - Treat a condition number above 1000 together with SE failure on most starts as the identifiability tell §6 already describes for added compartments ("added complexity must be identifiable, not merely significant").

## Parameters

| Parameter | Verdict | Classification | Note |
|---|---|---|---|
| theta_cl | PASS (0.3%) | — | CL/F was invariant (25–27 L/h) across all 29 fits and the NCA. Robust to every structural choice. |
| theta_vc | PASS (-18.9%, near the band edge) | consequence of the n_cmt miss | The 2-cmt split the 1-cmt volume (about 105–110 L in every 1-cmt fit) into V 91 + Vp 23.5. |
| omega_etalcl | WARN (+32.5%) | consequence | IIV on CL inflated slightly while the model absorbed absorption-shape misfit. |
| omega_etalvc | FAIL (+220%) | consequence (`skill_gap` above) | V IIV absorbed the redistribution between V and the uncorrelated Vp. Every 1-cmt fit gave ω²V of 0.06–0.09; the 2-cmt raised it to 0.12. |
| sigma_prop_1 | PASS (-16.3%) | — | |
| sigma_add_2 | FAIL (+155%) | consequence; partly `data_limitation` | The additive SD (0.016) carries RSE 48%. Iteration 1's additive SD (0.013) was closer. A small additive floor estimated from about 1–2 near-zero records is weakly identified, and it shifted with structural misfit (the Evaluator noted the residual-split multimodality). |
| theta_ka, theta_alag1, omega_etalka | MISSING | consequence of the absorption miss | The transit chain has no Ka/Tlag. Iteration 1's estimates (Ka 4.8, Tlag 0.21, ω²Ka 2.16) existed but were not submitted. |

## Axes that passed
- elimination (linear): declared low. The design is single-dose, and the MM probe degenerated, so this was correct but hedged. It is a genuine `data_limitation`.
- tmdd, multi_analyte, cellular_kinetics: all passed.
- residual (combined): declared low, but correct. Combined error was chosen from the EDA's TIME = 0 finding and never varied.

## Loop-specific attribution
- **The miss did not survive because the Evaluator failed to demand a probe.** It survived because the Evaluator's first critique overrode a correct structure on a precision failure. The Evaluator weighed usability ahead of everything else, as its brief instructs. A remedy for that failure existed (an SE-method re-check), and it was applied two iterations later to a different model.
- **The persistence mechanism worked as designed.** The same agent held its pre-committed rules across all three iterations. Its iteration-3 ruling that rule (ii) was met "by intent" is the one place a pre-committed rule bent, and it bent in favour of the more complex model.
- **The budget was not binding.** 29 of 30 fits were used, but the decisive missing experiment (an SE re-check or a perturbed start on the Tlag model) would have cost one or two fits and was never requested.
