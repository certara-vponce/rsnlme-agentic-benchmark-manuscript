# Self-assessment: council / dataset4-r9

Score: structural 5/7 (n_cmt FAIL, absorption FAIL); parameters 2 PASS / 2 WARN / 2 FAIL / 3 MISSING. Scorer 1.20.0.

**Where the miss originated.** It was not in the proposals. All five advisors proposed 1-cmt with first-order absorption (5/5, including the EDA-blind one), and two of them added an absorption lag time. Both structural misses came in at **stage 2**, where the fits overturned that consensus:
- Two rule-driven extension steps were the entry points: the promotion of 2-cmt from the risk sections, and the T4 trigger that moved absorption to a transit chain.
- The fit-informed vote then endorsed the result (5/5) on ΔOFV/BIC and CWRES evidence.
- The aggregation mechanism didn't lose a correct proposal. The fit-driven extension rules replaced it.

## n_cmt — FAIL (truth 1, submitted 2)
- **Declared confidence:** medium.
- **Evidence at decision time:**
  - 2-cmt beat the matched 1-cmt at every absorption variant: ΔOFV −22.0 for first-order, −16.4 for lag + CL–V block, −24.8 for transit 3, and −28.0 for transit 12, each on 2 df.
  - Every 1-cmt variant showed a late positive CWRES-vs-TIME trend.
  - Signals against 2-cmt:
    - IIV on the peripheral volume collapsed to the boundary (100% shrinkage, no SEs).
    - Q/F RSE was 28%.
    - The parallel linear+MM alternative was degenerate.
    - The Chairman explicitly warned that the peripheral compartment might be compensating for absorption misfit, since both finalists over-predicted the peak.
  - The EDA's own reading of the late flattening was "absorption tail or distribution, ambiguous".
- **Classification:** `skill_gap`.
  - The §6.2b signature (degenerate IIV on the added compartment) fired. The rule then sent the run to a nonlinear-elimination test, which lost, and to the compartment-dropped model, which also lost on ΔOFV.
  - So the outcome was read as "drop that ETA", not "wrong axis".
  - Nothing in `aw-structural-candidate-panel` §6.2b, or in its "identifiable, not merely significant" rule, asks whether the extra compartment is soaking up an *absorption* misspecification, or a FOCE-ELS linearisation artefact under very large ω²(Ka) (about 2 in every first-order fit here).
  - That is a third explanation for the added curvature, next to "extra compartment" and "saturable elimination".
- **Suggested fix (for maintainer triage):** add a third branch to §6.2b. When the added compartment's IIV collapses *and* ω²(Ka) > 1, compare the compartment pair under a better estimator (Laplacian, importance sampling or SAEM) before accepting the extra compartment. Name "absorption misfit absorbed by a peripheral compartment" alongside the saturable-elimination alternative.

## absorption — FAIL (truth first_order, submitted transit)
- **Declared confidence:** high. This is a confident miss.
- **Evidence at decision time:**
  - Transit beat first-order + lag by about 73 −2LL points on the 2-cmt base, with one fewer parameter. It beat plain first-order by about 135.
  - The fits were non-degenerate, which is what the contract's `high` rule asks for.
  - The transit axis entered the panel through EDA trigger T4 ("ω²(Ka) > 1.5 → test transit"). That trigger was written in this run's own EDA.
  - The trigger fired on what the score report now shows was a genuinely large ω²(Ka) (truth etalka 2.38).
  - `aw-eda-pmx` §1c-ii warns explicitly that a large ω(KA) occurs in real oral PK and is not by itself a defect signal. The trigger threshold contradicted that warning.
  - The transit count was also flat and multimodal: covariance failures at n = 5–10, and two perturbed starts on worse local optima. That instability should have capped the rating.
- **Classification:** `skill_gap`, in two parts.
  1. **Trigger design (EDA authorship, this run):** T4 used ω²(Ka) as evidence for a delayed-absorption mechanism. A lag time plus large lognormal Ka IIV can make a transit chain win at the population level, because a smooth gamma-shaped input mimics the population average of heterogeneous lag+first-order profiles.
  2. **Confidence rule:** `aw-submission-output` §2's `high` criterion ("alternative fitted and rejected on a clear margin, diagnostics sound") was satisfied, but it doesn't consider whether the winning model's own structural parameter (n_transit) was identified. A flat or multimodal profile on the winner's defining parameter should cap the axis at `medium`.
- **Suggested fix (for maintainer triage):**
  - In `aw-structural-candidate-panel` §1 (absorption axis), require a "first-order + lag with IIV on Tlag" candidate before a transit chain is accepted when ω²(Ka) is large. Treat "transit vs lag" as a pair that population-level ΔOFV doesn't reliably separate under FOCE.
  - In `aw-submission-output` §2, add the "winner's defining parameter weakly identified → no higher than medium" cap.

## Parameters
- **theta_ka, theta_alag1, omega_etalka: MISSING.** These follow directly from the absorption miss: no Ka or lag exists in a transit model, so it is `skill_gap` as above. The fitted 1-cmt + lag + block candidate (A-1cmt-oral-comb-tlag-blk) carried both terms but lost the compartment and absorption comparisons.
- **omega_etalvc: FAIL (+191%).**
  - Declared n/a; IIV wasn't a scored structural axis.
  - The CL–V block was added under the §1b rich-data rule (ΔOFV −34.7 on 1 df on the first-order 2-cmt base).
  - The V IIV was likely inflated by the misspecified absorption and disposition: variability that belongs to absorption timing was re-attributed to volume.
  - Classification: `skill_gap`, downstream of the two structural misses, not an independent defect.
- **omega_etalcl: WARN (+41%).** Same mechanism, smaller. Downstream of the structural misses.
- **sigma_prop_1: WARN (−31%).** The transit chain absorbs part of the proportional residual. Downstream.
- **sigma_add_2: FAIL (+254%).**
  - Declared residual confidence: low.
  - The additive floor was imposed on every candidate for the TIME-0 record. Its SD is tiny and weakly identified (RSE 42% on the variance scale).
  - Classification: `well_calibrated_miss` / `data_limitation`. A very small additive SD is weakly identifiable from about 476 records, and the axis was already declared low.
- **theta_cl PASS (0.2%), theta_vc PASS (−11.8%).** Apparent clearance and central volume were recovered despite the structural misses.
