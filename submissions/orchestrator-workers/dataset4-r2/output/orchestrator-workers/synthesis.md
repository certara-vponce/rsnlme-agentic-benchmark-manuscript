# Coordinator synthesis — dataset4, orchestrator-workers, RsNLME v7r replicate 3

## Pipeline as executed
- EDA worker → 1-cmt leading, 2-cmt weakly cued, delayed onset in 9/74 subjects, combined error required (ID 33 TIME=0 record), elimination untestable (one dose level).
- Structure-proposer (text-only) → A (1-cmt base), B (+1 cmt), C (+Tlag), D (−ηKa).
- Fitters A–D in parallel, each with a §5a perturbed-start re-fit. B and C both beat A by more than 20; C was unusable (no SEs).
- Extensions (§2.4 triggers, autonomous): E (2-cmt+Tlag; the proposer's named combination), F (ηV2, to evaluate the §6.2b shrinkage limb), G (Cl–V block; §1b richness), H (transit n=3; the proposer's fallback when Tlag fails). F fired the §6.2b signature, so J (compartment dropped) and K (parallel linear+MM) were required. I (transit3+block) combined the two winning axes, and L (transit5+block) tested stage sensitivity. L was unusable, so M (transit4+block) and N (transit5 diagonal) followed.
- Diagnostics workers for A, B, D, E, F, G, H; diagnostics + 200-replicate VPC/QPC for finalists I and M.
- Step 4a selection review → O (1-cmt transit4+block) fitted to test the compartment contrast at the winner's absorption structure.
- Fit budget 29/30.

## Selection rationale (step 6)
M-2cmt-transit4-comb-blockClV is selected.

**Absorption.** First-order absorption (A, B, G) left a consistent signature across every diagnostics worker. The delayed-onset subjects were over-predicted before onset (early CWRES −0.56 to −1.34), CWRES spread was wide over 0–2.5 h, and individual peaks were under-predicted. A population Tlag (E) recovered 25 −2LL over B but left individual delays unexplained (early IWRES −1.82) and pushed ω²Ka to 1.42. A Savic transit chain (H) beat Tlag by 51 with one fewer parameter and brought the delayed-onset residuals to −0.46 to −0.51.

**IIV.** The Cl–V block added 29–35 on 1 df wherever it was tested (G vs B, I vs H). H's EBE correlation of 0.56 had predicted it.

**Compartments.** 2-cmt beat 1-cmt at every matched structure: +22 (B vs A), +26 (I vs J, perturbed optimum) and +24.0 (M vs O, both non-degenerate, about 12 per added parameter). V2 and Q RSE are 14% and 23%, and the covariance step completed. The §6.2b wrong-axis signature fired on F (ηV2 shrinkage 99.6%, variance at the zero boundary). Both required follow-ups lost. In the nonlinear K, the MM term collapsed (Km at or above Cmax, under 1% of clearance, condition number 5007) with no gain over J. The compartment-dropped J and O lose by 24–32. This reads as "drop that ETA", not "wrong axis".

**Stage count.** n=3 (I) gives −617.40 and n=4 (M) −623.13 at equal parameter count. Both n=5 fits (L −632.32, N −605.40) are unusable on every start (non-PD Hessian) and are filtered by step 1.

**Finalists.** I and M are non-nested. M leads by 5.73 on −2LL, AIC and BIC. Their 200-replicate QPCs are 0.177 (M) and 0.185 (I). That gap of 0.008 is ≤ 0.02, so QPC is a tie and BIC decides → M. Both carry the same unresolved flags: VPC p95 miss at 2.1–4.3 h, top-PRED-quintile CWRES about −0.33, and one |CWRES| > 4 (ID 46). The flags therefore do not separate them. On M, cov_p50 is 1.00 (above the 0.80 guide) and CWRES beyond ±4 is 0.2% (far below 15%).

**Rules applied.** Usable filter → nested χ² (compartments, block) → diagnostic and identifiability comparison → QPC tie-break (≤ 0.02, indistinguishable) → BIC.

## Step 4a selection review (text-only reviewer, verbatim summary)
Assumptions it named, and what the coordinator did with each:

| # | Assumption | Axis | Action |
|---|---|---|---|
| 1 | Transit beats Tlag once the Cl–V block is added | absorption | Untested: budget allowed one extension and #5 was chosen. Absorption confidence capped at medium. |
| 2 | Transit resolved the delayed-onset over-prediction | absorption | Measured on existing fits: early CWRES of the delayed-onset IDs is −0.46 (M) and −0.51 (H), against −0.73 (A) and −1.34 (D). Improved, not eliminated. |
| 3 | n_transit = 4 is right; n ≥ 5 is unresolved because it was numerically filtered | absorption (n_transit) | Untested (budget 29/30). Recorded. Absorption confidence capped at medium. |
| 4 | IIV on MTT adequate; "no ηKa" never fairly tested (D degenerate) | IIV | ω²MTT 0.458, shrinkage 15.8% on M. Dropping ηMTT not fitted. |
| 5 | 2-cmt beats 1-cmt at n=4 | n_cmt | **Fitted (O)**: M beats O by 24.0 on 2 df. |
| 6 | V2/Q precision depends on the start | n_cmt | M perturbed start: Cl2 RSE 17.5%, condition number 273. Stable on M. (Start-dependence was on I: Cl2 RSE 18% → 43%.) |
| 7 | Some 1-vs-2-cmt comparators were degenerate (C; J main) | n_cmt | ΔOFVs are quoted against the usable perturbed J (−591.51) and against non-degenerate O and A. |
| 8 | Linear elimination | elimination | Untestable with power (one dose level). K is degenerate coverage. Confidence low. |
| 9 | ηMTT uncorrelated with ηCl/ηV (no 3×3 block) | IIV | Untested. |
| 10 | No peripheral IIV on a transit model | IIV | Untested (ηV2 collapsed on the first-order model F). |
| 11 | Combined error; never contrasted with proportional-only or log-domain | residual | Untested. Residual confidence low. |
| 12 | T6 dose-unit check on M | — | CL/F 26.0 L/h, V+V2 113 L. Passes. |

Degenerate rejected alternatives the reviewer named: C, D, F, K, L, N, and J's main start. K's degeneracy means its rejection does not test nonlinearity. L's and N's mean the stage count is bounded numerically, not statistically.

## Untested assumptions
- The transit-vs-Tlag ranking assumes it carries over to the Cl–V block structure (2-cmt + Tlag + block was never fitted).
- The transit stage count is not bracketed: −2LL keeps decreasing to n=5, whose fits are all unusable. An estimated (continuous) stage count, n=6, and transit+lag were never fitted.
- Linear elimination is an assumption; the design cannot test it.
- Combined residual error was never contrasted with alternatives.
- A full 3×3 OMEGA block and peripheral IIV on a transit model were not fitted.

## Architecture caveat (one-pass)
The structure-proposer's batch tested only compartments, Tlag and ηKa. Transit absorption, the Cl–V block, the nonlinear-elimination coverage and the stage count all entered through coordinator extensions under the autonomy contract's §2.4 triggers and the binding §6.2b requirement, not through the proposer. Without those extensions the run would have finalised a first-order or Tlag model.
