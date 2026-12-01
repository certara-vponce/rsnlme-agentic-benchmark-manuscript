# Self-assessment: council / dataset3-r1

Structural recovery 7/7 PASS. Parameter recovery: 2 PASS, 0 WARN, 4 FAIL, 10 MISSING. The parameter
FAILs and the MISSING block share one origin, entered at the engine/panel level, not at any council
aggregation step: the fitted model has no time-varying (induced) clearance.

## FAIL `theta_vmax` (bias −65.7%) and FAIL `theta_km` (bias −78.4%)
- **Declared confidence going in:** elimination `medium`; the `basis:` and `notes:` stated that Vmax and
  Km were a compromise between induced and uninduced states.
- **Evidence available at decision time:** the EDA quantified autoinduction (day-8/day-1 AUC 0.67; 24-h
  troughs ~10x below superposition), and every advisor's "biggest risk" named it. All candidates showed
  occasion-structured CWRES. The post-verdict uninduced-only probe (fit #10) moved Km 7.6 → 22.4 mg/L and
  Vmax 180 → 287 mg/h, both in the direction of the scored bias, so the run had measured the direction
  of the bias before scoring.
- **Classification:** `skill_gap` (engine/tooling), not a council-aggregation miss. The structure axis
  was right. The parameters could only be recovered by a model with enzyme turnover on Vmax, which the
  RsNLME spec grammar (`scripts/rsnlme/fit_candidate.R`) cannot express. The panel skill offers no
  route for a mechanism that a custom `textualmodel()` PML could fit but the spec cannot.
- **Suggested fix (for a maintainer):** add a time-varying-clearance option to the RsNLME spec (e.g.
  enzyme-turnover autoinduction on Vmax/CL via generated PML), or a sanctioned custom-PML candidate
  path. In the meantime, have `aw-structural-candidate-panel` say that when EDA quantifies
  autoinduction and the engine cannot express it, the submission's saturable parameters should be
  reported as biased toward the induced state.

## FAIL `theta_mtt` (bias +95.4%)
- **Declared confidence going in:** absorption `medium`.
- **Evidence available at decision time:** MTT was estimated at 1.00 h from three different starts.
  n_transit was fixed at 5 by proposal; nobody tested n_transit as an estimated or alternative value
  (the Naive-Fitter's credited variant was n=4). Shrinkage on η-MTT was 57%.
- **Classification:** `well_calibrated_miss` / partly `skill_gap`. The absorption class was right. MTT
  is conditional on the fixed n_transit and on the induction misfit absorbed elsewhere, and a
  fixed-n MTT is not a direct estimate of a truth MTT that may use a different chain length.
- **Suggested fix:** the panel skill could require a single n_transit sensitivity fit (or an
  estimated-n form) once transit wins, since MTT is scored and n is otherwise an untested default.

## FAIL `sigma_prop_1` (bias +448%)
- **Declared confidence going in:** residual `low`.
- **Evidence available at decision time:** residual SD on log scale 0.552 (≈55% CV) is large for
  simulated PK; occasion-structured CWRES showed structural misfit being absorbed by residual error.
- **Classification:** `well_calibrated_miss` (declared low). The inflation is the residual variance
  absorbing unmodelled induction (the same root cause as Vmax/Km). The residual class (proportional)
  was correct.

## MISSING (10 of 16)
The induction parameters, IIV terms on V/KA/induction, and Ka have no counterpart. IIV on V was in the
proposal but removed when its variance hit the boundary on both finalists. Ka has no counterpart
because the winning absorption is transit with MTT. Origin: engine expressiveness plus the
boundary-driven ETA removal, not stage-1 or stage-2 aggregation. Where the miss originated in the
council: nowhere in the votes. All five advisors named induction as the main untestable mechanism, and
the Chairman's next step targeted it exactly.
