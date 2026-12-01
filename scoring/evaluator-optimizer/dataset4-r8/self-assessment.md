# Self-assessment: evaluator-optimizer / dataset4-r8

Result: structural 6/7 (n_cmt FAIL). Parameters 1 PASS / 4 WARN / 3 FAIL, 1 MISSING (`theta_alag1`). Scorer 1.20.0.

## n_cmt — FAIL (declared 2, truth 1)
- **Declared confidence:** `medium`.
- **Evidence available at decision time:**
  - *For 2-cmt:*
    - The EDA late slope was shallower than the early post-Cmax slope in 47/69 subjects, an ambiguous cue that the EDA flagged as such.
    - The iteration-1 1-cmt had a +0.4 late CWRES drift that the 2-cmt removed (Δ-2LL -22.0, 2 df).
  - *Against 2-cmt:*
    - The peripheral IIV was unidentifiable (99.7 % shrinkage) and the distribution phase was mild.
    - The iteration-2 **1-cmt + Tlag co-fit reached a better -2LL (-516.02) with 2 fewer parameters (AIC -498.0 vs -491.6 for the selected 2-cmt).** Its Tlag (0.21 h) and Ka IIV (ω² 2.17) were close to what the score report now quotes.
  - The Tlag fit was excluded for two reasons only:
    - it returned no standard errors (usable: no);
    - it kept the late CWRES drift.
  - Nobody tried a single SE-recovery retry of it (perturbed start, or lag with smaller Ka IIV), with 23 of 30 fits unused.
- **Classification:** `skill_gap`. The miss survived because the Evaluator's pre-committed adoption rule made "no SEs" an absolute exclusion and then gave the Tlag axis no further budget ("it gets no further budget"). The loop ended on ACCEPT within its 3-iteration cap while the fit budget sat largely unused, so the one candidate that actually reached the lowest AIC was never re-tested to see if it could be made eligible. The late CWRES drift also persisted on the absorption-lag model. It was read as a disposition signal (EDA trigger T2 → 2-cmt), and the 2-cmt absorbed it by redistributing volume (V −26 %, ω²V +194 %). This is the known "positive late trend is ambiguous" trap, but in the absorption direction rather than the residual-error one.
- **Suggested fix (for maintainer triage):**
  - `nm-eo-evaluate`: when an unusable fit (no SEs) beats the eligible candidates on AIC by more than ~4, the Evaluator should require one SE-recovery retry of that structure before excluding it. It should not hand all remaining effort to a different axis.
  - `aw-autonomous-execution` §2.4 / the EO orchestrator: co-fits and retries inside the last iteration should be allowed to use the fit budget when the 3-iteration cap binds, which is what happened here (7/30 fits used).
  - `aw-fit-diagnostics` §11: a terminal-phase CWRES drift that survives an absorption-lag change is not by itself evidence of a second compartment, when the lag model already wins on AIC.

## theta_ka — FAIL (bias −76 %); theta_alag1 — MISSING
- **Declared confidence (absorption axis):** `low`. The axis PASSED structurally; lag time is not a scored structural field, but its THETA is.
- **Evidence:**
  - The EDA flagged a lag/transit shape cue (trigger T3), and Ka IIV was > 100 % CV on iteration 1.
  - The Tlag co-fit found Tlag 0.21 h and a Ka about 2.7× higher than the selected model's.
  - Without a lag, the 2-cmt pushed Ka down to 1.77 /h to mimic the delayed onset.
- **Classification:** `skill_gap`, the same root cause as n_cmt: a correctly located lag was discarded for missing SEs, with no retry.

## theta_vc — WARN (−26 %); omega_etalvc — FAIL (+194 %); omega_etalcl — WARN (+45 %); omega_etalka — WARN (−72 %)
- **Declared confidence:** n_cmt `medium`, absorption `low`.
- **Evidence:** these follow from the structural miss. A 2-cmt without lag splits apparent volume into Vc + Vp, so Vc comes out low, and the variability of the absorption onset is pushed into ω²V and ω²CL rather than into a lag. The Tlag co-fit's ω²V (0.064) and ω²Ka (2.17) were much closer to what the report quotes.
- **Classification:** `skill_gap` (downstream of the n_cmt / lag decision, not separate failures).

## sigma_prop_1 — WARN (+45 %); sigma_add_2 — FAIL (+70 %)
- **Declared confidence:** residual `low` (class PASS: combined).
- **Evidence:** the residual variance absorbed the unmodelled lag misfit around the rising limb. The additive variance is ~1e-4 ng²/mL², estimated with 50 % RSE on the variance scale, so its relative bias is noisy by construction.
- **Classification:** `well_calibrated_miss` for the additive SD, given its imprecision and the declared `low`. The proportional SD inflation is downstream of the structural miss.

## Calibration notes
- n_cmt was declared `medium` and was wrong. That is a reasonable hedge, but the evidence in hand (the AIC ranking of an unusable fit) argued for `low`.
- tmdd, cellular_kinetics, absorption and residual were all declared `low` and were right: correct but hedged, per the never-fitted rule.
