# Coordinator synthesis — dataset4 (orchestrator-workers, RsNLME v7, r10)

## Selection
**Winner: M-2cmt-transit8-blockClV-comb.**
- Structure: 2-cmt, Savic transit with n = 8, linear elimination, OMEGA block on Cl–V plus diagonal IIV on MTT, combined error on the natural scale.
- Fit: -2LL -640.802, AIC -618.802, BIC -572.982, 11 parameters.

**Rationale:**
1. **Absorption:** transit beats first-order. D vs A gives Δ-2LL 64.8 at equal parameter count. C (tlag) is unusable, J (2-cmt + tlag) is worse, and N (sequential) is ill-determined.
2. **Compartments:** 2-cmt beats 1-cmt.
   - E vs D: Δ 33.6 for 2 df. H vs K: Δ 38.3 for 2 df. Both exceed the T1 threshold of 9.21.
   - Q and V2 are determined in H (RSE 20.8% / 12.5%).
3. **n_transit = 8:** best usable value.
   - Diagonal series: n = 3 → −588, n = 5 → −607 (unusable), n = 8 → −618, n = 12 → −568 (local optimum).
   - Block series: n = 6 → −640.4 (unusable), n = 8 → −640.8, n = 10 → −581 (unusable).
4. **OMEGA block:** M beats H by 22.8 for 1 df. The Cl–V correlation is 0.62.
5. **§6.2b wrong-axis signature:** fired because IIV on V2 collapsed in L.
   - O (1-cmt, parallel linear + MM): Vmax went to 0 and the fit is unusable.
   - K (compartment dropped): −579.7.
   - Both lose to M.
6. **§5a perturbed starts:** H-pert and M-pert reached lower optima but are unusable; they differ only in the residual split. M-pert2 reproduced M.
7. **Step 4a probe R** (1-cmt transit8, pure MM, block on Vmax–V): −623.18. Km ran away to 1799 ng/mL, so the model is effectively linear. M still wins on AIC (by 15.6) and BIC (by 11.5).
8. **VPC/QPC on M (1000 reps):** QPC 0.164, largest penalty pen_interval (0.712). Coverage: cov_p50 1.00, cov_p05 1.00, cov_p95 0.83.

## Step 4a review (text-only reviewer, verbatim summary)
**Untested assumptions:**
- Linear elimination: the only MM fit, O, was degenerate and used a different IIV layout.
- n_transit = 8 optimum: the profile depends on fits that were unusable or sat at local optima. P is 0.43 from M.
- Residual-split identifiability: there are lower unusable optima, so ΔOFVs are measured from a non-unique baseline.
- The condition number discrepancy was not resolved.
- Transit + tlag was never fitted, although early CWRES is +0.87.

**Degenerate rejected alternatives:**
- O: Vmax went to 0.
- C, G, P and Q: no SEs.
- I: local optimum.
- L: variance collapsed. This is evidence of no information on V2 IIV.
- H-pert and M-pert: residual-split evidence.

**Probe named:** 1-cmt transit8 pure MM with M's IIV layout. It was fitted as R; Km ran away, the MM term collapsed to linear, and R lost to M.

## Untested assumptions (carried to structure.yaml confidence)
- **Linear elimination:** rated medium. A single dose level makes it weakly testable, and both saturable fits degenerated toward linear.
- **n_transit:** not determined. Absorption rated medium.
- **Residual class:** combined in every candidate, with no alternative fitted. Rated low.
- **Transit + tlag:** not fitted.
- **Residual-split local optimum:** about 8 −2LL units are unresolved.

## Budget
21 of 30 estimation runs used. One VPC (M, 1000 replicates); VPCs do not count against the budget.
