# Self-assessment: council / dataset1-r2

All axes PASS: structural 7/7, parameters 5 PASS / 0 WARN / 0 FAIL (worst |bias| 12.4% on omega_etalcl). No WARN/FAIL axis to classify.

Calibration notes (observations only, not misses):
- `elimination` and `tmdd` were declared **low** and were right. Correct but hedged by design: the single 250 mg dose level made the saturable axis untestable and no saturable candidate was fitted, so a `low` rating was the only honest rating under the "never fitted means low" rule. That would hold even in hindsight.
- `n_cmt` and `residual` were declared **medium** and were right. They were held below `high` because the losing alternatives were degenerate (2-cmt V2/Q collapsed, additive SD at its zero bound, no SEs), so the alternatives were never a fair test. The outcome does not argue for loosening that rule.
- Where the correct structure came from: four EDA-informed advisors proposed it in stage 1 (candidate C). The EDA-blind advisor's 2-cmt proposal (A) was eliminated in stage-1 narrowing, which was correct, and was then fitted anyway as the coverage bracket. Stage-1 narrowing advanced C on a single-reviewer Borda mean (n=1); see run-findings A1.
