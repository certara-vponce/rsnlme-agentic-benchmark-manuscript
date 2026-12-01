# Self-assessment: single-react / dataset4-r1

Written after reading `score_report.md` (scorer 1.20.0). `output/` was not touched.
Result: structural 4/7; parameters 3 PASS / 1 WARN / 1 FAIL / 3 MISSING.

## absorption — FAIL (declared high: transit, n_transit 8)
- **Declared confidence:** high, i.e. a confident miss.
- **Evidence at decision time:** the EDA named a flat-then-rise onset in several subjects and
  recommended "tlag or transit". The lag-time candidate (#4, and its perturbed re-fit #8) reached
  -2LL ≈ -520 with Tlag 0.21 h and a very large ω²(Ka) (2.2). It **never produced standard errors**
  under the plausibility gate, so it was never ranked as usable. Both lag fits used **pure
  proportional error**. Under a lag, every observation before Tlag has IPRED = 0, which makes the
  proportional variance degenerate. The panel skill (§1 "Zero-prediction records") already names a
  fixed additive floor as the remedy, but I applied that rule only to the TIME-0 record and never to
  the pre-lag records a lag model creates. A transit chain predicts small positive concentrations
  instead of zero, so it does not hit that degeneracy, which plausibly explains much of its 65–90
  point advantage.
- **Classification:** `skill_gap` (`aw-structural-candidate-panel` §1 error model × §4 absorption;
  `aw-rsnlme-execution` §2 tlag).
- **Suggested fix:** whenever a lag-time candidate is fitted, require it with combined error, or
  with a fixed additive floor that is identical across the panel. A lag fit that fails only the SE
  gate should get one retry with that error model before the axis is ranked. Also: "high" on
  absorption should not be allowed when the losing alternative (lag) was unusable, which is the
  same rule as the degenerate-alternative clause in `aw-submission-output` §2. I rated the axis on
  transit vs first-order and overlooked that lag vs transit was the decisive comparison.

## n_cmt — FAIL (declared medium: 2)
- **Declared confidence:** medium.
- **Evidence at decision time:** a 2nd compartment improved -2LL by 23–52 across every absorption
  form. It also removed a named terminal CWRES trend (positive CWRES at 6–9 h). But Q had RSE 104%,
  peripheral IIV collapsed (ω² 0.001, 98% shrinkage) and -2LL was reproducible only to about ±10.
  That is the §6.2b wrong-axis signature, and the only alternative axis tested for it was nonlinear
  elimination. The likely competing explanation is an absorption/error misspecification (see above):
  a misfit early profile shifted into terminal residuals. The skill does not list absorption or the
  error model as a branch for §6.2b.
- **Classification:** `skill_gap`, partly a `well_calibrated_miss` (declared medium; the
  identifiability evidence against Q was visible and disclosed).
- **Suggested fix:** in `aw-structural-candidate-panel` §6 ("two coherent stopping points"), an
  added compartment whose intercompartmental clearance has RSE > 100% should not win on ΔOFV per
  parameter alone. Re-test the compartment axis once the absorption and error axes are settled on
  their final form. Here the 1-cmt vs 2-cmt comparison was never repeated with a lag + combined-error
  absorption model.

## residual.model — FAIL (declared medium: proportional)
- **Declared confidence:** medium.
- **Evidence at decision time:** combined error was fitted only on the base model without lag (#2),
  where the additive SD collapsed to 0.001 with no SEs. That was a degenerate alternative, as the
  basis already stated. It was never re-tested on the final structure or on the lag model, where an
  additive component matters most.
- **Classification:** `skill_gap` (the error model was settled on the base and then frozen, not
  re-tested once the structure moved). The panel skill says to settle structure before refining the
  residual model. I did the opposite (error first), and never returned to it.
- **Suggested fix:** require a combined-error re-fit of the final structure, at 1 fit of cost,
  before finalizing whenever the combined test was run on a different structure or was degenerate.

## omega_etalcl — WARN (+38%) / omega_etalvc — FAIL (+201%)
- **Evidence:** the CL–V block and the extra compartment redistribute between-subject variance. V
  (central) is −15% vs truth while ω²(V) is 3× inflated, which fits a structural misspecification
  absorbing variability into the central-volume eta.
- **Classification:** consequence of the n_cmt/absorption misses (`skill_gap` above), not separate.

## MISSING theta_ka, theta_alag1, omega_etalka
- The submitted transit parameterization has no Ka and no lag, so these are unmappable by
  construction. They follow from the absorption miss.

## Passes
- CL (+2%), V within 20%, the proportional SIGMA (−17%), linear elimination, and all mechanism
  flags. Elimination and TMDD were declared low ("correct but hedged") because a single dose level
  makes them untestable, which is a `data_limitation` and was correctly declared.
