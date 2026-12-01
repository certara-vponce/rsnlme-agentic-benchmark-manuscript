# Self-assessment: council / dataset4-r10

Structure 6/7 (n_cmt FAIL). Parameters 1 PASS / 3 WARN / 5 FAIL. Written after scoring. `output/` is untouched.

## Structural: `n_cmt` — FAIL (declared 2)
- **Declared confidence:** `high`, so this is a confident miss.
- **Evidence at decision time:**
  - EDA: the 2–8 h decline was near mono-exponential (adj R² 0.97), with a mild concave-up bend in 49/69 subjects. The EDA itself said this was partly confounded with absorption tailing, and called 1-cmt the leading candidate.
  - All 5 stage-1 proposals were 1-cmt. **The proposal as written, 1-cmt + fixed Tlag + IIV CL/V/Ka, matches the structure the score report confirms.** Its fit was converged (RetCode 2, −516.0), with Ka 4.8 and ω²Ka 2.16, but RsNLME gave no standard errors (Hessian non-PD at the ω²Ka element). It was therefore classed `usable: no` and never ranked.
  - The 2-cmt gain (Δ69 on 2 df, from the 1-cmt IIV(Ka,Tlag) model) was measured against a 1-cmt optimum that was itself unconfirmed: its perturbed restart fell to −423.7. Every compartment-count comparison in the lag family also carried IIV on Tlag, which nothing in the truth structure supports (the score report lists IIV-ALAG1 as unmapped).
  - The peripheral THETAs were "well determined" (RSE 13% / 21%). That is exactly the §6.2b caveat: a spurious compartment can be precise.
  - The §6.2b shrinkage limb fired (V2-IIV 53%). The required comparison then put the compartment-dropped model up as the 1-cmt IIV(Ka,Tlag) fit, not the stage-1 form that failed the usability gate.
- **Originated in:** the stage-2 refinement path, not a proposal and not the vote. The advisors had it right. The orchestrator's targeted modifications to the unusable finalist A moved IIV onto Tlag, and once a non-smooth, highly flexible absorption model was in place, the 2-cmt term absorbed residual absorption misfit (peak-region CWRES drift remained in every model). The 5/5 stage-2 vote and the Chairman then ratified the largest −2LL. No reviewer was ever shown a usable version of the 1-cmt fixed-Tlag structure, because none existed.
- **Classification:** `skill_gap`.
  - (1) `aw-rsnlme-execution` §4b / `aw-autonomous-execution`: a converged fit whose *only* quality flag is "no standard errors" is treated like a failed fit. It is excluded from ranking, and the targeted-modification rule then changes the structure (IIV layout) rather than re-testing the same structure for a computable covariance. Suggested fix: when a converged fit fails only the SE gate, rank its −2LL as a *precision-unassessed* candidate alongside the usable ones, and try a covariance-only remedy first (e.g. a perturbed start, or a reparameterization that keeps the same structure) before changing IIV terms.
  - (2) `aw-structural-candidate-panel` §6 / §1d: no guard exists against IIV on a lag time (a non-smooth ETA under FOCE) inflating OFV gains for structural additions. Suggested fix: when the compartment-count comparison is made on a lag-IIV base, also repeat it on the base without lag IIV before declaring n_cmt.
  - (3) confidence rule: n_cmt was rated `high` although the losing 1-cmt optimum was unconfirmed (the perturbed restart landed 188 units worse). Suggested fix: an axis whose losing alternative's optimum was not reproduced from a second start should cap at `medium`.

## Parameters
- **`theta_vc` WARN (−31.6%), `omega_etalvc` FAIL (+220%), `omega_etalcl` WARN (+39%):** downstream of the n_cmt miss. The central volume is split into V + V2 (77 + 31 L ≈ 108 L total; the EDA V/F was 120–150 L), and the CL–V block / V IIV absorbed the misallocation. Classification: `skill_gap` (consequence of the n_cmt finding above).
- **`theta_ka` FAIL (−61.5%), `theta_alag1` FAIL (+53.5%), `omega_etalka` WARN (−62%):** the winner carries IIV on Tlag, which spreads the onset variability over two ETAs. Ka fell from 4.8 (the stage-1-as-written fit) to 2.9, Tlag rose from 0.21 to 0.33, and ω²Ka fell from 2.16 to 0.90. The stage-1-as-written fit's point estimates sat much closer to these reported truths, but it had no SEs. The EDA had flagged that most subjects had 0–1 pre-Cmax samples. Classification: `skill_gap` (same origin: an IIV-layout change made to obtain SEs). The weak absorption identifiability is a partial `data_limitation`.
- **`sigma_prop_1` FAIL (−63%), `sigma_add_2` FAIL (+268%):** the residual split moved toward the additive part. The RsNLME combined form `CEps·sqrt(1 + C²·(CMultStdev/σ)²)` trades the two components, and the extra IIV on Tlag/V2 took up residual variance. The class (combined) was right. Classification: `well_calibrated_miss` (residual confidence was declared `low`), with a note that the additive/proportional partition is weakly identified when the additive SD (0.019) sits at about 0.7× the smallest DV.

## Elimination (`low`, PASS) and residual (`low`, PASS)
Correct but hedged. Elimination was untestable by design (single dose level). The residual class was the only one fitted.
