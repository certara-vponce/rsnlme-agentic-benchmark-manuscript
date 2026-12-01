---
name: aw-autonomous-execution
description: The autonomy contract for orchestrated benchmark fitting runs — once a workflow and a run-id are chosen, the run completes with zero human interaction. Load this at the start of any architecture's orchestrator. Defines what replaces each former approval gate, the deterministic tie-breaks and failure policy that make asking unnecessary, the hard fit-budget cap, and the narrow set of unrecoverable errors that still halt. Applies only to orchestrated fitting runs, never to maintainer sessions.
---

# Autonomous execution

**The invariant: after the user chooses an architecture and a run-id, a fitting run reaches a scored
submission with no further human input.** No approval gates, no "which do you prefer", no escalation.
Every decision a run makes is either a rule stated here or a rule already in
`aw-structural-candidate-panel`.

This is the default for all four architectures. It does not apply to maintainer or dev sessions.

## 1. Why autonomy, not convenience

Three reasons, in descending order of importance.

**Blinding integrity.** The user knows each dataset's answer. So every
question a fitting workflow asks them is a potential channel for that answer to leak back in. A
question as innocuous as "candidate C or candidate D?" invites an answer informed by knowledge the
run is supposed not to have, and neither party need intend it. Removing the questions closes the
channel structurally, the same way keeping the structure-proposer text-only removes its filesystem
channel. This is the argument that makes autonomy a *correctness* requirement rather than a
preference.

**Comparability.** The benchmark asks whether structural recovery degrades as modality complexity
climbs. A run with two human interventions and a run with none are not measuring the same thing, so
any variation in human input is a confound sitting directly on the dependent variable. Zero for every
run makes the axis clean by construction.

**The gates were not earning their cost.** In the one run where they were exercised as real
decisions, two interventions authorised two extra candidates; the second became the selected model and
carried the run's only structural miss. One data point, not a proof — but a human in the loop should
not be presumed to improve accuracy.

## 2. What replaces each gate

### 2.1 The build/approval gate — proceed
Formerly: show every candidate spec and wait before running the engine.

Now: **write the candidate `<tag>.yaml` specs, state them in the transcript, and proceed immediately.** The stating
is not optional — it is what preserves auditability once the waiting is gone. Print for each
candidate its tag, structure summary (compartments, absorption, elimination, parameterization),
initial estimates, IIV terms and error model, so a reader reconstructing the run afterwards sees exactly what was fitted
and can object after the fact. Autonomy removes the pause, not the disclosure.

### 2.2 Every candidate failed to converge — one bounded recovery, then submit
Formerly: escalate to the user.

Now, in order:

1. **Generate one recovery candidate** — the EDA base structure with deliberately conservative
   initials (closed-form solver where the base admits one, IIV on the clearance and volume terms only,
   proportional error, initials from the EDA's own `dose/AUC` and back-extrapolated `C(0)`). One
   attempt, and it counts against the fit budget.
2. **If that also fails, emit a conformant submission anyway** from the least-bad attempt: set
   `converged: no` in `run_meta.yaml`, rate **every** axis `low` in `structure.yaml:confidence`, and
   state in `notes:` that no candidate converged and which failure mode each hit. Then score it.

Never halt, and never silently pick a least-bad candidate while presenting it as a normal result. **A
failed run is a data point; a missing run is a hole in the ladder.** A rung with no row cannot be
distinguished later from a rung never attempted, which is strictly worse for the benchmark than a row
that honestly reads "nothing converged."

### 2.3 Two candidates too close to separate — deterministic tie-break
Formerly: present both and ask.

Now: apply in strict order until one wins — (1) lower **BIC**, (2) lower **AIC**, (3) fewer estimated
parameters, (4) fewer diagnostic flags, (5) lower condition number, (6) the candidate proposed
earliest (letter or iteration order). Step 6 cannot tie, so the rule always terminates.

Note this was already redundant: the candidate panel's own §6.4 gives "lower BIC, then lower AIC" as
the tie-break, so the instruction to ask was never the only available answer. Record in `EXPLORE.md`
which step decided it.

### 2.4 Spending remaining fit budget — rules, not invitations
The panel methodology's extension triggers (§6.2a's "a worker's recommendation names something a
further candidate should change", §6.2b's binding wrong-axis coverage requirement, §6.2c's OMEGA-block
richness recommendation) **fire automatically** when their stated conditions hold and budget remains.
They are conditions, not prompts. Evaluate them in order — 6.2b first because it is binding, then
6.2a, then 6.2c — and add at most one candidate per trigger.

One more trigger of the same kind: **when a critique, proposal or worker report names a specific,
single-fit, already-specified probe and declines it on expected value rather than on budget or
identifiability, fit it anyway if ≥ 25% of the fit budget remains.** The ceiling was raised to 30 so
that such fits are nearly free; a prior ("I expect little from it") is not a reason to leave an axis
untested. Evaluate it after 6.2c, and add at most one candidate for it.

### 2.5 Ambiguous truth→parameter mapping — never block
Take the label the adapter wrote (`rsnlme_labels.R`), then the parameter-mapping rules in
`aw-truth-scoring`, then record the row as unmapped and continue. If the fallback is reached, that is a
finding for `run-findings.md`, not a question.

### 2.6 A data-integrity defect the run has localised — measure it, and submit the clean fit

**The rule, in order:**

1. **The sensitivity fit is mandatory, not optional.** Once EDA or a diagnostic has identified *and
   localised* a defect — named the specific records and why they are inconsistent — you **must** fit
   the accepted structure again on the record set with those records excluded (filter them from the analysis copy of the CSV). Diagnosing without measuring is not compliance. One run diagnosed a defect precisely,
   wrote it up in four places, and never ran this fit, with 18 of 30 estimation runs still available.
