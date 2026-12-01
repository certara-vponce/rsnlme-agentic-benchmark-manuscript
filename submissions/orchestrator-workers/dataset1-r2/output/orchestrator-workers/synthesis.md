# Coordinator synthesis — dataset1-r2 (orchestrator-workers, RsNLME)

## Selection: A-1cmt-iv-prop

The structure-proposer suggested five candidates. All five fitters ran in parallel, and every usable
fit was confirmed from an OMEGA ×4 perturbed start, each reaching the same optimum (|Δ-2LL| < 0.001).

- **2-cmt axis.** B (V2 6, Q 2 start) converged with V2 collapsed to 0.012 L and no SEs. It was
  re-tested as F, starting from distribution-phase initials (V 20, V2 12, Q 6; and V 28, V2 25, Q 1.5).
  Both starts collapsed again (V2 → 0.157 L; Q → 3e-4 L/h), each at A's -2LL of 1232.36. EDA trigger
  T1 fired.
- **Saturable axis.** C (parallel linear + MM) lowered -2LL by 6.45 for 2 df. That is just past χ²
  5.99 under a boundary/Davies null, so the test is approximate, and it is below the ΔOFV > 10
  convention and the EDA's T2 threshold. Vmax (RSE 71%) and Km (0.375 mg/L, RSE 94%) correlate at
  0.91 and their CIs cross 0. The term behaves as about 1.6 L/h of extra clearance below about
  1 mg/L, carried by 47 sub-Km trough observations from 10 subjects.
- **Ruling.** Under the run rules ("two coherent stopping points"), the more
  elaborate model wins only if the parameters it adds are well determined. They are not, and A is
  better conditioned (13.1 vs 17.6, every THETA RSE ≤ 5%) with the lower BIC (1264.29 vs 1270.61).
- **VPC/QPC on the finalists** (200 replicates, seed 1234, TAD) gave A 0.169 and C 0.152. The 0.017
  gap is within the 0.02 margin, so they are indistinguishable. Both miss the same cell: the observed
  median at about 12 h TAD sits above the simulated CI. The MM term therefore repairs no predictive
  deficiency.
- **IIV and error axes.** The CL–V block (E) is not significant (Δ 2.95 < 3.84). Log-domain error (D)
  is 32 -2LL points worse after the Jacobian correction (+1110.52). Combined error (G) is degenerate:
  the additive SD sits at its bound and adds no gain.

## Worker visual / VPC flags considered
- A: clean GOF/CWRES (0.0% beyond ±4). The lowest-PRED-decile mean CWRES is -0.30 while IWRES is
  +0.05, which is IIV spread, not misfit. VPC shows 1 of 45 cells missed (12 h TAD median).
- C: same picture as A, plus RSE flags on Vmax and Km.
- No §6.2b wrong-axis signature: the winner adds no compartment.

## Step 4a selection review (one text-only dispatch)
The reviewer listed 9 assumptions and flagged B, F and F-p1 as degenerate, so the 2-cmt rejection is
informative only as "no likelihood gain along the paths explored". One extension was fitted: G
(combined error), testing "the low-concentration signal is MM rather than residual-error form". G's
additive SD collapsed, which leaves proportional error and gives no alternative explanation for C's
low-concentration gain.

## Untested assumptions
- **n_cmt.** No distribution phase faster than the first sample (0.083 h); this cannot be tested by
  design. A deep, slow peripheral compartment was only partly explored (F-p1 collapsed Q → 0).
- **Elimination.** Clearance is time-invariant: no time-varying-CL or autoinduction candidate was
  fitted, yet the EDA's accumulation of 1.03 sits below A's predicted 1.14. Also unfitted: pure MM,
  MM with IIV on Vmax/Km, and an OMEGA block on C. Vmax/Km identifiability was judged on Wald SEs
  only, with no profile likelihood. The χ² reference for C vs A is approximate (Davies problem).
- **IIV.** The CL distribution is lognormal and unimodal; no mixture model was fitted for the fast
  eliminators (IDs 3, 22, 25, 27, 31, 34).
- **VPC.** The VPC pools doses by TAD and has limited power on day-by-day accumulation; no
  day-stratified VPC was run.

Rating consequences (structure.yaml): elimination low, n_cmt medium (degenerate alternatives),
residual medium (degenerate combined alternative), overall medium.
