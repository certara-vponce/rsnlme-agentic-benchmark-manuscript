# Self-assessment: orchestrator-workers / dataset1-r2

All axes passed: structural recovery 7/7 and parameters 5/0/0 PASS. No WARN or FAIL axis needs
classifying.

Calibration notes (observations only; no axis missed):
- **`elimination`: declared `low`, outcome PASS, "correct but hedged".** The hedge was deliberate.
  The design has a single 250 mg dose level, and the parallel linear + MM candidate (C) had lowered
  -2LL by 6.45 for 2 df, just past χ² 5.99. Linear was chosen because C's Vmax and Km were not
  identifiable (RSE 71% and 94%, correlation 0.91) and QPC did not separate the two models. `low`
  correctly reflects that the data could not separate the alternatives. Classification if this had
  missed: `data_limitation`.
- **`n_cmt` and `residual`: declared `medium`, outcome PASS.** Each was capped by the rule that a
  degenerate losing alternative cannot support `high`. All three 2-cmt fits collapsed (V2 or Q → 0),
  and the combined-error fit's additive SD sat on its bound. The rule worked as intended: the right
  answer won, but the rejected alternatives never got a fair test.
- **Stage attribution.** The one-pass panel from the structure-proposer already contained the
  decisive axes (2-cmt, linear+MM, error domain, OMEGA block). The two coordinator extensions (F, G)
  did not change the winner; they firmed up the confidence basis.
