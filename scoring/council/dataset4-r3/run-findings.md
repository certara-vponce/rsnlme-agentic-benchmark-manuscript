# Run findings: council / dataset4-r3

Recorded, not applied (blinded-session rule). Scored-miss reasoning is in `self-assessment.md`. This file
covers architecture and tooling observations, several of which also fed those misses.

## A — Architecture

### A1. A post-verdict "extension" fit changed a scored axis of the Chairman's binding verdict, with no council review
**Severity: high — it changed the submitted absorption model away from what the council fitted and voted on.**

The Chairman chose finalist A (2-cmt, first-order + Tlag) and named "fit transit in place of Tlag" as a
next step *for a human modeler*. The orchestrator fitted it under `aw-autonomous-execution` §2.4 (a named
single-fit probe with ≥ 25% budget left). It won on −2LL (−640.98 vs −579.75), then profiled n_transit
(6 more fits), and the orchestrator submitted it. The council's deliberation, vote and verdict never saw
transit absorption. `nm-workflow-council.md` step 8 says "do not re-decide independently", but §2.4 says
the triggers "fire automatically"; the two rules collide and nothing says which governs.

**Suggested change:** in `nm-workflow-council.md` step 7/8, state that an extension fit triggered after the
verdict may refine parameters but may not change a scored `structure.yaml` axis of the chosen finalist. If
it would, route it through the contested-elimination path (a third dossier plus the final-round Chairman
call). Otherwise record it as an open question only.

### A2. The §2.6 exclusion fit was used to re-select the residual-error class
**Severity: high — the residual class flipped on one unusable fit.**

After excluding the one dose-time record, the combined-error fit's additive SD fell to 0.001 with no SEs.
The orchestrator replaced combined with proportional for both finalists before the stage-2 vote. Nothing
in §2.6 licenses a class change, and `aw-structural-candidate-panel` §1 says structure first, residual
second. (Cross-reference: self-assessment, residual entry.)

**Suggested change:** `aw-autonomous-execution` §2.6: the defect-excluded fit re-fits the accepted structure
unchanged, residual class included. Any class change needs its own usable comparison and is reported as
a separate decision.

### A3. The duplicate-collapse withholding rule left the majority proposal reviewed by one reviewer
**Severity: medium — 4 of 5 advisors' consensus reached the final only by tie-break.**

Candidate C collapsed four personas, so it was withheld from four of the five stage-1 reviewers and ranked
by one (n_reviewers = 1, mean Borda 1.00). It tied with B (n = 4) and advanced on "fewest lasts" (1 vs 4).
The mean-Borda normalisation protects against a capped *sum*, but a mean over one reviewer is close to a
coin toss. A broadly agreed proposal is the one least reviewed.

**Suggested change:** in `nm-council-review.md` stage 1, either do not withhold a collapsed candidate from
credited personas when it would leave fewer than 3 reviewers, or give collapse credit explicit weight in
the slot-2 tie-break.

### A4. Who refines a finalist before the stage-2 vote, and how far, is unspecified
**Severity: medium — the vote compared orchestrator-built "representative" fits, not the proposals.**

Stage-1 reviewers demanded matched controls (Tlag on both, the same error model). To answer them, the
orchestrator fitted 16 models: Tlag, CL–V block, record exclusion and the residual switch, applied to
both arms. Stage-2 dossiers then presented the refined fits. The comparison was fairer, but the voted
models were the orchestrator's constructions. Finalist C as proposed (the structure 4/5 advisors wrote)
was gated "unusable" (B1) and replaced by a block-IIV variant.

**Suggested change:** `nm-workflow-council.md` step 5: state whether cross-cutting refinements may be
applied to finalists before the vote. Require each dossier to carry the as-proposed fit's numbers next to
the refined fit, so reviewers see what changed.

### A5. The promoted risk-section candidate is written by the orchestrator, then reviewed as a peer proposal
**Severity: low — no harm shown, but its rationale text was the orchestrator's own framing.**

Candidate A (promoted from 5/5 risk sections) had no author, so the orchestrator wrote its rationale. That
text ranked first with all five stage-1 reviewers.

**Suggested change:** have a fresh text-only sub-agent draft the promoted candidate from the quoted
risk-section sentences, so the orchestrator never authors a competing proposal.

## B — Tooling

### B1. The RsNLME plausibility gate rejects any converged fit whose sandwich SEs are empty, and lag-time fits hit this routinely
**Severity: high — the gate marked the as-proposed consensus structure unusable.**

The gate fired on four lag-time or excluded-record fits: `C-1cmt-oral-tlag-comb` (−516.02, RetCode 1) and
its perturbed re-fit (−515.78), `R2-…-comb-blockCLV-excl`, and `A2-…transit3/10`. All converged with
finite, plausible thetas; only the covariance step failed. `fit_candidate.R` treats an all-blank `Stderr`
like a negative Km and sets `usable: no`, which removed C-as-proposed from contention as a deliverable.
That is the right call for degenerate estimates, but too strong for a covariance failure on an otherwise
sound fit.

