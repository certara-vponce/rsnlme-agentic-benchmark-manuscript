# Self-assessment: evaluator-optimizer / dataset1-r3

**All axes PASS: structural 7/7 and parameters 5 PASS / 0 WARN / 0 FAIL / 0 UNSCORED (worst |bias| 12.3%,
IIV-CL).** There is no WARN or FAIL to classify.

Two observations on calibration. They are not misses:
- **`elimination`: declared `low`, outcome PASS (correct but hedged).**
  - Evidence at decision time: the EDA found a concave day-1 profile (p = 0.004).
  - Parallel linear+MM improved −2LL by 6.45 over 2 df, but Vmax/Km were unidentifiable and gave two basins.
  - The design has a single dose level.
  - Linear was chosen on identifiability, and the `low` rating followed the panel rule: alternatives that could not be separated, or degenerate losing fits, cap the rating. That rating was appropriate for the evidence. The loop's decision, made on parameter determinacy rather than on the χ² pass, was the right one.
  - The Evaluator demanded the right probe (lin+MM) and pre-committed an adoption rule that rejected an unidentifiable OFV gain. This is the architecture working as intended.
- **`residual`: declared `low`, outcome PASS (correct but hedged).** The `low` rating applied the "never fitted → low" floor, because no alternative error model was fitted. This was correct by rule. Fitting one combined-error candidate (cheap, closed-form, with 21/30 budget left) would have been enough to justify a higher rating.

Classification: none required (all PASS).
