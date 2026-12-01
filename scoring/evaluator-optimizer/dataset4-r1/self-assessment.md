# Self-assessment: evaluator-optimizer / dataset4-r1

Score: structural 5/7 (71%); parameters 4 PASS / 0 WARN / 1 FAIL, 3 MISSING; scorer v1.20.0.
Submission final as of validation; nothing in `output/` was changed after scoring.

## 1. `absorption` — FAIL (declared `transit`, n_transit 6)
- **Declared confidence going in:** `high`.
- **Evidence at decision time:** among *usable* fits, the Savic transit chain beat the first-order + lag
  closed-form control by 70 -2LL points (iter3f -574.61 vs iter2c -504.35) with fewer parameters, and
  even the unusable iteration-1 first-order + lag fit (-520.30) was 38 points worse than transit n=3 at
  equal parameter count. But the two first-order + lag fits were not a fair test of that hypothesis:
  iteration 1 (lag + IIV on KA) was **degenerate** (non-positive-definite Hessian, no SEs), and the
  control (iter2c) changed the IIV structure at the same time (KA IIV removed, IIV moved to Tlag) and
  so was not the strongest form of the hypothesis. The iteration-1 critique read the very large,
  skewed KA ETA as "a missing onset mechanism", and the loop's adoption rule treated "no SEs" as
  disqualifying, so the first-order + lag + KA-IIV structure was never refitted (no perturbed start, no
  alternative SE method). Notably, the iteration-1 estimates (tvTlag 0.214 h, KA IIV ω² 2.19) sit very
  close to what the score report now shows for the lag and KA-IIV truth values.
- **Classification:** `skill_gap`.
  1. Calibration: `aw-submission-output` §2 says an axis may not be rated `high` when the losing
     alternative's own fit was degenerate. I rated `high` by citing the usable control, but the control
     was a weakened form of the hypothesis and the faithful form (iter1) was degenerate. This should
     have been `medium` at most.
  2. Loop: a no-SE (non-PD Hessian) fit with plausible estimates was read as structural evidence
     against its mechanism without a perturbed restart. `aw-rsnlme-execution` §4b and
     `aw-structural-candidate-panel` §4 ("do not retry with different initials") together steer the
     loop that way.
- **Suggested fix (for a maintainer session):** in `aw-structural-candidate-panel` §4 /
  `nm-eo-evaluate.md`, require one perturbed-start refit before a converged-but-no-SE candidate with
  in-range estimates is rejected as a mechanism. In `aw-submission-output` §2, state that a "fitted and
  rejected" alternative must have been fitted in its own strongest form, not as a control that varies a
  second axis.

## 2. `residual.model` — FAIL (declared `proportional`)
- **Declared confidence going in:** `medium`.
- **Evidence at decision time:** combined error was fitted on the transit structure, and its additive
  SD collapsed to 0.001 ng/mL with no SEs. On the first-order + lag control, the additive SD was
  estimated cleanly (0.0244 ng/mL, RSE 16.6%). The error-model test was therefore run only on the
  structure that turned out wrong, and on the structure closer to the generating one it pointed the
  other way.
- **Classification:** `well_calibrated_miss` on the confidence (rated `medium`, and the deciding
  combined fit was degenerate). It is driven by the absorption miss: the transit chain's sharper input
  appears to have absorbed what an additive component would carry at low concentrations.
- **Suggested fix:** none beyond item 1. Note that §1d's rule (fit combined alongside any terminal-trend
  remedy) was followed, but only on one structure.

## 3. `omega_etalvc` — FAIL (bias +108%)
- **Declared confidence going in:** not rated per parameter; IIV structure diagonal CL/V/MTT.
- **Evidence at decision time:** V/F IIV 0.081 (RSE 21%, shrinkage 13%) looked well determined.
- **Classification:** `skill_gap`, with the same root cause as item 1. With the absorption IIV carried by
  MTT instead of KA, between-subject variability in early concentrations was partly loaded onto V. The
  iteration-1 fit (lag + KA IIV) had V IIV 0.063, closer to the generating value.
- **Suggested fix:** as in item 1.

## 4. `theta_ka`, `theta_alag1`, `omega_etalka` — MISSING
- **Classification:** consequence of item 1. A Savic transit chain has no KA, no lag time and no KA IIV,
  so these have no counterpart. Correspondingly, MTT and IIV-MTT are unmapped (not scored).

## PASS axes
`n_cmt` (declared `low`, correct: the Evaluator's pre-committed "no SEs, not adoptable" rule kept the
better-fitting but unidentifiable 2-cmt model out), `elimination` (`low`, correct; untestable by
design), `tmdd`, `multi_analyte`, `cellular_kinetics`. Also PASS: CL (+4.3%), V (-3.5%), IIV-CL
(+24.8%), proportional SIGMA (-2.8%).

## Did the critique loop help or hurt?
Both. It correctly held back a confident 2-cmt claim: in iteration 3 the data favoured 2-cmt by 35.6
-2LL points, and the pre-committed usability rule kept the right `n_cmt`. But it steered away from the
generating absorption structure in iteration 1. The demanded probe (transit) was fit-tested and won on
likelihood, so this miss survived because the Evaluator **never demanded a repair of the
first-order + lag + KA-IIV fit**, not because the budget ran out. Only 13 of 30 estimation runs were
used.