2. **Submit the defect-excluded fit as the primary result**, with the full-data fit reported as
   sensitivity and the difference quantified in `structure.yaml:notes`, `EXPLORE.md` and the fit
   report. Both specs and both fits' outputs stay in `analysis/`.
3. **State the exclusion in `run_meta.yaml`** — the exclusion rule verbatim and the
   resulting observation count — so a reader can tell which record set produced the row. This is not
   optional either: a submission whose record set is not stated is not reproducible.
4. **The exclusion must be principled and stated, not fitted.** Exclude on the *defect's* definition
   (e.g. "observations timestamped before the dose that produced them"), never on which subset
   improves the fit. If you cannot write the rule without referring to the outcome, you do not have a
   localised defect — report it and submit the full-data fit.

**Why this direction.** These are fixture defects, not deliberately dirty data, so a fit to the
defective records measures data-handling policy rather than modelling skill — which is not what the
benchmark claims to measure. The evidence is one-sided: on the rung where this first arose, the three
architectures that excluded the affected records recovered essentially every parameter, while the one
that submitted as-delivered scored 1 PASS / 2 WARN / 2 FAIL **with a 5/5-PASS fit already on disk**.
Its structural recovery was identical either way, so nothing was gained by the conservative reading.

**Scope.** A fixture audit found defects of this class on only a few datasets. Do not go looking
for one to exclude — the trigger is a defect you have localised, not a suspicion.

## 3. Fit budget — a hard cap, because autonomy removes the natural brake

A human gate was also an implicit budget control. Without it, the extension rules in §2.4 could chain.

**Ceiling: 30 estimation runs per run**, counting technical retries, the §2.2 recovery
candidate, and the panel methodology's §5a perturbed-start confirmation re-fits, and excluding
VPC simulations (`aw-rsnlme-execution` §9).

**The unit is an estimation run — not a launcher call per candidate, and not a candidate model.** A single
candidate routinely consumes several slots (its first fit, a retry after a termination, a
perturbed-start confirmation), so "4 candidates" and "4 fits" are different numbers and the budget
tracks the second. Count the runs, not the models. That accommodates a 4-5 candidate panel, a §5a perturbed-start confirmation on each surviving
candidate, both the §6.2b and §6.2c additions with their own confirmations, technical retries, and a
recovery attempt -- with enough headroom that the §2.4 extension triggers can fire more than once
without the cap deciding the panel's shape.

**A fit that dies at or before iteration 0 does not count against the ceiling.** A run whose objective function
overflows on the first evaluation, or that aborts on an integration failure before completing an
iteration, writes no final estimates and no optimum — it measured nothing and cannot chain, which is
the property the cap exists to bound.

**The test is whether the run produced final estimates with a finite `neg2ll`, not whether
it looked unsuccessful.** A run that failed to converge, hit a boundary, tripped the plausibility gate
or converged to a bad optimum *did* estimate and *does* count; only a run that never got an optimum at all is exempt. Log
every such attempt in `EXPLORE.md` either way — exempt from the cap is not exempt from the record,
and a run that quietly re-fires speculative candidates because they are free is the behaviour the
ceiling is there to prevent.

**A mandatory correctness check is never skipped for budget.** A single evaluation at fixed
parameters (a dose-conservation or two-encoding reconciliation check) estimates nothing and cannot
chain, so it is outside the cap, and reaching the cap does not excuse it: a run that drops it has no
basis for any number it reports.

**When budget is short, a §5a confirmation re-fit outranks a new candidate.** Both draw on the same
cap, so the tie-break has to be fixed rather than judged: confirming that the candidates you already
have are ranked on their real optima beats adding one more you cannot rank reliably. Spend the
confirmation fits on the candidates whose OFVs are close enough that the ordering turns on them.

On reaching the cap: stop adding candidates, select from what converged, and record in `EXPLORE.md`'s
Open Questions that the cap bound, which trigger went unserved, and which candidates went
unconfirmed. **Never silently truncate** — a run that stopped exploring because it ran out of budget
must not read like one that stopped because it was finished.

## 4. What still halts

Only errors that no rule can resolve, and none of them are decisions:

- The launcher `scripts/run_rsnlme.ps1` is missing, or RsNLME is not installed.
- `datasets/<run-id>/input/` does not exist or lacks its `.csv`.
- The run directory path contains a space.
- The data guard refuses the dataset (negative `RATE`, several dose `CMT`). This is
  an engine limitation (`aw-rsnlme-execution` §1), so don't edit the data to get past it.
- A sealed path was read, breaking blinding — the run is void and must be reported, not finished.

Report these plainly and stop. Everything else has a rule.

## 5. The human-intervention metric is gone

There is no `n_human_interventions` field. Under this contract its value would be structurally `0` on
every run, so it measured nothing, and it has been removed from `run_meta.yaml`, the leaderboard, the
scorer, the score report and the fit-report provenance table rather than left sitting at zero. Do not
reintroduce it, and do not substitute a proxy for it.

What replaces it as the operational limit is the **fit-budget ceiling** in §3 — a count of
estimation runs, which measures the work the run actually did instead of the help it received.

## 6. Prerequisite: the tool-permission allowlist

Removing the workflow gates is not sufficient on its own — the harness will still prompt for
permission on each launcher and `Rscript` call, which stalls the run just as effectively. Pre-approve
`PowerShell` and `Read`/`Write`/`Edit`/`Glob`/`Grep` in the project's `.claude/settings.json`, and deny
reads of `datasets/*/truth/**`. Project-relative `deny` patterns work; absolute-path deny patterns do
not, and an `allow` rule only pre-approves, it never confines. Confining a run to the project directory
is therefore an instruction, not a mechanically enforced sandbox: do not treat the allowlist as one.
