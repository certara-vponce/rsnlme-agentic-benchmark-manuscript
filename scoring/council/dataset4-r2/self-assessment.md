# Self-assessment: council / dataset4-r2

Score: structural 5/7 (71%). Parameters 2 PASS / 2 WARN / 2 FAIL, plus 3 MISSING (scorer 1.20.0).
Written after scoring. `output/` was not touched.

## FAIL `absorption` — declared `transit`, truth `first_order` (with an absorption lag)
- **Declared confidence:** high — a confident miss.
- **Evidence at decision time:** EDA §3.3 flagged a delayed-onset signature: about 6 subjects near zero at
  their first sample, then a sharp rise. The EDA named "lag time or transit chain" as the alternatives.
  First-order without a lag (finalist B) lost to transit by ΔOFV 64.8, a clean result. The **lag variant
  (B + Tlag, fit 1 start) converged at −515.8 with Tlag 0.21 h and Ka 4.7 /h but had no standard errors**,
  so the usability gate marked it unusable. It was never re-started from a perturbed point. Transit
  candidates got 1–4 starts each.
- **Where it was lost:** stage-1 **promotion**, then **stage-2 fitting**. The stage-1 collapse rule ignores
  the lag time because it is not a `structure.yaml` field, so the 2–2 lag split among the four collapsed
  advisors was invisible to narrowing. The risk-section promotion then chose transit over lag. At stage 2
  the lag hypothesis was tested once, failed the covariance step, and was treated as "not a usable middle
  ground" (Chairman). Transit with a long chain (n 15) behaves like a smeared lag, so it absorbed the
  delay and won on OFV.
- **Classification:** `skill_gap`
  - *aw-structural-candidate-panel §5a:* perturbed-start confirmation covers "surviving" candidates
    only, so a candidate that fails the usability gate on its first start is never re-started. On an
    engine this start-sensitive (other structures landed 15–90 OFV apart across starts), one degenerate
    start is not evidence against a structure. Suggested fix: allow one perturbed re-start for an unusable
    fit whose point estimates are plausible before discarding the axis.
  - *aw-submission-output §2 confidence rule:* "may not be rated high if the losing alternative's own fit
    was degenerate". I rated absorption high on the clean first-order rival and set aside the degenerate
    lag rival, which was the closer alternative. The rule applied, and I mis-applied it. Suggested fix: make
    explicit that every fitted rival on the axis counts, including an unusable one.

## FAIL `n_cmt` — declared 2, truth 1
- **Declared confidence:** medium.
- **Evidence at decision time:** every 1-cmt fit showed a positive terminal CWRES trend (+0.4–0.5 at 8–9 h),
  and so did B. The 2-cmt model with transit 15 won by ΔOFV 31.4 at its best start, but only by 14.8 at
  the basin two other starts reached. The peripheral IIV was unsupported (92–98% shrinkage), and the
  condition number rose to 503.
- **Where it was lost:** stage-2 refinement on the winning family (orchestrator-driven ±1-cmt bracket),
  endorsed 5/5 by the vote and by the Chairman. The second compartment was fitted on top of a mis-specified
  absorption model (transit instead of lag). It most plausibly absorbed the residual misfit of that wrong
  absorption shape. This is the absorption analogue of the "compartment error manufactures evidence"
  trap in panel §6.2b. The compartment-dropped converse was fitted, but always under the transit absorption.
- **Classification:** `skill_gap` (secondary). §6.2b's converse check ("fit the model with the compartment
  removed") was satisfied formally but not substantively, because both arms carried the same suspect
  absorption model. Suggested fix: when a compartment is added after a non-default absorption choice,
  re-test the compartment under the runner-up absorption form, and re-test the absorption choice
  at the final compartment count. The "two coherent stopping points" rule (14.8 < 20 at the reproducible
  basin) was the signal, and I resolved it on RSE alone.

## Parameters
- **MISSING theta_ka, theta_alag1, omega_etalka** — a consequence of the absorption miss: the
  submission's MTT and IIV-MTT have no counterpart. `skill_gap`, same root cause as above.
- **FAIL omega_etalvc (+201%)**, **WARN omega_etalcl (+46%)** — inflated IIV on V and CL. Plausibly
  V/CL variability absorbed absorption-timing and spurious-compartment misfit. Classified as a
  consequence of the structural misses (`skill_gap`).
- **WARN sigma_prop (−44%)**, **FAIL sigma_add (+286%)** — the additive term was already the weakest
  estimate (variance RSE 46%) and trades off against the proportional term. Partly
  `data_limitation` (one t = 0 record and a few low values inform the additive SD) and partly a
  consequence of the structural misspecification.
- CL (+0.1%) and V (−12.7%) PASS: disposition clearance was recovered despite the structural misses.

## Calibration note
The overall rating was medium. The residual, elimination and tmdd axes were declared low and were all
right, which is correct but hedged. The one high-rated base-structure axis (absorption) was wrong. That
is the calibration failure this run contributes.
