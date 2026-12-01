# Self-assessment: evaluator-optimizer / dataset4-r2

Score: structural 5/7; parameters 2 PASS / 2 WARN / 2 FAIL, 3 truth parameters MISSING (no
counterpart in the submission). Submission is final; nothing in `output/` was changed after scoring.

## Headline
The loop's **iteration-1 model already had the scored structure** (1-cmt, first-order absorption
with lag time, linear, combined error, IIV on CL/V/Ka). It converged (RetCode 2) to estimates in
the region later scored (CL 26.5, V 104.6, Tlag 0.21, omega2 Ka 2.16). It was rejected for two reasons:
- RsNLME could not produce standard errors for it (numerical Hessian failed), so the plausibility
  gate marked it `usable: no`.
- A positive terminal CWRES trend that the Evaluator read as a second disposition phase.

Every subsequent move followed from those two readings. The miss is therefore not "the Evaluator
never demanded the right probe". The loop **rejected the right model on a usability gate**, and then
**accepted a spurious extra compartment** whose own IIV collapse (96% shrinkage) was the textbook
wrong-axis signal. The Evaluator waived its guard on that signal because the guard's prescribed
alternative (Michaelis–Menten elimination) was implausible. The guard named the wrong fallback; the
right one would have been to remove the compartment.

## Axis entries

### `n_cmt` — FAIL (declared `high`) — confident miss
- **Evidence at decision time:**
  - 1-cmt was fitted and lost on ΔOFV under both absorption models: −20.9 with 3 df under
    FO + lag (both fits unusable), and −33.5 with 2 df under transit (both usable).
  - In both 1-cmt fits, CWRES vs TIME showed a terminal positive trend of +0.3 to +0.5 at 7–9 h.
  - The EDA showed a shallower late slope in 41/57 subjects.
- **Evidence against at decision time:**
  - In iteration 2 the peripheral compartment's own IIV collapsed (omega2 V2 0.007, 96% shrinkage).
  - Sampling covered only about 3 half-lives.
  - The Generator itself flagged peripheral non-identifiability as its biggest risk.
- **Why it survived:**
  - The ΔOFV and the terminal CWRES trend, which drove the call, were measured against 1-cmt fits
    whose absorption block was misspecified or under-flexible. The −33.5 was under a transit chain
    with no lag, and the −20.9 was under a fixed lag whose fit failed SEs.
  - With very heterogeneous absorption (the scorer's own omega2 Ka figure is above 2), a mis-shaped
    absorption model leaves curvature after the peak that a peripheral compartment then absorbs.
    That is the "curvature is not by itself evidence for an extra compartment" trap, here caused
    by absorption rather than elimination.
  - I rated `high` on the ΔOFV margins, but the losing alternative's fit under the true absorption
    model (iter1) was degenerate: it had no SEs. By `aw-submission-output` §2 that bars `high`.
    I applied that rule to `absorption` but not to `n_cmt`.
- **Classification:** `skill_gap`.
  - **Calibration error:** the "losing alternative's own fit was degenerate" rule should have
    capped `n_cmt` at `medium`.
  - **Methodology gap (`aw-structural-candidate-panel` §6.2b, and the `nm-eo-evaluate` hard
    precondition):** when an added compartment's own IIV collapses, the only prescribed probe is
    nonlinear elimination. There is no instruction to refit the reduced model with the absorption
    fix carried over. The usable transit-n=4 1-cmt sibling was never fitted; only n=2 was.
  - **Suggested fix:** when the §6.2b signature fires, also require the parent (fewer-compartment)
    structure to be refitted with every non-disposition change carried over (here, the absorption
    revision), and compare at matched absorption complexity.

### `absorption` — FAIL (declared `medium`)
- **Evidence at decision time:**
  - First-order + Tlag fits failed SEs twice (Hessian/Cholesky), with omega2 Ka 1.4–2.2. Usable only
    once omega2 V2 was dropped (comparator B), at ΔAIC +63 vs transit n=4.
  - Transit gave usable, well-conditioned fits. Under transit, −2LL kept falling as n rose, toward a
    sharper, lag-like input (n ≥ 5 unusable).
- **Why it was missed:**
  - Transit was chosen because the lag model would not produce standard errors, not because it fitted
    worse. The ΔAIC +63 compares B (2-cmt + lag) with 2-cmt transit n=4, so it measures the lag model
    inside an already-wrong disposition.
  - The monotone n-profile toward a sharp delay was itself a signature of a true lag time. I noted
    it ("input may be sharper/lag-like than n=4") and rated `medium` instead of `high`.
- **Classification:** `skill_gap` (tooling-driven).
  - The RsNLME arm's usability gate treats "no standard errors" as disqualifying. The scored
    structure (fixed lag plus a very large Ka IIV) is exactly the case where the FOCE-ELS numerical
    Hessian fails, because of the lag discontinuity.
  - The loop had no sanctioned way to get a usable fit of the lag model: no Tlag-with-IIV variant,
    no alternative SE method (e.g. Hessian-only or non-sandwich), no `std_err` fallback.
  - **Suggested fix (for `aw-rsnlme-execution` §4b and `run_rsnlme.ps1`):** when a converged fit
    fails only the SE step, retry the covariance step once with an alternate method
    (`std_err: Hessian` / auto-detect, or a finite-difference step change) before declaring
    `usable: no`. The gate should distinguish "estimates implausible" from "SE step failed on
    plausible estimates".
- **Partly `well_calibrated_miss`:** declared `medium`, with the lag-like n-profile disclosed as the
  reason.

### Parameters
- **`theta_vc` WARN (−21%):** V1 of a 2-cmt model compared against a 1-cmt V. The submitted V1 + V2
  (≈ 113 L) is close to the 1-cmt V scale. A structural consequence of the `n_cmt` miss
  (`skill_gap`, as above).
- **`omega_etalvc` FAIL (+204%) and `omega_etalcl` WARN (+32%):**
  - Extra variability absorbed by CL/V IIV because absorption variability was moved from Ka
    (truth omega2 Ka is very large) into MTT with a different shape.
  - Downstream of the absorption miss (`skill_gap`).
- **`sigma_add_2` FAIL (+123%):**
  - The additive SD is 0.015 vs a truth SD of about 0.010, on a variance scale that doubles any
    SD-scale bias. Partly structural misfit pushed into residual error, partly limited information:
    one t=0 record and few low concentrations.
  - `data_limitation` / `well_calibrated_miss`. The additive variance RSE was the worst in the fit,
    at 30%.
- **`theta_ka`, `theta_alag1`, `omega_etalka` MISSING:**
  - No counterpart, because the submission used transit absorption.
  - Iteration 1's unusable fit had Ka 4.8, Tlag 0.21 and omega2 Ka 2.16, which would have mapped.
  - Same root cause as `absorption` (`skill_gap`).

### Confidence calibration notes
- `elimination` and `tmdd` were declared `low` and turned out right. That is correct-but-hedged, as
  the rule requires for untested axes.
- The confident miss on `n_cmt` (`high`, wrong) is the calibration failure in this run.

## Was the miss the Evaluator's demand or the budget?
Neither. Budget never bound (12 of 30). The Evaluator demanded the right *kind* of evidence: usable
SEs and a resolved CWRES trend. But it read a terminal CWRES trend in a fit with a broken absorption
block as a disposition signal. When its own wrong-axis guard fired, it substituted a different waiver
instead of testing removal of the compartment. Persistence worked as designed: it held the Generator
to every demand. That is part of the failure, because it also held to its iteration-1 reading of the
terminal trend.
