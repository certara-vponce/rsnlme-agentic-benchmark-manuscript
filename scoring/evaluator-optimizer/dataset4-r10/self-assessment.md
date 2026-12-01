# Self-assessment: evaluator-optimizer / dataset4-r10

Scored by scorer 1.20.0. Structural match 5/7. Parameters: 2 PASS, 2 WARN, 2 FAIL, 3 MISSING. Written after scoring; `output/` was not touched.

**Headline.** Iteration 1 fitted the structure the score report names as truth: 1-cmt, first-order absorption with a lag, combined error. Its estimates were near the values the report quotes:

| Parameter | Iteration 1 | Truth (score report) |
|---|---|---|
| Ka | 4.77 | 7.45 |
| tlag | 0.210 | 0.214 |
| ω²Ka | 2.16 | 2.38 |
| CL | 26.5 | 25.4 |
| V | 104.6 | 112.8 |

The loop rejected that fit for two reasons. RsNLME could not compute standard errors for it: the Hessian was not positive definite with the lag at 0.21 h. The Evaluator also read ω²Ka = 2.16 as "variance standing in for missing structure". Both structural misses follow from that one decision.

## absorption — FAIL (truth first_order, submitted transit)
- **Declared confidence:** medium.
- **Evidence at decision time:**
  - The EDA named both delay mechanisms as live: tlag or a transit chain.
  - Iteration 1 (first-order + tlag) reproduced its optimum from a perturbed start, but had no standard errors.
  - The transit models were usable, but their n profile was noisy, and the comparison was against a fit that was degenerate only in its SEs.
  - First-order + tlag was never re-tested in a form with usable SEs. Options that were not tried: tlag with a different SE method, a profile over fixed tlag, or tlag IIV.
- **Classification: skill_gap.** Two parts:
  1. The usable gate (`aw-rsnlme-execution` §4b) treats missing SEs as disqualifying the whole structure. For a lag-time model the Hessian failure is a known artifact: the likelihood is not differentiable in tlag near sample times. The Evaluator then demanded a different mechanism instead of a way to estimate precision.
  2. The Evaluator's heuristic that "large ω²Ka = misspecification" contradicts `aw-eda-pmx` §1c-ii: a large OMEGA(KA) alone does not indicate a defect, and absorption CVs of 100–300% occur. The `nm-eo-evaluate` criteria never pass that caveat to the Evaluator.
- **Suggested fix (maintainer triage):**
  - In `nm-eo-evaluate` / `aw-rsnlme-execution` §4b: when a lag-time fit is SE-unusable at a reproducible optimum, the required probe is to get precision for the same structure first (Hessian method, fixed-tlag profile, or a smooth lag), before any change of mechanism.
  - Add §1c-ii's ω²Ka caveat to the Evaluator's criteria.

## n_cmt — FAIL (truth 1, submitted 2)
- **Declared confidence:** medium.
- **Evidence at decision time:**
  - The EDA called 1-cmt the leading structure. Curvature was significant in only 4 of 69 subjects, and the 9 h window was short.
  - 2-cmt was adopted because the late (6–9 h) CWRES drift on the 1-cmt transit fit (+0.26 to +0.43) disappeared, together with ΔOFV −27 best-vs-best.
  - The same drift (+0.45) was already present on iteration 1. That fit had the scored-correct structure, so the drift was not a disposition signature.
  - The extra compartment most likely absorbs the misfit introduced by transit absorption, or the residual and absorption variance allocation.
  - The added compartment never carried identifiable IIV (ω²V2 shrinkage about 100%).
  - The hard ACCEPT precondition was met by fitting MM, which tests elimination, not whether the compartment is real.
- **Classification: skill_gap**, downstream of the absorption miss.
- **Suggested fix:**
  - The Evaluator's adoption rule for an added compartment should require that the terminal-CWRES signature is absent on the simpler model with the *other* plausible absorption structure, not only on the current one. Here that would have meant comparing 2-cmt + transit against 1-cmt + first-order + tlag.
  - The §6.2b-style precondition should not be satisfiable by an elimination probe alone when the added compartment's own IIV is unidentifiable.

## omega_etalvc — FAIL (+216.7%), omega_etalcl — WARN (+36.4%)
- **Declared confidence:** not rated per parameter. Overall medium.
- **Evidence:**
  - On the 2-cmt transit model, ω²V was 0.123, against 0.063–0.090 on the 1-cmt fits.
  - Iteration 1's ω²V (0.063) and ω²CL (0.094) were closer to the values the score report quotes.
- **Classification: skill_gap**, as a consequence of the structural misses above. IIV moved onto V when absorption and disposition were respecified.

## sigma_prop_1 — WARN (−28.6%), sigma_add_2 — FAIL (+216.9%)
- **Evidence:**
  - The additive SD on the adopted model was 0.0175 ng/mL, with variance-scale RSE 46%. The proportional SD absorbed part of the residual.
  - The additive term is informed mainly by a handful of early near-zero samples and one TIME = 0 record. Its truth is very small (the report's variance target is 1e-4).
  - The 2-cmt + transit structure redistributes residual variance.
- **Classification: data_limitation** for the additive component (poorly identified, RSE 46%), compounded by the structural miss for the proportional component.

## theta_ka, theta_alag1, omega_etalka — MISSING
- No counterpart, because transit absorption has no Ka or lag. These follow directly from the absorption miss above (**skill_gap**). They are not independent findings.

## PASS axes (no action)
- elimination, linear: medium confidence, correct. MM was fitted, collapsed to linear and was rejected.
- tmdd, multi_analyte, cellular_kinetics, residual class (combined): all correct. tmdd, cellular_kinetics and residual were declared low (correct but hedged).
- CL −0.2%, V −15.1%: PASS.

## Loop attribution
The Evaluator *demanded* the wrong probe at iteration 1. This was not a budget exit: the loop accepted at iteration 3 with 7 fits unused. The miss survived because the critique treated an SE failure plus a large absorption IIV as evidence of the wrong mechanism. Once transit absorption was in place, the later iterations compounded it by adding a compartment.
