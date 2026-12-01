# Run findings: orchestrator-workers / dataset4-r9

Recorded only. Nothing here was applied in-session. The scored misses are covered in `self-assessment.md`; the items below are the architecture and tooling defects behind them, plus other observations.

## A — Architecture

### A1. An unusable fit removes its hypothesis from the run with no re-test, even when −2LL strongly favours it
**Severity: high — this produced the scored n_cmt and absorption misses on this rung.**

**What happened:**
- C (1-cmt, first-order + tlag) improved −2LL over its nested base A by 26.4 for 1 df, but returned no SEs.
- Step 6's usability gate excluded it. No rule sent it to a §5a perturbed re-fit; §5a is spent only on candidates already in contention (H, M).
- Unusable fits were common on this rung: 8 of 21 fits had no SEs. These were C, G, H-pert, M-pert, M-pert2, O, P and Q, and the outcome was decided mostly by which fits produced a covariance matrix.

**Why it matters:** a structural hypothesis can be eliminated by a numerical failure, with nothing in the record saying it was never fairly compared.

**Suggested change:** in aw-structural-candidate-panel §5a/§6 and aw-autonomous-execution §2.4, require one perturbed-start re-fit when a candidate is `usable: no` but its −2LL beats its nested base by more than the χ² threshold. It should run before exclusion and outrank new-candidate extensions.

### A2. The §6.2b wrong-axis rule names only nonlinear elimination as the alternative to an extra compartment
**Severity: high — the binding rule steered the remaining budget away from the axis that was actually wrong.**

**What happened:**
- L's collapsed IIV on V2 fired §6.2b. The rule then required O (linear + MM), and the step 4a probe R targeted the same axis.
- Both degenerated toward linear elimination (Vmax → 0; Km → 1799 ng/mL).
- Meanwhile no 1-cmt model with the lag absorption was refitted under the IIV block layout that rescued the 2-cmt fits.

**Why it matters:** on oral data, an under-modelled absorption phase can masquerade as a distribution phase just as saturable elimination can.

**Suggested change:** extend §1a/§6.2b. On oral data, the wrong-axis signature should also require the compartment-dropped model with the best-scoring rejected absorption variant, including unusable ones.

### A3. The step 4a reviewer's findings can be served selectively; the coordinator picks which untested assumption to probe
**Severity: medium — the one unchallenged stage in this architecture chose the less consequential probe.**

**What happened:** the reviewer listed five untested assumptions and flagged C as "dismissed, not tested". It named a single probe aimed at elimination. The coordinator followed that probe; the tlag/absorption item was recorded only as an untested assumption.

**Suggested change:** allow up to two step-4a probes when budget allows (9/30 remained). Alternatively, require the reviewer to rank its assumptions by how much a wrong assumption would change the selected structure, and probe the top one.

## B — Tooling

### B1. The usability gate does not flag a near-zero omega
**Severity: medium — a degenerate variance passes as usable.**

L reported `usable: yes` with ω²(V2) ≈ 0 and shrinkage of about 100%. That signature was found only by the diagnostics worker reading `Eta.csv`.

**Suggested change:** add a `quality_flags` entry in `fit_candidate.R`'s plausibility gate when any ω² is below about 1e-4, or η-shrinkage is above 95%.

### B2. The engine-reported condition number disagrees with the exported covariance matrices
**Severity: medium — a plausible wrong number lands in `run_meta.yaml:condition_number`.**

For M the engine reports 3446. Recomputing from the exported `thetaCovariance.csv` gives about 27, and from the full matrix about 91. R reported 176412, which is plausible there because of its Vmax/Km ridge.

**Suggested change:** document which matrix the engine conditions on (likely the scaled Hessian), or compute it in `rsnlme_to_outputs.R` from the exported correlation matrix and report both.

### B3. The sandwich SE gives an implausibly small RSE on the transit MTT
**Severity: low — misleading, but caught.**

On M, MTT's RSE was 0.83% against 9.1% on R for the same parameter. The fitted n_transit is a literal in the PML, so this is not a fixed-parameter effect.

**Suggested change:** note it in aw-rsnlme-execution §4 as a known sandwich artefact on the transit chain, and consider a flag when RSE is below 1%.

### B4. VPC mode writes `vpc_summary.yaml` and `vpc.log` to the candidate root, not to `vpc/`
**Severity: low — layout inconsistency.**

`rsnlme_to_outputs.R` keys `vpc_performed` off the root file, so this works today. But aw-vpc §5 describes `vpc/` as the home for VPC artefacts.

**Suggested change:** align the documentation with the code, or move the file.

## C — Scoring and contract

### C1. Worker self-reported tokens disagree with the harness figures by 2–5×
**Severity: low — already handled by using harness `subagent_tokens`.**

Examples, harness versus self-report:
- Fitters: about 73k versus "~27k".
- Structure-proposer: 57k versus "~11.8k".

This is consistent with the 2026-09-16 decision. The self-report request in the dispatch prompts now costs tokens and informs nothing.

**Suggested change:** consider dropping the `## Token usage` self-report from the nm-ow-* dispatch prompts.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture / candidate panel | high | Perturbed re-fit before excluding an unusable candidate that beats its base by more than χ² |
| A2 | Architecture / §6.2b | high | Wrong-axis rule on oral data must also require compartment-dropped + best rejected absorption |
| A3 | Architecture / step 4a | medium | Rank reviewer assumptions by impact; allow 2 probes when budget allows |
| B1 | Tooling / fit_candidate.R gate | medium | Flag ω² ≈ 0 or shrinkage >95% in quality_flags |
| B2 | Tooling / rsnlme_to_outputs.R | medium | Reconcile or document the engine condition number |
| B3 | Tooling / aw-rsnlme-execution | low | Document the transit-MTT sandwich RSE artefact |
| B4 | Tooling / VPC layout | low | Put vpc_summary.yaml in vpc/, or update aw-vpc §5 |
| C1 | Contract / tokens | low | Drop the self-report token request from worker prompts |
