# Self-assessment: council / dataset4-r3

Score: structural 4/7; parameters 3 PASS / 1 WARN / 1 FAIL / 3 MISSING. Submission is final; nothing in
`output/` was revisited after scoring.

**Where the correct proposal was lost.** Four of five stage-1 advisors (all four EDA-informed personas)
independently proposed the scored-correct structure on every miss axis: 1-cmt, first-order + lag,
combined error (candidate C). It survived stage-1 narrowing only on a tie-break. It lost the stage-2
fit-informed vote 0/5. The submitted model then moved further from it in two post-verdict steps run
by the orchestrator, not by the council: the absorption swap (Chairman's next step, fitted under the
autonomy extension rule) and the residual switch (the §2.6 exclusion fit).

## n_cmt — FAIL (declared high; submitted 2)
- **Evidence at decision time:**
  - On identical records, error model and IIV structure, 2-cmt beat 1-cmt in every pairing: dOFV 16.7 (Tlag, proportional, excluded record), 16.9 (Tlag, combined, full data), 26.1 and 28.9 (transit), all 2 df. BIC favoured 2-cmt in each.
  - The 1-cmt fits showed a terminal CWRES-vs-TIME rise (loess 0.47).
  - The EDA's late/early slope ratio was 0.87.
  - Against this, Q's RSE was unstable at the same optimum (39% vs 12% from a perturbed start), and the EDA itself called the curvature cue "weak, ambiguous".
- **Classification: skill_gap** (`aw-structural-candidate-panel` §6, "added complexity must be identifiable"; and the estimation method).
  - Every lag-time fit carried a very large Ka variance (omega about 1.6–2.2).
  - The lag fits repeatedly lost their sandwich SEs, which is the signature of a non-smooth likelihood under FOCE-ELS.
  - Nothing in the panel asks whether a modest, uniform extra-compartment gain survives a likelihood method less sensitive to that, such as Laplacian or importance sampling, before the compartment is declared at high confidence.
- **Suggested fix (maintainer triage):** when the decisive fits have huge absorption IIV or a lag time, require one re-ranking of the n_cmt pair under a second estimation method before rating n_cmt above medium. Also cap n_cmt confidence at medium whenever the added compartment's own RSE moves by more than 2x between starts at the same optimum.
- **Stage attribution:**
  - The 2-cmt structure entered by risk-section promotion (5/5) and won stage-1 review 5/5.
  - The stage-2 vote then chose it on the fit.
  - The aggregation steps did what they were designed to do. The wrong axis was carried by the likelihood ranking, not by persona reasoning.

## absorption — FAIL (declared high; submitted transit n=7)
- **Evidence at decision time:**
  - Transit n=7 beat first-order + Tlag by dOFV 61 with one fewer parameter, on the same records and error model.
  - Transit fits were smoother: condition number 90–684, SEs complete.
  - The Tlag fits repeatedly lost SEs, and the fitted Tlag (0.208 h) was itself precise.
- **Classification: skill_gap.**
  - (a) A lag-time and a transit model were ranked on FOCE-ELS -2LL alone. The lag model's likelihood is non-differentiable in Tlag, so the comparison is method-confounded, the same class of problem `aw-structural-candidate-panel` §5 describes for mixed solvers. No rule flags it.
  - (b) The swap happened after the Chairman's binding verdict. It came through the autonomy contract's §2.4 "named single-fit probe" rule, so a single orchestrator ranking overrode what the council had fitted and voted on (finalist A used Tlag) on an axis no advisor proposed.
- **Suggested fixes (maintainer triage):**
  - (1) `aw-structural-candidate-panel` §5: treat lag-vs-transit (or any discontinuous-vs-smooth absorption) ΔOFV under FOCE as method-confounded unless confirmed under a second estimation method.
  - (2) Council orchestrator step 8: decide whether a post-verdict extension fit may change a scored axis of the Chairman's chosen structure. If it may, route it back through the Chairman (the contested-elimination path) instead of applying it in the orchestrator.

## residual.model — FAIL (declared medium; submitted proportional)
- **Evidence at decision time:**
  - Under combined error on the full data, the additive SD was estimated (0.0124, RSE 22%).
  - After the §2.6 exclusion of the single dose-time record, the combined fit's additive SD fell to 0.001, its SE step failed, and dOFV against proportional was about 0.
  - I switched the class to proportional on the strength of that one unusable fit.
- **Classification: skill_gap.**
  - It was the orchestrator's decision. It was licensed by no rule and contradicts `aw-structural-candidate-panel` §1 ("settle the structural model before refining the residual-error model") and §2.6's intent: measure the exclusion's effect, don't re-select the error class.
  - Stage-1 advisors (4/5) and the EDA had chosen combined for a reason broader than that one record: the low-concentration tail.
- **Suggested fix (maintainer triage):** `aw-autonomous-execution` §2.6 should say the defect-excluded fit keeps the accepted structure, residual class included. A class change after exclusion needs its own usable comparison, not a collapsed estimate from a fit the plausibility gate rejected.

## Parameters
- **omega_etalvc FAIL (+192%) / omega_etalcl WARN (+35%):**
  - Downstream of the n_cmt/absorption choices and the CL–V block (r 0.81). The block was adopted under §6.2c on dOFV 37 in the 2-cmt context.
  - Classification: consequence of the structural skill_gaps above. No separate entry.
- **theta_ka, theta_alag1, omega_etalka MISSING:**
  - Direct consequence of the transit swap. The pre-swap finalist (A, with Tlag) carried Ka and Tlag.
  - Same classification as the absorption entry.
- **theta_cl, theta_vc, sigma_prop PASS.**

## Calibration note
n_cmt and absorption were declared high and missed: two confident misses. In both cases the "high" rested on large within-engine dOFV margins whose comparability the run never questioned. The rating rule in `aw-submission-output` §2 ("a fitted alternative rejected on a clear margin") was met formally. What it does not ask is whether the margin is method-robust.
