# Self-assessment: single-react / dataset3-r1

Score: structural 6/7; parameters 1 PASS / 1 WARN / 4 FAIL, 10 of 16 truth parameters MISSING.
Submission: L-1cmt-transit12-linmm-logadd. Written after scoring; `output/` not touched.

## elimination — FAIL (declared `mixed`, report: `michaelis_menten`)

- **Declared confidence:** medium.
- **Evidence at decision time:**
  - Linear+MM beat linear by 144–315 on 2 df on every transit chain.
  - SAD AUC/dose rose 1.66-fold over 600 → 2800 mg.
  - Against that, the linear `Cl` never moved toward 0 (11.9 L/h, RSE 3.7%).
  - The basis text already said that unmodelled autoinduction might be carried by the saturable
    term. N then showed Vmax/Km moving 3–5-fold when only the residual domain changed (10.1/0.73 →
    3.28/0.15), which is a symptom of a term with no single physical meaning.
- **Classification:** `skill_gap` (partial), with a `data_limitation` component.
  - Pure MM was fitted only on the lag chain (D/D2, no SEs). It was never fitted on the winning
    transit chain.
  - Panel §1a's rule fits pure MM only "when the parallel model drives the linear CL to ~0". Here
    it did not, because the parallel form has an extra degree of freedom that a time-constant model
    uses to absorb induction.
  - With the report's own values, truth Km (35.3) sits well above the observed concentrations, so
    truth's MM behaves almost linearly over the data (Vmax/Km ≈ 14.9 L/h, against our linear Cl of
    11.9). The curvature we read as saturation came mostly from other mechanisms (see MISSING below).
- **Suggested fix (maintainer triage):** aw-structural-candidate-panel §1a should require pure MM
  alongside linear+MM on the winning absorption structure whenever both are fittable. It should not
  be conditional on CL → 0. When EDA flags a time-varying-CL signature, say that a "mixed" verdict is
  confounded.

## theta_vmax, theta_km — FAIL (−98%)

- **Declared confidence:** elimination medium. The basis and notes both said to read Vmax/Km with
  the induction confound in mind.
- **Classification:** `data_limitation` / capability gap.
  - With no time-varying-CL axis, the saturable pair absorbs the induction-driven fall in late and
    low concentrations. It lands on a Km near the trough range rather than on the true capacity term.
  - This is a consequence of the elimination miss and of the missing induction axis, not a separate
    decision.

## theta_mtt — FAIL (+75%); omega_etalmtt — WARN (−30%)

- **Declared confidence:** absorption high (the class passed).
- **Evidence at decision time:**
  - The chain scan peaked at n = 12 among {3, 5, 8, 12, 20}.
  - The RsNLME transit spec emits a Savic chain with no separate first-order Ka.
  - The truth list carries a separate `ka` and an `nn` stage count, both reported MISSING, so truth's
    absorption is a transit chain followed by first-order absorption. Our MTT therefore absorbed the
    Ka step's mean time as well, which is consistent with +75%.
  - η-MDT shrinkage was 64%, so the OMEGA WARN is expected.
- **Classification:** `skill_gap` (tooling).
  - "Transit + Ka" is a common parameterisation, but the spec cannot express it. The panel had no way
    to test it, and n_transit is restricted to integers chosen by scan.
- **Suggested fix:** add a `transit` variant with an estimated first-order Ka after the chain to
  pml_absorption.R, or document in aw-rsnlme-execution §2 that MTT then absorbs 1/Ka.

## sigma_prop_1 — FAIL (+343%)

- **Declared confidence:** residual medium (the class passed).
- **Classification:** `data_limitation` / consequence.
  - The residual variance absorbs every misfit from unmodelled time-varying clearance and dose
    effects.
  - Residual misfit was already visible as the CWRES-vs-TIME signature (day 1 +0.4, day 7–8 −0.7) and
    as cov_p50 0.667 in the VPC.
  - Removing the floor records already showed the residual taking up misfit (K2: +20%).

## MISSING (10): induction terms, dose-dependent bioavailability terms, ka/nn, IIV on V/nn/ka

- **Induction (emax, ec50, kenz):** recognised in EDA and stated as a capability gap in
  structure.yaml, EXPLORE.md and the report. `data_limitation` in the sense that neither the spec
  grammar nor the contract has a time-varying-CL axis.
- **Dose-dependent bioavailability (femax, fed50):** not considered.
  - EDA's rising AUC/dose was attributed to saturable elimination.
  - A dose-dependent F would produce the same AUC/dose signal without changing the terminal slope.
    The t½-with-dose evidence was confounded by induction, which shortens t½ over time.
  - Classification: `skill_gap`. aw-eda-pmx and panel §1a list only saturable elimination as the
    explanation for AUC/dose rising with dose. Neither names dose-dependent F as an alternative, or
    suggests checking whether the terminal slope at a matched time (day 1, SAD) changes with dose.
    Also, RsNLME has no F/dose axis to fit.
- **IIV on V:** dropped because it collapsed (shrinkage ≥ 99.7%) in every model. Its small value in
  the report is consistent with that. `well_calibrated_miss`.
- **ka, nn, IIV on nn/ka:** see theta_mtt, which is the same tooling gap.
