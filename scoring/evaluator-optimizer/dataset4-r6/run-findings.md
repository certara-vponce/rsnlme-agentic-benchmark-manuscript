# Run findings: evaluator-optimizer / dataset4-r6

Recorded, not applied: this session has seen the rung's score. The scored misses are analysed in
`self-assessment.md`; the items below are the architecture, tooling and contract issues behind them,
plus ones that caused no miss.

## A — Architecture

### A1. The Evaluator optimised the structure to pass the usability gate, not to fit the data
**Severity: high — it displaced the fitted structure that matched the data's own generating form.**

Iteration 1 (1-cmt FO + Tlag) converged reproducibly: RetCode 2 and 1, Δ-2LL 0.23 between starts. The
engine logged "Score based std error successful"; the Hessian Cholesky failed (dpotrf 3). The gate marked
it `usable: no`.

The iteration-1 critique then demanded transit absorption explicitly "to make the likelihood smooth for
the Hessian". Its pre-committed adoption rules made "usable" a hard precondition. So no 1-cmt lag model
could ever be selected, and no iteration was asked to produce a gate-passing 1-cmt lag model (IIV on
Tlag, or a different lag handling).

When this bites, a mechanism is replaced by a numerically friendlier one, and the AIC comparison that
follows confirms the swap. Transit beat lag by 40 AIC partly because it could absorb the very large
ETA(Ka). Nothing in the loop records that the original mechanism was never refuted on the data.

**Suggested change:** in `nm-eo-evaluate.md`, add a rule. When a candidate is rejected only by the
gate (converged, reproducible optimum, score-based SEs present), the next iteration must include a
gate-passing variant of the same mechanism before a different mechanism may displace it. Record the
gate-only rejection in `accept_trace.md`.

### A2. The hard precondition sends an added compartment with collapsed IIV to only one alternative: nonlinear elimination
**Severity: high — the budget went to a probe the Evaluator itself predicted would fail, while the actual alternative went untested.**

Iteration 2's 2-cmt fits had ω²(V2) 99.6% shrinkage, and ω²(Q) 93.5% after the IIV was moved. The
precondition (`aw-structural-candidate-panel` §6.2b, mirrored in `nm-eo-evaluate`) then required a
nonlinear-elimination probe. The Evaluator wrote in advance that it expected MM to fail. It did: Km ran
to 17,512 and 22.6 ng/mL, both fits unusable.

The precondition offers no route back to "the compartment is not real". The EDA's flat terminal slopes
(-0.206/-0.211/-0.230 /h) and the Generator's repeated objection were the evidence for that route. On a
single-dose design, an MM probe cannot discriminate anything.

**Suggested change:** in §6.2b, make the required probe depend on the signature that triggered it.
- Collapsed peripheral IIV plus no terminal-slope curvature in the EDA → require a discriminator between
  an extra compartment and an approximation or variability artifact. Examples: a 1-cmt VPC/QPC compared
  against the 2-cmt one, or a Laplacian refit of the 1-cmt model.
- Keep the MM requirement for designs where dose-normalized data can test it.

### A3. A late CWRES trend under very large absorption IIV was credited to structure with no check on the estimation approximation
**Severity: medium — a plausible confound with no diagnostic in the loop.**

Every 1-cmt fit carried ω²Ka 2.1–2.4 or ω²MDT 0.47–0.66, and every one showed the same CWRES-vs-TIME
rise to +0.45–0.5 at 8–9 h. The Evaluator's rubric only distinguishes "funnel = error model" from
"trend = structure"; the third reading, linearization artifact, is absent. No VPC was run on any 1-cmt
fit, because VPCs are reserved for the final choice, so the population-level check that could have
cleared the 1-cmt model was never done.

**Suggested change:** in `nm-eo-evaluate.md`, add to the criteria list:

> "With any ω² > ~1 on an absorption parameter, a CWRES trend is ambiguous; request a VPC of the
> current model (it does not count against the fit budget) before demanding a structural change on
> CWRES alone."

### A4. The persistent Evaluator carried its iteration-1 hypothesis through the loop unchallenged
**Severity: medium — persistence turned an early misreading into a commitment.**

The promise ledger and pre-committed adoption rules worked as designed. But they were all built on the
iteration-1 hypothesis (a missing slower phase). The fresh Generators objected twice: "EDA terminal
slopes argue against it", and "the second compartment may be absorbing absorption misfit". The Evaluator
never addressed those objections; it applied its own rule. Persistence via SendMessage worked without
degradation; the issue is that nothing in the loop asks the Evaluator to re-justify its standing
hypothesis.

**Suggested change:** in the iteration ≥ 2 Evaluator payload, require an explicit section: "Generator
objections to your standing hypothesis, and your answer to each."

## B — Tooling

### B1. Score-based standard errors are computed by the engine and then discarded
**Severity: medium — a reproducible, well-estimated fit is reported as having no precision at all.**

