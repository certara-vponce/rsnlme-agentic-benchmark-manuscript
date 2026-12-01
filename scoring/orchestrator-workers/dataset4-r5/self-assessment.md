# Self-assessment: orchestrator-workers / dataset4-r5

Score: structural 5/7; parameters 2 PASS / 2 WARN / 2 FAIL, 3 MISSING. Submission final; nothing in
`output/` was revisited.

Root cause shared by every entry below: the submitted model (2-cmt, Savic transit n=5) is not the
generating structure. The scored structure (1-cmt, first-order absorption with a lag time) is the
shape of candidate **D-1cmt-oral-comb-tlag**, which was in the proposer's first panel. D's point
estimates (Tlag 0.210 h, ω²Ka 2.16) sit close to the values the score report quotes for truth
(alag1 0.2144, etalka 2.3798). D was excluded from ranking because the engine's usability gate
marked it `usable: no` — no standard errors, Hessian not positive definite in the nKa direction —
and a perturbed start reproduced the same optimum with the same failure.

## n_cmt — FAIL (declared medium)
- **Evidence at decision time:** 2-cmt beat 1-cmt at every matched absorption form (B vs A −22.0;
  F vs E −35.1). Against that: the EDA called 1-cmt (log-linear 2–8 h); the diagnostics workers for B
  and P said t½α (0.75–1.04 h) overlapped absorption and the second compartment "may be absorbing
  absorption misfit"; IIV on V2 collapsed to 99.4 % shrinkage (I); the step-4a review listed this
  confound as untested assumption 1.
- **What went wrong:** every 2-vs-1-cmt comparison was made inside absorption families (first-order
  without lag, transit) that cannot produce the true onset. In those families the peripheral
  compartment absorbed the onset misfit. The one comparison that would have exposed it — the
  1-cmt lag model against 2-cmt alternatives — was never ranked, because D was gated out.
- **Classification:** `skill_gap`. In `aw-rsnlme-execution` §4b and `aw-structural-candidate-panel`
  §4 and §6.1, "no SEs" counts as unusable and unusable fits are filtered out. Nothing separates a
  standard-error *method* failure on a plausible optimum from a degenerate fit. D had finite,
  plausible estimates on two starts, and the engine logged "Score based std error successful".
  - **Suggested fix (maintainer triage):** add a sanctioned, non-estimating SE re-computation (a
    Hessian or Fisher-score method) for a fit whose only flag is a failed sandwich step. Rank such a
    fit at least as a sensitivity comparator instead of discarding it.
- The rating of medium was reasonable on the evidence. The diagnostic signal against the 2-cmt
  claim existed and was recorded, so this is a partly calibrated miss.

## absorption — FAIL (declared high: a confident miss)
- **Evidence at decision time:** at matched compartment count, Savic transit beat first-order and
  2-cmt first-order + Tlag (P −606.88 vs S −536.72). The relevant rejected alternative, 1-cmt +
  Tlag (D), was degenerate under the gate: refused covariance step, extreme ω²Ka.
- **What went wrong:** `aw-submission-output` §2 says an axis may not be rated `high` when the losing
  alternative's own fit was degenerate. I rated absorption high on the strength of S, a usable
  2-cmt + Tlag fit. But the Tlag hypothesis was only tested cleanly in the wrong compartment count,
  and its 1-cmt test was the degenerate one. The step-4a reviewer named D as degenerate and I did not
  carry that into the rating.
- **Classification:** `skill_gap`, located in the coordinator's step-6 synthesis (my own
  calibration), not in a worker.
  - **Suggested fix:** make the high-rating veto mechanical. When the step-4a review names a
    rejected alternative on an axis as degenerate, that axis is capped at medium in `structure.yaml`.
- A second contributing factor, for maintainer review: across absorption families the ranking was
  driven by −2LL gaps of 70–90 units, in favour of the misspecified family. With ω²Ka ≈ 2 under
  FOCE-ELS, the likelihood approximation for the lag model may itself be poor. That is a hypothesis,
  not a measured fact (see run-findings A2).

## theta_vc — WARN (−20.2 %)
Consequence of the n_cmt miss: distribution volume was split between central V (90) and V2 (24).
Classification: follows the structural miss (`skill_gap` above). No separate cause.

## omega_etalcl — WARN (+34 %); omega_etalvc — FAIL (+231 %)
- The submission has no IIV on Ka. Onset variability that truth carries in ETA-Ka (variance 2.38) was
  partly absorbed into IIV on V and CL, and into the MTT eta.
- Classification: follows the structural miss. No separate cause.

## sigma_add_2 — FAIL (+199 %)
- The additive SD was inflated. It carries early-time misfit and the ID 33 TIME-0 record under the
  wrong absorption model. The selection review flagged the residual model as untested (assumption 10).
- Classification: `well_calibrated_miss` for the residual class, which passed and was declared low.
  The SIGMA value itself follows the structural miss.

## MISSING — theta_ka, theta_alag1, omega_etalka
- No counterparts in a transit model. Same root cause as absorption.

## Declared-low axes that passed
elimination, tmdd and residual were declared low and were right ("correct but hedged"). Elimination
and tmdd were untestable by design on a single dose level. Residual was never varied.

## Where the miss traces in the pipeline
- **Structure-proposer:** the 1-cmt + Tlag candidate (D) was in the first batch. The proposer's
  panel was fine.
- **Fitter/diagnostics workers:** they reported D correctly. The D worker recommended a non-sandwich
  SE method and an eta on Tlag, and neither was acted on.
- **Coordinator synthesis:** treated the gate as final for D and spent the extension budget chasing
  −2LL through the transit family: 8 runs on the stage-count profile, 10 on confirmations. That is the
  one-pass architecture's blind spot. Nothing challenged the decision to abandon the lag family
  until the step-4a review, which arrived after the budget was gone.
