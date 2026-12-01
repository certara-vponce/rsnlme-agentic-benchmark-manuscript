# Self-assessment: council / dataset4-r5

Score: structural 6/7 (n_cmt FAIL); parameters 1 PASS / 4 WARN / 3 FAIL / 1 MISSING.

## n_cmt — FAIL (declared 2; truth 1)
- **Declared confidence:** medium (capped because the shrinkage limb was unevaluated); overall low.
- **Evidence at decision time:** EDA found a mono-exponential decline in ~90% of subjects. Convex curvature appeared in only 4/69, against 3/69 concave, which is noise-level and was read that way by the stage-1 reviewers. Both 1-cmt finalists showed a terminal-phase CWRES trend (+0.4–0.6 at 8–9 h). The 2-cmt fit (B) removed that trend with well-determined V2/Q (RSE 11%/14%, ΔOFV -22 on 2 df).
- **Where it was lost:** not in a proposal (4/5 advisors proposed 1-cmt) and not at stage-1 narrowing (both finalists were 1-cmt). It was lost at the **Chairman's contested-elimination step** and the final-round Chairman call. The Chairman read the terminal CWRES trend as an unaddressed signal for a peripheral compartment. The fits supported that reading statistically, but truth has no peripheral compartment, so the trend was produced by something else. The likely cause is the absorption misspecification, since truth has an absorption lag (see `theta_alag1` MISSING). A 2-cmt model with plain first-order absorption can absorb the missing lag through Ka (1.77 vs truth 7.45) and the V/V2 split. That is the "Q/Vp may soak up delayed-absorption misfit" critique raised at stage 1 against B.
- **Classification:** `skill_gap`. The ΔOFV/identifiability rule (§6 "two coherent stopping points") was satisfied, so the panel rules did not protect against an extra compartment absorbing an *absorption* misspecification, as opposed to elimination nonlinearity. `aw-structural-candidate-panel` §1a/§6.2b cover the compartment-vs-elimination confound but not the compartment-vs-absorption-delay confound.
- **Suggested fix (for a maintainer):** extend §1d/§6 with an absorption-axis branch. When a terminal CWRES trend appears on a model whose absorption is unresolved (Tlag/transit candidates fitted and competitive), the added compartment should be compared against the best delayed-input model on the same disposition before it is accepted. Here, the 1-cmt + Tlag model as proposed (A, -515.79, Tlag 0.21 h) was the true structure. It beat B on AIC (-497.79 vs -491.63) but lost on the Chairman's read of diagnostics. Those diagnostics had been degraded by my IIV-on-Tlag refinement of A, which brought multimodality, an inflated Ka-IIV, and a VPC median miss.

## absorption lag (`theta_alag1`) — MISSING
- **Declared confidence (absorption):** low.
- **Evidence:** Candidate A carried a lag, and A-as-proposed estimated Tlag 0.21 h (RSE 7.5%), ΔOFV -26.2 vs D. The schema has no tlag field, so the absorption *class* scored PASS (first_order) while the lag parameter went unrepresented.
- **Classification:** `skill_gap` (orchestration). In the dossier I presented A's **IIV-on-Tlag** variant as its primary fit, a refinement the reviewers had requested. That variant was multimodal and had a worse VPC median, and it became the main evidence against A. The as-proposed A fit was cleaner on conditioning direction and closer to truth. A dossier should lead with the structure as proposed and present refinements as sensitivity.

## theta_ka — FAIL (-76%); theta_vc — WARN (-26%)
- Downstream of the structural miss. With no lag, Ka is pulled down to mimic the delay, and V/F is split across a spurious peripheral compartment. **Classification:** consequence of the n_cmt/absorption `skill_gap` above.

## omega_etalvc — FAIL (+193%); omega_etalcl — WARN (+45%); omega_etalka — WARN (-72%)
- Also consequences of misspecification: IIV redistributes to cover the missing lag and the extra compartment. Truth's very large Ka IIV is consistent with the EDA's delayed-onset heterogeneity. **Classification:** consequence of the above.

## sigma_add_2 — FAIL (+71%); sigma_prop_1 — WARN (+45%)
- The residual class (combined) was correct. Inflated residual variance is the expected consequence of structural misspecification. The additive term is tiny (truth variance 1e-4) and hard to recover precisely. **Classification:** `well_calibrated_miss` (residual axis was declared low; class correct).

## Calibration note
The overall structural rating was low and n_cmt was rated medium, so this was not a high-confidence miss. The council's own stage-2 majority picked D (1-cmt, correct n_cmt), so the vote was overridden by the escape hatch. Of the three architectural stages, the contested-elimination path is the one that converted a correct n_cmt into a wrong one on this run.
