# Self-assessment: orchestrator-workers / dataset4-r1

**Score:**
- Structure: 5/7. `n_cmt` and `absorption` FAIL.
- Parameters: 2 PASS, 2 WARN, 2 FAIL, 3 MISSING.
- Scorer: 1.20.0.

The submission is final; nothing in `output/` was changed after scoring.

**Summary.** The two structural misses trace to one decision, made inside the coordinator's own
synthesis (step 6). Candidate C, first-order absorption with a lag time on 1-cmt, matches the
structure the score report names. C was fitted in the first batch, and its −2LL was 26.2 better than
the first-order base A for one extra parameter. The plausibility gate then refused it because the
sandwich SE step failed, with ω²(Ka) at 2.10. It was never re-fitted.

From then on every follow-up went to the transit branch. A second disposition compartment was then
accepted on top of a transit chain. The selection review had flagged that compartment as possibly
absorbing absorption-phase misfit.

## Structural axes

### n_cmt — FAIL (truth 1, submitted 2)
- **Declared confidence:** medium.
- **Evidence at decision time:**
  - The EDA saw a mono-exponential decline from 2 to 8 h (slopes −0.21, −0.21, −0.23 /h).
  - With transit absorption and a Cl–V block, 2-cmt (L) beat 1-cmt (J) by −29.2 for 2 df. Q and VP
    had RSEs of 18% and 12.5%.
  - IIV on VP gave 85.8% shrinkage (N), and the 3-cmt model was degenerate (Q).
  - Step 4a's reviewer listed "2nd compartment absorbing absorption-phase misfit" as an untested
    assumption (item 7). It also listed a lag time on the 2-cmt structure (item 6).
  - The single 4a extension was spent on parallel MM elimination (S), not on the absorption
    question.
- **Classification: skill_gap.**
  - `aw-structural-candidate-panel` §6.2b treats unexplained curvature as compartment versus
    nonlinear elimination. It has no branch for compartment versus **absorption misspecification**,
    so the binding rule sent the run to test MM, an axis that is untestable on one dose level.
  - The second compartment was only ever compared within the transit family. It was never compared
    against the best lag-time model.
  - The medium rating was partly calibrated: the hedge was right and the call was wrong.
- **Suggested fix (maintainer triage):** extend §6.2b, or the step-4a extension priority, so that:
  1. A compartment gained on top of an absorption model that itself won on the early phase is
     re-tested on the strongest rival absorption model before acceptance.
  2. The 4a extension slot is not spent on an axis the design cannot identify.

### absorption — FAIL (truth first_order with a lag, submitted transit n=5)
- **Declared confidence:** medium.
- **Evidence at decision time:**
  - C (first-order + Tlag) was fitted in batch 1: −2LL −515.76, Tlag 0.21 h, ω²(Ka) 2.10.
  - The plausibility gate marked C unusable because no SEs were produced (non-positive-definite
    Hessian). The fitter brief classifies that as a statistical rejection with no retry.
  - D (transit n=3) then beat C by 38.6 with one fewer parameter. The transit branch received 13
    further fits; the lag branch received none.
  - The EDA had explicitly cued "lag-time or transit" (10 subjects with delayed onset).
  - A huge Ka IIV with a short lag is exactly the profile a transit chain with broad MTT IIV can
    mimic. Nothing in the run tested lag + Ka-IIV against transit + MTT-IIV on equal footing:
    the block was never put on C, a perturbed start was never tried on C, and Tlag never had IIV.
- **Classification: skill_gap.** Two places share it:
  - **The plausibility gate's policy.** "No SEs → unusable → excluded from ranking, no retry" put a
    candidate with a −26 improvement out of contention after one start. §5a's perturbed re-fit is
    given only to usable candidates.
  - **The coordinator's synthesis.** It is the one stage this architecture leaves unchallenged, and
    it extended only the branch that was already winning.
- **Suggested fix:**
  - A candidate refused only for a missing covariance step, whose −2LL beats a usable rival on the
    same axis, should get one §5a perturbed re-fit, or a reduced-IIV variant, before it is dropped.
  - Each absorption hypothesis the EDA cued should receive the same IIV refinements (block, IIV on
    the delay parameter) as the leader before the axis is closed.

## Parameters

| Parameter | Verdict | Declared confidence (relevant axis) | Note | Classification |
|---|---|---|---|---|
| theta_ka, theta_alag1, omega_etalka | MISSING | absorption: medium | Consequence of the absorption miss: the transit chain has no KA or lag parameter. | skill_gap (same root as absorption) |
| omega_etalvc | FAIL (+226%) | n_cmt: medium | V's IIV was inflated in a model with a Cl–V block (r 0.67) and a split central/peripheral volume. The extra disposition and IIV structure absorbed between-subject variability that truth places in absorption (the Ka IIV is large in truth). | skill_gap (follows n_cmt/absorption) |
| omega_etalcl | WARN (+43%) | — | Same mechanism, smaller. | follows the above |
| sigma_add_2 | FAIL (+230% on the variance; an SD ≈ 1.8× truth) | residual: low | The additive SD (0.018) is inflated. A small absolute additive term is weakly identified: its RSE on the variance scale is 44%. It is also the term most likely to absorb early-phase misfit. The residual **class** was correct. | well_calibrated_miss |
| sigma_prop_1 | WARN (−28%) | residual: low | The proportional CV (17%) is below truth's. Misfit shared with the inflated additive term. | well_calibrated_miss |

Elimination (linear, declared low) and residual class (combined, declared low) PASSED; both were
correct but hedged. Elimination was untestable by design, and the residual axis was never
exercised, which is why both were rated low.