**Suggested change:** `scripts/rsnlme/fit_candidate.R`: split the flag. Keep `usable: no` for
non-finite, non-positive or huge estimates. Report "no standard errors" as `covariance_step: failed` with
`usable: yes-with-caveat`. Optionally retry SEs with
`std_err: Hessian` and record which method succeeded.

### B2. Sandwich RSEs at one optimum differ more than 3x between starts
**Severity: medium — RSE-based identifiability calls (T2, §6 "identifiable") depend on the start.**

`A2-2cmt-oral-transit7-prop-blockCLV-excl`: −2LL −640.983, Q RSE 39.2%, condition number 684. Its
perturbed re-fit: −2LL −640.980, Q RSE 12.2%, condition number 470.

**Suggested change:** `aw-fit-diagnostics`: when an RSE near a decision threshold drives a call, quote it
from both §5a starts, or the worse of the two.

### B3. The CWRES-vs-PRED loess excursion is dominated by a single PRED = 0 record
**Severity: medium — the printed number made a clean fit look structurally flagged.**

`nm_diagnostic_plots.R` printed `max |loess| … 1.02–1.18 vs PRED` for every full-data fit. The excursion
comes from the ID 33 TIME = 0 record (PRED 0), not from a trend; the same structures on the excluded set
read 0.12–0.46.

**Suggested change:** `submissions/scripts/nm_diagnostic_plots.R`: compute the loess excursion over
PRED > 0, or trim the extreme 1% of PRED, and print how many records were dropped.

### B4. `append_token_row.ps1` fails under the default execution policy as documented
**Severity: low — one retry.**

`powershell -NoProfile -File .claude/scripts/append_token_row.ps1 …` failed with "running scripts is
disabled on this system". It needed `-ExecutionPolicy Bypass`.

**Suggested change:** add `-ExecutionPolicy Bypass` to the snippet in every orchestrator.

### B6. The transit-count profile has a reproducible cliff with no diagnostic message
**Severity: low — profiling decision only.**

n_transit = 7 gave −640.98 with SEs. n = 10 gave −584.62 with no SEs, and a re-start from the n = 7
estimates reproduced −584.63. The 56-unit drop is too large to be the likelihood, so the cause is likely
numerical (DVERK stiffness at Ktr = 11 / MTT). Nothing in the output says so.

**Suggested change:** have `fit_candidate.R` record ODE-solver warnings (stiffness, step failures) from
`nlme7engine.log` in `fit_summary.yaml:fit_notes`.

## C — Scoring and contract

### C1. Lag time has no structure.yaml field, so a lag-vs-transit choice is scored only through `absorption`
**Severity: medium — contract-level question, not a defect.**

The contract's `absorption` enum has no lag flag. A first-order + Tlag truth and a submitted transit chain
(which approximates a delay) score as an absorption FAIL, plus MISSING `theta_alag1` and `theta_ka`. That
is defensible, but whether a transit chain fitted to lag-time data should count as a distinct mechanism is
a contract decision.

**Suggested change:** for the contract owner — consider `structure.yaml: tlag: bool` (declared, optionally
scored) so lag-vs-no-lag recovery is measured separately from the transit axis.

### C2. `run_meta.yaml` has no schema for the §2.6 record-set exclusion
**Severity: low — added ad hoc fields.**

§2.6 requires stating the exclusion in `run_meta.yaml`, but the schema has no field. This run added
`record_set_exclusion`, `n_observations_full_data` and `n_observations_fitted` by hand.

**Suggested change:** define those fields in CONTRACT-v1 §3.3 and have `rsnlme_to_outputs.R` /
`nm_to_outputs.R` emit them from a `--exclusion` argument.

## Triage
| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | council orchestrator steps 7–8 / autonomy §2.4 | high | Post-verdict extension fits may not change a scored axis without the Chairman |
| A2 | autonomy §2.6 | high | Exclusion fit keeps the accepted structure, residual class included |
| B1 | fit_candidate.R plausibility gate | high | "No SEs" becomes a covariance-failure flag, not unusable |
| A3 | nm-council-review stage 1 | medium | Don't let collapse withholding leave a candidate with fewer than 3 reviewers |
| A4 | council orchestrator step 5 | medium | Specify pre-vote refinements; show the as-proposed fit next to the refined one |
| B2 | aw-fit-diagnostics | medium | Quote decision-critical RSEs from both §5a starts |
| B3 | nm_diagnostic_plots.R | medium | Exclude PRED = 0 from the CWRES-vs-PRED loess excursion |
| C1 | CONTRACT-v1 | medium | Consider a declared `tlag` field |
| A5 | council promotion | low | A fresh sub-agent drafts the promoted candidate |
| B4 | orchestrator snippets | low | Add `-ExecutionPolicy Bypass` |
| B6 | fit_candidate.R | low | Surface ODE-solver warnings in fit_notes |
| C2 | CONTRACT-v1 / output helpers | low | Schema fields for the record-set exclusion |
