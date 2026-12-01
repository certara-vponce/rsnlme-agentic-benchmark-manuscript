# Run findings: orchestrator-workers / dataset4-r6

Architecture and tooling improvements observed while executing this run. Scored misses are explained
in `self-assessment.md`; cross-referenced where relevant, not restated.

## A — Architecture

### A1. The one-pass candidate list cannot reach the winning region; the coordinator ran an unbounded extension loop instead
**Severity: medium — it worked here, but the architecture's defining property (one pass, 3–5 candidates, no loop-back) did not describe the run.**

The proposer gave 4 candidates (A–D). 2 of them were unusable (C, D) and the 2 converged ones were
both RetCode 3. The coordinator then added 14 structures and 11 re-fits (E–S, plus confirmations)
under §2.4/§6.2a–c triggers and the step-4a review, using 29 of 30 runs. Every new direction came
from a worker's `Recommendations:` line or a panel rule. That behaviour is sanctioned, but it is an
iterative loop driven by the coordinator, which `nm-workflow-orchestrator-workers.md` describes as
"fixed one-pass pipeline — no revise loop back".

Left alone, runs of this architecture will differ widely in how much of the budget they spend, and
the cross-architecture comparison ("decomposition vs critique loop") is muddied.

**Suggested change:** state in the orchestrator how many extension rounds the coordinator may run,
and whether extensions should go back through the structure-proposer (which never saw a fit), or
explicitly allow the coordinator to propose. Record the round count in run_meta.

### A2. A proposer candidate equal to the eventual answer was dropped on a Hessian failure with no recovery path
**Severity: high — it decided the structural miss (see self-assessment, n_cmt).**

C (1-cmt + population lag + Ka IIV) converged with RetCode 1, −2LL −516.0, and plausible estimates.
It was excluded because the SE step failed in the nKa direction (ω² Ka 2.17). `nm-ow-fit.md` and
`aw-rsnlme-execution` §4b classify that as a statistical rejection and allow no retry. A RetCode 3 fit
gets a perturbed re-fit; a fit whose only flag is "no standard errors" gets nothing.

**Suggested change:** in `aw-rsnlme-execution` §4b, `nm-ow-fit.md` and step 6.1 of the orchestrator,
treat "no SEs, all estimates plausible, no other flag" like NEEDS CONFIRMATION: one perturbed re-fit,
then rank if it agrees. Also consider a variant that drops the implicated IIV term.

### A3. The step-4a review's highest-value assumption was answered on the wrong IIV base
**Severity: medium — the review was right; the response did not test what it said.**

Review assumption #5: "2-cmt is still needed under lag absorption … R2 from Q-like starts". The
coordinator fitted R2 (1-cmt with lag IIV) and read Δ73.8 as settling n_cmt. R2 carried the same
lag-IIV structure as Q. The 1-cmt + population lag + Ka IIV + block fit (C on the block base) was
never fitted. The coordinator is the only stage choosing how to answer the review, and nothing
checks that choice.

**Suggested change:** require the coordinator to list, for each fitted review item, the exact
comparator pair and what differs between them. Alternatively, let the reviewer see the response
once (one extra text-only turn).

## B — Tooling

### B1. `vpc_candidate.R` simulated every combined-error closed-form VPC with proportional SD = 1, and reported it verified
**Severity: high — a quiet wrong VPC/QPC on every RsNLME combined-error pkmodel() fit; FIXED-IN-SESSION with user approval.**

On the pkmodel() path, the script applied the fitted fixed effects and read them back (lines
135–145). It then called `residualError()` (line 308), which rebuilds the observation and resets
`tvCMultStdev` to 1.0. The generated `test.mdl` carried `fixef(tvCMultStdev = c(,1,))`, while
`vpc_summary.yaml` reported the fitted 0.130 and `verified: yes`.

Effect on this run: 17.6% of simulated DV were negative, the 5th-percentile bands were negative
everywhere, and QPC read 0.590. After the fix: QPC 0.293, cov_p05/50/95 = 1.0/0.83/0.80.

Earlier RsNLME rows with combined error on the closed-form path probably carry the defective QPC.

**Fixed in session (user approved before scoring):** after the residual/random-effect rebuild, the
script now re-applies `initFixedEffects()` and re-runs the read-back check, so the check covers the
simulated model. The defective outputs are kept in
`analysis/Q-2cmt-oral-tlagiiv-comb-blockClV/vpc-defective-propsd1/`.
**Still to do (dev):** add a regression test asserting the simulated model's `tvCMultStdev` equals
the fit's. Re-run the VPC/QPC of earlier affected RsNLME submissions, or flag their QPC on the
leaderboard.

