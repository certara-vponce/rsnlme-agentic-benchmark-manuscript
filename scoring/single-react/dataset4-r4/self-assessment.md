# Self-assessment: single-react / dataset4-r4

Score: structural 4/7; parameters 3 PASS / 1 WARN / 1 FAIL / 3 MISSING. Submission is final; nothing in
`output/` was changed after scoring.

## absorption — FAIL (declared `transit`, n = 5; truth `first_order`, with a lag time per the MISSING `theta_alag1`)
- **Declared confidence:** high → **a confident miss.**
- **Evidence at decision time:** the EDA flagged delayed onset (near-zero concentrations up to 0.75-1.5 h in several
  subjects) and asked for lag vs transit. Transit beat first-order by ≈ 77 and first-order + lag by ≈ 50 on both the
  1-cmt/diagonal base and the final 2-cmt/block base. But the lag fits were not fair tests of the hypothesis:
  - `1cmt-oral-tlag-prop` stuck at its initial values, because tlag₀ = 0.25 h equalled the earliest sample times and
    proportional error gave those records zero variance.
  - `1cmt-oral-tlag-prop-v2` converged (tlag 0.214 h, Ka 4.8, ω²Ka 2.2), but its Hessian was not positive definite,
    so it had no SEs and was "unusable".
  - `2cmt-tlag-blockClV` ended at RetCode 3 and was never confirmed.
  - Every lag fit used purely proportional error. Under that error a lag model predicts ≈ 0 just after tlag, so any
    early positive observation gets near-zero variance and a heavy likelihood penalty. That penalty does not hit a
    smooth transit chain.
- **Classification:** `skill_gap`.
  - **`aw-structural-candidate-panel` §1 ("Zero-prediction records")** limits the additive-floor remedy to TIME = 0 /
    dose-time records. It does not cover a lag model, whose zero predictions sit inside the observation window.
  - **`aw-submission-output` §2's rule that an alternative must be non-degenerate before an axis is rated `high`**
    should have capped this at `medium`: the losing lag fits were degenerate or unconfirmed. I misapplied it.
  - **Suggested fix:** whenever a lag candidate is fitted, require the same additive floor (or combined error) on
    both the lag and transit candidates before comparing them on −2LL.

## n_cmt — FAIL (declared 2; truth 1)
- **Declared confidence:** medium.
- **Evidence at decision time:** 2-cmt beat 1-cmt by 23 (first-order), 33 (transit, diagonal) and 27 (transit,
  block), all on 2 df. The late positive CWRES drift seen in every 1-cmt fit disappeared with 2-cmt. §6.2b fired:
  ω²(V2) collapsed to 0 with 99.7 % shrinkage. Both the nonlinear candidate and the compartment-dropped model were
  fitted and lost.
- Every 1-cmt vs 2-cmt comparison was made under a mis-specified absorption model (first-order without lag, or
  transit) and with proportional error. The compartment comparison was never repeated with lag absorption.
  - The added peripheral compartment most plausibly absorbed absorption-phase and residual misfit.
  - V + VP = 112.5 L sits close to truth's single volume (`theta_vc` 112.8 in the report). The central/peripheral
    split shares out one volume.
- **Classification:** `skill_gap` — `aw-structural-candidate-panel` §6.2b.
  - It names the compartment ↔ elimination confusion but not the compartment ↔ absorption one. Here the misfit
    leaked from the absorption model, not from elimination.
  - **Suggested fix:** when the absorption axis is still contested (two non-degenerate candidates), the ±1-cmt test
    must be repeated under each contested absorption model before `n_cmt` is declared.

## residual.model — FAIL (declared proportional; truth combined)
- **Declared confidence:** medium.
- **Evidence at decision time:** a combined model was fitted once, on the 1-cmt first-order base
  (`1cmt-oral-comb`). Its additive SD ran to the lower bound with no −2LL change, and EDA trigger T5 fired. It was
  never re-tested on the final structure. The full-data sensitivity fit (combined error, final structure) estimated
  an additive SD of 0.017. I read that as absorbing the one excluded TIME = 0 record and did not follow it up.
- **Classification:** `skill_gap`.
  - `aw-structural-candidate-panel` §1, "Class and domain", says to settle structure before refining the residual
    model. I tested the residual on the base model before structure was settled and never revisited it. That is a
    workflow-ordering miss, not a missing rule.
  - **Suggested fix:** require one combined-error re-fit on the final structure before `residual` can be declared.

## Parameters
- **MISSING `theta_ka`, `theta_alag1`, `omega_etalka`:** these follow directly from the absorption miss. Transit
  (MTT) has no Ka or lag to map. Same classification as absorption (`skill_gap`).
- **FAIL `omega_etalvc` (+173 %) and WARN `omega_etalcl` (+31.6 %):** with absorption mis-specified and IIV on the
  absorption delay unable to carry the onset variability, the CL–V block (r = 0.67) took up variance it does not own.
  `theta_vc` passed at −17.6 % only because VP took up the rest of the volume. These are downstream of the two
  structural misses — `skill_gap`, same attribution.
- **PASS:** `theta_cl` (+1.6 %), `sigma_prop_1` (−10.9 %).

## Calibration summary
- `absorption: high` was wrong, and the losing alternative's degenerate fits should have capped it at `medium`.
- `n_cmt` and `residual` at `medium` were wrong but hedged.
- `elimination` and `tmdd` at `low` were right but hedged (single dose level, so `data_limitation`-style hedging was
  appropriate).
