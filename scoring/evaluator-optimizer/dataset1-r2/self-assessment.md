# Self-assessment: evaluator-optimizer / dataset1-r2

All axes PASS: structural 7/7, parameters 5 PASS / 0 WARN / 0 FAIL (worst |bias| 12.3% on IIV-CL). No WARN/FAIL entries to classify.

Calibration note (not a miss): four axes were declared below `high` and came out right:
- `elimination` low and `tmdd` low — `data_limitation`. With a single 250 mg dose level, saturable elimination can't be identified, and it was never fitted.
- `residual` low — no alternative error class was fitted, so the rules cap the rating at low.
- `n_cmt` medium — the 2-cmt alternative was fitted but degenerate, and the rules bar a degenerate alternative from supporting `high`.

The hedging follows the confidence rules, not doubt in the evidence; run-findings A3 raises the rules question.

The Evaluator's critique was never tested by a miss on this rung: it accepted iteration 1, and the loop never changed the structure.
