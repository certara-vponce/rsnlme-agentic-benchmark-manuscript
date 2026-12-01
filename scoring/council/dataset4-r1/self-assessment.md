# Self-assessment: council / dataset4-r1

Score: structural 4/7; parameters 3 PASS / 1 WARN / 1 FAIL / 3 MISSING. Submission is final; nothing in
`output/` was revisited.

**Where the miss originated (architecture view).** The correct structure was proposed in **stage 1 by all
five advisors** (1-cmt, first-order absorption with lag, IIV CL/V/KA; combined error), including the
EDA-blind advisor. It was not lost in the stage-1 narrowing (none ran) or in the stage-2 vote (5/5, which only
compared the two refined lineages). It was lost in the **orchestrator's stage-2 fitting/refinement**: the
promoted transit challenger beat the lag model on -2LL at every common footing, and the subsequent
extension fits (2nd compartment, stage count, CL-V block) were driven by residual patterns that the correct
1-cmt lag model also showed. The risk-section promotion rule — the mechanism the Chairman credited as the
council's key blind-spot catch — is what introduced the winning, wrong structure.

## n_cmt — FAIL (submitted 2, truth 1)
- Declared confidence: **medium**.
- Evidence at decision time: every 1-cmt fit (including the lag model) showed a terminal CWRES-vs-TIME
  under-prediction (loess ≈ +0.5 at 8 h); 2-cmt removed it (dOFV 26–35 for 2 df); but Q RSE 55% and the
  peripheral IIV collapsed (shrinkage 99.8%) — §6.2b's wrong-axis signature fired. The EDA had found the
  post-peak decline near mono-exponential (biphasic curvature in 4/69 subjects).
- Classification: **skill_gap** (aw-structural-candidate-panel §1d / §6.2b). §1d warns a terminal positive
  CWRES trend is ambiguous between an extra compartment and a missing additive error component; the
  additive branch was tested only on the record-excluded data, where it collapsed, so the compartment branch
  won by default. §6.2b fired, and the binding response (nonlinear elimination + compartment-dropped fits)
  was done, but neither path questions the residual-pattern evidence itself. With ω²KA ≈ 2 (very large,
  as the score report confirms truth's is), FOCE-ELS population predictions/CWRES can carry linearisation
  artefacts that extra structure absorbs; the panel has no check for that.
- Suggested fix (for a maintainer): when the decisive IIV is very large (e.g. ω² > 1 on an absorption
  parameter) and an added compartment is supported only by a CWRES trend plus OFV while its own parameters
  are ill-determined and its IIV collapses, require one confirmation under a likelihood method (Laplacian /
  QRPEM) or a simulation-based check (pcVPC terminal bins) before accepting the compartment.

## absorption — FAIL (submitted transit n=8, truth first_order with lag)
- Declared confidence: **high** — a confident miss.
- Evidence at decision time: lag + first-order fitted on two footings and rejected by -2LL (1-cmt: -520.3 vs
  -558.3; 2-cmt+block: -579.8 vs -645.5, dAIC 67.8); the lag model also showed an inflated, right-tailed
  KA eta, read by every stage-2 reviewer and the Chairman as "a sharp lag forcing onset onto a gradual delay".
  The lag models' sandwich covariance step failed (non-PD Hessian) in every early fit; SEs only came from the
  Fisher-score fallback, and the final 2-cmt lag fit had condition number 2416.
- Classification: **skill_gap**, two parts.
  1. aw-submission-output §2 / CONTRACT §3.1a: "an axis may not be rated high if the losing alternative's
     own fit was degenerate (… a refused covariance step)". The lag fits' sandwich step was refused; I
     treated the Fisher-score substitute as curing that and rated `high`. It should have been `medium`
     at most. Execution error against an existing rule, made easier because the rule does not say whether a
     fallback covariance matrix counts.
  2. aw-structural-candidate-panel §5/§6: a non-nested absorption comparison (lag vs transit) was decided on
     -2LL under FOCE-ELS, where a tlag makes the objective non-smooth in the parameters and the large KA IIV
     strains the linearisation. A lag model whose Hessian is non-PD at a reproducible optimum is a hint the
     FOCE objective is unreliable for it; the panel treats the dOFV as structural evidence regardless.
- Suggested fix: (a) state in §3.1a that a covariance matrix obtained only through a fallback (Fisher-score) still counts as a refused covariance step for the high-confidence rule; (b) in the panel
  skill, when comparing lag vs transit absorption with very large absorption IIV, require the comparison to
  be confirmed under a likelihood-based method before it decides the absorption class.

## residual.model — FAIL (submitted proportional, truth combined)
- Declared confidence: **medium**.
- Evidence at decision time: all five advisors proposed combined error; the full-data fits estimated an
  additive SD ≈ 0.013 ng/mL. The EDA classified the single observation at the dose instant (ID 33, TIME 0,
  DV 0.0322) as a localized data defect, and aw-autonomous-execution §2.6 then made the record-excluded fit
  the primary one; on that data the additive SD ran to its lower bound, so proportional error was selected.
- Classification: **skill_gap** (aw-eda-pmx §1c-i + aw-autonomous-execution §2.6). A non-zero observation
  at the dose instant of an extravascular dose is exactly what an additive residual component produces at
  zero prediction; classifying it as a "defect" removed the one record that carried the additive signal and
  turned an error-model finding into a data-exclusion decision. The EDA skill itself names the right remedy
  for this record ("a fixed additive floor, identical across the panel") — the conflict with §2.6's
  exclusion rule was resolved the wrong way.
- Suggested fix: in §2.6 / aw-eda-pmx §1c, state that a positive observation at a model-predicted zero is
  not a localized defect by itself (it is consistent with additive error); require an independent
  inconsistency (dose/time ordering, duplicate, impossible value) before it is excluded.

## omega_etalvc — FAIL (bias +200%); omega_etalcl — WARN (+37%)
- Declared confidence: n/a (parameters).
- Evidence: V and CL IIV were estimated inside a CL–V block on a 2-cmt model whose peripheral compartment
  was ill-determined; the CL–V block gave dOFV 32.6.
- Classification: **skill_gap**, downstream of the n_cmt / absorption misses (the central-volume IIV absorbs
  structure the wrong disposition/absorption model leaves). No separate fix beyond the two above.

## theta_ka, theta_alag1, omega_etalka — MISSING
- Consequence of the absorption miss (the transit model has no KA or lag). The discarded lag fits had
  estimated these quantities; they are not part of the submission. Same classification as absorption.

## PASS axes worth noting
- elimination linear PASS, declared **low** (single dose level; saturable candidate degenerated) — correct but
  hedged, as intended. theta_cl PASS (+1.9%), theta_vc PASS (-15.8%), sigma_prop PASS (-20.9%).
