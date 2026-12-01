# Self-assessment: council / dataset4-r8

Score: structural 5/7; parameters 2 PASS / 2 WARN / 2 FAIL, 3 of 9 MISSING. Written after scoring, from `score_report.md` only; `output/` is final and untouched.

## Structural axes

### `absorption` — FAIL (declared **low**)
- **Evidence at decision time:** the lag-time lineage (2-cmt + first-order + lag, IIV on lag and KA, CL–V block) beat the chosen transit chain by −2LL 66.7 (ΔAIC −62.7, ΔBIC −54.4); even its worst start beat the transit fit by ~52. Against it: a worse VPC (QPC 0.291 vs 0.164; 0–1 h median outside the simulated CI), condition number 877 vs 437, and three starts that did not reproduce.
- **Where it was lost:**
  - **Stage 1.** The orchestrator promoted the absorption-delay alternative as a **transit** chain, because a tlag variant collapses into first_order on the scored fields. So the stage-1 field carried transit, not lag, as the delay mechanism.
  - **Stage-2 vote.** The vote went 3–2 for transit.
  - **Chairman.** The Chairman overrode the clear OFV/AIC/BIC winner on diagnostics-first ordering plus VPC and reproducibility.
- **Classification: `skill_gap`** (aggregation stage), although the declared `low` was well calibrated.
  - `aw-structural-candidate-panel` §1c says QPC "does not overrule a clear OFV/AIC/BIC winner by itself".
  - Both the Chairman and the stage-2 majority treated a 0.127 QPC gap, a non-reproduced but consistently better optimum, and a CWRES-vs-TIME loess difference of 0.13 vs 0.25 as enough to reject a model better by ΔAIC 62.7.
  - **Suggested fix (for a maintainer):** state in the Chairman/stage-2 prompts what margin of CWRES/QPC difference may overturn a given ΔAIC. Also state that a non-reproduced optimum that is better from *every* start is not evidence against the model.

### `n_cmt` — FAIL (declared **medium**; submitted 2)
- **Evidence at decision time:**
  - Every 1-cmt fit showed a positive late CWRES-vs-TIME trend (+0.4 to +0.6 at 6–9 h), and every 2-cmt fit removed it.
  - Within both lineages, 2-cmt beat 1-cmt by clear margins: transit+block ΔOFV −25.9 / 2 df; lag+IIV+block −60.5 / 2 df.
  - The added Q and V2 were reasonably determined in H/N (RSE 14–27%).
  - EDA and all five advisors had read the profile as 1-cmt. The 2-cmt step came from the GOF trigger (§1d condition 2), applied after combined error was already in place.
  - §6.2b fired on the first 2-cmt fit (V2-IIV shrinkage 92–98%). The required nonlinear candidate (degenerate, Vmax → 0) and the compartment-dropped model were both fitted, and the 2-cmt model kept its margin.
- **Classification: `skill_gap`.**
  - §1d and `aw-fit-diagnostics` §11 name only two readings of a positive terminal CWRES trend: an extra compartment or a missing additive error term. They do not name a third: **heavy, skewed absorption variability**. A subset of slow absorbers (the score report shows a large truth IIV on KA) raises late concentrations at the population level. That reads as a distribution phase.
  - The panel never tested that branch, for example with a 1-cmt lag model carrying large KA IIV without lag IIV, or an expanded KA variance. So 2-cmt absorbed the signal.
  - The "two coherent stopping points" rule (§6) passed the 2-cmt model because its added parameters were identifiable. Identifiability doesn't protect against this kind of wrong-axis attribution.
  - **Suggested fix (for a maintainer):** add "absorption-rate variability / flip-flop subset" as a named third branch beside the extra-compartment and missing-additive-error branches in §1d / §11. Require a 1-cmt candidate with the absorption IIV freed or enlarged before an extra compartment is accepted on a terminal-trend signal when pre-Cmax sampling is sparse (EDA trigger T1).

## Parameters
- **THETA:** `theta_cl` PASS (0.5%), `theta_vc` PASS (−12.9%).
- **`theta_ka`, `theta_alag1`, `omega_etalka` MISSING.** These are a direct consequence of the absorption miss: a Savic transit chain has no KA or lag. **Classification:** follows from the `absorption` skill_gap above, not a separate defect.
- **`omega_etalcl` WARN (+38.8%) and `omega_etalvc` FAIL (+197.7%).** IIV that truth carries on absorption was absorbed into the CL/V variances (and the CL–V block) of a model with no KA. **Classification:** downstream of the structural misses (`skill_gap`, same origin).
- **`sigma_prop_1` WARN (−27.9%) and `sigma_add_2` FAIL (+228.8%).** The additive SD is tiny in absolute terms. The estimated additive variance (3e-4) carried a 49% RSE, and the proportional/additive split moved between optima on the competing lineage. **Classification:** `data_limitation` for the additive component (the low-concentration floor is barely informed), compounded by the structural misspecification.

## Calibration note
- `absorption` declared `low` and wrong: well calibrated.
- `n_cmt` declared `medium` and wrong: over-confident by one step.
- `elimination` and `residual` declared `low` and right: hedged.
- The council vote (3–2) was not counted as evidence on any axis, per the workflow rule.
