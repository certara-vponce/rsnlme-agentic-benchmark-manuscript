# Self-assessment: single-react / dataset4-r7

Structural 4/7; parameters 2 PASS / 2 WARN / 1 FAIL, 3 MISSING. Submission is final; nothing in `output/` was revised after scoring.

## n_cmt — FAIL (declared 2, truth 1)
- Declared confidence: **medium**.
- Evidence at decision time: 2-cmt beat the matching 1-cmt by 33–36 -2LL (2 df) at every transit length (3/10/15), and the terminal CWRES rose to +0.46 at 8–9 h on 1-cmt. Against it: peripheral IIV collapsed (ω² 0.0008, 97.8% shrinkage), Q RSE 33–69%, and the surface was multimodal.
- Classification: **skill_gap** (candidate panel §6.2b / §1d). The peripheral compartment was absorbing misfit from a misspecified absorption model and from the missing additive error component. The terminal-phase positive CWRES trend is the ambiguous signature §1d names (extra compartment vs missing additive error). Combined error was tested only on the 1-cmt transit-3 base (F), where the additive term collapsed. It was never re-tested on 1-cmt with first-order+lag absorption, the structure family where it matters. §6.2b's "drop the compartment" counterpart was fitted, but only within the transit family.
- Suggested fix (for maintainer triage): when the §6.2b signature fires, the compartment-dropped comparator should also be fitted with the alternative absorption and error forms that were rejected earlier, not just with the current winner's absorption.

## absorption — FAIL (declared transit, n = 15; truth first-order + lag)
- Declared confidence: **medium**.
- Evidence at decision time: in the EDA, a subset of subjects showed a flat-then-rise onset, and the EDA named both lag and transit. Every lag-time fit (1-cmt and 2-cmt FO+tlag, with and without Tlag IIV) returned `usable: no` (no standard errors), so it was never rankable. The 1-cmt FO+tlag fit's −2LL (−520.3, proportional only) also sat below transit-3 (−558.5). The transit chain kept improving with more stages (3 → 15), which mimics a lag followed by fast absorption.
- Classification: **skill_gap** (RsNLME execution / candidate panel). A transit chain whose −2LL keeps falling as the stage count grows is the signature of a pure delay. The workflow had no rule to read it that way, and the only lag alternative was blocked by the engine's no-SE result rather than being judged on its likelihood. The lag fits were also tested only with proportional error. Under the truth's combined error, the pre-lag zero predictions (which include the TIME-0 record I excluded) would carry an additive term.
- Suggested fix: (1) in aw-structural-candidate-panel, treat a monotone −2LL gain with n_transit, or MTT ≫ 1/Ktr, as a cue to fit a lag + first-order candidate *with combined error*; (2) in aw-rsnlme-execution, document that tlag fits commonly return no sandwich SEs and say how to rank them (e.g. by −2LL with an alternative SE method), instead of leaving them unrankable.

## residual.model — FAIL (declared proportional, truth combined)
- Declared confidence: **medium**.
- Evidence at decision time: combined error was fitted once (F, 1-cmt transit-3), and its additive SD collapsed to 0.0012 with no SEs. The EDA's ID 33 TIME 0 record (DV 0.0322 at a predicted 0) was treated as a record defect and excluded under §2.6. Under a combined-error truth with an absorption lag, a non-zero reading where the model predicts zero is ordinary additive noise, not an impossible value.
- Classification: **skill_gap** (aw-eda-pmx §1c / aw-autonomous-execution §2.6). The exclusion rule "no concentration can exist at the dose instant" assumed a noise-free assay. A non-zero observation where every model predicts zero is evidence *for* an additive error floor, and the EDA framed it only as a hazard and a defect. Removing it also removed the clearest single data point supporting the additive component.
- Suggested fix: §1c should say that a non-zero DV at a zero-prediction time is consistent with additive assay error. It qualifies as a localised *defect* only if its magnitude exceeds a plausible assay-noise level, and a combined-error candidate on the full data is owed before any exclusion.

## Parameters
- `omega_etalvc` FAIL (+178%) and `omega_etalcl` WARN (+43%): IIV on V and CL is inflated. Classification: consequence of the structural misses above (**skill_gap**, same root). The extra compartment and transit chain redistributed variability that truth assigns to KA and the lag.
- `sigma_prop_1` WARN (−26%): the proportional SD was estimated without an additive term, so it differs from the truth's combined split. It is the same root cause as residual.model.
- `theta_ka`, `theta_alag1`, `omega_etalka` MISSING: the submission has no KA or lag (transit parameterisation). They follow from the absorption miss.
- `theta_cl` PASS (−0.2%) and `theta_vc` PASS (−10.2%): apparent clearance and central volume were recovered despite the structural misses.

## Calibration
All three failed axes were declared `medium`, and none of the `high` ratings (multi_analyte, cellular_kinetics) was wrong. Overall `medium` against a 4/7 structural result is reasonably calibrated. In hindsight, absorption should have been `low`: its only competing alternative, the lag model, was never rankable.
