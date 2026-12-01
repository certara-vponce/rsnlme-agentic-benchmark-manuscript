# Self-assessment: orchestrator-workers / dataset4-r3

Structural 5/7. The two misses are `n_cmt` and `residual.model`.
Parameters: 1 PASS / 5 WARN / 2 FAIL.
The submission is final; nothing in `output/` was revised after scoring.

## Structural axes

### n_cmt — FAIL (declared 2)
- **Declared confidence:** medium.
- **Evidence at decision time:**
  - For 2-cmt:
    - Without a lag, 2-cmt beat 1-cmt by ΔOFV 23.4 on 2 df (C vs A), with V2 and Q RSE of 11–14%.
    - With a lag, I-r beat B-r by 31.7 on 2 df, but B-r was near-degenerate (cond 3.1e5).
  - Against 2-cmt:
    - The EDA called the decline mono-exponential (early/late slope ratio 1.15) and favoured 1-cmt.
    - §6.2b's shrinkage limb fired: L's IIV on V2 collapsed (shrinkage 99.3%).
  - I read the §6.2b result as "drop that ETA" because the peripheral thetas were precise. The skill explicitly allows that reading, but it also warns that a spurious compartment can be precise too.
  - Every 1-vs-2 comparison was made under **proportional-only error**. The panel skill §1d warns that misfit at low concentrations is ambiguous between an extra compartment and a missing additive error component. It says to fit the combined-error candidate *alongside* the extra compartment.
  - Combined error was tested only on 1-cmt without a lag (D) and on 2-cmt with a lag (N, which stalled at a local optimum). **A 1-cmt + lag + combined-error model was never fitted.**
- **Classification:** `skill_gap`, in the coordinator's step-6 synthesis and budget allocation, against `aw-structural-candidate-panel` §1d/§6.2e.
  - The error-model axis and the compartment axis were confounded, and the confound was never broken on the 1-cmt side.
  - The selection review (step 6.4a, item 5) named the gap, but only after the budget was exhausted.
  - Eight fits went to J, K, L and M; one of them could have gone to this candidate.
- **Suggested fix (for a maintainer):**
  - When a compartment-count decision is made under proportional-only error and any combined-error fit was degenerate or stalled, require one combined-error fit of the *simpler* (fewer-compartment) model before the extra compartment can be accepted.
  - The selection review should run while at least 3 fits remain.

### residual.model — FAIL (declared proportional)
- **Declared confidence:** low.
- **Evidence at decision time:**
  - The no-lag combined fit (D) collapsed its additive SD, and the combined lag fit on the primary set (N) stalled.
  - The full-data combined lag fit (N-full), however, estimated a non-zero additive SD of 0.025 ng/mL.
  - The EDA recommended testing combined error because of very low early-absorption concentrations.
- **Classification:** `well_calibrated_miss`. It was declared low, and the basis named exactly this weakness.
  - The defect is the same confound as the n_cmt entry: combined error was never fairly fitted on the lag structure from a good start.
  - There is also a tooling issue (see `run-findings.md` B1): under proportional error, pre-lag records predicted at exactly 0 make lag-model objectives non-smooth.

## Parameters
Most parameter misses follow from the two structural misses above.

- **V (central), WARN, −33.6%.** The second compartment splits the 1-cmt volume into central (75 L) plus peripheral (34 L), giving a total of 109 L. The central term alone is therefore biased low. This is downstream of the n_cmt miss: `skill_gap`, same entry as above.
- **IIV-V, FAIL, +213%; IIV-CL, WARN, +35%.** Variance was redistributed by the extra compartment and the proportional-only error model. Downstream of the two structural misses.
- **KA, FAIL, −64.9%; ALAG1, WARN, +49%; IIV-KA, WARN, −68%.**
  - The Ka and Tlag trade-off is poorly informed by this design: the EDA found that 31/74 subjects have no pre-Cmax sample (trigger T2 territory).
  - The fitted lag absorbed part of a fast absorption phase.
  - Lag-model optima were start-dependent: the best 1-cmt + lag fit reached Ka 5.66 against I-r's 2.61.
  - Classification: mostly `data_limitation` (sparse absorption sampling), compounded by the n_cmt miss. The peripheral compartment competes for the early curvature.
- **SIGMA prop, WARN, −46.8%.** The residual class is wrong (proportional-only against a combined truth), so the proportional variance is not comparable. Downstream of the residual miss: `well_calibrated_miss`.
- **CL, PASS (+3.0%).**

## Calibration note
| Axis | Declared | Outcome |
|---|---|---|
| elimination | low | correct |
| tmdd | low | correct |
| absorption | low | correct |
| residual | low | wrong |
| n_cmt | medium | wrong |

The one miss declared at medium (n_cmt) is the informative case. Its medium rating rested on the smooth no-lag comparison (C vs A). That comparison was itself made under the residual model that turned out to be wrong.
