# Run findings: orchestrator-workers / dataset4-r7

Findings are recorded only; none were applied. The scored n_cmt miss and its root cause are in
`self-assessment.md` (the §6.2b absorption-overlap limb). The items below are the other things the
run exposed.

## A — Architecture

### A1. The coordinator's synthesis outweighed a concern that four independent stages raised
**Severity: high — the scored structural miss traces to exactly this.**

These stages each said the 2nd compartment might be standing in for absorption shape:
- the EDA's trigger T4;
- the diagnostics workers for C, E, F and H (alpha t1/2 inside the absorption window; V2–Q
  correlation 0.80–0.94);
- the step-4a reviewer.

The coordinator answered with one extension fit (M), as the step-4a rule allows ("add at most one
candidate"). M was degenerate (no SEs), so it could not inform the decision, and the synthesis
defaulted to the ΔOFV ranking. The decision then rested on a single start of the 1-cmt counterpart
K, even though the same run had already shown the lag-model surface to be multimodal (B, E and H
perturbed starts all landed in worse optima).

The worker architecture surfaced the right concern repeatedly. Nothing converts repeated concern
from several stages into a requirement.

**Suggested change:** in `nm-workflow-orchestrator-workers.md` step 6, when two or more independent
stages name the same competing explanation, the coordinator should be required to run a
multi-start (≥2) confirmation of the model that explanation favours before selecting against it.
Separately, an extension that comes back degenerate should not use up the step-4a allowance: let
the reviewer's top assumption get one non-degenerate attempt. See also `self-assessment.md`.

### A2. The step-4a selection review produced long, accurate lists the rules can't act on
**Severity: medium — useful critique gets carried forward as caveats rather than tested.**

The reviewer named 9 assumptions; 6 were testable with one fit. The rule allows one extension and
one step-6 re-run, so 5 testable items became "Untested assumptions". With 10 of 30 runs left that
was a budget-irrelevant cut.

**Suggested change:** tie the number of extension fits to the remaining budget (for example, up to
3 while ≥25% of the budget remains), consistent with `aw-autonomous-execution` §2.4's
fit-if-≥25%-left rule.

### A3. Running perturbed starts in one batched confirmation worker was cheaper and still in scope
**Severity: low — an efficiency observation, not a defect.**

`nm-ow-fit.md` assumes one fitter dispatch per candidate. Each dispatch cost 71–79k harness tokens,
mostly loading the skill. A single worker running four `-pert` fits one after another cost 78k,
against about 290k for four separate dispatches. Its scope stayed limited to the four named
directories.

**Suggested change:** allow a "confirmation fitter" dispatch shape in `nm-ow-fit.md` that covers
several §5a re-fits under one scoped prompt.

## B — Tooling

### B1. RsNLME lag models land in different optima depending on start, including different residual-error modes
**Severity: high — single-start rankings on this engine/structure class are unreliable.**

| Candidate | Best start | Other start(s) |
|---|---|---|
| B | −612.26 | −609.50 (CEps RSE 3105%) |
| E | −680.86 | −540.00 |
| H | −712.15 | −698.70, −465.04 |
| J (nests H, started at H's estimates) | — | −450.07, unusable |
| G (nests E) | — | −666.74, worse than E |

Several of these differ in the additive/proportional residual split, for example add SD 0.074 vs
0.0156. A nested model ending up worse than its parent means the optimiser, not the model, decided
the comparison.

**Suggested change:** investigate in a dev session. Candidates to try:
- tighter convergence tolerance, or more `num_iterations`;
- a different `fast_optimization` setting;
- starting a nested extension from its parent's `fitmodel_*.rds` estimates rather than from YAML
  initials (J tried YAML initials set to H's values and still diverged, so it is worth checking
  whether all omegas and the residual were actually seeded).

Consider documenting a multi-start requirement for `tlag` models in `aw-rsnlme-execution` §4.

### B2. The spec cannot fix a parameter (for example, a fixed additive error floor)
**Severity: medium — a proposer's well-founded spec could not be honoured.**

The structure proposer specified combined error with the additive SD FIXED at 0.01, so the floor
would cancel in ΔOFV. `fit_candidate.R` has no freeze or fix field, so the floor was estimated on
every candidate. That is consistent across the panel, so ΔOFV stays fair, but it is a deviation the
proposer did not choose, and CEps was unidentified in B-pert (RSE 3105%) and I (664%).

**Suggested change:** add `residual.sd_fixed: true` (and possibly `initial_estimates` freeze
syntax) to the spec grammar.

### B3. `tlag` is refused on every generated-PML route, so a common hypothesis can't be expressed
**Severity: medium — it narrowed the absorption axis the reviewer wanted tested.**

Two models could not be written:
- transit + lag (the D and H diagnostics both suggested it);
- linear-plus-MM + lag (the §6.2b nonlinear candidate on the winning absorption).

This forced I to be pure MM (non-nested), and left the transit-vs-lag pairings unmatched.

**Suggested change:** emit `dosepoint(Aa, tlag = Tlag)` in `pml_absorption.R` for the transit and
linear-plus-MM routes.

### B4. The fitter's CWRES count excludes IPRED=0 records; the diagnostics worker's doesn't
**Severity: low — two workers report different n for the same fit.**

`nm_diagnostic_plots.R` prints n=473 or 475 after excluding IPRED=0 / non-finite IWRES. The
diagnostics workers read `residuals.csv` directly (n=476). Several workers spent a paragraph
reconciling the difference.

**Suggested change:** print the excluded count and the reason on the same `CWRES exceedance:` line.

### B5. `vpc_summary.yaml` is written to the candidate root, not `vpc/`
**Severity: low — the skill text and the file location disagree.**

`aw-rsnlme-execution` §7 says the VPC "writes `vpc_summary.yaml` last". The H diagnostics worker
found it in the candidate directory rather than `vpc/`. `rsnlme_to_outputs.R` found it and promoted
it correctly.

**Suggested change:** state the location in §7.

### B6. A sub-agent hand-back arrives without its harness token figure; it follows in a separate notification
**Severity: low — the token audit nearly fell back to a self-report.**

The EDA worker's report arrived as a hand-back message with no `subagent_tokens`. The figure
(141,802) came in a later task notification. A coordinator that acts on the first message might
record the self-report instead (~170k).

**Suggested change:** in the orchestrator's token-trail section, say that the figure comes from the
`<task-notification>` usage block and that you should wait for it.

### B7. The main-thread token figure dominates and grows with session length
**Severity: low — a scoring-comparability note.**

The trail's main-thread component reached 65.5M against 2.08M for sub-agents, apparently because
cumulative cache reads are counted. This makes `tokens_total` mostly a function of coordinator turn
count.

**Suggested change:** a contract-level decision on whether cache reads belong in `tokens_total`.

## C — Scoring and contract

### C1. `ALAG1` IIV is unmapped
**Severity: low — the lag's IIV went unscored.**

The score report lists `OMEGA(4,4) IIV-ALAG1` as unmapped while `theta_alag1` mapped. Possible
causes: truth has no IIV on the lag, or the omega alias for ALAG1 is missing.

**Suggested change:** a dev session should check `param_mapping.R`'s OMEGA aliasing for
`IIV-ALAG1` against truth naming. Do this outside a fitting session.

## Triage
| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture (coordinator synthesis) | high | Require multi-start confirmation when ≥2 stages name the same competing explanation; don't let a degenerate extension use up step-4a |
| B1 | Tooling (RsNLME optimiser) | high | Investigate the multimodal lag-model surface; seed nested fits from the parent's estimates; document multi-start for tlag models |
| A2 | Architecture (step 4a) | medium | Scale extension fits to the remaining budget |
| B2 | Tooling (spec grammar) | medium | Add fixed-parameter support (fixed additive SD) |
| B3 | Tooling (pml_absorption.R) | medium | Allow tlag on transit and linear-plus-MM routes |
| A3 | Architecture (fitter shape) | low | Allow batched confirmation fitter |
| B4 | Tooling (nm_diagnostic_plots.R) | low | Print excluded-record count with CWRES n |
| B5 | Tooling (skill text) | low | State vpc_summary.yaml location |
| B6 | Tooling / orchestrator text | low | Wait for the task-notification usage block |
| B7 | Contract (tokens) | low | Decide whether cache reads count toward tokens_total |
| C1 | Scoring (param_mapping.R) | low | Check the IIV-ALAG1 OMEGA alias |
