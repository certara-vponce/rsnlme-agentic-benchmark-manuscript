# Self-assessment: orchestrator-workers / dataset4-r2

Score: structural 5/7 (71%); parameters 3 PASS / 1 WARN / 2 FAIL, 3 MISSING; scorer 1.20.0.
Declared confidence: overall medium; n_cmt **high**, absorption medium, residual low, elimination low, tmdd low.

The two structural misses share one root. The truth structure per the score report is 1-cmt with first-order absorption and a lag (the report's MISSING `theta_alag1` row). The run fitted exactly that hypothesis as candidate **C** (1-cmt + Tlag, diagonal IIV Cl/V/Ka). C reached Tlag 0.210 h and ω²Ka 2.16, against the report's 0.2144 and 2.38. It was **removed by the usable gate**: no standard errors, because the numerical Hessian was not positive definite. Every later decision built on the absorption alternatives that did produce SEs. That made it a single-point failure, upstream of the synthesis that never re-examined it.

## n_cmt — FAIL (truth 1, submitted 2); declared **high** → confident miss
- **Evidence at decision time.** 2-cmt beat 1-cmt at every matched pair that was fitted: B vs A by 22, I vs J by 26, M vs O by 24, all on 2 df, with V2 and Q RSE 14% and 23%. But no usable 1-cmt + Tlag + block model existed to compare against. The pair that matches the truth's absorption (C vs E, Tlag at 1 vs 2 cmt) was 20.7 −2LL, with C unusable. Every clean contrast was conditional on an absorption model (first-order or transit) other than the true one. Under those absorption models a peripheral compartment can absorb the missing-lag curvature around Cmax.
- **The §6.2b signature fired** on F (ηV2 99.6% shrinkage, variance at zero). The rule's two prescribed follow-ups were run: nonlinear elimination (K) and the dropped compartment (J/O). Both were run on the transit absorption, not on the lag model. Neither the rule nor the synthesis considered a third reading: that the added compartment was absorbing *absorption-shape* misfit.
- **Classification: `skill_gap`.**
  - `aw-submission-output` §2 and CONTRACT §3.1a allowed `high` because a non-degenerate alternative lost on a clear margin. They do not ask whether that alternative shared the winner's (possibly wrong) other axes.
  - `aw-structural-candidate-panel` §6.2b lists elimination and compartment-dropping as the axes competing for curvature, but not absorption.
  - Step 4a's reviewer named "1-vs-2 cmt at the winner's absorption" (#5), which was fitted. It also named "transit vs Tlag with the block" (#1), which was not. The coordinator spent the one sanctioned extension on #5.
- **Suggested fix (maintainer triage).**
  - Rate n_cmt no higher than medium when every clean contrast shares an absorption model that itself beat a degenerate alternative.
  - Add absorption shape as a third competing axis in §6.2b: when a misfit sits at the peak or onset, re-test the compartment contrast under the best *alternative* absorption model too.

## absorption — FAIL (truth first_order with lag, submitted transit); declared medium
- **Evidence at decision time.**
  - The EDA flagged delayed onset (9/74 subjects) and proposed a lag, with transit as the fallback if Tlag proved unstable.
  - C (Tlag) beat A by 26.4 but was unusable.
  - E (2-cmt + Tlag) was usable but left ω²Ka 1.42 and individual-delay misfit.
  - Transit H beat E by 51.3 with one fewer parameter, at diagonal IIV.
  - The transit-vs-Tlag contrast was never repeated with the Cl–V block. No 1-cmt + Tlag model was ever re-attempted after C's SE failure: no block, no different IIV on Ka, no different start.
- **Classification: `skill_gap`.** The C-fitter followed the rule "converged-unusable → report, no retry", and §6 item 1 filters unusable candidates outright. That is correct for a degenerate fit, but C was not degenerate. Its estimates were sharp, plausible and reproduced from a perturbed start (Δ −0.23); it lacked only an invertible Hessian, consistent with a large ω²Ka against a nearly instantaneous post-lag absorption. The usable gate does not distinguish "no SEs, estimates stable across starts" from "no SEs, estimates wandering" (L, K, D). Only the second is evidence against the structure.
- **Suggested fix.**
  - Split `usable: no` for missing SEs into stable versus unstable across the §5a perturbed start.
  - For a stable no-SE fit with a large ΔOFV gain, allow one reparameterised re-fit within budget before filtering: drop or fix the dominant ETA, add the Cl–V block, or use a different SE method.
  - The transit candidate was a sanctioned fallback and is not itself the error. The transit-vs-lag comparison should have been made at matched IIV structure.

## Parameter recovery
- **MISSING `theta_ka`, `theta_alag1`, `omega_etalka`.** These are direct consequences of the absorption miss: a Savic transit model has no Ka and no lag (MTT 0.57 h is not mappable). Classification follows the absorption entry: `skill_gap`.
- **FAIL `omega_etalvc` (+214%) and WARN `omega_etalcl` (+34%).**
  - With a spurious peripheral compartment, the central V (90.8 L) is smaller than truth's V (112.8 L, which nonetheless still PASSes at −19.5%). Between-subject spread in apparent V is then shared between the central volume and the block.
  - The Cl–V block (r = 0.69) also carries variability that truth attributes to Ka (ω²Ka 2.38) and that the transit model must route elsewhere: ω²MTT absorbs some, the rest lands on V.
  - Classification: `skill_gap`, downstream of the two structural misses (not an independent IIV error).
- **FAIL `sigma_add_2` (+126%).** The estimate is a variance of 2.2e-4 against 1e-4, i.e. an additive SD of 0.015 against 0.010 ng/mL. That is a small absolute value with 46% RSE on the variance scale. The extra structural flexibility around the peak plausibly shifted residual weight. Classification: `well_calibrated_miss`, given the 46% RSE and the declared `low` confidence on residual (the class itself PASSed).

## Correct but hedged (no action)
- **residual (combined) — declared low, PASS.** The combined model was forced by the ID 33 TIME=0 record and never contrasted. The low rating was honest.
- **elimination / tmdd — declared low, PASS.** One dose level makes these untestable by design: `data_limitation`, correctly hedged.

## Where in the pipeline
- **Structure-proposer's list.** It contained the true structure (C). No miss here.
- **Fitter worker for C.** It correctly reported the model as converged-unusable, as instructed.
- **Coordinator synthesis (step 6) and extension choices.** The miss lives here: C was treated as a dead branch and never revisited. The no-loop-back, one-pass design meant no stage was tasked with asking "why did the best-OFV early candidate fail its gate, and can that be repaired?" The text-only step 4a review did surface the untested Tlag+block contrast (#1), but the single permitted extension was spent elsewhere (#5).
