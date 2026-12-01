# Self-assessment: single-react / dataset4-r6

Score: structural 5/7; parameters 2 PASS / 2 WARN / 2 FAIL / 3 MISSING. Submission is final; nothing in `output/` was changed after scoring.

## absorption — FAIL (declared `high`) — a confident miss
- **Declared:** `transit` (n=8), confidence `high`.
- **Evidence at decision time:** Savic transit beat first-order by 64.5 (1-cmt, C vs A) and 106.3 (2-cmt, T vs S) -2LL. The **only lag-time candidate, B (1-cmt first-order + tlag), was unusable**: RetCode 3, no standard errors. Its point estimates were Tlag 0.21 h, Ka 4.8 /h, ω²(Ka) 2.16. It sat 38 below transit-3 and 102 below the winner on -2LL. B was never re-fitted from a perturbed start, and tlag was never tried on the 2-cmt base. The flat-then-rise onset the EDA described is exactly a lag signature, and the EDA named tlag as a candidate.
- **Classification:** `skill_gap`, in two parts.
  1. *Calibration rule broken by me:* `aw-submission-output` §2 says an axis may not be rated `high` when the losing alternative's fit was degenerate (refused covariance step). B was degenerate, so `absorption` should have been `medium` at most. This is a defect in my application of the rule, not in the rule.
  2. *Panel/tooling:* an unusable RetCode-3 / no-SE fit on the **one structural alternative the EDA cued** was written off on its OFV. Under the fit budget (9 of 30 unspent) a perturbed re-fit of B, plus a tlag variant on the 2-cmt base, was affordable. A transit chain with large MTT IIV can approximate a lag + fast-Ka profile, and on FOCE-ELS a lag model's likelihood surface is non-smooth, so its single-start OFV is not a fair test. **Suggested fix (maintainer triage):** in `aw-structural-candidate-panel` §4/§5a, require at least one perturbed re-fit of an EDA-cued alternative that came back RetCode 3 / no-SE before it is ranked out; and note in `aw-rsnlme-execution` that tlag fits are prone to RetCode 3 / missing SEs, so they need a second start rather than being treated as structurally rejected.

## n_cmt — FAIL (declared `medium`)
- **Declared:** 2.
- **Evidence:** 2-cmt vs 1-cmt Δ-2LL 17.8 on 2 df (8.9 per parameter, under the 10/parameter convention). It removed a positive terminal-phase CWRES trend seen in every 1-cmt fit. The peripheral THETAs were well determined (RSE 21% and 13%), which is what tipped §6's "two coherent stopping points" rule toward the elaborate model. But IIV on V2 collapsed (ω² → 2.7e-6, 99.9% shrinkage). **Every compartment comparison was conditioned on transit absorption.** 1- vs 2-cmt was never tested under lag absorption, so the second compartment may have been absorbing absorption-model misspecification, i.e. curvature from the wrong absorption axis.
- **Classification:** `skill_gap`. §6.2b's coverage requirement sends a misbehaving added compartment toward a *nonlinear-elimination* alternative and a compartment-dropped model, but not toward an *absorption* alternative. Here the competing axis was absorption, not elimination. **Suggested fix:** extend §6.2b (or §1d cond. 2) so that when an added compartment's own IIV collapses on an extravascular dataset, the compartment-dropped model is re-fitted under each EDA-cued absorption alternative (lag, first-order) as well. Rating `medium` was defensible on the evidence.

## Parameters
- **theta_ka, theta_alag1, omega_etalka — MISSING:** a consequence of the absorption miss. The submission has MTT instead of Ka/ALAG1, so there is nothing to map. Covered by the absorption `skill_gap` above.
- **omega_etalvc — FAIL (+218%)** and **omega_etalcl — WARN (+36.5%):** with the absorption mis-specified, the IIV on V (and partly CL) absorbed between-subject variability that truth places on Ka. An inflated ω²(V) (0.124) next to a 2-cmt structure is consistent with that. Classification: `skill_gap` (downstream of the absorption miss). The diagonal-vs-block question did not drive this, since truth's IIV here is diagonal by the scorer's mapping.
- **sigma_add_2 — FAIL (+199%)** and **sigma_prop_1 — WARN (−25%):** the additive variance is tiny in absolute terms (SD 0.017 vs 0.010 ng/mL), and its estimate carried RSE 43%. The residual split between additive and proportional shifts when structural misfit is pushed into residual error. Classification: `well_calibrated_miss` for the additive term (`residual` was declared `low`, and an absolute SD near 0.01–0.02 ng/mL is weakly identified); the proportional WARN is downstream of the structural miss.

## PASS axes worth noting
- `residual.model: combined` was right but declared `low`, since no alternative error class was fitted (the TIME-0 observation forced combined). Correct but hedged.
- `elimination: linear` was right but declared `low` (single dose level; the linear+MM fit collapsed Vmax to 0). Correct but hedged, a `data_limitation`.
- theta_cl recovered to −0.3%; theta_vc to −15.7% despite the wrong compartment count.
