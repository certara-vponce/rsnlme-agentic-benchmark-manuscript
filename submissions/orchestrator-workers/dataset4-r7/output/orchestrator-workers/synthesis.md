# Coordinator synthesis — dataset4-r7 (orchestrator-workers, RsNLME)

## Selection (step 6)
**Winner: H-2cmt-oral-lag-comb-blkClV.** 2-cmt, first-order absorption with lag, linear
elimination, combined error. IIV is a Cl–V block plus diagonal Ka and Tlag. -2LL -712.15, AIC
-686.15, BIC -632.00, 13 parameters.

Evidence, axis by axis:
- **Weighing order.** Every usable candidate was converged with no numeric flags at the threshold
  level, so the ranking turned on likelihood. Each likelihood gap was then checked for
  identifiability.
- **Absorption.** A lag dominates: B vs A ΔOFV 122.7 (2 df). First-order + lag beats Savic transit
  at every pairing: D −554, L −612 (unusable) and M −599 (sequential, unusable) against B −612 and
  K −652; F −588 against E −681.
- **Compartments.** The 2nd compartment clears χ² and the ΔOFV>10-per-parameter convention in
  every pairing: E vs B 68.6 (2 df), H vs K 59.9 (2 df), C vs A 22 (2 df). In H, V2 RSE is 12.6%
  and Q 19.8%; neither is near a bound and the SEs are complete. The terminal t1/2 of 3.16 h matches
  NCA, and the 2nd compartment removes the positive 4–9 h CWRES that every 1-cmt fit shows (+0.13 to
  +0.34). The §6 "two stopping points" rule does not apply, because the added parameters are well
  determined.
- **IIV.** The Cl–V block is required by §6.2c on rich 2-cmt data. H vs E ΔOFV 31.3 (1 df),
  correlation 0.71.
- **Elimination.** The §6.2b shrinkage limb fired on the V2 ETA (G 82.6%, J 50%), so a nonlinear
  candidate (I, pure MM + lag) was fitted. It ran to the linear limit (Km 527 ng/mL), matching B's
  −2LL. The axis is untestable on one dose level. The §6.2b converse (compartment dropped: B, K) was
  also fitted and lost by ≥59.9.
- **Visual / VPC flags on H.** The VPC 0–1 h observed median sits above its band, and the 2–4 h
  observed p95 sits above its band. CWRES vs PRED falls in the PRED 0.55–0.85 range (top quartile
  −0.57). QPC 0.293 (pen_interval), cov_p50 0.833 (≥0.80). E carries the same absorption-phase
  signature, and B/K carry it more strongly (CWRES-vs-PRED loess 1.1–1.2). H does not carry this
  flag alone, and it did not change the choice.
- **Runner-up.** E-2cmt-oral-lag-comb, −2LL −680.86.

## Step-4a selection review (one text-only dispatch)
The reviewer listed what the rationale assumes without having fitted or measured it. Each item was
either acted on (one extension fit, M, as the rule allows) or carried forward:

| Assumption (reviewer) | Axis | Action |
|---|---|---|
| The 2nd cmt is distribution, not absorption shape | n_cmt × absorption | **Fitted M** (1-cmt sequential absorption, H's IIV): −599.41, unusable (no SEs). Gap of 113 not closed. Step 6 re-run once: H unchanged. n_cmt capped at medium |
| Elimination linear in the selected structure; MM only tested on a degenerate 1-cmt base | elimination | Not fitted: a single dose level makes it unidentifiable. **Untested assumption.** Rated low |
| Residual model correct and shared | residual | Proportional-only is unfittable (IPRED = 0 records). **Untested.** Rated low |
| Fixed-n transit represents the transit class; IIV-unmatched pairings | absorption | The engine cannot fit transit + lag or estimate n. **Untested.** Absorption capped at medium |
| Absorption IIV adequate (no Ka–Tlag covariance) | IIV | **Untested** |
| IIV on V2/Q not needed (G local, J unusable) | IIV / §6.2b limb (i) | **Untested** (no clean fit). Limb counted as fired so the coverage fits ran |
| Each candidate compared at its global optimum | estimation | H has 4 starts and A–E have 2. **Not certifiable** |
| χ² reference distribution at the Q→0 boundary | n_cmt inference | The margins (≥59.9) are large; not addressed |
| F, dose and units consistent | design | A data fact; all parameters are apparent (/F) |

Degenerate rejected alternatives, as the reviewer flagged them:
- **I** went to the infinite-Km limit, so its rejection says nothing against saturable elimination.
- **J** and **G** are failed or local optimisations, so they say nothing about IIV on V2.
- **L** and **M** are not positive definite, so they are weak evidence on absorption shape.
- **F** is near the 1-cmt boundary.

None of these rejections is counted as `high`-confidence evidence.

## Untested assumptions (carried into structure.yaml confidence)
1. Linear elimination (single dose level). `elimination: low`, `tmdd: low`.
2. Residual class combined, never varied. `residual: low`.
3. The 2nd compartment is not an absorption-shape surrogate (alpha phase overlaps absorption; the
   flexible 1-cmt challengers were degenerate). `n_cmt: medium`.
4. First-order + lag over other absorption shapes, compared without IIV matching. `absorption:
   medium`.
5. H's optimum is global (multimodal surface).
