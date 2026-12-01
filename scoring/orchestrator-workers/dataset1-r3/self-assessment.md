# Self-assessment: orchestrator-workers / dataset1-r3

Every axis passed, so there are no WARN or FAIL entries to classify. The score report gives structural
recovery 7/7 and parameters 5 PASS / 0 WARN / 0 FAIL (worst |bias| 12.4%, on omega_etalcl).

## Calibration
Every axis that passed was declared `medium`, except `multi_analyte` and `cellular_kinetics`, which were
declared `high`. Overall was `medium`. None of these was a miss, but there are two kinds of hedge:

- **Hedged on real ambiguity.** For `elimination` and `tmdd`, the declaration rested on a
  marginally-significant saturable alternative. C cleared the 2-df χ² by 0.46, and AIC preferred it. The
  design has a single dose level. The linear call was correct and `medium` was a fair rating. This
  outcome is consistent with a panel rule ("added complexity must be identifiable, not merely
  significant") that decided correctly where a pure ΔOFV/AIC reading would not have.
- **Hedged by rule.** `n_cmt` and `residual` were capped at `medium` because the rejected alternatives
  were degenerate (B's collapsed peripheral compartment; E's and F's additive SD at its bound). For
  `absorption`, no absorption alternative was fitted. On all three the evidence was in fact one-sided:
  the EDA showed no distribution phase, the additive term went to 0, and the README states an IV
  bolus. These are calibration-by-rule rather than by evidence; see run-findings C1.

Where a miss could have come from: the structure-proposer put the deciding nonlinear candidate (C) in
the first panel on the EDA's concavity cue (`panel_design`), and the coordinator's step-6 synthesis
declined it. Nothing upstream of the synthesis left an axis uncovered for this rung.
