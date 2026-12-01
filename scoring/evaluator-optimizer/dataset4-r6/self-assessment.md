# Self-assessment: evaluator-optimizer / dataset4-r6

Score: structural 5/7 (n_cmt FAIL, absorption FAIL); parameters 2 PASS / 2 WARN / 2 FAIL / 3 MISSING.
Submission is final; nothing in `output/` was changed after scoring.

**Headline:** the structure the score report names as truth (1-cmt, first-order absorption with a lag) is
exactly what iteration 1 fitted. That fit converged to the same optimum from two starts. Its estimates
sat close to the truth values the report quotes: CL/F 26.5, V/F 104.9, Tlag 0.210 h, ω²Ka 2.14; Ka 4.78
was 36% low. It was never selectable, because the RsNLME plausibility gate rejected it when the numerical
Hessian was indefinite. The score-based SEs had computed cleanly: every RSE was ≤ 33%. Every later
decision moved away from it. The miss was produced by the loop: the usability gate, the Evaluator's
reading of the residual trend, and the absorption switch. The data did not hide the answer.

## n_cmt — FAIL (truth 1, submitted 2)
- **Declared confidence:** high.
- **Evidence at decision time:**
  - 2-cmt beat its matched 1-cmt under both absorption models: B′ vs C Δ-2LL -33.6 (transit); A vs iter1 -20.7 (FO+Tlag).
  - Only the 2-cmt fits removed the late-phase CWRES-vs-TIME trend (+0.45 to +0.5 at 8–9 h).
  - Against that: the EDA showed no curvature in the terminal log-slope (2→4, 4→6, 6→8 h slopes -0.206/-0.211/-0.230). The Generator raised this in iterations 2 and 3.
  - Peripheral IIV was not identifiable on V2 or Q (99.6% / 93.5% shrinkage).
- **Classification:** `skill_gap`.
  - The late positive CWRES trend was read as a missing disposition phase. It came from a 1-cmt model with very large absorption-rate variability (ω²Ka ≈ 2.1–2.4 on the log scale). In that regime, FOCE-family linearization of a strongly nonlinear random effect can leave a systematic CWRES-vs-TIME trend, and an extra compartment absorbs it as a likelihood gain.
  - The extra compartment had two warning signs that its variability was not data-supported: its IIV collapsed on both V2 and Q, and the EDA slopes contradicted a slower phase. Both were overridden by the ΔOFV and CWRES read.
  - The `high` rating followed `aw-submission-output` §2's rule as written ("alternative fitted and rejected on a clear margin"). The rule does not account for a margin that can come from an approximation artifact.
- **Suggested fix (for maintainer triage):**
  - In `aw-structural-candidate-panel` §1d / §6.2b and `nm-eo-evaluate`: when an added compartment's IIV collapses AND the EDA shows no terminal-slope curvature, treat a late CWRES trend under large absorption IIV (ω² > ~1) as ambiguous between an extra compartment and an estimation-approximation artifact.
  - Require a cheap discriminator before crediting the compartment: a VPC/QPC of the 1-cmt fit, or a Laplacian refit.
  - Cap `n_cmt` confidence at `medium` when the added compartment carries no identifiable IIV.

## absorption — FAIL (truth first_order with lag, submitted transit n=3)
- **Declared confidence:** medium.
- **Evidence at decision time:**
  - Transit beat FO+Tlag by about 40–54 AIC under both dispositions, and FO+Tlag was usable as 2-cmt (A, A′).
  - In iteration 2 the Evaluator chose transit partly to make the likelihood smooth for the Hessian, which explicitly targeted the gate rather than the data.
  - The transit MTT (0.47–0.57 h) is close to the lag plus 1/Ka mean absorption time; a gamma-shaped delay can mimic a lag.
- **Classification:** `skill_gap`.
  - The gate's `no SEs → unusable` rule treats an indefinite numerical Hessian caused by a lag time's non-smooth likelihood as model failure. Score-based SEs were available and well-behaved.
  - Within the 1-cmt disposition, the loop never tried a usable lag model, e.g. IIV on Tlag or a smooth lag reparameterization.
  - A large AIC gain for transit over lag is also expected when ETA(Ka) is huge, because transit spreads the delay.
- **Suggested fix (for maintainer triage):**
  - In `aw-rsnlme-execution` §4b / `fit_candidate.R`, consider a distinct quality flag such as `hessian_failed_score_se_available`, so the Evaluator can weigh a Tlag fit on score-based SEs instead of treating it as unusable.
  - In `nm-eo-evaluate`, require that a structure rejected only on the gate is re-tried in a gate-passing form before it is displaced by a different mechanism.

## Parameters
- **theta_vc — WARN (-22.6%).**
  - Declared confidence: n/a.
  - The central V1 (87.4 L) is not comparable to a single-compartment V. V1 + V2 = 113.6 L is close to the truth value the report quotes (112.8).
  - **Classification:** consequence of the n_cmt `skill_gap` above.
- **omega_etalvc — FAIL (+229.6%).**
  - IIV on the split central volume is inflated because it absorbs variability a single volume would carry.
  - **Classification:** consequence of the n_cmt miss (`skill_gap`).
- **omega_etalcl — WARN (+32.8%).**
  - Modest over-estimate; plausibly redistributed variability from the mis-specified disposition.
  - **Classification:** `well_calibrated_miss`, within the noise expected at N = 74.
- **sigma_add_2 — FAIL (+81.3%).**
  - The absolute values are tiny (variance 2e-4 vs 1e-4) and the estimate's own RSE was 49.9%.
  - Few observations sit near the additive floor; the profile's lowest DV is 0.028 ng/mL.
  - **Classification:** `data_limitation`. The additive component is weakly identified from this design, which is also why residual confidence was declared `low`.
- **theta_ka, theta_alag1, omega_etalka — MISSING.**
  - No counterpart exists because absorption was declared as transit.
  - **Classification:** consequence of the absorption `skill_gap`.

## Loop attribution
- **The Evaluator demanded the wrong probe.** It required 2-cmt in iteration 1 and transit for Hessian smoothness. It never demanded a gate-passing form of the 1-cmt lag model.
- **The budget did not bind.** The loop ended on ACCEPT at iteration 3 of 3 with 11 of 30 fits used. The miss is not a budget exit.
- **The persistent Evaluator held its commitments consistently** (pre-committed adoption rules, promise ledger). That consistency carried the iteration-1 misreading through to the end.
