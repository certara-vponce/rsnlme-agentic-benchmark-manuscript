# Self-assessment: single-react / dataset4-r9

Scorer v1.20.0. Structural 5/7. Parameters 2 PASS / 2 WARN / 2 FAIL, 3 MISSING. Written after scoring; `output/` is unchanged.

## Structural axes

### `absorption` — FAIL (declared transit, report: first_order)
- **Declared confidence:** high — a confident miss.
- **Evidence at decision time:**
  - The EDA flagged a delayed-onset subset (very low DV at 0.25–1 h, then a sharp rise) and recommended a tlag candidate first, transit second.
  - Both were fitted. On 2-cmt, tlag gave −536.7 (usable). Transit n=9 gave −621.2, 84 points better at one fewer parameter.
  - On 1-cmt, the tlag model (−515.8) was refused by the plausibility gate (no SEs) and never retried.
  - The transit n-profile was non-smooth and kept improving as n grew towards 9. A 10-stage Erlang chain with large MTT IIV (ω² 0.44) is close to a lag plus a fast first-order rate with large rate IIV. The report lists exactly those quantities (`theta_ka`, `theta_alag1`, `omega_etalka`) as MISSING.
  - In this vocabulary a lag-time model is declared `first_order` (the score report's truth string). So the tlag model I set aside was the one whose declaration would have matched.
- **Classification:** `skill_gap`.
  - `aw-structural-candidate-panel` / `CONTRACT-v1` §3.1a rate `high` whenever an alternative is "fitted and rejected on a clear margin". That does not account for the alternatives having different degrees of freedom in the *variability* model. The tlag candidates carried no IIV on the lag, while the transit candidates carried IIV on the whole delay, so the margin compared IIV structures as much as absorption mechanisms.
  - Nothing told the panel to fit tlag with IIV on Tlag (or on both Ka and Tlag) before declaring transit.
  - A delay model that wins only at large n is itself a cue that the input is near-lag, and nothing caps confidence there.
- **Suggested fix (for a maintainer session):** in panel §1/§6, when transit beats a lag model, require a lag candidate with IIV on Tlag before accepting transit. Cap the `absorption` confidence at `medium` when the winning transit n is ≥ 5 (Erlang approaching a lag) or when the lag comparator lacked comparable IIV.

### `n_cmt` — FAIL (declared 2)
- **Declared confidence:** medium.
- **Evidence at decision time:**
  - 2-cmt beat 1-cmt on every absorption model that had a usable pair (first-order: Δ −22, 2 df). It also won where the 1-cmt comparator was unusable (tlag Δ −21; transit Δ −33).
  - The 1-cmt first-order fit had a positive late CWRES trend despite the additive term.
  - Against that: IIV on V2 collapsed to the boundary (shrinkage 99.9%), which fired §6.2b. The compartment-dropped comparators on the better absorption models were both unusable (no SEs), so the 1-vs-2 test was only ever cleanly run under first-order absorption.
  - With 0–9 h sampling and a misspecified input (see absorption), the second compartment most plausibly absorbed early-time absorption misfit rather than a real distribution phase.
- **Classification:** `skill_gap`.
  - §6.2b required the compartment-dropped model to be fitted, and it was. But when that comparator comes back unusable, nothing says to retry it (a fresh start, or SEs off) rather than count it as rejected.
  - The compartment axis was decided under an absorption model that later changed, and was not re-run cleanly on the final absorption.
- **Suggested fix:** in panel §6.2b, an unusable compartment-dropped comparator must get one retry (perturbed start) before the added compartment is accepted. If it stays unusable, `n_cmt` confidence is capped at `low`. Also, once the absorption axis changes, re-run the ±1-cmt bracket on the new absorption.

## Parameters

- **`theta_ka`, `theta_alag1`, `omega_etalka` — MISSING.** These follow directly from the absorption miss: a transit chain has no Ka or lag. `skill_gap`, same root cause as `absorption`.
- **`omega_etalvc` — FAIL (+214%).**
  - Declared nothing specific; the diagonal IIV was flagged in `structure.yaml` notes as likely mis-stated, because a Cl–V block was significant but unusable.
  - The inflated V IIV is most plausibly absorbing between-subject variability in the input. The truth absorption IIV is large and lives on a parameter the submission does not have, and the extra compartment moves the central volume.
  - `skill_gap`, downstream of the structural misses rather than a separate defect.
- **`omega_etalcl` — WARN (+37%).** Modest inflation, same mechanism. `well_calibrated_miss`: no confidence was claimed on IIV magnitude.
- **`sigma_prop_1` — WARN (−27%).** Residual variance partly absorbed by the richer structure. `well_calibrated_miss`.
- **`sigma_add_2` — FAIL (+208% on the variance scale).**
  - The additive component is tiny (estimated SD 0.017 ng/mL) with an RSE of 49.8%. The data barely inform it: it was included panel-wide only because of the single TIME=0 observation.
  - `data_limitation`. Variance-scale bias on a near-unidentified small SD is expected, and the residual *class* (combined) PASSed.

## Passes worth noting
- `residual.model` combined PASS (declared low).
- `elimination` linear PASS (declared low, untestable by design).
- `theta_cl` PASS (−0.4%) and `theta_vc` PASS (−14.9%): apparent clearance and central volume are robust to the absorption and compartment misspecification.
