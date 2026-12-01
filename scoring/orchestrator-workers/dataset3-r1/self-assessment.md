# Self-assessment: orchestrator-workers / dataset3-r1

Structural 6/7 (elimination FAIL); parameters 0 PASS / 1 WARN / 5 FAIL, 10 of 16 truth parameters
MISSING. `output/` was not touched after scoring.

## Structural

### elimination — FAIL (declared `mixed`; report: truth `michaelis_menten`)
- **Declared confidence:** medium. `basis:` named the induction confound explicitly: "clearance
  induction ... cannot be expressed on this engine, so the MM term may partly be an induction
  surrogate; this alternative was never fitted".
- **Evidence at decision time:** saturable vs linear was decisive (H ⊂ G ΔOFV 143.8). Pure MM (F,
  −2LL 5240.29, Km 8.5, Vmax 191) lost to parallel linear + MM (G, 5195.19) by ΔAIC 43. But every
  candidate carried the same trough misfit (Day-1 troughs under-predicted 8–14×, steady-state troughs
  over-predicted ~2×). The linear path in G (Cl 13.5 L/h) plus a very low Km (0.39 mg/L) was the
  best time-invariant way to soak up that misfit. So the mixed-vs-pure comparison was made between
  two misspecified models, and the AIC margin measured how well each absorbed the missing mechanism,
  not which elimination form was right. The score report's MISSING list (emax, ec50, kenz, femax,
  fed50) confirms the data were generated with mechanisms the spec cannot write.
- **Classification:** `well_calibrated_miss`, with a `data_limitation` (engine) root. The engine
  limitation was identified, named in `notes:`, and used to cap the rating. The miss was on the one
  mechanism axis rated below high.
- Attribution: coordinator's step-6 synthesis. The proposer had put pure MM (B) in the first panel.
  B was unusable under lag absorption, and its transit-absorption retest F lost on AIC for the
  reason above.

## Parameters

### theta_vmax FAIL (−99.2%), theta_km FAIL (−98.9%)
- **Declared confidence:** elimination medium. `notes:` said the MM term "is a phenomenological
  description ... not an established mechanism".
- **Evidence:** Km 0.39 mg/L sits at trough level, and G's Vmax–Km correlation was −0.97. F (pure MM)
  located a much higher Km (8.5) but was not selected. With the linear path present and induction
  unmodelled, Vmax/Km were not estimating the saturable pathway at all.
- **Classification:** `data_limitation` (engine cannot express the induction that biased them),
  compounded by the elimination miss above.

### theta_vc WARN (−22.6%)
- **Evidence:** V/F 67.5 L. The MISSING femax/fed50 indicate dose-dependent bioavailability, which
  the spec cannot express. Its absence folds into the apparent volume.
- **Classification:** `data_limitation` (engine).

### theta_mtt FAIL (+90.5%), omega_etalmtt FAIL (+83.6%)
- **Declared confidence:** absorption medium. `basis:` said "n_transit was fixed at 3 and never
  varied".
- **Evidence:** the score report shows truth estimates the stage count (theta_nn 23.8, with IIV). A
  3-stage chain matches a ~24-stage delay only with a longer MTT and a larger IIV, which is the
  direction of both biases. The step-4a review named "n_transit fixed at 3" as an untested
  assumption. The coordinator tested only its other half (transit vs first-order, via J) and never
  fitted a longer chain, with 14 of 30 fits still available. The engine refuses an estimated or
  fractional n but accepts integer chains as separate candidates (`aw-rsnlme-execution` §2), so
  n = 8 / 20 were fittable.
- **Classification:** `skill_gap`, in the coordinator's execution of `aw-autonomous-execution` §2.4.
  A reviewer-named single-fit probe was left unfitted with more than 25% of the budget remaining.
  Panel guidance also has no rule to bracket n_transit once transit wins.
- **Suggested fix:** in `aw-structural-candidate-panel` §1, when a transit candidate wins, require
  bracketing the stage count (e.g. n = 3 vs a long chain such as 10–20) as an automatic extension.
  In the orchestrator's step 4a, make "single fit can test it" items mandatory fits while budget
  allows, not discretionary.

### sigma_prop_1 FAIL (+490.8%)
- **Declared confidence:** residual low ("only one error model ... was ever fitted").
- **Evidence:** residual SD 0.574 on the log scale. The unmodelled induction, dose-dependent F,
  stage count and IIV on Ka/Vc all inflate the residual. Peak over-dispersion was flagged in
  diagnostics.
- **Classification:** `data_limitation` (engine-inexpressible mechanisms inflate sigma). The class
  itself (proportional) PASSed.

### MISSING (10)
Ka, IIV on Ka and on the stage count: the RsNLME transit chain has no Ka and no estimable n. IIV on
Vc: dropped after it collapsed in every fit; truth's value (0.0062) is consistent with that
collapse. Emax/EC50/kenz and femax/fed50: induction and dose-dependent F are inexpressible. The
EXTRA linear CL is the surrogate described above. All but the n/Ka family are engine limitations;
the n family is the `skill_gap` above.
