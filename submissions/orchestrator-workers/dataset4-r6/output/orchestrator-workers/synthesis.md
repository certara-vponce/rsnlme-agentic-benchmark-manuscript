# Coordinator synthesis — dataset4-r6 (orchestrator-workers, RsNLME)

## Selection rationale (step 6)

Q-2cmt-oral-tlagiiv-comb-blockClV is selected (-2LL -712.147, 13 parameters, RetCode 1, condition
951, all θ RSE ≤ 29%, η-shrinkage ≤ 24.5%). The proposer's 1-cmt base (A) was improved along three
axes, each tested one step at a time where possible. A peripheral compartment (A→B, Δ22 on 2 df).
A correlated CL–V block (B→H, Δ34.7 on 1 df). Most of all, the absorption delay. A population lag
without IIV gained 25 on the diagonal base (E) and 27 on the block base (H→S). Savic transit chains
did better (F Δ76 over B), and the gain grew with the stage count (n = 2, 3, 4, 5, 7: -609, -617,
-625, -633, -647) until the chains became unidentifiable (n ≥ 5: non-PD Hessian, or condition 44k).
That trend points to a sharp, subject-varying delay. A lag with its own IIV (Q) captures it directly.
Q beats the best usable, confirmed transit model (O2, n = 4) by 87.5 for 2 extra parameters
(ΔAIC 83.5, ΔBIC 75.2). The IIV on the lag alone is worth 138.6 on 1 df (S→Q). The peripheral
compartment stays significant under the winning absorption: R2, the 1-cmt version, is worse by 73.8
on 2 df (R's first fit, -416, was a local minimum). The worker reports' named signatures, with what
each changed:
- B: 0-1.5 h onset signature, blunted Cmax. Led to E and F.
- A: post-hoc cor(nCl, nV) 0.68. Led to H.
- G: IIV on V2 collapsed, 99.9% shrinkage. Fired §6.2b, which led to K2 and L.

Q's own Visual flags (mild peak over-prediction, CWRES -0.58 at PRED 0.78-0.85 ng/mL) and VPC flags
(0-1 h median under-simulated; QPC 0.293, pen_interval; cov_p50 0.83) are absorption-phase misfit.
The alternatives do not resolve it: O, J and S carry comparable or larger CWRES-vs-PRED trends
(loess 0.50-0.62), and R2 a larger one (1.25). So the misfit did not change the choice.

## Selection review (step 4a) and response
Full text: analysis/selection_review.md. The reviewer named nine untested assumptions and flagged
C, D, G, K2, N, P, R and Q3 as degenerate comparators. Fitted in response (29 of 30 budget used):
- #1 reproducibility → Q4: -665.17, structural estimates match Q (Ka 2.86, V 75, Cl 26.4,
  Tlag 0.34); different residual split. Q's optimum not reproduced; Q still ranked on the better
  optimum, and even Q4 beats O2 by 40.5.
- #2 lag vs lag-IIV → S: -573.56; the lag is worth 27.2 (H→S), its IIV 138.6 (S→Q).
- #5 n_cmt under lag → R2: -638.38 (RetCode 3), 2-cmt preferred by 73.8.

## Untested assumptions
- Q's -712.15 is the global optimum. Three perturbed starts reached -467.6, -556.6 and -665.2; the
  residual split is the unstable direction. → residual, absorption rated medium.
- Transit chain with estimated n, transit + Ka, or lag + transit could match lag + IIV (review #3). → absorption medium.
- First-order input after the lag, log-normal Tlag IIV, no Ka–Tlag correlation (review #4, #8). → absorption medium.
- Elimination is linear. Single dose level; MM never fitted on a 2-cmt base; K2 degenerate (review #6). → elimination low, tmdd low.
- Residual class/domain: combined natural never compared with an alternative (review #7). → residual medium.
- No IIV on Q/V2 under lag absorption (G tested it on the first-order base only). → n_cmt medium.
- Lag vs transit ranking on the 47 on-grid subjects (QS has no same-subset comparator, review #9).

## Deviations
- The VPC driver bug (proportional SD reset to 1 on the pkmodel() path) was fixed in
  scripts/rsnlme/vpc_candidate.R with the user's explicit approval mid-run. This was a tooling fix,
  made before scoring. The coordinator reran the final 1000-replicate VPC itself, rather than
  re-dispatching the diagnostics worker.
- Two candidates (I, K) were built and dry-run but superseded before fitting, when transit
  absorption overtook the first-order base.
