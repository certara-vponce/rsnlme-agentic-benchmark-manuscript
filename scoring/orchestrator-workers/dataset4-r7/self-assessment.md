# Self-assessment: orchestrator-workers / dataset4-r7

Score: structural 6/7 (n_cmt FAIL); parameters 1 PASS / 4 WARN / 4 FAIL. The submission is final.
This file reflects on the comparison only.

## n_cmt — FAIL (declared 2; scorer: truth 1)
- **Declared confidence:** `n_cmt: medium`. The basis named all three reasons the 2nd compartment
  might be spurious:
  - the alpha phase overlaps absorption;
  - the flexible-absorption 1-cmt challengers were degenerate;
  - the shrinkage limb was not cleanly evaluable.
- **Evidence for 2-cmt at decision time:** the 2nd compartment cleared χ² in every absorption
  pairing (E vs B 68.6, H vs K 59.9, C vs A 22; 2 df each). V2 and Q were precise in H (RSE 12.6%,
  19.8%). The 2-cmt fits removed the 4–9 h positive CWRES drift that all 1-cmt fits showed.
- **Evidence against 2-cmt at decision time (raised five times, by different stages):**
  - EDA: one log-linear phase, trigger T4.
  - Diagnostics for C, E and F: alpha t1/2 0.54–1.07 h, inside the absorption window.
  - V2–Q correlation 0.80–0.94.
  - Diagnostics for H: residual misfit concentrated at 0–1 h and the peak, not in the terminal phase.
  - The step-4a reviewer: "the 2nd compartment may be standing in for absorption shape".
- **Where the miss traces:** the coordinator's step-6 synthesis. Every alternative that tested
  "absorption shape, not compartment" was either a different absorption family (transit D/L,
  sequential M), two of which were degenerate, or the 1-cmt + lag counterparts (B, K), which were
  fitted once each. The ranking gap was taken as decisive because the added parameters were well
  determined. The panel skill's §6 rule ("added complexity must be identifiable, not merely
  significant") was satisfied, so nothing in the methodology blocked the call. The lag-model
  likelihood was shown to be multimodal: every perturbed start of B, E and H landed in a different,
  worse optimum. Even so, the 1-cmt + lag + block counterpart K never received a confirmation start,
  because §5a's budget priority applies to close OFVs and the 60-unit gap was not close.
- **Classification:** `skill_gap`, with `aw-structural-candidate-panel` as the skill (§6.2b and
  §5a).
  - §6.2b's wrong-axis signature names only the elimination axis as the competing explanation, with
    three limbs (shrinkage, boundary, covariance). It has no limb for "the added compartment's
    distribution phase falls inside the absorption/Tmax window (alpha t1/2 < observed tmax) with
    high V2–Q correlation". That limb would point to the *absorption* axis as the competing
    explanation and would have made confirmation of the compartment-dropped counterpart binding.
  - **Suggested fix (for maintainer triage):** add that limb to §6.2b. When it fires, require
    multi-start confirmation (≥2 perturbed starts) of the compartment-dropped model on the winning
    absorption structure before the ΔOFV is accepted.

## Parameter recovery — consequences of the structural miss
| Parameter | Verdict | Classification | Note |
|---|---|---|---|
| theta_ka | FAIL (−60%) | skill_gap (same root as n_cmt) | The 2nd compartment absorbed part of the absorption shape, so Ka was pulled down. The 1-cmt + lag fits (B, K) estimated Ka at 5.3–5.4/h |
| theta_alag1 | FAIL (+53%) | skill_gap (same root) | The lag traded off against the slower Ka and the distribution phase |
| theta_vc | WARN (−29%) | skill_gap (same root) | The 2-cmt model split the volume; Vss/F 108.6 L. The 1-cmt fits gave V ≈ 105 L |
| omega_etalvc | FAIL (+197%) | skill_gap (same root) | IIV on central V inflated in the 2-cmt partition (1-cmt fits: 0.066–0.072) |
| omega_etalcl | WARN (+40%) | well_calibrated_miss | Cl–V block and partition effects. CL itself PASSed (+3.9%) |
| omega_etalka | WARN (−59%) | data_limitation / same root | Median 1 pre-Cmax sample per subject; 31/74 subjects at Cmax on their first sample. The 1-cmt + lag fits estimated about 1.7 |
| sigma_prop_1 | WARN (−58%) | skill_gap (same root) | The residual split traded with structure. Multiple residual modes were seen across starts |
| sigma_add_2 | FAIL (+152%) | well_calibrated_miss | A tiny absolute variance (an additive SD of hundredths of ng/mL), weakly identified. Combined error was the declared class and it PASSed |

## Axes declared low that were right
`elimination` (linear), `tmdd`, and `residual` (combined) were all correct and hedged. They were
declared low because the axis was untestable or never varied, as the confidence rules require. This
is calibration working, not a defect.
