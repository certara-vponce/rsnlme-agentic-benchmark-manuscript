# Coordinator synthesis — dataset1-r1 (orchestrator-workers, RsNLME)

## Step 6 selection rationale

The winner is **A-1cmt-iv-prop**: 1 compartment, IV bolus, linear elimination, natural-scale proportional error and diagonal IIV on CL and V.

- **Fit quality.** −2LL is 1232.365 (k = 5, AIC 1242.37, BIC 1264.29). The condition number is 13.1. θ RSEs are at most 5.0% and ω² RSEs at most 20.7%. η-shrinkage is 2.1% and 3.6%, and 0% of CWRES lie beyond ±4. The optimum was confirmed from a perturbed start (OMEGA ×4, θ ×2), which reached 1232.365 again.
- **Natural-scale ranking.** A has the lowest BIC.
- **Saturable elimination (D).** D adds parallel MM elimination. It clears χ²(2) only nominally: ΔOFV 6.45 against 5.99, with a boundary null.
  - That is 3.2 points per added parameter.
  - Vmax and Km are ill-determined: RSE 79% and 106% on the first start, about 50% on the perturbed start, correlation 0.80–0.93, and both CIs cross 0.
  - Km is about 0.37 mg/L, below most observations, so the MM path acts as a small near-zero-order loss carrying 3–13% of clearance.
  - The skill's rule for when the two stopping conventions disagree is that added complexity must be identifiable. Under that rule the simpler A is preferred. EDA trigger T3 says the same (ΔOFV < 6.6, RSE(Km) > 100%).
  - The gain did not hold up when the error model changed. H (linear + MM with log-additive error) against C improves by only 5.52 for 2 df (p ≈ 0.06).
  - QPC on the two finalists' 200-replicate VPCs is A 0.170 and D 0.152, a gap of 0.018. That is within the 0.02 tie margin, so the tie-break falls through to BIC, which favours A.
- **Two compartments.** The 2-cmt model collapsed to 1-cmt from two different starts: B (V2 10, Q 1.5) and G (V2 15, Q 8). V2 went to about 0.004 L, the covariance step was refused and ΔOFV was about 0.001 (EDA T1 fired).
- **Error model.**
  - Log-additive error (C, the same proportional class in the log domain) is 32.3 points worse after the Jacobian correction, 2·Σlog DV = 1110.52.
  - Combined error drove the additive SD to about 0 from two starts (E, I). Both fits ended slightly above A's −2LL with no standard errors.
- **IIV block.** A Cl–V block (F) gains 2.95 for 1 df, under the 3.84 threshold. Its optimum was confirmed from a perturbed start (J), with correlation −0.285.

Each candidate's `Visual flags:` line is in EXPLORE.md.
- A shows no structural CWRES trend. It has a mild log-concave day-1 IWRES pattern (+0.3 to +0.47 at 2–24 h) and a selection-biased negative median CWRES below 0.5 mg/L.
- C and D show the same pattern, so it does not separate the candidates.
- The `VPC flags:` lines for A and D share one median edge miss at 8–12 h on the uncorrected render. Neither model explains it.

## Step 4a selection review (text-only reviewer, verbatim summary)

The reviewer listed eight things the draft rationale assumes without having fitted or measured them:
1. No distribution phase, resting on one degenerate 2-cmt start.
2. Linear elimination, even though D is nominally significant and has the lowest AIC. The reviewer reframed the identifiability problem: Km sits below the data, which is a different problem from having a single dose level.
3. That the error model is independent of the elimination finding.
4. That proportional error is adequate, resting on the degenerate E and on the Jacobian arithmetic.
5. That a diagonal IIV structure is enough.
6. That the single-start fits (B, E, F) reached their optima.
7. That the shared 8–12 h median miss can be ignored.
8. That the selection conventions are settled: the 0.02 QPC margin, BIC with n = observations, the ΔOFV > 10 per parameter rule, and T3's 6.6 against 5.99.

It judged **B and E degenerate**, so their rejections are uninformative. E's −2LL sat above its own nested sub-model's.

### Action taken (13/30 of the fit budget used after these)
| Assumption | Test | Outcome |
|---|---|---|
| 1 no distribution phase | G-2cmt-iv-prop-fastQ (new start: V2 15, Q 8) | Collapsed again (V2 0.0039 L, no SE, ΔOFV ≈ 0): two starts, same degenerate point |
| 3 error × elimination | H-1cmt-iv-linmm-logadd vs C | ΔOFV −5.52 / 2 df (p ≈ 0.06); Vmax/Km RSE 70/86%, corr 0.90 |
| 4 combined error | I-1cmt-iv-comb-add01 (additive start 0.1) | Additive SD → 0.0018; unusable again. Jacobian arithmetic rechecked: 154.188 + 2 × 555.2603 = 1264.709 |
| 6 single-start F | J-1cmt-iv-prop-blkClV-pert | Reconverged to 1229.419 (Δ < 0.001) |

Re-running step 6 once with these fits confirmed A.

## Untested assumptions
- **Zero-order + linear, or fixed-Km, elimination** (item 2, elimination axis). The RsNLME spec cannot express it: there is no zero-order-plus-linear elimination and no theta-fixing field. The linear declaration on this single-dose-level design is an **assumption**, and the saturable alternative is "suggested by a small likelihood gain but not established".
- **The shared 8–12 h median miss** (item 7). No fitted structure removes it.
- **IIV on Vmax/Km or on peripheral parameters** (item 5). Not tested, because the parent structures were unsupported.
- **Convention dependence** (item 8). AIC ranks D first by 2.45. BIC with n = 40 subjects still ranks A first, but by less than 1 point. QPC Monte Carlo noise was not measured for this run.
- **Degenerate alternatives.** Every 2-cmt fit and every combined-error fit was degenerate. The n_cmt and residual-class axes are therefore capped at `medium`.

Consequences for `structure.yaml` confidence: elimination `medium`, n_cmt `medium`, residual `medium`, overall `medium`.
