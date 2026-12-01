# Coordinator synthesis — dataset4-r4 (orchestrator-workers, RsNLME, replicate 5)

## Pipeline as run
EDA worker → structure-proposer (5 candidates A–E) → 5 fitter workers in parallel (each with a §5a perturbed start) →
4 diagnostics workers (C not diagnosable) → coordinator extensions in three rounds (F, G; H, I, J; K, L; then K-v3, J-v3, M;
M-pert; N; M-dverk), each fitted by its own fitter worker → 3 finalist diagnostics workers with 200-replicate VPC + QPC
(J, K, M) → text-only selection review (step 4a) → final DVERK solver check of M. 30/30 estimation runs.

## Selection rationale
M-2cmt-transit8-blockclv is selected. Weighing in the §6 order: (1) GOF/CWRES — every 1-cmt fit (A, E, J, N) keeps a late
positive CWRES drift (+0.30 to +0.43 at 5–9 h) with combined error already in the model, and every 2-cmt transit fit (K, M)
removes it; J's VPC also misses the 6–9 h p05. (2) Absorption — Savic transit beats first-order by ~65 −2LL at equal
parameter count (E vs A); the lag model (C) never produced SEs, so lag was not fairly tested. (3) n_cmt — 2-cmt wins every
matched pair: A/B 22.0 (closed form, reproducible to 0.001), J/K 21.1, N/M 25.6 (usable vs usable), E/F and G/I ~36
(against unusable fits). (4) IIV — the Cl–V block improves −2LL by 25.4 on 1 df over K-v3 and by 20.9 in the 1-cmt family
(J→N); the covariance is well determined (RSE 23%, r = 0.62). M's −640.80 was reproduced under the DVERK solver
(−640.79), K's lower −638.22 start never was. (5) QPC breaks the K-vs-M call: 0.160 (pen_interval, cov_p50 1.0) vs 0.298
(pen_interval, cov_p50 0.83). M carries flags K does not — condition number 4887, Q RSE 65.5% with CI including 0, a
non-credible MeanDelayTime SE, and a non-PD Hessian at the same optimum under DVERK — accepted because the structural
axes are identical to K's and the block gain replicates; stated in structure.yaml notes. Visual/VPC flags on the winner:
CWRES ≈ −0.5 at the highest PRED (typical-subject peak over-predicted); VPC 1000-rep coverage 0.83/1.0/0.83 with misses at
0–1 h p05 and 2–4 h p95.

Elimination: H (1-cmt transit5 + parallel linear+MM) was fitted under the binding §6.2b requirement (F's covariance step
failed at its better optimum); Vmax collapsed to 0 from both starts. With one dose level, linear elimination is an
assumption.

## Step 4a selection review (text-only, verbatim summary)
The reviewer listed 13 assumptions not fitted or measured:
1. The 15–40-point between-start −2LL spread is solver noise, not separate optima (all ODE comparisons) — testable by one fit.
   **Acted on:** the last budget slot re-fitted M under DVERK, which reproduced −640.79 at the same estimates (Hessian still non-PD).
2. ODE and closed-form −2LL are on the same scale (absorption) — testable (A as ODE). Not fitted (budget).
3. Transit beats lag; lag never usable (absorption) — testable (Tlag with IIV on Tlag). Not fitted.
4. Integer n chosen in 1-cmt carried to 2-cmt; 2-cmt n=12 / estimated n never fitted (transit count) — testable. Not fitted.
5. Absorption and distribution axes judged separately though both reshape the post-peak curve (absorption × n_cmt) — partly testable.
6. 2-cmt advantage survives correct absorption; transit pairs J/K 21 and N/M 26 are below the ~30 noise band (n_cmt) — not testable by one fit.
7. Late CWRES drift = missing distribution phase; slow absorption tail, flip-flop, nonlinear elimination, IIV on n, error-model misfit not fitted (n_cmt vs alternatives) — one fit per alternative.
8. A 0–9 h window can identify a peripheral compartment (n_cmt) — design limit, not testable.
9. Linear elimination; MM only tried on 1-cmt n=5 (elimination) — partly testable.
10. Combined error adequacy; alternatives never fitted (residual) — testable.
11. Cl–V block gain real; K's no-SE start vs M gives Δ ≈ 2.6 (IIV) — testable by matched-start re-fits.
12. Remaining IIV layout adequate (IIV on V2/Q, MTT covariances never fitted) — testable per variant.
13. QPC differences exceed seed noise (selection metric) — testable by re-simulation (the panel skill's 0.02 margin is calibrated at SD ≈ 0.005).
Degenerate rejected alternatives: C (no SEs, ω²(Ka) 2.16), D (Ka → ∞), H (Vmax → 0, no SEs), F and I (no usable fit) — so
the E/F and G/I pairs and the rejection of lag and of saturable elimination are uninformative.

## Untested assumptions (carried into confidence ratings)
- Lag-time absorption (C degenerate) → `absorption` no higher than medium.
- Peripheral-compartment identifiability: shrinkage limb unevaluated (no IIV on V2/Q), Q imprecise, transit-pair ΔOFV within
  noise → `n_cmt` medium.
- Elimination linearity: single dose level, only saturable fit degenerate → `elimination` and `tmdd` low.
- Residual error class: combined imposed panel-wide, no alternative fitted → `residual` low.
- Block-vs-diagonal gain depends on which start is compared (item 11) → IIV structure stated with that caveat (not a rated axis).

## Excluded at step 6.1 (never reached a usable optimum)
EXCLUDED — C-1cmt-oral-tlag-comb; EXCLUDED — F-2cmt-transit3-comb; EXCLUDED — H-1cmt-transit5-linmm-comb;
EXCLUDED — I-2cmt-transit5-comb.
