# Self-assessment: single-react / dataset4-r3

Submission final at validation; nothing in `output/` was revised after scoring. Score: structural
4/7; parameters 2 PASS / 2 WARN / 1 FAIL / 3 MISSING.

## n_cmt — FAIL (declared 2)
- **Declared confidence:** medium.
- **Evidence at decision time:** 2-cmt beat 1-cmt by 26–31 -2LL points (2 df) at every transit count
  and removed a named late-time CWRES trend. Against it: ω²(V2) collapsed to a boundary (E), Q's RSE
  rose from 13% to ~50% as the absorption chain sharpened (n=3 to n=7), and 1-cmt n=7 won on AIC/BIC.
  That pattern is the documented signature of absorption-shape misfit being absorbed by a compartment.
- **Classification:** `skill_gap` (panel §6.2b / §6 weighing). §6.2b sends a degenerate added
  compartment toward the elimination axis and toward the compartment-dropped model, but only at a
  fixed absorption model. It does not ask whether the extra compartment survives once the absorption
  model is right. Here the right absorption (lag + first-order with large KA IIV) was never fitted
  usably, so every nested 1-vs-2-cmt test compared two models with the wrong input. Under that
  misspecification the LRT credited the peripheral compartment with the absorption-phase misfit.
  - Suggested fix: when a compartment's parameters weaken as absorption is refined (rising Q/V2 RSE,
    a falling peripheral ΔOFV), read that as compartment–absorption confounding. Require the
    1-vs-2-cmt comparison to be repeated on the best-supported absorption model before 2-cmt is
    declared.

## absorption — FAIL (declared transit; truth first_order with lag)
- **Declared confidence:** medium.
- **Evidence at decision time:** the lag-time candidate B (1-cmt, Tlag, IIV on Ka) converged at
  -2LL -515.8 with Ka 4.8, Tlag 0.21 h and ω²(Ka) 2.16. Its point estimates are close to the values
  the score report now lists for truth's KA/ALAG1/ω²(KA). It was refused by the plausibility gate
  because the sandwich Hessian was non-PD (no SEs), a known consequence of a lag time's non-smooth
  likelihood. Transit fits were then compared against first-order fits, never against a usable lag fit.
  Transit 3 against B (-38.4) was a comparison with a refused fit, and B lacked the Cl–V block and
  2-cmt variants that the transit arm got.
- **Classification:** `skill_gap` (aw-rsnlme-execution §4b plausibility gate + panel §4 no-retry rule).
  A lag-time fit with no SEs is treated exactly like a negative-Km fit: unusable, never retried. So
  the lag arm got one attempt while the transit arm got 20+.
  - Suggested fix: for Tlag candidates on RsNLME, document that a missing Hessian is expected, and
    give the lag arm a usable route. Options: a smooth lag surrogate (a transit chain with large n is
    one, but it competes with transit as a declared absorption value), Fisher-score SEs as an
    allowed fallback for gating, or a rule that the lag arm gets the same IIV/block refinements before
    transit-vs-lag is decided.
  - Related finding: the 2-cmt n≥4 non-PD Hessians are likely the same issue. A sharp transit chain
    approaches a lag, so the surface near the truth-like delay is near-non-smooth.

## residual.model — FAIL (declared proportional; truth combined)
- **Declared confidence:** medium.
- **Evidence at decision time:** on full data, combined error had a well-determined additive SD
  (0.013, RSE ~20%). I attributed all of it to one TIME-0 record (ID 33, DV 0.0322), reclassified
  that record as a localised defect under §2.6, excluded it, and on the 475-observation set the
  additive SD hit its lower bound.
- **Classification:** `skill_gap` (aw-autonomous-execution §2.6 applied to the wrong kind of record;
  EDA §1c trap). A measured concentration at the dose instant is exactly what additive assay error
  produces when the true concentration is zero. With a lag time it is the expected observation, not
  an inconsistency. The EDA skill correctly calls such records a *fitting hazard* with a fixed
  additive floor as the remedy. I escalated it to a *defect*, and the exclusion removed the only
  evidence for the additive component. The "rule stated on the defect, not the fit" test passed
  formally, but the trigger for classifying the record as a defect came from the fit.
  - Suggested fix: §2.6 should state that a small non-zero DV at or near a dose time with a zero
    prediction is consistent with additive error and is **not** a localised defect unless its
    magnitude is implausible for assay noise (e.g. a sizeable fraction of Cmax). Also, the decision
    to exclude must not originate from an error-model comparison.

## theta_vc — WARN (bias −21.1%)
- **Declared confidence:** n/a (parameter). Central volume shares the depot-to-central and
  distribution curvature with the spurious peripheral compartment (VP 22.7 L). 89 + 22.7 L sums close
  to the 1-cmt fits' V of 103–107 L. A consequence of the n_cmt miss; `skill_gap` via n_cmt.

## omega_etalcl — WARN (+34.4%), omega_etalvc — FAIL (+203%)
- **Evidence:** the fitted Cl–V block (correlation 0.71–0.83, ΔOFV 34.7) and the inflated ω²(V) arose
  in models without lag/Ka variability. The large between-subject absorption variability truth carries
  (ω²(Ka) is listed among the missing parameters) was partly re-expressed as V variability and Cl–V
  covariance. `skill_gap`, downstream of the absorption miss.

## Missing: theta_ka, theta_alag1, omega_etalka
- No KA/ALAG1 in a Savic transit model by construction (MTT replaces both). Same root cause as the
  absorption miss.

## Calibration summary
Every failed axis was declared `medium`, and all mechanism flags declared `high` passed. No axis
rated `high` was wrong. The three FAILs share one root: the lag-time arm was refused at its first,
nearly correct, fit.
