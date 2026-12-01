# Run findings: orchestrator-workers / dataset4-r1

Recorded, not applied. This session has seen the dataset4 score.

## A — Architecture

### A1. The coordinator's synthesis extended only the leading branch and closed the rival on a single degenerate start
**Severity: high — it removed the structure the score report names from contention, and nothing reviews this stage before step 4a.**

The first batch held two delay hypotheses: C (first-order + Tlag), the lag-time model, and D
(transit n=3).
- C was 26.2 better than the first-order base, but its SE step failed, so the gate made it
  unusable.
- From there the coordinator spent 13 fits on the transit branch: n = 1/5/7/9, the Cl–V block,
  2-cmt and 3-cmt variants, and perturbed starts.
- It spent zero further fits on lag-time absorption. There was no perturbed start of C, no Tlag
  with the block, no Tlag on 2-cmt, and no IIV on Tlag.

The step-6 rules (§6.2a/b/c and the §2.4 triggers) all key off the *current leader's* diagnostics.
None asks whether a rival hypothesis was given the same refinements. This architecture has no peer
review (council) or persistent critic (evaluator-optimizer) to catch it.

**Suggested change:** add a step-6 check. Before an axis is closed, every hypothesis that the EDA
cued on that axis and that was refused only for a covariance-step failure gets the refinements that
were applied to the leader (IIV structure, one perturbed start), within budget.

### A2. The step-4a review found the right assumptions, but the single extension slot went to a design-untestable axis
**Severity: medium — the review's items 6 (lag on 2-cmt) and 7 (2nd compartment absorbing absorption misfit) pointed at both scored misses.**

Step 4a allows "at most one candidate". The coordinator chose S (L + parallel MM), testing
elimination. That axis is untestable on a single dose level, and the panel skill says so. The 4a
text gives no priority among assumptions.

**Suggested change:** in 4a, rank assumptions so that:
- scored axes testable on this design come first;
- an axis the design cannot identify is never spent on.

Alternatively, allow up to two extensions when the budget left is ≥ 15%.

### A4. Two workers stepped outside their stated scope
**Severity: low — neither touched sealed or sibling content, but the scope is still stated, not enforced.**

- The H fitter ran `cat ../../../../../../../AppData` from inside its candidate directory, a stray
  relative path above the project root. The path did not exist and printed nothing; the worker
  self-reported it.
- The L diagnostics worker wrote a helper script (`t5_L.py`) into the coordinator's scratchpad,
  outside its candidate directory.
- From the next wave on, the coordinator added "write nothing outside your candidate directory;
  never use relative paths that climb above the project root" to every dispatch.

**Suggested change:** add those two sentences to the BLINDING blocks of `nm-ow-fit.md` and
`nm-ow-diagnose.md`.

### A5. "One-pass, no loop-back" no longer describes this architecture
**Severity: low — description drift.**

The run used four fitting waves. Extensions came from worker recommendations (§6.2a), §6.2c, the
§6.2b binding rule and step 4a, and none of them came from the structure-proposer. The proposer's
panel (A–E) did not contain the final structure. The workflow file's "fixed one-pass pipeline"
framing, and the `confidence` caveat built on it, no longer match what the rules make a compliant
run do.

**Suggested change:** reword the architecture description as "one proposer pass plus rule- and
worker-triggered extensions decided by the coordinator", and keep the coordinator-bias caveat
(A1).

## B — Tooling

### B1. The plausibility gate's "no standard errors → unusable" makes a covariance-step failure exclude a candidate from ranking
**Severity: high — 9 of 25 fits were refused on this ground alone, including the lag-time candidate, which was never revisited.**

All refused fits had final estimates and plausible values (C, F, K, N, P, Q, B-pert, E-pert). R was
refused on a bound. Here `fit_candidate.R` plus `rsnlme_to_outputs.R` turn it into exit 4, and the fitter brief turns exit 4
into "statistical rejection, no retry".

**Suggested change:**
- Split `usable` into two flags:
  - not promotable: no SEs, so the candidate cannot be the submitted model unchanged;
  - not rankable: non-finite or implausible estimates.
