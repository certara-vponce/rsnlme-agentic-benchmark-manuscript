# Self-assessment: orchestrator-workers / dataset4-r9

**Result:**
- Structure: 5/7. `n_cmt` and `absorption` FAIL.
- Parameters: 2 PASS / 2 WARN / 2 FAIL, with 3 MISSING (Ka, lag and Ka IIV, none of which the submitted structure has).
- The submission is final. This file does not touch `output/`.

## `absorption`: FAIL (declared medium). Submitted transit; scored first_order.
- **Evidence at decision time:**
  - The EDA flagged a subset of subjects near zero at 0.25–1 h, which is the lag cue. The proposer put tlag in the panel as candidate C.
  - C (1-cmt, first-order + tlag) gave −516.0, beating A by 26.4 for 1 df. It came back **unusable (no SEs)**, so it was excluded, not ranked.
  - Tlag was never re-tried after that:
    - No perturbed start on C.
    - No tlag with transit.
    - No tlag in the 1-cmt block layout that later rescued the other fits.
  - J (2-cmt + tlag) was usable but used diagonal IIV and lost to the transit fits.
  - The step 4a reviewer named "transit + tlag never fitted" and "C dismissed, not tested". I chose the MM probe over a tlag probe.
- **Classification:** `skill_gap`.
  - The candidate-panel and autonomy rules treat an unusable fit as excluded, with no confirmation re-fit. So a hypothesis killed by a missing covariance step is never re-tested, even when its −2LL gain is large.
  - Of the many transit variants fitted, the flexible chain absorbed a lag-plus-fast-Ka profile.
- **Suggested fix (for triage):** when a candidate is unusable but improves −2LL by more than the χ² threshold over its nested base, it should get a §5a perturbed re-fit before exclusion. The same applies to any degenerate rejected alternative the step 4a reviewer names (aw-structural-candidate-panel §5a/§6; aw-autonomous-execution §2.4).

## `n_cmt`: FAIL (declared medium). Submitted 2; scored 1.
- **Evidence at decision time:**
  - 2-cmt beat 1-cmt on every pair, but every pair carried the same absorption misfit (transit or plain first-order).
  - The peripheral compartment was weakly determined. Q's RSE was 36.8% in M, and IIV on V2 collapsed in L, which fired §6.2b.
  - §6.2b only requires a nonlinear-elimination alternative. Here the "wrong axis" was absorption, which the binding rule does not name.
  - The 1-cmt comparators (K, R) used transit absorption, never first-order + tlag with a block, so the compartment test was confounded with the absorption misfit.
- **Classification:** `skill_gap`. The extra compartment absorbed residual absorption-phase structure: early CWRES +0.87 and peak under-prediction were visible on M.
- **Suggested fix:** in §6.2b, extend the wrong-axis signature's required alternatives to include "the compartment-dropped model with the best rejected absorption variant (e.g. tlag)". At present only nonlinear elimination is required.

## Parameters
- **`theta_vc`:** PASS at −15.4%. The 2-cmt split moved some volume to V2. It follows from the n_cmt miss.
- **`omega_etalvc` FAIL (+209%) and `omega_etalcl` WARN (+38%):** `skill_gap`, a consequence of the structural miss. With no Ka and lag in the model, the absorption variability (large in this dataset per the MISSING Ka IIV row) was pushed onto the CL/V etas and the Cl–V block.
- **`sigma_add_2` FAIL (+199%) and `sigma_prop_1` WARN (−28%):** `well_calibrated_miss`.
  - The residual split was flagged at decision time as not unique: the perturbed starts reached lower optima that differed only in this split. Residual confidence was rated low.
  - The additive term is tiny in absolute terms. Its RSE was 49%.
- **MISSING Ka / lag / Ka IIV:** these follow from the absorption miss above. Not separately classified.

## Attribution (one-pass architecture)
- **Structure-proposer:** not at fault. The panel included the correct absorption hypothesis (C).
- **Usability gate and coordinator synthesis:** this is where the miss happened.
  - C was excluded for having no SEs and was never re-tested.
  - The coordinator spent its extensions on the n_transit profile and the elimination axis (the binding rule) rather than on the lag axis.
  - The step 4a review surfaced the gap, but the coordinator picked the probe aimed at the binding rule's axis.
