# Coordinator synthesis — dataset4-r3 (orchestrator-workers, RsNLME)

## Selection rationale (step 6)
The selected model is **I-2cmt-fo-tlag-prop-fulliiv-r**:
- 2 compartments;
- first-order absorption with a lag time;
- diagonal IIV on CL, V, Ka and Tlag;
- proportional error;
- linear elimination.

Its fit: −2LL −665.33, 11 parameters, condition number 211, every RSE ≤ 26%, and every ETA shrinkage ≤ 26%.

**Lag.** A delayed onset is the strongest signal in the data. The EDA saw a delayed-onset minority, and T3 fired. Every lag model with full absorption IIV beats its no-lag counterpart by more than 100 −2LL units.

**Compartments.** A second compartment is supported by a nested comparison on the smooth no-lag likelihood: C vs A, ΔOFV 23.4 on 2 df, with V2 and Q RSE of 11–14%. It also holds under the lag: I-r vs B-r, ΔOFV 31.7 on 2 df.

**Third compartment rejected.** J (3-cmt with lag) has a lower −2LL of −712.47 (BIC −632.4). It was rejected under panel §6's "identifiable, not merely significant" rule:
- its condition number is 7.3e4;
- its Tlag RSE is 0.18%;
- V3 and Cl3 moved 2× between starts;
- on the smooth likelihood, the 3-cmt K gained nothing over the 2-cmt C (−516.15 vs −516.66).

Lag-model objectives proved start-dependent by tens of points. The 2-cmt model I itself reached an unreproducible −709.97. This is plausibly because pre-lag observations sit at IPRED=0 under proportional error.

**Elimination and residual.** Elimination is declared linear: the parallel-MM candidate M collapsed to Vmax = 0, and there is a single dose level. The residual is declared proportional: the combined-error additive SD collapsed in D, and N stalled at a local optimum.

**§6.2b.** The coverage requirement fired once the shrinkage limb was evaluated (L: nV2 shrinkage 99.3%). The required candidates were fitted:
- the nonlinear-elimination candidate M;
- the compartment-dropped models A and B-r.

All of them lose, and the peripheral thetas are well determined, so the finding is "drop that ETA".

## Each candidate's diagnostics signature (from the worker reports)
- **Visual (I-r):**
  - CWRES vs PRED trends negative from 0.6 to 0.85 ng/mL (over-prediction near Cmax).
  - 6 records have IPRED=0 because they precede the individual lag; ID 7 has DV 0.81 and CWRES +5.6.
- **VPC (I-r, 1000 replicates):**
  - The 0.25–1 h median is under-predicted (onset too delayed).
  - p95 sits above the CI in 3 of 6 bins between 1 and 4 h.
  - The 4–9 h elimination phase is fully covered.
  - QPC 0.366 (largest penalty pen_interval), cov_p50 0.83, cov_p95 0.40.
- **Triggers:**
  - T3 fired; the lag is supported (Tlag 0.32 h, RSE 14%).
  - T1, T2, T4, T5 and T6 did not fire.
- **Wrong-axis signature:** the limb is unevaluated on I-r itself, because it carries no peripheral IIV. It fired on sibling L, and §6.2b was satisfied as described above.

## Step 6.4a selection review (text-only reviewer, verbatim summary)
The reviewer listed what the rationale assumes without having fitted or measured it. Items 1–7 and 9 are ones a single further fit could test.

1. **The delay is a lag, not a transit or Erlang delay.** No 2-cmt transit was fitted. The only transit candidate (E) was 1-cmt and degenerate.
2. **I-r's −665.33 is the relevant optimum.** I's three starts gave −572, −709.97 and −665.33, and the I-r restart did not return to the −710 basin. J's −668/−712 split mirrors it, which suggests a mode of the lag likelihood shared across models.
3. **Pre-lag observations at IPRED=0 cause the non-smoothness.** This was asserted, never shown, for example by excluding those records or adding an additive floor.
4. **J's ~47-point advantage is scatter from the start, not structure.** By BIC, J beats I-r, and J was never restarted at its own optimum. "3-cmt buys nothing" comes from a model without a lag (K).
5. **Proportional error is adequate under the lag.** N stalled. N-full estimated a non-zero additive SD (0.025).
6. **The record exclusion does not change the selection.** The full-data sensitivity used N, not I-r.
7. **Diagonal omega.** A Ka–Tlag covariance, with both terms near 100% CV, was never estimated.
8. **The V2-eta collapse carries over to the lag model.** It was seen only in L, which has no lag.
9. **The lag margins rest on near-degenerate comparators.** The margins use B-r (cond 3.1e5) and G (no Tlag IIV).
10. **Linear elimination.** This is a design argument and cannot be tested with one dose level.

The reviewer judged these rejections uninformative because the rejected fit was degenerate, the optimizer stalled, or the result was never reproduced:
- E, M, D, L, K-p1;
- N on the primary set (optimizer stall);
- I-p1 (not reproduced);
- B, F and H at their non-retained starts.

B-r is near-degenerate. J is formally usable, but was never restarted at its own optimum.

## Untested assumptions
The fit budget is exhausted (30/30), so none of the testable items above can be fitted in this run. Ratings were capped in `structure.yaml` as follows:

| Axis | Rating | Reason |
|---|---|---|
| absorption | low | 2-cmt transit never fitted; VPC onset misfit |
| residual | low | combined error under the lag never fairly tested |
| n_cmt | medium | 3-cmt under the lag not resolved; −710 basin unresolved |
| elimination, tmdd | low | untestable by design |
| overall | medium | |

The selected model is the best-conditioned usable fit. The two calls that rest on smooth evidence are firm: a lag is present, and 2 compartments are better than 1. The absorption shape and the residual class are the weakest parts of the declaration.

## Pipeline note
The proposer's one-pass panel (A–E) had only two usable candidates (A, C). Both lacked the delay axis that the EDA flagged. The coordinator spent 20 of the 30 fits on §2.4/§6.2 extensions (F–N). The one-pass, no-loop-back design is therefore not what this run executed. The extensions were rule-triggered (§2.4, §6.2b, §2.6), not a proposer revision loop.