### B2. The plausibility gate rejects a likelihood-equivalent negative proportional SD
**Severity: low — it cost one sensitivity fit its "usable" status, nothing else.**

QS converged with RetCode 2 and complete SEs, but `tvCMultStdev = −0.1137`. The SD enters as a
square, so the likelihood is identical to +0.1137. `fit_candidate.R` flags it as a
"non-positive structural estimate".

**Suggested change:** exempt residual SD terms from the sign check (report |value|), or bound
`tvCMultStdev` at 0 in the generated PML.

### B3. The RsNLME likelihood for lag + combined error is multimodal along the residual split; §5a cannot confirm optima there
**Severity: medium — the winner's optimum was never reproduced, and the rule had no answer for that.**

Q (−712.15) was re-fitted from 3 starts, which reached −467.6, −556.6 (prop SD → 0.0005, no SEs)
and −665.2 (same structural θ, prop/add 0.109/0.033). R, the 1-cmt sibling, also first landed in an
additive-heavy basin (−416, worse than A, which it nests). §5a says "rank on the better of two
optima" but does not cover a perturbed start that is worse by >40.

**Suggested change:** in `aw-structural-candidate-panel` §5a, when a re-fit lands materially worse,
require one more start that keeps the residual SDs at the best optimum's values. Report the spread of
the optima as a fragility, not as a confirmation.

### B4. `compile_comparison.R`-style shrinkage extraction from `omega.csv` returned NA
**Severity: low — run-local helper; the workers' figures were used instead.**

The coordinator's ad-hoc table read `omega.csv`'s `Shrinkage` row as the first column's label. That
returned NA for every fit, so the layout differs from what `read_rsnlme_eta_shrinkage()` expects.

**Suggested change:** provide a shared `rsnlme_comparison_table.R` in `submissions/scripts/` that
builds the §5b table for every candidate dir, so coordinators stop writing their own.

### B5. Engine refuses `tlag` with `linear-plus-mm`, so §6.2b cannot be served on a lag-absorption winner
**Severity: medium — a binding coverage requirement was unserviceable on the winner's base.**

`fit_candidate.R` refuses `tlag: true` on every generated-PML route, so the nonlinear candidate had
to be fitted on a transit base (K2). There it collapsed (Vmax → 0) and said nothing about the
winner's structure.

**Suggested change:** emit `dosepoint(Aa, tlag = Tlag)` in `pml_absorption.R` for first-order +
linear-plus-mm. Until then, say in §6.2b how to satisfy the rule when the winner has a lag.

## C — Scoring and contract

### C1. `structure.yaml` has no field for an absorption lag or for IIV on it
**Severity: low — a question for contract design, not a defect.**

The winner's defining feature (a lag time with IIV) is invisible to the structural score. It shows up
only as an unmapped `IIV-ALAG1` OMEGA row and, indirectly, as Ka/ALAG1 parameter bias. Two
submissions that differ only in lag/no-lag score identically on structure.

**Suggested change:** decide whether `tlag: bool` (and its IIV) should be a declared field, scored or
declared-only.

### C2. `tokens_trail_note.md` summary line miscounts fitters
**Severity: low — the arithmetic reconciles; the prose does not.**

The grand-total paragraph says "27 fitters, 3 diagnostics". The table has 29 fitter dispatches,
3 diagnostics, 1 EDA, 1 proposer and 1 review (35). It was noticed after scoring, and `output/` is
frozen, so it was left as is.

**Suggested change:** none needed beyond noting it; the total 2,713,930 is correct.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A2 | Architecture | high | Give "no SEs, plausible estimates" fits one perturbed re-fit before exclusion |
| B1 | Tooling | high | (Fixed) add regression test; re-run or flag QPC on earlier RsNLME combined-error rows |
| A1 | Architecture | medium | State the coordinator's extension-round limit and who proposes extensions |
| A3 | Architecture | medium | Make the coordinator name the comparator pair for each review item answered |
| B3 | Tooling | medium | §5a: handle a perturbed start that lands materially worse (residual-split basins) |
| B5 | Tooling | medium | Support tlag on the linear-plus-mm PML route, or state the §6.2b fallback |
| B2 | Tooling | low | Don't gate on the sign of a squared residual SD |
| B4 | Tooling | low | Shared RsNLME comparison-table script |
| C1 | Contract | low | Decide on a declared `tlag` field |
| C2 | Contract | low | Token note prose miscount (no action) |
