# Coordinator synthesis — dataset3-r1 (orchestrator-workers, RsNLME, v7)

## Selection rationale (step 6)

All candidates were fitted on the same 2194-observation set (160 DV = 1e-4 sentinel records
excluded) with the same LTBS residual, so −2LL is comparable throughout. B and E were filtered as
unusable (no standard errors; E's V2 collapsed to 0.0018). Absorption was settled first: a Savic
transit chain (n = 3) beat first-order with lag (C vs A, ΔAIC 192, A near-degenerate with Ka RSE
274% and condition number 20998) and first-order without lag inside the saturable family (J vs G,
ΔOFV 1176 at equal k). Within transit absorption, parallel linear + Michaelis–Menten beat linear by
χ² (H ⊂ G, ΔOFV 143.8 on 2 df; C ⊂ D 143.7) and beat pure MM on AIC/BIC (G vs F, ΔAIC 43.1, with F's
Vmax–Km correlation 0.988 and Km 8.5 over-correcting the S1 dose trend). IIV on V collapsed to ~0 in
every first-panel fit and was dropped (D → G at no cost, ΔOFV 0.08). The two 2-compartment tests
(E with lag, K with transit + linear+MM) both drove the peripheral volume toward zero; K reached
−2LL ≈ 5195.3 with V2 ≈ 0.028 L, i.e. no improvement over G for two extra parameters.

The final choice was G vs I (G + IIV on Vmax). I clears χ² (ΔOFV 7.77, 1 df) and has the better AIC
(5205.42 vs 5211.19), while BIC is indifferent (5256.66 vs 5256.74). The two stopping conventions
(χ² vs ΔOFV > 10 per parameter) disagree, so the panel skill's identifiability rule and §6 item 3
were applied: the added ωVmax has 71.5% shrinkage, its EBEs correlate 0.87 with nCl, and adding it
raises max THETA RSE from 4.3% to 9.9% and max η-shrinkage from 50% to 71.5%. I's lower condition
number (210 vs 394) is not robust: the confirmation G2 reaches G's optimum (ΔOFV 0.09) at a
condition number of 37. On the 1000-replicate VPC (common seed 1234) QPC is 0.296 for G vs 0.374
for I, a gap of 0.078 above the 0.02 margin, with I missing the median CI in one of six bins
(pen_cov_med 0.167) where G misses none. G is selected. Its largest weighted penalties are
pen_interval (0.770) and pen_drift (0.543); cov_p50 is 1.0 on the QPC bins.

Visual / VPC flags carried by the winner (shared by every candidate): the time-invariant clearance
cannot reproduce clearance induction — Day-1 troughs under-predicted ~8–14×, S5 steady-state troughs
over-predicted ~1.8–2.2×, Day 7–8 trough CWRES ≈ −1.75 — and a single residual SD overstates peak
variability. The MM term (Km ≈ 0.39 mg/L) acts mostly at trough concentrations, so part of what it
captures may be induction rather than saturation.

## Step-4a selection review (text-only, one dispatch)

The reviewer listed what the rationale assumed without fitting:
1. n_transit fixed at 3, and transit vs first-order only tested under linear/pure MM — **tested** by
   J (first-order + linear+MM): transit decisively better. n_transit itself remains untested.
2. 2-cmt only tested with lag/linear (E, degenerate) — **tested** by K (2-cmt + transit + linMM):
   degenerate again (V2 → 0.028 L).
3. MM as a surrogate for induction — **untestable** on this engine (no time-varying clearance).
4. Dose-dependent bioavailability as the source of the dose trend — **untestable** (not separable
   from saturable elimination with these data in the spec grammar).
5. The floor exclusion behaves like M1 — **partly tested** by S (full data): same structure, MM
   precision collapses.
6. Single log-additive residual — **untested**.
7. ωV = 0 / IIV on Vmax — **tested** by I.
8. LRT for variance components sits on a boundary — noted; thresholds are conservative.
9. Studies pooled without study-level effects — out of scope (no covariates).
10. One perturbation per finalist — G (low-Km start) and G2 (high-Km start) reached the same basin.

Degenerate rejections named by the reviewer: B and E (uninformative); A near-degenerate.

## Untested assumptions (feed the confidence ratings)

- Clearance induction / time-varying CL (untestable) → elimination capped at medium.
- Dose-dependent F (untestable) → elimination capped at medium.
- Residual error class: only log-additive fitted → residual rated low.
- n_transit fixed at 3 → absorption capped at medium.
- 2-cmt alternatives both degenerate → n_cmt capped at medium.

## Fit budget

16 of 30 estimation runs (A, B, C, D, E, H, F, G, J, I, K, S + confirmations H2, F2, G2, I2).
K was still in its standard-error step when outputs were written; it is counted as an estimation
run. Cap not binding.
