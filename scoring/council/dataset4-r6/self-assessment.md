# Self-assessment: council / dataset4-r6

Score: structural 6/7 (n_cmt FAIL); parameters 1 PASS / 4 WARN / 4 FAIL / 0 UNSCORED. Submission is final; nothing in `output/` was revisited.

## n_cmt — FAIL (declared 2; score report: truth 1)
- **Declared confidence:** `medium` (basis: 1-cmt rejected on every absorption model, but Q RSE 27%, best optimum not reproduced, 3-cmt never fitted).
- **Evidence at decision time:** the EDA's mild late flattening (early post-peak t½ 2.3 h vs late 3.1 h, shallower in 31/69 subjects), which the EDA itself called ambiguous between "distribution phase" and "absorption tail". 2-cmt beat 1-cmt on every smooth absorption model (Δ-2LL 22.0 / 33.6 / 36.6 for 2 df) and on the lag-IIV pair (56.1). Every 1-cmt fit showed a positive late CWRES-vs-TIME trend. Q and V2 were precisely estimated and no §6.2b signature fired on the winner.
- **Where the miss originated:** not in any advisor's proposal (all 5 proposed n_cmt 1). It entered through the **risk-section promotion** (stage 1, orchestrator rule) and was decided in the **stage-2 fit-informed vote** (5/5), on a ΔOFV the Chairman's own next step said was not confirmed. The mechanistic advocate's stage-1 risk section (P3: "gradual onset ... leaking into KA/V and possibly push the mild late flattening into looking like a second compartment") named this failure mode exactly.
- **Classification:** `skill_gap` (with a calibrated-medium declaration).
  1. The 1-cmt comparator was never brought to a confirmed optimum: finalist A's best start (-656.0) was RetCode 3, and its other starts landed at -526 and -339. Its absorption-IIV estimates were the ones still moving. The decisive ΔOFV therefore compared a well-optimised 2-cmt fit with a 1-cmt fit that may not have reached its optimum, on a surface known to be multi-modal. Three fits of budget were left unspent.
  2. The panel skill's terminal-trend caution (`aw-structural-candidate-panel` §1d condition 2) names two alternatives to an extra compartment: saturable elimination and a missing additive error. It does not name **heterogeneous absorption** (a large KA IIV and a delayed-onset subset). That can make a population-level late flattening without any distribution phase. The 1-cmt finalist's larger KA omega (1.54 vs B's 0.98) was the axis that absorbed it.
- **Suggested fix (for a maintainer):**
  - Add "between-subject absorption heterogeneity" to §1d's terminal-trend alternatives.
  - When the decisive comparison involves a fit flagged `needs_perturbed_confirmation` or a multi-modal surface, require confirmation fits of *both* sides (or a smooth reparameterization, or a different estimation method) before a compartment is added on ΔOFV.

## Parameter recovery — theta_vc WARN, theta_ka FAIL, theta_alag1 FAIL; omega_etalcl / omega_etalka WARN, omega_etalvc FAIL; sigma_prop WARN, sigma_add FAIL
- **Declared confidence:** parameters are not separately rated. The structural axes they hinge on were rated n_cmt medium, absorption medium and residual medium.
- **Evidence at decision time:** the precise RSEs (all < 30%) gave no internal signal of bias.
- **Classification:** mostly a consequence of the n_cmt miss (`skill_gap`, as above).
  - Splitting the volume into central + peripheral biases V (-29%) and lets the peripheral exchange carry curvature that truth attributes to absorption. That shows up as KA -61%, the omega on KA -59% and Tlag +53%.
  - Modelling IIV on Tlag (truth has none; the score report lists the IIV-ALAG1 row as unmapped) spread the onset heterogeneity across a term the simulator did not have.
  - The residual-variance misses are consistent with the structural misallocation: prop -58%, add +152% on a tiny absolute variance.
  - The single PASS is CL (+3.9%), the one quantity the compartment choice does not redistribute.

## Axes that passed
absorption (first_order), elimination (linear, declared `low` — single dose level, untestable), tmdd, multi_analyte, cellular_kinetics, residual.model (combined).
