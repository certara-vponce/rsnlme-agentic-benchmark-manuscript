# Self-assessment: single-react / dataset4-r10

Score: structural 4/7; parameters 2 PASS / 2 WARN / 1 FAIL, with 3 truth parameters MISSING. Written after scoring;
`output/` untouched.

## absorption — FAIL (declared transit, confidence **high**)
- Evidence at decision time: EDA flagged flat-then-rise onsets (IDs 9, 13, 15, 46) and recommended exercising
  "absorption delay (none vs tlag vs transit)". The first lag candidate, `1cmt-oral-prop-tlag` (−2LL −520.3),
  beat 1cmt first-order by 27 points on 1 df. It was refused as **unusable** because the sandwich SE step failed,
  with tlag 0.214 h, Ka 4.8 and ω²Ka 2.19. It was never retried (no perturbed start, no combined error, no alternative
  SE route). The lag hypothesis was re-tested only on 2-cmt, where transit then won by more than 75 points. The 1-cmt +
  lag + combined-error model was never fitted.
- Classification: **skill_gap** (aw-structural-candidate-panel §4 / §5a, aw-rsnlme-execution §4b). An unusable fit
  whose failure is only the SE step (finite, plausible estimates; RetCode 1) was treated as a dead candidate. Under
  §4's "do not retry" rule it got no §5a confirmation. Meanwhile, every DVERK transit fit with the same failure got a
  solver-switch retry. The asymmetry decided the absorption axis. Separately, a high rating was given while the
  1-cmt lag model's own fit was degenerate (no SEs). That violates aw-submission-output §2's "may not rate high if
  the losing alternative's fit was degenerate" rule, which I applied to the 2-cmt lag fit instead of the 1-cmt one.
- Suggested fix: when a candidate fails only the SE step and is the best on OFV within its structural class, owe it
  one technical retry (perturbed start or alternative std_err/solver) before discarding it. That retry should take
  precedence over profiling a different family's hyper-parameter (n_transit took 12 fits).

## n_cmt — FAIL (declared 2, confidence medium)
- Evidence: 2-cmt beat 1-cmt by 23 (first-order), 35 (transit n=2 and 5) and ≥19 (transit n=15). The peripheral
  IIV collapsed to 0, V2/Cl2 drifted with n, and the winner's CWRES-vs-PRED bowed at the peak. I treated these
  as caveats, not as evidence the peripheral compartment was absorbing absorption-phase misfit. The 1-cmt vs 2-cmt
  comparison was never made on the lag + combined-error absorption model.
- Classification: **skill_gap** (aw-structural-candidate-panel §6.2b / §1d). §6.2b's converse (compartment dropped)
  was fitted, but only on the transit structure, from one start that landed in a poor local optimum (−538). It was
  bounded indirectly through the linear+MM fit. The peripheral compartment was evaluated only against alternatives
  sharing the same (wrong) absorption model. Medium confidence was reasonable given the visible caveats.
- Suggested fix: when §6.2b fires, fit the compartment-dropped model on the best absorption model of each family
  tried, not only the current winner's, and from ≥2 starts.

## residual.model — FAIL (declared proportional, confidence medium)
- Evidence: combined error was fitted twice (1cmt first-order: additive SD → 0.001; 2cmt transit15: Δ −2LL 0.5,
  additive SD 0.0074 with RSE 64%). Both times it was tested on a structure whose absorption misfit was absorbed
  elsewhere: large Ka/MTT IIV and an extra compartment. The one data point that needed an additive term (the TIME=0
  record) was excluded under the §2.6 defect rule.
- Classification: **well_calibrated_miss** with a **skill_gap** component. The axis was fitted and the data did not
  support combined error on the structures tried. The exclusion of the TIME=0 observation, which is exactly what an
  additive component explains, removed the one record that could carry it. That trade-off (§2.6 exclusion vs an
  additive floor) is not discussed in aw-autonomous-execution §2.6.
- Suggested fix: aw-autonomous-execution §2.6 should say whether a nonzero DV at an oral dose time counts as a
  "defect" or as an additive-error signal before excluding it.

## Parameters
- `theta_ka`, `theta_alag1`, `omega_etalka` — MISSING: a consequence of the absorption miss above (transit
  MTT is unmapped). Same classification.
- `omega_etalvc` FAIL (+183%), `omega_etalcl` WARN (+46%): IIV on V and CL inflated, plausibly by the CL–V block
  plus the peripheral compartment absorbing between-subject absorption variability. Downstream of the n_cmt and
  absorption misses, so **skill_gap** (same root).
- `sigma_prop_1` WARN (−28%): proportional error under-estimated on a structure without the additive term.
  Downstream of the residual miss.
- `theta_cl` PASS (0.5%), `theta_vc` PASS (−10.5%): elimination-phase disposition recovered despite the
  structural misses.

## Calibration
- `absorption` was declared **high** and was wrong: a confident miss. The rating ignored the degenerate (no-SE)
  1-cmt lag fit, which should have capped it at medium.
