# Self-assessment: orchestrator-workers / dataset1-r1

**All axes PASS: structural 7/7 and parameters 5/0/0 (PASS/WARN/FAIL, none unscored). Worst |bias| was 12.4% (ω² CL).** No WARN or FAIL entries to classify.

## Calibration note (no miss, but worth recording)
Declared confidence was `medium` on `elimination`, `tmdd`, `n_cmt`, `residual` and `overall`. All of these passed.
- These axes were hedged on purpose, following CONTRACT §3.1a and the panel skill §2's degenerate-alternative rule:
  - The 2-cmt and combined-error alternatives never reached a non-degenerate optimum. B and G collapsed V2 to its boundary; E and I collapsed the additive SD.
  - The saturable-elimination alternative was non-degenerate but weakly identified, and AIC preferred it by 2.45.
- In hindsight the hedges were conservative, not wrong. The evidence available at decision time genuinely could not rule out the alternatives on a clear margin. On a single-dose-level design the linearity call was partly an assumption, and calling it so was correct practice.
- This is `well_calibrated` underconfidence, not a defect.

## Where the decision was made
- **Proposer list:** the structure-proposer's 5-candidate panel already contained the eventual answer, A.
- **Coordinator synthesis:** the decisive step was the step-6 synthesis's choice of A over D, the nominally significant parallel linear+MM runner-up. It turned on the identifiability rule (§6, "added complexity must be identifiable") rather than on the χ² p-value. Had the coordinator followed χ² alone (6.45 > 5.99) or AIC, it would have declared `elimination: mixed`. That would have failed the elimination axis and the TMDD/mechanism sub-score.
- **Step-4a review:** the extension fits it prompted (G, H, I, J) changed no decision. H in particular strengthened the case for linearity: the MM gain fell to 5.52 (p ≈ 0.06) once the error model changed.
