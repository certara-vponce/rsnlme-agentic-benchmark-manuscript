# Self-assessment: evaluator-optimizer / dataset4-r5

Score: structural 5/7 (n_cmt FAIL, absorption FAIL); parameters 2 PASS / 2 WARN / 2 FAIL / 3 MISSING. The loop exited on budget without an ACCEPT; the submitted model was the Evaluator's rank 1, which deviated from its own pre-committed rule.

## absorption — FAIL (declared transit n=8; truth first_order + lag, per the report's MISSING `theta_alag1`)
- **Declared confidence:** high. The basis was that transit beat first-order (no lag) by -101.6 -2LL, and the basis text explicitly set the Tlag comparator aside because it "had no SEs (degenerate)".
- **Evidence at decision time:**
  - The iteration-2 Tlag comparator (1-cmt first-order + Tlag, IIV on Ka) reached -2LL -515.8, which is -26.2 vs first-order for one added parameter. That is a clear gain. It returned no standard errors, so the gate marked it unusable and it was never refit.
  - Its Ka IIV (ω² 2.16) was in the same region as the transit model's need for wide absorption variability.
  - Transit (n=8, IIV on MTT) beat it by about 75 points. With n ≥ 5, a Savic chain is a near-delay followed by a fast input, the same shape a lag plus fast Ka produces.
  - So a lag-time model was the cheaper description of the same delay, and it was dropped on a numerical property (no SEs), not on its fit.
- **Classification:** `skill_gap`, with two parts.
  1. **Calibration (mine).** `aw-submission-output` §2 says an axis may not be rated `high` when the losing alternative's fit was degenerate. The Tlag fit was degenerate (no SEs), so absorption should have been `medium` at most. I wrote that it "adds nothing" instead of applying the rule. That turned a hedged miss into a confident miss.
  2. **Workflow.** A no-SE Tlag fit was treated as a dead end. There was no perturbed-start retry, no variant with IIV structure aligned to the transit candidate, and no head-to-head confirmation. The transit and Tlag candidates were therefore not compared on equal footing.
  - **Suggested fix (for a maintainer):** in `aw-rsnlme-execution` §4b / `aw-structural-candidate-panel` §4, a lag-time candidate that converges but returns no SEs should get one perturbed-start retry before it is discarded. Lag parameters are a known source of sandwich-SE failure under FOCE because the likelihood is not smooth in Tlag. Also, when a transit candidate wins with n ≥ 5, the panel should name "lag + first-order" as the competing reading of the same delay and require a usable fit of it before the absorption axis is rated above `medium`.

## n_cmt — FAIL (declared 2; truth 1)
- **Declared confidence:** medium.
- **Evidence at decision time:**
  - Adding a peripheral compartment to the transit model gained -24.2 (3 df), with precise Q/V2.
  - **Every 2-cmt fit drove the peripheral IIV to a near-zero boundary** (99–99.8% shrinkage on V2 and on Q, across 7 fits and 4 starts).
  - -2LL varied 6–20 points with the start.
  - The CWRES pattern behind the 2-cmt probe was a near-peak dip with a late rise. It appeared only after the transit input sharpened the peak, and the 1-cmt first-order fit had shown a flat CWRES-vs-PRED.
- **What went wrong:**
  - The extra compartment was most likely absorbing misfit from the wrong absorption shape. A transit chain is not a lag plus fast Ka, so the post-peak decline was mis-shaped. This is the §6.2b "wrong axis" signature, except the competing axis was **absorption**, not elimination.
  - The §6.2b converse fit (compartment dropped) was run, but with the same (wrong) transit input, so it could not expose that.
  - **The Evaluator's own pre-committed rule, applied literally, would have submitted the 1-cmt transit model**, which would have scored PASS on n_cmt. The deviation was disclosed but cost this axis. The orchestrator followed the Evaluator's ranking per step 4.
- **Classification:** `skill_gap`.
  - **Suggested fix:** §6.2b's wrong-axis backstop pairs a degenerate added compartment only with nonlinear elimination and with dropping the compartment. When the compartment's IIV collapses *and* the absorption model changed in the previous step, the backstop should also require a candidate that varies the absorption model at the lower compartment count.
  - **For the evaluator-optimizer orchestrator (step 4):** when the Evaluator ranks against its own pre-committed fallback, record both and default to the pre-committed outcome unless the deviation rests on a fitted, usable comparison, not on the argument that the failing parameter is a nuisance. That is a policy question for a dev session, not a conclusion.
  - The medium rating was defensible given the boundary IIV, so the calibration on this axis is not itself the defect.

## omega_etalvc — FAIL (bias +224.6%); omega_etalcl — WARN (+37%)
- **Declared confidence:** not separately rated (`n_cmt`: medium).
- **Evidence:** ω²V was 0.066 in iteration 1 (1-cmt first-order, no lag) and rose to 0.089 and then 0.126 as the transit input and the peripheral compartment were added. V's IIV absorbed peak-height variability that a lag model with Ka IIV would have carried. All the missing absorption terms (`theta_ka`, `theta_alag1`, `omega_etalka`) are the same miss seen from the parameter side.
- **Classification:** `skill_gap`. This is a consequence of the absorption and n_cmt misses above, not an independent defect.

## sigma_add_2 — FAIL (+206.5%); sigma_prop_1 — WARN (−27.5%)
- **Declared confidence:** residual `low` (no proportional-only candidate fitted). The residual *class* (combined) was a PASS.
- **Evidence:** the additive SD went 0.0136 → 0.0205 → 0.0172 across iterations. It absorbed misfit at the low early concentrations of a delayed onset that the transit chain shaped differently from the true lag input. The ID 33 TIME 0 record sits on the additive floor as well.
- **Classification:** `skill_gap`, downstream of the absorption miss. Error variances absorb structural misfit.

## MISSING theta_ka, theta_alag1, omega_etalka
- These are not separate findings. The transit parameterization has no Ka or lag by construction (Savic chain: MTT only), so the absorption FAIL above leaves these truth parameters unmapped.

## Passed axes
- elimination linear (declared low; single dose level, saturable probe degenerate): correct but hedged, as designed.
- tmdd absent (low), multi_analyte absent (high), cellular_kinetics absent (high): correct.
- residual combined (declared low): correct but hedged.
- theta_cl (0.2% bias): PASS.
- theta_vc (-16.1%): PASS.
