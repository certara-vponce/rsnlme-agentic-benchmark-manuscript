# Self-assessment: orchestrator-workers / dataset4-r8

Structural 6/7; parameters 1 PASS / 6 WARN / 2 FAIL. The submission is final; nothing in `output/`
was revisited after scoring.

## Structural: `n_cmt` — FAIL (declared 2, truth 1)
- **Declared confidence:** medium (overall medium).
- **Evidence at decision time:**
  - *For 2 compartments:* every usable 1-cmt fit (B, D, E) left a positive 6–9 h CWRES bias (+0.26 to +0.47), which fired EDA trigger T1. The 2-cmt counterparts won by large margins with well-determined Q/VP: C over A by 20 points (A unusable), F over E by 69 points for 2 df.
  - *Against 2 compartments, all recorded in `basis:`:*
    - alpha ≈ 2×Ka, so the distribution phase overlaps absorption;
    - H2 showed 53% shrinkage on the peripheral-volume eta, the §6.2b wrong-axis signature;
    - the step-4a review flagged absorption shape as an alternative explanation;
    - the 1-cmt flexible-absorption test L was degenerate.
  - The candidate with the scored 1-cmt structure, absorption and IIV-on-Ka layout was in the panel from the start (A). Its estimates were close to plausible (Ka 4.8, ω²Ka 2.16), but its SE step failed (non-positive-definite Hessian), so the usable gate removed it. It was never re-fitted from a perturbed start: §4's no-retry rule covers failed candidates, and §5a confirmation re-fits are only for survivors.
  - The likelihood surface was demonstrably multimodal elsewhere in the panel: the F and K structures each had starts 15–66 -2LL points apart. So A's single start was a weak basis both for rejecting it and for the A-vs-C margin.
  - The 2-cmt gain was achieved together with IIV on the lag time. That pair (extra compartment + lag IIV) absorbed the large, heterogeneous Ka variability that the 1-cmt + lag model with Ka-only IIV could not be estimated cleanly on.
- **Attribution:** the coordinator's step-6 synthesis, given the candidate list. The structure-proposer *did* propose the right structure (A). The fitter followed the gate correctly. The miss traces to treating an SE-step failure on a multimodal surface as final for that structure, while competitors were ranked on the best of 2–3 starts.
- **Classification:** `skill_gap` (with a `well_calibrated_miss` component: the axis was hedged at medium, and the stated caveats were the actual mechanism).
- **Suggested fix (for a maintainer session to triage):**
  - `aw-structural-candidate-panel` §4/§5a: when a candidate is unusable only because its covariance/SE step failed (finite estimates, nothing at a bound), allow one perturbed-start re-fit before excluding it, particularly once other candidates in the run have shown start-dependent optima.
  - Alternatively, rank such a candidate on -2LL/AIC with the exclusion stated, rather than dropping it from the nested comparison its competitors are measured against.
  - An unusable fit of the base structure should also not serve as the reference that fires T1.

## Parameters
- **FAIL `theta_ka` (−63%), WARN `omega_etalka` (−62%), WARN `theta_alag1` (+49%):** downstream of the structural choice. In the declared model, part of the onset heterogeneity was carried by IIV on ALAG1, which the scored model does not have (its IIV row was unmapped). That moved variability off Ka and pulled the typical Ka and lag toward a slower, later onset. The flagged early-onset misfit (VPC 0.25–1 h median above its CI) was the visible symptom. Classification: `skill_gap`, the same root cause as n_cmt (the IIV layout and compartment count were chosen together).
- **WARN `theta_vc` (−33%), FAIL `omega_etalvc` (+207%):** the central volume was split between V and the extra peripheral volume (V + VP ≈ 108 L). The IIV on V then absorbed between-subject differences in distribution. Classification: consequence of the n_cmt miss (`skill_gap`).
- **WARN `omega_etalcl` (+39%):** moderate. It is plausibly inflated by the unmodelled CL–V covariance and the structural mismatch; the CL–V block fits never reached a valid optimum. Classification: `well_calibrated_miss`.
- **WARN `sigma_prop_1` (−57%), WARN `sigma_add_2` (+49%):** the residual split was unstable across starts in every lag model (proportional SD 0.06–0.25, additive 0.012–0.077). The submitted optimum put more weight on the IIV terms. Residual was declared `low` confidence on the class, and the class was correct. Classification: `well_calibrated_miss`.
- **PASS `theta_cl` (+3%).**

## Correct-but-hedged axes
`elimination` and `tmdd` were declared low (single dose level, `data_limitation`) and were correct. `residual` was declared low (never compared with an alternative) and was correct. All three were honest hedges, not errors.
