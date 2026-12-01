# Self-assessment: single-react / dataset4-r2

Score: structural 4/7; parameters 3 PASS / 1 WARN / 1 FAIL, 3 MISSING. Submission is final; nothing in
`output/` was revisited. Entries below cover every WARN/FAIL/MISSING axis in `score_report.md`.

## absorption — FAIL (declared transit, n_transit 6; report: truth first_order, with a lag parameter among the MISSING rows)
- **Declared confidence:** `high` — **a confident miss.**
- **Evidence at decision time:** EDA flagged heterogeneous, delayed onsets (near-zero concentrations
  at 0.25–1 h followed by abrupt rises) and named both a lag time and a transit chain. Both were fitted:
  B-1cmt-oral-tlag-prop reached -2LL -520.62 (Tlag 0.21 h, Ka 4.8) but returned **no standard errors**
  and was gate-marked unusable; D-1cmt-transit3-prop hit the same failure (no SEs), but was given a
  technical retry with MatrixExponent that rescued it (-558.29, usable). Transit then beat first-order
  by 65 and was carried forward; the lag-time model was never retried, perturbed, combined with the
  2-cmt or combined-error variants, or ranked as a live alternative.
- **Classification: `skill_gap`.**
  1. Asymmetric recovery effort: the same failure mode (converged, Hessian not positive definite) was
     treated as "retry the solver" for transit and as "unusable, move on" for tlag. The lag model is
     non-differentiable at t = Tlag, so it is exactly the candidate whose SE step FOCE-type Hessians
     break on — a missing SE there was evidence about the Hessian, not against the structure.
  2. Confidence rule mis-applied: `aw-submission-output` §2 forbids `high` when the losing
     alternative's fit was degenerate (refused covariance). I justified `high` against the clean
     first-order fit (A) and did not count the decisive competing alternative (tlag, degenerate). The
     rule required `medium` or lower.
- **Suggested fix (for a maintainer):** `aw-structural-candidate-panel` §4/§5a — when two candidates
  on one axis both fail only on the SE step, give each the same rescue attempt (solver switch or
  perturbed restart) before ranking; and `aw-submission-output` §2 — make the confidence step name the
  strongest alternative per axis and its fit status explicitly.

## n_cmt — FAIL (declared 2; truth 1)
- **Declared confidence:** `medium`.
- **Evidence at decision time:** the transit 1-cmt fit (D-me) showed a named terminal CWRES trend
  (+0.5 at 6–9 h); the 2-cmt variant removed it, gaining 34–50 -2LL on 2 df across every absorption
  model. Combined error was fitted alongside (H) and its additive SD collapsed, so the trend was
  attributed to distribution. Against that: the §6.2b limb fired (IIV on V2 at a near-zero boundary,
  99% shrinkage), Q RSE 30–54%, and a 0–9 h window overlapping absorption.
- **Classification: `skill_gap`, secondary to the absorption miss.** All §6.2b comparators were fitted
  (nonlinear J, compartment-dropped D-me/R), but **only within the transit absorption family**. The
  terminal under-prediction that the peripheral compartment fixed may be the shape error of a smooth
  transit input standing in for lag + fast first-order absorption, with the residual error class also
  misdeclared. The compartment-dropped comparator was never fitted on the competing absorption model.
- **Suggested fix:** `aw-structural-candidate-panel` §6.2b — when the limb fires, the compartment-dropped
  comparator should also be fitted on the runner-up of any unsettled neighbouring axis (here
  absorption), not only on the current leader's.

## residual.model — FAIL (declared proportional; truth combined)
- **Declared confidence:** `medium`.
- **Evidence at decision time:** combined error was fitted twice (E on first-order 1-cmt, H on transit
  1-cmt). Both times the additive SD collapsed to ~0.001 and the fit lost its SEs; -2LL unchanged. One
  defect record (ID 33, TIME 0) whose handling would favour an additive floor was excluded by rule.
  Combined error was never re-tested on the final structure.
- **Classification: `well_calibrated_miss`** (declared `medium` because the alternative was degenerate,
  per the rule). Minor gap: the combined test ran only on structures that were later rejected; an
  additive floor's identifiability depends on the structural model it sits on.
- **Suggested fix (minor):** re-test the error class once on the final structure
  (`aw-structural-candidate-panel` §1 "settle structure, then refine residual").

## Parameters
- **omega_etalvc FAIL (+178%), omega_etalcl WARN (+32.5%)** — downstream of the structural misses:
  the 2-cmt + Cl–V block structure carries V and Cl IIV that, on the true structure, belonged to
  absorption variability (truth's large Ka IIV is MISSING here). `skill_gap` (consequence of absorption).
- **MISSING theta_ka, theta_alag1, omega_etalka** — direct consequence of declaring transit absorption
  (no Ka, no lag). Same classification.
- PASS: CL (+1.5%), VC (−16.7%), proportional SIGMA (−14.5%).

## Calibration summary
Of three structural misses, `absorption` was declared `high`, a rating the confidence rule itself
forbade given a degenerate competitor. `n_cmt` and `residual` were `medium`.
