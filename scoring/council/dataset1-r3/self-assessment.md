# Self-assessment: council / dataset1-r3

All axes PASS: 7/7 structural, 5/5 parameters PASS, 0 WARN, 0 FAIL. There is no miss to classify.

Calibration note (the score report's "correct but hedged" entries):
- `elimination` was declared **low** and was correct. The hedge is deliberate. The saturable
  alternative was fitted, but AIC and BIC split (2.38 vs 2.01) and the dose level was single. The
  selection came from identifiability (degenerate Km/Vmax), not from a clear likelihood margin. On
  this evidence, `low` was the honest rating, even though the stage-2 vote was unanimous.
- `residual` was declared **low** and was correct. Only proportional error was fitted, and the
  "never fitted → low" rule applies.

Where a correct proposal was nearly lost: the winning structure (1-cmt linear) was proposed by
**no advisor**. Four of the five EDA-informed advisors converged on 1-cmt MM, and the EDA-blind
advisor proposed 2-cmt linear. The winner entered only through the orchestrator's risk-section
promotion. The stage-2 fit-informed vote, not the stage-1 proposals, then recovered it. So the
correct answer survived because of the aggregation mechanism, not because of any individual
proposal. See run-findings A1/A2.
