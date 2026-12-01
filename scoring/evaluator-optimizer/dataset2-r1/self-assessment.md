# Self-assessment: evaluator-optimizer / dataset2-r1

Structural recovery 7/7 (all PASS, including every mechanism flag). Parameters: 4 PASS / 0 WARN / 1 FAIL, with 5 of 10 truth parameters MISSING. Entries below cover the FAIL and the MISSING family.

## 1. `sigma_prop_1` — FAIL (bias +68.9%)
- **Declared confidence going in:** `residual: medium`, which rates the class. The class PASSed; the miss is in the magnitude.
- **Evidence available at decision time:**
  - The EDA's within-subject loess residual SD was 0.072 log10 (about 17% CV).
  - Every fitted model left a log-scale SD of about 0.25–0.26. That held for 1-cmt linear+MM (0.260), 2-cmt linear+MM (0.256) and natural-scale proportional (0.251). The linear reference left 0.289.
  - The iteration-1 Evaluator flagged the gap as deficiency 3: "part of the excess may be unexplained structure". It then dismissed it as weak evidence because the loess over-fits.
  - The iteration-2 Generator had pre-registered "an SD that stays ≈ 0.26 counts against a peripheral compartment". That reading was correct for the compartment axis, but it left the excess itself unexplained.
- **Classification:** `data_limitation`.
  - The submitted model is the Michaelis–Menten reduction of a target-mediated system. The scorer lists full-TMDD terms (kon, koff, kint, kdeg, a baseline target term) as MISSING.
  - Dynamics that a parallel linear+MM model cannot reproduce get absorbed into residual error. Inflated residual variance is the expected cost of the reduction.
  - With free drug only, full TMDD is not identifiable at this design (`aw-structural-candidate-panel` §1a item 3 excludes it from a first panel), and the RsNLME spec has no target/complex compartments.
  - The excess was visible (0.26 vs about 0.17) and was correctly read as "unexplained structure". No fittable structure could have recovered it.

## 2. Full-TMDD parameter family — 5 MISSING (`theta_t0`, `theta_kdeg`, `theta_kint`, `theta_kon`, `theta_koff`)
- **Declared confidence going in:** `tmdd: medium`. The `basis:` field said explicitly that full TMDD was never fitted and the mechanism was declared via its MM reduction.
- **Evidence available at decision time:**
  - The saturable term was strongly supported: ΔOFV −107.8 for 2 df on the 1-cmt base and −122 on the 2-cmt base.
  - The EDA noted that apparent V0 shrank with dose (3.5 → 2.4 L), "could be early target binding (full TMDD)". The accepting Evaluator also named full TMDD as able "in principle" to explain the shrinking V0, then declined it on identifiability.
  - The submission's VMAX/KM rows have no truth counterpart and were left unscored (score-report caveat).
- **Classification:** `data_limitation`, with a tooling component.
  - Free-drug-only data at N = 40 is the textbook case where full TMDD binding constants are not separately identifiable. The methodology deliberately prescribes the MM reduction (panel §1a), so the mechanism flag was recovered and the binding constants were not.
  - Tooling component: the RsNLME spec grammar cannot express a target/complex compartment, or even a QSS/Wagner TMDD approximation. So even an identifiability probe of that family was impossible on this engine. This is recorded as a finding in `run-findings.md` C1/B6, not as a workflow skill gap.
- **Was the miss due to the Evaluator never demanding the probe, or to the budget?** Neither. The Evaluator considered full TMDD and declined it on identifiability, not on budget: 8 of 30 runs were used and one loop iteration remained. The loop did fit-test the axis it could test, the compartment count, and that test confirmed the 1-cmt PASS.

## Calibration
- Every `high` rating (elimination, multi_analyte, cellular_kinetics, absorption) PASSed.
- Every `medium` rating PASSed. `n_cmt` was medium because the rejected 2-cmt alternative was near-degenerate; `tmdd` was medium because full TMDD was not fitted; `residual` was medium because the combined alternative was degenerate.
- No mechanism flag rated `high` was wrong. Overall `medium` was conservative relative to a 7/7 outcome; the hedges reflected real untested or degenerate alternatives rather than doubt about the declared structure.
