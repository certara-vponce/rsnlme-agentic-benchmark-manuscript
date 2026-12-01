# Self-assessment: orchestrator-workers / dataset2-r1

Scorer 1.20.0. Structural recovery 7/7. Parameters 5 PASS / 0 WARN / 0 FAIL / 0 UNSCORED; worst
|bias| 18.9 %. No scored axis is WARN or FAIL, so there is no per-axis miss to classify. The entry
below covers the one thing the score report does flag: **5 of 10 truth parameters MISSING**, with
the submission's VMAX/KM unmapped.

## MISSING: the five target-binding parameters named in the report (`theta_t0`, `theta_kdeg`, `theta_kint`, `theta_kon`, `theta_koff`)

- **Axis:** parameter coverage on the TMDD mechanism. The structural flags `tmdd.present` and
  `elimination: mixed` both PASSed. The report shows the parameters truth uses for that mechanism
  have no counterpart in a Michaelis–Menten approximation, and VMAX/KM map to nothing in truth.
- **Declared confidence going in:** `tmdd: medium`. The `basis:` named the reason: a residual
  dose-nonproportionality that no engine-available form could test (no QSS or full-TMDD option).
- **Evidence available at decision time:**
  - The final-choice VPC put the 100 mg observed median above simulation in all 13 bins (ratio
    1.12–1.62) and the 1 mg median below.
  - The EBEs of CL and V trended with log dose (p 0.045 / 0.022).
  - The step-4a selection review (B1) named "one saturable path captures all the dose nonlinearity"
    as an untested assumption. It noted that a dose trend on V as well as CL looks like target
    binding.
  - Against that, `aw-structural-candidate-panel` §1a says not to put full TMDD in a panel, because
    its parameters are not identifiable from free-drug-only data. The RsNLME spec also has no TMDD
    form, so fitting it would have needed hand-written PML.
- **Classification: `well_calibrated_miss`, with a `data_limitation` component.** The mechanism was
  recognised and declared. The workflow fitted the reduced form the methodology prescribes, at the
  confidence its own unexplained diagnostic warranted. The parameters truth carries for the full
  mechanism are, per the panel skill, generally not identifiable from free-drug-only concentrations,
  and this engine arm cannot express them.
- **Where in the pipeline:**
  - The **final diagnostics worker** produced the residual signal.
  - The **selection review** surfaced it as an untested assumption.
  - The **coordinator** chose to disclose it rather than build a custom TMDD model.
  - The proposer's candidate list could not have included it on this engine.
  - No upstream stage failed. The one-pass design did not matter here, because the extension rules
    (§2.4, step 4a) carried the signal through to the confidence rating.

## Notes on the scored axes (all PASS, for the ladder sweep)

- `n_cmt` PASS at declared **medium**. That was the right hedge: every 2-cmt alternative was
  degenerate, so the rejection was not a fair test.
- `residual.model` PASS at declared **medium**. Combined error could not be fitted on this engine at
  this concentration scale.
- `elimination` PASS at declared **high**, on a decisive, replicated margin.
- **OMEGA recovery:** both η variances came out 17–19 % low. That stays within the PASS band and is
  consistent with the nominal-time data policy, which removed time-jitter variance that had inflated
  IIV on the actual-time fit.
- **Data policy:** the run submitted the nominal-time fit as primary under a pre-registered rule
  (`analysis/data_policy_decision.md`). The score cannot say whether the actual-time sensitivity fit
  would have scored differently, and this file does not speculate.
