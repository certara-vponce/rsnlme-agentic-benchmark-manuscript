# Self-assessment: orchestrator-workers / dataset4-r4

Score: structural 5/7 (n_cmt FAIL, absorption FAIL); parameters 2 PASS / 2 WARN / 2 FAIL / 3 MISSING (scorer 1.20.0).
Written after scoring; `output/` was not touched.

## absorption — FAIL (declared `medium`; submitted `transit`, n=8)
- **Evidence at decision time.** The panel included the lag-time structure (C: 1-cmt first-order + Tlag, IIV on Cl/V/Ka).
  It converged on both starts to the same optimum (Ka 4.8 /h, Tlag 0.21 h, ω²(Ka) 2.16, −2LL −516.0 / −515.8) but the
  sandwich SE step failed (non-PD numerical Hessian), so the RsNLME plausibility gate marked it `usable: no` and the
  coordinator's step 6.1 filter **excluded it from ranking**. No lag variant was ever re-attempted (IIV on Tlag, Tlag + 2-cmt,
  a different estimation method). Transit candidates then carried the absorption axis, and transit count was explored
  over four values (n = 3, 5, 8, 12) and eight fits.
- On raw −2LL the lag fit (−516.0) was worse than every transit fit (−554 to −641), so even had it been ranked it would
  have lost the OFV comparison. The step-4a reviewer flagged this exactly ("C degenerate … the rejection of lag is
  uninformative"; "testable by one fit: 1-cmt + Tlag with IIV on Tlag"), but the budget was spent by then.
- **Classification: `skill_gap`.** Two places.
  1. `aw-rsnlme-execution` §4b / the plausibility gate treats "all SEs blank" as unusable, and orchestrator step 6.1
     filters on `usable`. `aw-fit-diagnostics` §5 says the opposite for this case: "do not discard a converged run whose
     covariance step failed — report as no SEs available". A lag time is non-differentiable in the parameter and routinely gives a
     non-PD numerical Hessian, so the gate systematically removes lag models from ranking.
  2. `aw-structural-candidate-panel` has no caution that OFV comparisons *across absorption families* (hard lag vs
     smooth transit chain) under a first-order likelihood approximation may not rank the true family first. Here the
     smooth chain won by 38+ points over a lag fit whose own estimates were close to the truth the score report quotes.
  - Suggested fix (for a maintainer): make "converged, no SEs, estimates plausible" a rankable state (flagged, not
    excluded) in the step-6 filter on both engines; add a panel-skill note that a lag candidate whose SE step fails gets
    one re-attempt (e.g. IIV moved from Ka to Tlag, or a Laplacian/importance-sampling check) before the absorption axis
    is decided against it.
- Attribution: coordinator synthesis (step 6.1 filter applied to C) and the extension rounds that spent budget on
  transit count rather than a second lag attempt. The structure-proposer's list was not at fault — it included C.

## n_cmt — FAIL (declared `medium`; submitted 2)
- **Evidence at decision time.** 2-cmt beat 1-cmt in every matched pair (A/B 22.0, J/K 21.1, N/M 25.6; E/F, G/I ~36 vs
  unusable fits), and every 1-cmt fit showed a late positive CWRES drift (+0.30–0.43 at 5–9 h). Against that: every pair
  was fitted under an absorption model that was itself wrong (first-order without lag, or transit), the peripheral
  parameters were weakly determined (Q RSE 33% in K, 65.5% with CI including 0 in M; condition number 4887), the wrong-axis
  shrinkage limb was unevaluable, and the reviewer's item 6 named exactly this risk ("a peripheral compartment can soak
  up absorption misfit … not testable by one fit").
- **Classification: `skill_gap`** (partly calibrated — rated `medium`, not `high`). The panel's §6 "two coherent stopping
  points" rule was applied to the transit pairs, but its trigger (per-parameter gain < ~10) did not fire because the gain
  was ~10–13 per parameter. Nothing in the panel skill says that a compartment-count comparison made *only* under a
  candidate absorption model is conditional on that absorption model.
  - Suggested fix: in `aw-structural-candidate-panel` §6.2b (or a new §6.2f), when the added compartment's inter-compartmental
    clearance has a 95% CI including zero, the 1-cmt model is the default unless the 2-cmt advantage is shown under at
    least two *different absorption families*, one of which is the lag/first-order base.
- Attribution: coordinator synthesis (steps 6 and 4a — the reviewer's caveat was recorded but did not change the call).

## Parameters
- **MISSING `theta_ka`, `theta_alag1`, `omega_etalka`** — direct consequence of the absorption miss (the submission has
  MTT instead of Ka/lag). Classification follows the absorption entry: `skill_gap`.
- **FAIL `omega_etalvc`** (+207.5%) and **WARN `omega_etalcl`** (+38.3%) — declared IIV on V and Cl, with a Cl–V block,
  in a 2-cmt transit model. The V and Cl IIV (and their covariance) absorbed variability the true structure carries
  elsewhere (absorption IIV and lag). `skill_gap`, downstream of the two structural misses; the Cl–V block selection was
  also the coordinator's call over the better-conditioned diagonal runner-up.
- **FAIL `sigma_add_2`** (+196.8%) and **WARN `sigma_prop_1`** (−27.6%) — the residual split shifted toward the additive
  term. The additive SD's own RSE was 57% (variance scale) and the transit-family optima were start-dependent mainly
  along this proportional/additive split. Downstream of the structural misses: `skill_gap` (no separate fix).
- **PASS `theta_cl`** (+1.3%), **PASS `theta_vc`** (−15.4%) — clearance and central volume were recovered despite the
  structure misses.

## Confidence calibration
`n_cmt` and `absorption` were declared `medium` and both missed. Overall `medium`. Elimination, tmdd and residual were
declared `low` and passed (hedged). The two structural axes that missed were the two the run had the most fitted
evidence for, which says the evidence was conditional on the excluded lag candidate rather than that the ratings were
careless.