For iter1, iter2B, iter3D and iter3D-r, `nlme7engine.log` prints a full table of score-based SEs, all
RSE ≤ 33% for iter1. `theta.csv`'s `Stderr` column is nevertheless empty. `fit_candidate.R`'s gate then
flags "no standard errors: Stderr is empty for every parameter". The flag text says precision is
unassessable when the engine did assess it.

**Suggested change:**
- In `scripts/rsnlme/fit_candidate.R`, parse the score-based SE table from `nlme7engine.log` when the
  Hessian fails.
- Write it to `fit_summary.yaml` as `se_score_based`, with the flag reworded to "Hessian not positive
  definite; score-based SEs available".
- Whether such a fit is `usable` is a contract decision (see A1); the information should not be
  dropped either way.

### B2. VPC auto-binning pooled the 2 h and 4 h nominal draws into one bin
**Severity: low — it produced the one VPC "miss" the Evaluator had to accept over.**

`run_rsnlme.ps1 -Mode vpc -bins 0` resolved to 6 `eqcut` bins on an 8-time nominal schedule
(0.25, 0.5, 1, 1.5, 2, 4, 6, 8 h). One bin spanned 2–4.2 h, where concentration falls steeply. The
observed 95th percentile there is driven by the 2 h samples, and gave cov_p95 0.83 with pen_interval
0.830 as the largest QPC penalty.

**Suggested change:**
- In `aw-vpc` §3 / `vpc_render.R`, when a README nominal schedule exists and has ≤ 20 times, default to
  breaks at the nominal-time midpoints.
- Or flag any bin that spans two nominal times.

### B3. No shared EDA implementation, so every run hand-codes §3.0's nominal-time assignment
**Severity: low — results are not reproducible across runs.**

This run's DP assignment matched a 1.75 h sample to the 0.5 h nominal (largest |log ratio| 1.25) for
subjects missing early draws. That widened the 0.5 h bin's time range and fed the §1c-ii jitter test.
The skill states the algorithm but ships no code, so each architecture re-implements it.

**Suggested change:** add `submissions/scripts/eda_helpers.R` with `assign_nominal()`, the jitter test
and the detector calibration, and have `aw-eda-pmx` §6 source it.

### B4. The output-adapter's "Still to be filled in" note lists VPC fields it has already written
**Severity: low — a misleading prompt to hand-edit fields that are already correct.**

`rsnlme_to_outputs.R` printed "Still to be filled in by the workflow: wall_clock_sec,
tokens_total/tokens_scope, and vpc fields if a VPC was produced". It had already written
`vpc_performed: yes` and `n_vpc_candidates: 1`, and promoted the VPC.

**Suggested change:** drop "and vpc fields…" from the message when `vpc_summary.yaml` was found.

## C — Scoring and contract

### C1. The README names a well-known public dataset, so a model's prior knowledge can supply the answer
**Severity: medium — a blinding channel that the file guard cannot close.**

The iteration-1 Generator wrote: "A lagged 1-cmt oral model is also the classical published structure
for this moxonidine CHF dataset." No file was read; this was recall from the README's compound and
population. In this run the recall happened to point at the truth structure, and the loop moved away
from it anyway. On another architecture or run it could do the opposite: inflate structural recovery
through memorisation rather than modelling.

**Question for contract:** should the README for rungs derived from published datasets anonymise the
compound and indication? Alternatively, should the leaderboard flag such rungs as "recall-exposed"?

### C2. The additive-SIGMA bias band is applied to a variance of order 1e-4
**Severity: low — a FAIL on a weakly identified, practically negligible component.**

`sigma_add_2`: estimate 2e-4 vs truth 1e-4 is +81% → FAIL. The estimate's own RSE was 49.9%. The
relative band is the same as for a dominant error component.

**Question for contract:** should the SIGMA band widen with the component's RSE? Alternatively, should
an additive component below a stated fraction of the lowest observation be scored as informational?

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture (Evaluator / gate) | high | Require a gate-passing variant of a gate-only-rejected mechanism before displacing it |
| A2 | Architecture (§6.2b precondition) | high | Make the required probe depend on the trigger; add a compartment-vs-artifact discriminator |
| A3 | Architecture (Evaluator rubric) | medium | Under ω² > 1 on absorption, request a VPC before crediting a CWRES trend to structure |
| A4 | Architecture (persistence) | medium | Make the Evaluator answer Generator objections to its standing hypothesis |
| B1 | Tooling (`fit_candidate.R`) | medium | Parse and record score-based SEs when the Hessian fails; reword the flag |
| B2 | Tooling (VPC binning) | low | Default to nominal-time breaks, or flag bins spanning two nominal times |
| B3 | Tooling (EDA) | low | Ship a shared `assign_nominal()` / jitter-test helper |
| B4 | Tooling (`rsnlme_to_outputs.R`) | low | Drop the stale "vpc fields" to-do when the VPC was promoted |
| C1 | Contract (README) | medium | Decide on anonymising published-dataset compounds |
| C2 | Scoring (SIGMA band) | low | Consider RSE- or magnitude-aware bands for small additive components |
