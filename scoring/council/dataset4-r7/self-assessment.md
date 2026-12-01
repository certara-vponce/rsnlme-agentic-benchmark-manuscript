# Self-assessment: council / dataset4-r7

Score: structural 6/7 (n_cmt FAIL); parameters 4 PASS / 3 WARN / 2 FAIL. The submission is final. This file reflects on the comparison only.

## n_cmt — FAIL (declared 2, scored against 1)
- **Declared confidence:** n_cmt `medium`; overall `medium`.
- **Evidence at decision time:** 2-cmt beat the matched 1-cmt by -2LL 22.0 / 15.7 / 18.4 (2 df) at each refinement step. Q/F and V2/F were precise (RSE 15% / 10%). The 1-cmt finalist showed a named terminal CWRES-vs-TIME/PRED trend that the 2-cmt removed. Against: the gain per added parameter (~9) was under the 10-per-parameter convention and roughly constant across the ladder. Peripheral IIV went to the boundary (ω²(V2) 3e-11, 100% shrinkage). EDA curvature was weak (median early/late slope ratio 1.14).
- **Where it was lost:** not in the proposals. All 5 stage-1 advisors, including the EDA-blind one, proposed 1-cmt. The miss came in through the aggregation mechanics:
  1. Every advisor's "biggest risk" named 2-cmt, so the risk harvest auto-promoted it.
  2. The stage-2 fit-informed vote went 5/5 for it on ΔOFV and clean CWRES.
  3. The Chairman concurred.
- **Classification:** `skill_gap` (partially calibrated: declared `medium`, not `high`).
  - The §6 "two coherent stopping points" rule requires *all* of: per-parameter gain < 10 and constant, simpler model better conditioned, added parameters ill-determined.
  - The third condition failed: Q/V2 THETAs were precise.
  - The only identifiability signal that fired was the peripheral-IIV boundary. §6.2b routes that signal toward a nonlinear candidate and the compartment-dropped model, then hands the decision back to ΔOFV.
  - With a fast, lagged, highly variable absorption (ω²(Ka) ≈ 1.6–2.0), a precise but spurious distribution phase absorbed absorption-shape misfit.
- **Suggested fix (for maintainer triage):** in `aw-structural-candidate-panel` §6 / §6.2b, treat "added compartment's own IIV at a boundary **and** per-parameter ΔOFV < 10" as sufficient to prefer the simpler model, or at least to cap n_cmt confidence at `low`. Do not also require the added THETAs to be imprecise. Separately, the council's risk-harvest auto-promotion lets a unanimous *risk mention* displace a unanimous *proposal*. Record the promoted candidate's provenance in its stage-2 dossier as a challenger that must clear a stricter bar.

## theta_ka — FAIL (bias -58.6%)
- **Declared confidence:** absorption `low` (structure PASS). Ka value not separately rated.
- **Evidence at decision time:** 31/74 subjects had no pre-Cmax sample, and only 8 samples were taken at 0.25 h. Every lag model sat on a flat Ka/Tlag ridge: perturbed starts reached lower -2LL without SEs on 2 of 4 lag fits. ω²(Ka) was 1.6–2.0. The 1-cmt finalist's Ka (4.10) was closer to the value scored against than the 2-cmt's (3.09). The added peripheral compartment pulled Ka further down.
- **Classification:** `data_limitation`, compounded by the n_cmt miss above.

## omega_etalvc — FAIL (bias +154.6%)
- **Declared confidence:** not separately rated.
- **Evidence:** the 2-cmt split V into central plus peripheral, and the CL–V block (corr 0.81) loaded variability onto central V. The 1-cmt finalist's ω²(V) was 0.074 vs 0.099.
- **Classification:** consequence of the n_cmt `skill_gap` (a structural misspecification propagating into IIV), not an independent defect.

## WARNs — omega_etalcl (+43%), omega_etalka (-33%), sigma_add (+60%)
- The additive error SD is tiny (0.012 ng/mL, variance RSE 41%) and carried essentially by the single TIME=0 record and the lowest concentrations. omega_etalka is weakly informed given the absorption sampling.
- **Classification:** `data_limitation` (sigma_add, omega_ka). omega_cl is a mild knock-on from the CL–V block and the 2-cmt split.

## PASS notes
- CL/F +1.0%, Tlag -5.6%, proportional SIGMA +19%. V/F -19.5% is just inside PASS and was biased low by the peripheral split.
- Confidence calibration: elimination/tmdd/absorption were declared `low` and were right (hedged by design: single dose level, untested alternatives). n_cmt was declared `medium` and was wrong; that rating did not reflect the ambiguity strongly enough.
