# Self-assessment: evaluator-optimizer / dataset4-r9

Score: structural 6/7; parameters 4 PASS / 0 WARN / 2 FAIL, 3 MISSING. The submission is final; nothing in `output/` was changed after scoring.

## 1. Structural `absorption` — FAIL (declared `transit`, report: `first_order`)
- **Declared confidence:** `low`.
- **Evidence at decision time:**
  - A **first-order + Tlag** structure was fitted twice.
    - Iteration 1 used a fixed Tlag with IIV on Ka. It converged (−2LL −515.8, ω²Ka 2.16), but its Hessian was non-positive-definite, so there were no SEs.
    - The iteration-2 companion added IIV on Tlag. It was usable: −2LL −601.2, condition number 265, and it **beat the selected transit model by ΔAIC −42.8 and ΔBIC −34.5**.
  - The companion was rejected only on the Evaluator's **pre-committed criterion (c): ω²(Ka) < 1 or ETA(Ka) shrinkage ≤ 30%**. It had ω²Ka 1.67 with 37.7% shrinkage.
  - The Evaluator took that threshold from the EDA's trigger T3 ("ω²(Ka) > 1 → fit Tlag or transit"), which was written as a cue to *probe* delay mechanisms. It was turned into a *rejection* rule for a model that already had a delay.
  - `aw-eda-pmx` §1c-ii says outright that a large OMEGA(KA) is not by itself diagnostic, and that between-subject CVs of 100–300% occur in real oral PK. The report shows truth's own Ka variance is in that range.
  - The other rejection argument was the 5 IPRED = 0 records. These are an expected property of individual lag times, not a misfit signature.
- **Classification:** `skill_gap`. The evidence favoured first-order + lag on the information criteria. A variance-magnitude threshold with no pharmacological basis overrode it.
- **Where the gap sits:**
  - `nm-eo-evaluate`: an Evaluator may pre-commit adoption rules that reject a usable candidate on an IIV-magnitude bound.
  - `aw-eda-pmx`: its trigger T3 phrasing ("ω²(Ka) > 1") reads like a quality limit.
- **Suggested fix (for a maintainer):**
  - State in `nm-eo-evaluate` and in the panel skill's §1d/§6 that a large but estimable ω (RSE < 50%, shrinkage < 40%) is not grounds to reject a usable candidate that wins on OFV/AIC/BIC, and that shrinkage limits apply to *reading* ETA diagnostics, not to rejecting a model.
  - Reword `aw-eda-pmx` trigger templates so that "ω² > 1" cues an alternative to fit, not a pass/fail threshold.
- **Engine detail:** RsNLME's transit model has no separate Ka. A transit chain therefore cannot nest first-order + lag, and the two could only be compared non-nested. That limited what iteration 2 could test, but it was not the cause of the miss.

## 2. Missing parameters `theta_ka`, `theta_alag1`, `omega_etalka` (MISSING)
- **Declared confidence:** absorption `low`.
- **Evidence:** consequence of item 1. The selected transit model parameterizes the delay as MTT, which has no truth counterpart. The rejected Tlag companion carried Ka, Tlag and ω²Ka.
- **Classification:** `skill_gap` (same root cause as item 1).

## 3. `omega_etalvc` — FAIL (bias +94%)
- **Evidence:** ω²V was 0.063–0.075 across every 1-cmt fit, with RSE 23% and 15% shrinkage.
  - The transit model has no ω²Ka, so between-subject variability in the absorption shape (truth has a large Ka variance) could only be absorbed by ω²(MTT) and ω²V.
  - The iteration-1 Evaluator's own note that "V was absorbing peak misfit" (ETA(V) skew) was an early sign of this.
- **Classification:** `skill_gap` (downstream of item 1): wrong absorption parameterization moving variance into V.

## 4. `sigma_add_2` — FAIL (bias +85%; estimate 2e-4 vs truth 1e-4 on the variance scale)
- **Evidence:**
  - The additive SD was kept by design (TIME = 0 record; EDA T5).
  - Its magnitude was poorly identified: 25% RSE on the SD scale in the selected fit, and 1644% in the 2-cmt probe.
  - The absolute values are tiny: 0.013 vs 0.010 ng/mL SD.
- **Classification:** `well_calibrated_miss`. The residual axis was rated `medium` and the basis said "additive part poorly identified". A small additive variance sits near the floor of what 476 observations above 0.028 ng/mL can locate.

## Notes on the loop (this architecture's distinction)
- **The miss survived because the Evaluator made the wrong demand, not because the budget ran out.**
  - At iteration 1 it demanded transit rather than "keep the lag, fix the Hessian".
  - At iteration 2 it then rejected the best-fitting lag model on its own pre-committed variance criterion.
  - Fit budget was 7/30 at exit, so budget did not bind.
- **The Evaluator's other big call was correct.**
  - It refused to adopt the 2-cmt probe despite Δ−2LL −34 for 2 df, because the probe was not identifiable.
  - The report confirms `n_cmt: 1` as a PASS.
  - Pre-committed adoption rules helped on the compartment axis and hurt on the absorption axis.
- **Hedged but correct axes:** `n_cmt` (declared `low`, PASS), `elimination` and `tmdd` (declared `low`, PASS; untestable by design, so `low` was the required rating).
