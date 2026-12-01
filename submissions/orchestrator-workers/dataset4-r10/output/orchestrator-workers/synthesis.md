# Coordinator synthesis — dataset4 (orchestrator-workers, RsNLME, r11)

## Pipeline
EDA worker → structure-proposer (text-only; 4 candidates A–D: 1-cmt FO base, 2-cmt FO, no ETA-Ka, Tlag) →
4 fitters in parallel → 4 diagnostics workers → coordinator extensions fired by rule (§2.4/§6.2a–c/§6.2b)
in four further rounds (E–T, 5 perturbed starts, 1 sensitivity fit) → finalist VPC/QPC → step-4a
text-only selection review → one extension fit (T) → selection. 25/30 estimation runs.

## How the search moved
1. Round 1: every diagnostics worker located the misfit in the absorption phase (A: early CWRES SD 1.4;
   B: peripheral phase acting 0.5–4 h; C: Ka→103/h; D: Hessian kink at Tlag 0.21 h). → E/F (transit n=3).
2. Round 2: E −554.3 (vs A −489.6 at equal k), F −588.0. E showed a terminal bi-exponential signature.
   → G (IIV on V2, §6.2b limb), H (Cl–V block, §6.2c), I/J (n=2/5).
3. Round 3: G's ω²V2 collapsed (99.6% shrinkage) → §6.2b binding → K (parallel linear+MM; Vmax→0).
   H −617.4 (block worth 29.4 on 1 df). −2LL rose with n; L/M (2-cmt n=5/7 block) unusable.
4. Round 4: compartment-dropped converse at n=5/7/10 (N/O/P): best 1-cmt O (n=7).
5. Round 5: §5a perturbed starts. O moved to −616.52 (the original start was a local minimum);
   H confirmed; M-p1 −644.8 but still unusable (Hessian at V2). → Q/R (2-cmt n=4/6): Q usable, R not.
   Q-p1 −624.65 (confirmed basin, Δ1.5).
6. Finalists Q vs O: VPC/QPC on both, then the step-4a review, then T (nested 1-cmt n=4 partner of Q).

## Selection rationale (step 6)
Q-2cmt-transit4-comb-blockClV at its Q-p1 optimum (−624.645, 11 params). Weighing order:
**GOF/CWRES first** — Q reproduces the terminal phase (observed vs IPRED 4–9 h log-slope −0.2250 vs −0.2296),
while the best 1-cmt (O-p1) carries a systematic terminal under-prediction (CWRES +0.42 at 7–9.5 h; observed
slope shallower than IPRED in 71% of subjects, Wilcoxon p=1.4e-6) — the bi-exponential signature E also
showed. Both finalists share a mild population peak over-prediction at 0.75–1.25 h (CWRES ≈ −0.4).
**Minimization/RSE** — both usable, every RSE ≤ 20%, condition numbers 245 (Q) vs 270 (O).
**OFV** — at matched absorption the compartment is decisive: Q vs T (1-cmt, transit4, block, nested) Δ−2LL
25.5 for 2 df, i.e. both stopping conventions (χ² 5.99 and >10 per added parameter) agree; F vs E +33.6
likewise. Against the non-nested best 1-cmt O: ΔAIC −4.1 for Q, ΔBIC +4.2 for O. The §6 "simpler wins"
identifiability rule needs all three limbs and two fail (Q's Q/V2 are well determined, RSE 12.7%/10.7%;
Q is not worse conditioned). **QPC** — 0.177 vs 0.198 at 200 replicates (gap 0.021, just past the 0.02
margin), largest penalty pen_interval for both, cov_p50 1.00 for both; confirms rather than decides.
Final 1000-replicate VPC on Q-p1: QPC 0.158, 17/18 percentile cells covered (one p95 miss, 2.1–4.3 h).

Visual/VPC flags carried by the winner: peak over-prediction at 0.75–1.25 h (shared by all transit
models; the 16 shifted and 5 slow-onset subjects carry opposite-sign early residuals) and the 2–4 h p95
miss. EXCLUDED at the usability gate: D, J, K, L, M (both starts), R, S.

## Step-4a selection review — what the review said the rationale assumes
A text-only reviewer listed 12 assumptions. Acted on: #1 (no valid nested comparator for the
compartment test) → fitted T; Q beats it by 25.5. Remaining, recorded as untested:

## Untested assumptions
- **Absorption-tail confound (review #3/#4).** O's terminal under-prediction could be a slow absorption
  tail rather than distribution; Q's α half-life (0.79 h) lies inside the absorption window. A transit
  chain + separate first-order Ka is refused by the engine (redundant delays), so this could not be fitted.
  → `n_cmt` rated no higher than medium.
- **Stage count chosen partly on usability (review #5).** 2-cmt n=5/6/7 reach lower −2LL but none has a
  positive-definite Hessian; an estimated (continuous) n is refused by the engine. → `absorption` medium.
- **Peripheral identifiability (review #10).** Rests on sandwich SEs at one optimum; the n≥5 Hessian
  failures at V2 suggest a nearby ridge. A profile/bootstrap needs many fits.
- **Residual class (review #7).** Combined error imposed on all candidates; no proportional-only fit
  (with the TIME=0 record removed) was run. → `residual` low.
- **Peripheral IIV in the n=4 block setting (review #8).** Tested only at n=3 diagonal (G).
- **Optimizer variability (review #9/#11).** O's starts spread 5 points; T has one start; QPC seed noise
  not measured. None is large enough to close the 25.5-point nested gap.
- **Shifted/slow-onset subjects (review #6).** S (Q without the 16 shifted subjects) was unusable
  (Hessian), central parameters stable; no O-on-subset counterpart.
- **Elimination (review #12).** One dose level; K degenerate (Vmax→0), so its rejection is uninformative.
  → `elimination`/`tmdd` low.

Degenerate rejected alternatives (review): C, D, G, J, K, L, M, R — their rejection carries little
information; the informative rejections are A, B, E, F, H, I, N, O, P, T.
