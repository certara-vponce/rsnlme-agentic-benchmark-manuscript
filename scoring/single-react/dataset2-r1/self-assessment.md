# Self-assessment: single-react / dataset2-r1

Structural recovery 7/7 PASS. All declared confidences were confirmed: no axis rated `high` was
wrong. The two medium-rated axes (`n_cmt`, `residual`) and `tmdd` (medium) passed. Parameter
recovery: 4 PASS / 0 WARN / 1 FAIL, with 5 truth parameters MISSING. Entries below cover the
non-PASS items only.

## 1. `sigma_prop_1` — FAIL (bias +68.9%)
- **Declared confidence going in:** `residual: medium`. That rating is for the class
  (proportional), which passed. The SIGMA value itself carries no confidence field.
- **Evidence available at decision time:** the log-additive SD was 0.26, and the natural-domain
  proportional SD 0.25 for the same structure, so the SIGMA value did not depend on the domain. The
  structural model is a reduced (MM) description of a saturable pathway, fitted to free-drug-only
  observations with IIV on CL and V only. Every residual diagnostic was clean: CWRES flat, 0.2%
  beyond ±4, eps-shrinkage 7%. The linear model's SD was 0.29, so the MM term removed part of the
  structural misfit, and the panel had no further signal to act on.
- **Classification:** `data_limitation` (primary). The design observes free drug only, and
  `aw-structural-candidate-panel` §1a rules a full target-mediated model non-identifiable from such
  data. The reduced MM model therefore has to absorb the approximation error somewhere, and residual
  variance is where it lands. Secondary, unresolved: IIV on VMAX/KM was never fitted. The
  diagnostics gave no signature pointing at it (η-shrinkage < 5%, no CWRES trend), so leaving it
  out followed the panel rules (§1a: "Put IIV on the linear parameters first"). Whether it would
  have moved the residual toward its target is untested. That is a methodology question for a
  maintainer, not a defect found in this run.

## 2. MISSING — `theta_t0`, `theta_kdeg`, `theta_kint`, `theta_kon`, `theta_koff`
- **Declared confidence going in:** `tmdd: medium`, `approximation: mm`. The submission
  deliberately did not claim a full TMDD system.
- **Evidence available at decision time:** no target or complex observations; a single analyte
  (free drug). `aw-structural-candidate-panel` §1a item 3 says not to put a full target-mediated
  model in a first panel because its parameters are not identifiable from free-drug-only data. The
  MM-reduced pair (VMAX 0.040 mg/day, KM 0.22 mg/L) was fitted instead, and the scorer reports both
  as unmapped.
- **Classification:** `data_limitation`. The truth parameterization has no counterpart in any
  model the design can identify. The scorer correctly refuses to alias VMAX/KM onto
  kint/kon/koff/R0, since they are different quantities, so these are honest MISSING rows and not
  recoverable by relabelling.

## Notes on calibration
- `elimination: high` was confirmed (mixed). The linear alternative was fitted and rejected by
  ΔOFV 107.8 from two starts.
- `n_cmt: medium` was confirmed (1). A 2-cmt + MM model was formally significant (ΔOFV 14.2) and
  was rejected on identifiability. Keeping the rating at medium was appropriate given that margin.
