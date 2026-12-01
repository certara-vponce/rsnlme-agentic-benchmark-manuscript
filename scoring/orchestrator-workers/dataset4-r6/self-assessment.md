# Self-assessment: orchestrator-workers / dataset4-r6

Score: structural 6/7 (n_cmt FAIL); parameters 1 PASS / 4 WARN / 4 FAIL. Submission is final; nothing
in `output/` was changed after scoring.

## n_cmt — FAIL (declared 2, score report: truth 1)
- **Declared confidence:** `medium`. Basis cited three 2-cmt-vs-1-cmt pairings (A→B 22, L→F 33.6,
  R2→Q 73.8), the unconfirmed R2, an unstable peripheral split in the on-grid sensitivity fit
  (V/V2/Q 80/29/22 → 63/46/53), and a shrinkage limb that rested on G from a different base.
- **Evidence at decision time:**
  - EDA said 1-cmt was the lead (62/69 subjects single-phase).
  - Every 2-cmt gain was measured while absorption was still misspecified, or while the lag carried
    IIV. The step-4a selection review named this exactly (assumption #5): "a peripheral compartment
    can soak up absorption shape".
  - The one 1-cmt + lag fit whose IIV sat on Ka alone (C, proposer candidate) had −2LL −516.0. It
    beat 2-cmt first-order B (−511.6) with one fewer parameter. It was excluded as unusable because
    its Hessian failed in the nKa direction (ω² Ka 2.17).
  - R2 tested 1-cmt only under lag-with-IIV, so it inherited the same IIV structure as Q.
- **Classification:** `skill_gap`. Attribution: coordinator's step-6 synthesis, and the usability gate as applied.
  1. The absorption-shape confound was raised by the reviewer, but the response fitted the
     compartment-dropped converse only on the winner's IIV structure (lag IIV). It never re-fitted
     C's structure (1-cmt + population lag + Ka IIV) on the CL–V block base.
  2. C was dropped on a Hessian failure alone, with plausible estimates. RsNLME's gate treats
     "no standard errors" as terminal, while RetCode 3 gets a perturbed re-fit. A lone SE failure
     next to a very large Ka IIV is the signature of a weakly identified absorption IIV, not of a
     wrong structure.
- **Suggested fix (for a maintainer session):**
  - `aw-structural-candidate-panel` §6.2b/§1a: add "absorption-shape misfit" as a third axis that
    an added compartment can absorb, alongside saturable elimination. When absorption changes
    mid-panel, require the compartment-dropped converse on the final absorption *and* IIV structure.
  - `aw-rsnlme-execution` §4b and `nm-ow-fit.md`: allow one perturbed re-fit (as for NEEDS
    CONFIRMATION) when the only flag is "no standard errors" and the estimates are plausible,
    before a candidate is excluded.

## theta_ka — FAIL (−60.6%), theta_alag1 — FAIL (+52.8%), omega_etalka — WARN (−58.8%)
- **Declared confidence:** absorption `medium` (the class itself PASSed: first_order).
- **Evidence:** truth carries no IIV on the lag. Q put IIV on both Tlag (ω² 0.71) and Ka (0.98).
  The lag IIV took over part of the between-subject absorption variability that belongs to Ka, so
  typical Ka fell and typical Tlag rose. S (lag without IIV) put Ka IIV at 1.60, and C at 2.17, both
  closer to the large Ka IIV truth implies. Lag IIV won 138.6 on 1 df (S→Q), but on a 2-cmt base.
- **Classification:** `skill_gap`, downstream of the n_cmt/IIV interaction above. The deciding
  ΔOFV was measured on a structure with a spurious compartment. EDA had warned that Ka and its IIV
  would be poorly identified (31/74 subjects with no pre-Cmax sample), which is a partial
  `data_limitation`.

## theta_vc — WARN (−29.2%), omega_etalvc — FAIL (+196.9%), omega_etalcl — WARN (+39.8%)
- **Evidence:** a direct consequence of the extra compartment. Central V 79.9 + V2 28.7 = Vss 108.6 L
  sits close to the truth volume (score report: 112.8). The 2-cmt split moves volume out of
  "central" and puts the V/CL IIV on a CL–V block that a different structure shaped. CL itself PASSed
  (3.9%).
- **Classification:** `skill_gap` (same root cause as n_cmt; no separate fix).

## sigma_prop_1 — WARN (−57.7%), sigma_add_2 — FAIL (+151.6%)
- **Declared confidence:** residual `medium` (class PASSed: combined).
- **Evidence:** the run flagged the residual split as the unstable direction before scoring. Three
  perturbed starts of Q landed in optima that differed mainly in prop/additive SD (0.06/0.075,
  0.0005/0.067, 0.109/0.033 against Q's 0.130/0.016). Under a lag model, every pre-lag sample is
  predicted 0 and rests on the additive term, so the additive SD is coupled to the lag/IIV structure.
- **Classification:** `well_calibrated_miss`. The instability was identified and disclosed (rated
  `medium`, listed under Untested assumptions). The structural miss upstream plausibly drives the
  split.

## Axes that PASSed with declared `low` confidence
elimination (linear) and tmdd (none) were rated `low` because a single dose level cannot test them.
They were correct but hedged, which is appropriate for an untestable axis (`data_limitation`), not a defect.