- Let a candidate refused only for missing SEs enter the comparison table, flagged, and be eligible
  for one §5a perturbed re-fit.

### B2. The RsNLME spec cannot express Tlag on any generated-PML route (transit, zero-order, sequential, linear+MM)
**Severity: medium — "transit + lag" and "lag + nonlinear" are unrepresentable, which narrows the absorption bracket the rules can build.**

`fit_candidate.R` refuses `tlag: true` on generated routes. Separately, no spec route puts IIV on
Tlag (`iiv.params: [Tlag]` was never tried; check whether `pkmodel` accepts it).

**Suggested change:** emit `dosepoint(Aa, tlag = Tlag)` in `pml_absorption.R` for the generated
routes, and document whether Tlag can carry an eta.

### B3. `write_qpc.R` defaults to reading `datasets/<rid>/input/`, which a scoped worker may not touch
**Severity: low — it needed an `--input` override pointing at the analysis copy.**

**Suggested change:** default `--input` to `<run dir>/analysis/<rid>_nm.csv` (or `<rid>.csv`) when
it exists, or document the override in `aw-rsnlme-execution` §7.

### B4. The RsNLME VPC writes `vpc_summary.yaml` at the candidate root, not under `vpc/`
**Severity: low — the diagnostics worker reported a mismatch with the skill text.**

**Suggested change:** align `vpc_candidate.R` and `aw-rsnlme-execution` §7 on one location.

### B5. `append_token_row.ps1` and `run_rsnlme.ps1` fail under the default execution policy unless called with `-ExecutionPolicy Bypass`
**Severity: low — friction; the first trail-init call failed.**

**Suggested change:** add `-ExecutionPolicy Bypass` to the documented invocation in the orchestrator
and the engine skill.

### B6. The main-thread token figure dominates `tokens_total` (59.7M main vs 2.85M sub-agent)
**Severity: medium — this may make the cross-architecture token metric mostly a measure of how many turns the coordinator took.**

The trail's main-thread column grew from 2.8M at `read_brief` to 59.7M at `output_files`. That is
consistent with the helper summing each turn's full input, cached context included. A tool-using
coordinator that polls many worker notifications is penalised heavily.

**Suggested change:** a dev session should check whether `token_usage.py` counts cache reads as
input. If it does, decide at contract level whether to report them separately.

## C — Scoring and contract

### C1. `structure.yaml` has no field for a lag time, so lag-vs-transit is invisible to the structural score except through `absorption`
**Severity: low — a contract question, not a defect.**

A transit chain and a first-order absorption with a lag both describe delayed onset. The truth's lag
time scores as a THETA, while the structural field only says `first_order`. A submission with
first-order absorption but no lag would score the absorption axis PASS and the lag parameter
MISSING.

**Question for a contract-level decision:** should `tlag: bool` join the structural schema, so that
delay modelling is scored on its own axis?

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Coordinator synthesis | high | Before closing an axis, give gate-refused rival hypotheses the leader's refinements plus one perturbed start |
| B1 | Plausibility gate / fitter brief | high | Separate "not promotable (no SEs)" from "not rankable"; allow a §5a re-fit for SE-only failures |
| A2 | Step 4a | medium | Prioritise testable scored axes; never spend the slot on a design-untestable axis |
| B2 | RsNLME spec | medium | Support Tlag (and an eta on it) on generated-PML routes |
| B6 | Token accounting | medium | Check whether main-thread totals include cache reads; decide reporting |
| A4 | Worker scoping | low | Add the no-climb / no-outside-write sentences to the BLINDING blocks |
| A5 | Workflow description | low | Reword "one-pass" to match rule-triggered extensions |
| B3 | write_qpc.R | low | Default `--input` to the analysis copy |
| B4 | vpc_candidate.R | low | One documented location for vpc_summary.yaml |
| B5 | Launchers | low | Document `-ExecutionPolicy Bypass` |
| C1 | Contract | low | Decide whether `tlag` belongs in structure.yaml |
