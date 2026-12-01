# Coordinator synthesis — dataset4 (orchestrator-workers, RsNLME, r6)

## Selection rationale (step 6)
Selected **P-2cmt-transit5-comb**: 2 compartments, linear elimination, Savic transit absorption
(n = 5, Ktr = 6/MTT), combined additive + proportional error on the natural scale, diagonal IIV on
CL, V and MTT; -2LL -606.878, RetCode 2, usable, all θ RSE < 6 %, condition 432.

- **Absorption.** The proposer's panel (A–D) was first-order based. Every first-order/Tlag fit
  carried an extreme ω²Ka (1.0–2.2) absorbing onset-time variability, and the diagnostics workers
  for A, C and D all named absorption as the axis to work on (T4 fired on A and D, T7 on C). Savic
  transit absorption then beat first-order at matched compartment count on non-degenerate fits
  (1-cmt: E -554.35 vs A -489.59; 2-cmt: P -606.88 vs S, first-order + Tlag, -536.72 with one more
  parameter).
- **Compartments.** 2-cmt beat 1-cmt at every matched absorption; the pairs resting on confirmed
  optima are B vs A (-22.0) and F vs E (-35.1, 2 df). 1-cmt transit fits show a CWRES-vs-PRED loess
  excursion of 0.98–1.23 against 0.49–0.56 for the 2-cmt transit fits. 3-cmt (H, n = 3) did not
  improve on F. In P, Q and V2 are precise (RSE 2.9 % / 4.6 %) and far from bounds.
- **§6.2b coverage.** IIV added on V2 (I) collapsed (ω² 6e-5, 99.4 % shrinkage), firing the
  shrinkage limb. A nonlinear-elimination candidate (O: 1-cmt transit6 + parallel MM) was fitted:
  Vmax ran to its 0 bound (degenerate). The compartment-dropped models (E, L, N) were fitted and
  lost. Linear elimination is declared as an assumption on a single-dose-level design.
- **Stage count.** The 2-cmt transit -2LL improved with n (n1 -554, n3 -589, n5 -607, n6 -616,
  n9 up to -635), but n ≥ 6 sits on a multimodal surface: K (n6) and the best M (n9) optima have no
  standard errors (Hessian not positive definite), the three n9 starts gave three optima, and the
  single n12/n15 starts fell into a worse basin. n = 5 is the best fit that passes the usability
  gate.
- **IIV.** The CL–V block (T, §6.2c) improved -2LL by 25.4 over P for one parameter (corr 0.65) but
  returned RetCode 3 with condition 1280, and the fit budget was exhausted before it could be
  confirmed; the output adapter refuses an unconfirmed RetCode-3 fit except as a documented failure.
  P is submitted with diagonal IIV.
- **Visual flags carried by the winner:** CWRES-vs-PRED trends to -0.5 at PRED 0.75–0.87 ng/mL and
  DV-vs-PRED bends below identity above 0.55 ng/mL (peak region); VPC p95 under-covered in the
  2–4 h bin. QPC 0.21 (largest penalty pen_interval), cov_p50 1.00, cov_p05 / cov_p95 0.83. Only one
  finalist was VPC'd (the other strong fits were unusable), so QPC was not a tie-break.

## Step-4a selection review (text-only, one dispatch) — summary
The reviewer listed what the rationale assumes without a fit behind it, and the degenerate
rejections. Verbatim points condensed below; a further fit could have tested most of them, but the
30-run budget was already spent, so all are recorded here rather than fitted.

## Untested assumptions
1. The 2-cmt gain is real distribution, not residual absorption-shape flexibility (t½α 0.75 h vs
   MTT 0.54 h; EDA median profile log-linear 2–8 h). Axis: n_cmt. → n_cmt rated medium.
2. The 1-cmt transit series reached its optimum (fitted only to n = 9, still improving). Axis: n_cmt.
3. n = 5 is a sensible stage count — chosen on usability, not likelihood. Axis: absorption
   (n_transit). The absorption *class* is rated high; n_transit is uncertain.
4. P's reported optimum describes P — its perturbed start found -613.80 (ill-conditioned); the
   submitted optimum is local. Axis: all parameters.
5. Two of the four matched 2-vs-1-cmt comparisons (K vs L, M vs N) rest on unusable/unconfirmed
   optima. Axis: n_cmt.
6. The 3-cmt rejection (n = 3) carries over to n = 5. Axis: n_cmt.
7. Elimination is linear — the only MM fit was 1-cmt and degenerate; MM on 2-cmt never fitted.
   Axis: elimination / tmdd. → rated low.
8. The §6.2b requirement was met by a degenerate MM fit; the alternative axis was exercised but not
   informatively tested. Axis: elimination.
9. Diagonal IIV does not distort the structural ranking (T unconfirmed; ranking never repeated under
   the block). Axis: iiv.
10. Combined error is adequate — no other error class was fitted; peak-region misfit and an
    ill-determined additive SD at P-p1. Axis: residual. → rated low.
11. The ID-33 TIME-0 record does not distort the additive term (no exclusion sensitivity fit).
12. Transit absorption needs no additional lag (Tlag tried only with first-order).
13. Terminal phase determined to ~2.6 × t½β only; CL/F 25.4 vs NCA proxy 33.7 (AUClast-based,
    over-states CL/F).

Degenerate / non-informative rejections (per the review): C (Ka runaway), G (Tlag at 0), O (Vmax at
0), D (Hessian not PD), I (ω²V2 at 0); K, M rejected for unusability rather than worse fit; Q, R
reflect a search that fell into a worse basin; T, L rejected only because the budget ran out.
Clean, informative rejections: A, S (absorption) and E, F, H, J.

The review also flagged an inconsistency in the draft rationale (1-cmt CWRES-vs-PRED excursion
quoted as 1.0–1.2 while N reads 0.98); corrected above to 0.98–1.23.
