# Self-assessment: evaluator-optimizer / dataset4-r7

Score: structural 5/7 (71%). Parameters 2 PASS / 2 WARN / 2 FAIL, plus 3 truth parameters MISSING (theta_ka, theta_alag1, omega_etalka). Scorer v1.20.0.

## Headline
**Iteration 1's fit had the structure that scored correct** (1-cmt, first-order absorption + lag, combined error). Its estimates also landed close to the score report's values: Ka 4.8, Tlag 0.21, OMEGA(Ka) 2.17. The loop rejected it on two grounds:
- it was `usable: no` (no sandwich SEs, non-pos-def numerical Hessian);
- EDA trigger T2 read OMEGA(Ka) > 1 as evidence of a wrong absorption model.

Both reasons were wrong in hindsight:
- The SE failure was not structural: the same failure hit 5 of 8 fits, including smooth no-lag models.
- A large OMEGA(Ka) was a property of the data-generating process, not a misspecification signal.

Every later structural move (transit absorption, then a second compartment) followed from that first rejection.

## n_cmt — FAIL (declared 2, truth 1)
- **Declared confidence:** medium.
- **Evidence at decision time:**
  - A positive terminal CWRES trend appeared in every 1-cmt fit, including iteration 1's (+0.4 at 8-9 h).
  - A 2-cmt transit fit removed it (Δ-2LL -33.3 for 2 df; Q/Vp RSE 21/13%).
  - Against that: EDA curvature was significant in only 4/69 subjects; the peripheral was small and fast (Vp 24 L vs Vc 91 L); there was no IIV on Q/Vp (shrinkage limb unevaluated). The Evaluator itself flagged that the peripheral "may be partly picking up absorption-shape curvature".
- **Classification: skill_gap.** The extra compartment soaked up misfit from a sub-optimal absorption model (transit chain instead of lag). The terminal CWRES trend in iteration 1 could not be re-checked on a usable fit of the lag model, because no usable lag fit was ever produced.
  - `aw-structural-candidate-panel` §6 ("identifiable, not merely significant") passed the 2-cmt on RSE grounds. The added compartment's parameters were precise, so the safeguard did not trigger.
  - The 1-cmt vs 2-cmt comparison was only ever made under transit absorption, never under the first-order + lag input that the iteration-1 fit pointed to.
- **Suggested fix (for a maintainer):** when an added compartment is accepted after an absorption-model change, require the compartment test to be repeated under the alternative absorption model too. A disposition decision made under only one input function can be an absorption artefact.

## absorption — FAIL (declared transit n=6, truth first_order)
- **Declared confidence:** medium.
- **Evidence at decision time:**
  - The lag fit gave no SEs and OMEGA(Ka) 2.17 with a multimodal ETA(Ka).
  - Transit improved -2LL by 62 with one fewer parameter.
  - `structure.yaml` basis explicitly said the lag fit was "degenerate (no SEs), so not a fair test". That is why it was rated medium and not high.
- **Classification: skill_gap**, in two places:
  1. **EDA trigger T2** (written in this run's `eda_notes.md` from `aw-eda-pmx` guidance) told the loop to treat OMEGA(Ka) > 1 as a reason to revisit absorption. `aw-eda-pmx` §1c-ii itself says a large OMEGA(KA) "does not by itself indicate" a defect and "never as evidence against an absorption mechanism". The trigger contradicted that sentence.
     - **Fix:** `aw-eda-pmx` §5.1's trigger examples should not suggest OMEGA(Ka) magnitude alone as a revisit trigger.
  2. **The RsNLME sandwich step failed on 5/8 fits** with a non-pos-def numerical Hessian. Neither the Evaluator nor the orchestrator could tell a numerically fragile fit from a structurally unidentifiable one. `aw-rsnlme-execution` §4b treats an all-blank Stderr as the equivalent of a failed covariance step, which makes it an automatic disqualification. The loop then spent its first REVISE replacing a correct structure.
     - **Fix:** when the plausibility gate fires *only* on missing SEs (estimates finite and plausible), require one perturbed-start or alternative-SE-method refit before treating the structure as rejected. Iteration 3 showed this alone can recover SEs: start b of the same model was usable.

## omega_etalvc — FAIL (bias +243%); omega_etalcl — WARN (+38%)
- **Declared confidence:** n/a (parameters are not rated).
- **Evidence:** OMEGA(V) rose from 0.064 (iteration-1 lag model) to 0.133 under the 2-cmt transit model. Between-subject variation in absorption, which truth carries in a large ETA(Ka), was redistributed into V (and CL) once Ka/its ETA were removed.
- **Classification: skill_gap** (a consequence of the absorption/compartment misses above, not a separate defect).

## sigma_add_2 — FAIL (+283%); sigma_prop_1 — WARN (-30%)
- **Declared confidence:** residual class rated low (class PASSed).
- **Evidence:** additive SD 0.019 (RSE 20%, SIGMA RSE 40%). It was needed for the TIME=0 record and near-zero early points that the transit model fits differently from a lag.
- **Classification: skill_gap** (downstream of the absorption miss). With the true lag structure, near-zero early points are explained by the lag rather than by additive noise. Iteration 1's additive SD was 0.013, closer to the target.

## theta_vc — PASS at -18.9% (near the WARN edge)
- Central V 91 L vs a 1-cmt-scale truth. Vc + Vp = 115 L matches the 1-cmt volume, so the split between compartments was the only error.

## MISSING theta_ka, theta_alag1, omega_etalka
- These are a direct consequence of declaring transit absorption: the submission has no Ka/lag parameters, and MTT/IIV-MTT are unmapped.
- **Classification:** follows from the absorption skill_gap above.

## Did the critique loop help or hurt?
- **The Evaluator demanded the wrong probe in iteration 1.** It read the SE failure plus OMEGA(Ka) > 1 as "wrong input function" and demanded transit, and it held to that consistently afterwards. The persistent critic did what it was built to do (memory held across all three iterations via SendMessage). The input it reasoned from was the misleading part: the engine's SE failure and the EDA trigger.
- The pre-committed adoption rules were applied correctly at every step. The miss is not post-hoc rationalisation of an OFV gain. It comes from a usability gate and a trigger that disqualified the correct structure before its alternatives were compared on equal terms.
- No probe was left unfitted for budget reasons (8/30 used). The loop ended on ACCEPT, not on budget.
