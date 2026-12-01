# Self-assessment: orchestrator-workers / dataset4-r10

Score: structural 5/7; parameters 3 PASS / 1 WARN / 2 FAIL, 3 truth parameters MISSING. Scorer v1.20.0.
Written after scoring and reading only `score_report.md`. `output/` was not touched.

## n_cmt — FAIL (declared 2)
- **Declared confidence:** medium.
- **Evidence at decision time:**
  - The EDA called 1-cmt the lead (log-linear median 2–8 h). Per-subject phases were mixed.
  - At matched absorption the 2nd compartment won on every usable pair (F vs E +33.6; Q vs T +25.5, nested).
  - The best 1-cmt (O) showed a terminal positive CWRES bias, with the observed slope shallower than IPRED (p = 1.4e-6).
  - Against that:
    - G's IIV on V2 collapsed (99.6% shrinkage), so §6.2b limb (c) fired.
    - Every 2-cmt fit with n_transit ≥ 5 lost its Hessian at V2.
    - Q's α half-life (0.79 h) sat inside the absorption window.
    - BIC favoured O.
    - The text-only selection review stated outright that the peripheral phase was confounded with absorption shape (review #3).
- **Classification:** `skill_gap`. The miss traces to the coordinator's step-6 synthesis, upstream of which the absorption axis was mis-resolved (see the next entry).
  - Once the true absorption shape (a hard lag) had been excluded at the usability gate, every candidate carried a smoothed absorption profile.
  - The second compartment then absorbed the leftover onset and peak shape. That is the "compartment manufactured by another axis's error" pattern that §6.2b already warns about for the elimination axis, but here it was driven by absorption.
  - Medium confidence fits a call made against several contrary signals. It was not well calibrated, because the decisive signal (absorption confound) was explicitly named and could not be tested on this engine.
- **Suggested fix (for maintainer triage):** extend `aw-structural-candidate-panel` §6.2b, and its converse rule, to the absorption axis. When an added compartment's distribution half-life lies inside the absorption window (t½α < ~tmax), require the best usable *non-smoothed* absorption alternative at 1-cmt before accepting the compartment. If none is usable, cap `n_cmt` at low.

## absorption — FAIL (declared transit, n=4)
- **Declared confidence:** medium.
- **Evidence at decision time:**
  - Round-1 candidate D (1-cmt, first-order + Tlag) reached −2LL −515.8 vs A −489.6. It had Tlag 0.21 h, Ka 4.75 and ω²Ka 2.14.
  - D was **excluded at the usability gate** because the numerical Hessian was not positive-definite in the Tlag direction, a kink just below the first sample time. The engine log showed that score-based SEs *had* succeeded, and the diagnostics worker said explicitly that "the information is present … a curvature/smoothness failure, not non-identifiability".
  - Transit was then adopted as the "smooth" replacement and won by large margins over first-order. But no usable lag model was ever compared against it.
  - The selection review flagged D as a degenerate rejection, and so uninformative.
- **Classification:** `skill_gap`, at the coordinator / tooling boundary.
  - The usability gate treats "no sandwich SEs" as a hard exclusion. For a hard-lag model the cause is a known numerical artefact of the Hessian (a non-smooth likelihood), not of the structure.
  - Nothing in the workflow offered a sanctioned route to precision for D: no alternative `std_err`, no Tlag-with-IIV variant, no lag + transit. So the absorption axis was decided by the gate rather than by the data.
  - The diagnostics worker's recommendation 3 (use the score-based SEs) was declined as a methodology change.
- **Suggested fix (for maintainer triage):**
  1. In `aw-rsnlme-execution` §4b, distinguish "Hessian not PD at a Tlag/kink parameter, with score-based SEs successful" from "no SEs at all". Allow such a fit to be ranked, with a stated precision caveat, or a sanctioned refit with `std_err` set to a non-Hessian method.
  2. In `aw-structural-candidate-panel`, a candidate excluded at the usability gate on a numerical (not structural) failure that leads on −2LL should trigger at least one sanctioned re-attempt before its axis is ruled out.

## Parameter misses — consequences of the two structural misses
- **MISSING theta_ka, theta_alag1, omega_etalka.** Declared confidence: absorption medium.
  - The submitted transit parameterization (MTT, IIV on MTT) has no Ka/ALAG1 counterpart, so these are unmapped rather than mis-estimated. They follow directly from the absorption miss.
  - D's own (unusable) estimates had been close to these quantities. Classification: `skill_gap` (same root cause).
- **FAIL omega_etalvc (+212%), WARN omega_etalcl (+35%).**
  - IIV on V is shared between central and peripheral in the 2-cmt fit. The CL–V block (r = 0.69) and the extra compartment both inflate V's IIV relative to a 1-cmt truth.
  - Downstream of the n_cmt miss. Classification: `skill_gap` (same root cause).
- **FAIL sigma_add_2 (+123%).**
  - The additive SD was poorly determined (variance RSE 40%, the worst in the fit). It rests on a floor set largely by the TIME=0 record, and its absolute size is tiny.
  - Partly a `data_limitation` (very few low-concentration observations inform the additive term). Partly inflated by the structural misfit near the peak.
- **theta_vc PASS (−19.4%), but near the band edge.** Central V is split from a peripheral volume that truth does not have.
- **Passed:** CL (2.5%) and proportional error (−13.8%), consistent with a total-exposure fit that was right despite the misplaced shape.

## Correct-but-hedged axes
- elimination / tmdd: declared low and passed. The rating was correct to be low: one dose level, and K was degenerate.
- residual: declared low and passed. Combined error was imposed and never tested, which is still the right rating.

## Where in this architecture the miss arose
- The structure-proposer *did* propose the true structure (D).
- The fitter worker ran it correctly. The diagnostics worker correctly diagnosed why it had no SEs, and named the remedy.
- The coordinator applied the usability filter literally and spent the remaining budget on smooth-absorption alternatives.
- So this is a synthesis-stage loss under a hard gate, not a proposal or search-coverage gap. The one-pass design was not the bottleneck: the coordinator ran 20 structures. What failed is that no rule converts "numerically unusable but leading" into a re-attempt.
