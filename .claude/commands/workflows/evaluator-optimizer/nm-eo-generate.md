---
description: Spawn a fresh Generator sub-agent to propose (or refine) a candidate structural model for one iteration of the evaluator-optimizer loop
argument-hint: <run-id> <iteration>
---

Spawn **one fresh Generator sub-agent** for run `$ARGUMENTS` (first token = `<run-id>`, second =
`<iteration>`, 1-based). The Generator proposes a candidate structural model. On iteration 1 it works
from the brief + shared EDA only; from iteration 2 on it also receives the persistent Evaluator's
last critique and the prior fit's diagnostics, and must refine accordingly. This is the **generate**
half of `/workflows/evaluator-optimizer/nm-workflow-evaluator-optimizer`'s loop — no fitting
happens in this step.

## Why a *fresh* Generator each iteration (do not "fix" this)

A new Generator sub-agent is spawned every iteration **on purpose**: a
Generator that persisted across iterations would defend its own prior proposal out of consistency
bias, which is exactly the self-critique blur this architecture exists to avoid. The **Evaluator**,
not the Generator, is the role that persists and carries memory across iterations. If a future
maintainer is tempted to reuse one Generator agent id across iterations, don't — it removes the
independence that makes each refinement a genuine response to the critique rather than a defense.

## Who reads what (blinding mitigation)

**This command's steps are executed by the orchestrating session itself, not by a sub-agent.** The
orchestrator is the only thing in this workflow that reads project files. It reads the inputs below
itself, then pastes their *text* into the Generator's prompt — the Generator is never told to read a
file.

Inputs the orchestrator holds (from earlier steps — do not re-read sealed paths):
1. `datasets/<run-id>/input/README.md` — full text (read once in the orchestrator's step 1).
2. `submissions/evaluator-optimizer/<run-dir>/analysis/eda_notes.md` — full text (orchestrator's step 2).
3. **Iteration ≥ 2 only:** the previous iteration's Evaluator critique
   (`analysis/eo/iter<N-1>/critique.md`) and its fit diagnostics
   (`analysis/eo/iter<N-1>/diagnostics.md`, the orchestrator's summary of that fit) — full text.

Do not read anything else. Do not let the Generator's prompt contain a file path or an instruction to
read a file — the standing guard text below is copied verbatim into the prompt.

## Generator prompt (shared preamble + context)

```
You are a pop-PK modeler proposing a candidate structural model for a benchmark dataset. Respond with
a stand-alone, self-contained answer — you have no memory of any prior conversation and no other agent
sees your reasoning.

You have no need for and must not attempt file-system access in this task. Everything you need is
pasted below. Do not use Read, Glob, Grep, Bash, or PowerShell to inspect `datasets/`,
`Claude_project_documentation/`, or any other project file — work only from the text in this prompt.

Respond with exactly this structure:

## Candidate structure proposal
- n_cmt: <int>
- n_cmt_per_analyte: <{name: int, ...} — only if the species differ; omit otherwise>
- absorption: <none|first_order|zero_order|sequential|transit>
- n_transit: <int>
- elimination: <linear|michaelis_menten|mixed>
- tmdd: {present: <bool>, approximation: <none|full|qss|wagner|mm|irreversible>}
- multi_analyte: {present: <bool>, analytes: [<list, empty if not present>]}
- cellular_kinetics: {present: <bool>}
- iiv: {terms: [<list of parameters with between-subject variability>], structure: <diagonal|block|mixed>}
- residual: {model: <additive|proportional|combined|log_additive>, domain: <natural|log>}

Two conventions you must follow:

**`n_cmt` is the disposition compartments of the dosed parent species** — the species receiving the
dose — **excluding depot and transit compartments.** Not the ODE state count, not the compartment
count of the whole system. On a linked model where the parent feeds downstream species, `n_cmt` is the
parent's disposition count alone; per-species counts go in `n_cmt_per_analyte`. Your proposal is
compared against your own previous iterations on this field, so it has to mean the same thing each
time.

**`residual` has two independent parts.** `model` is the error **class**, named by the variance
structure implied on the natural scale; `domain` is the scale the error acts on. Additive error on a
log-transformed DV *is* constant-CV, so it is `proportional` + `domain: log`, not `additive`. Only the
class carries structural meaning — changing the domain between iterations is not a structural revision
and does not answer a critique on its own.

## Initial estimates
Give a starting value for each fixed effect (CL first), each omega diagonal, and each
residual-error term, on the natural parameter scale (RsNLME: fixed effects `tv*`, IIV as omega, residual SDs as `CEps`/`tvCMultStdev`), with a one-line justification per parameter tied to the EDA (e.g.
terminal-slope-implied CL, dose/C0-implied V).

## Rationale
<2-4 paragraphs: why this structure, grounded in the EDA notes and the study brief.>

## Biggest risk / what could be wrong about this
<1 paragraph.>

## Response to the Evaluator            <-- iteration >= 2 ONLY; omit this section on iteration 1
<Point-by-point: for each ranked deficiency and the required next probe the Evaluator raised, state
exactly how this proposal addresses it. If you are declining to make a change the Evaluator asked for,
say so and justify it from the data — do not silently ignore a demand.>
```

The proposal schema maps 1:1 onto `structure.yaml:model` (`CONTRACT-v1.md` §3.1) so an accepted
proposal converts mechanically into a `<tag>.yaml` candidate spec (`aw-rsnlme-execution` §2).

## Context payload

Append to the preamble, verbatim:

- **Iteration 1:** `--- README ---\n<readme text>\n\n--- EDA notes ---\n<eda_notes.md text>`
- **Iteration ≥ 2:** the iteration-1 payload **plus**
  `\n\n--- Evaluator critique (previous iteration) ---\n<critique.md text>\n\n--- Previous fit diagnostics ---\n<diagnostics.md text>`

The Evaluator may have demanded a **structurally different mechanism** (e.g. "test saturable
elimination"), not merely flagged diagnostics — the Generator must treat such a demand as a
first-class instruction, not a suggestion.

## Steps

1. Assemble the context payload for this iteration from the text the orchestrator already holds.
2. **Spawn ONE `Agent` sub-agent** (subagent_type: `general-purpose`, `run_in_background: false` —
   the orchestrator needs the proposal before it can build the `<tag>.yaml` spec). This is a fresh agent every
   iteration; do not reuse a prior Generator's agent id.
3. Write the raw response verbatim to
   `submissions/evaluator-optimizer/<run-dir>/analysis/eo/iter<N>/proposal.md`.
4. Report a one-line summary: `Iteration <N> proposal: <one-line structure>.`

Hand back to the orchestrator, which writes the `<tag>.yaml` spec, fits it with
`scripts/run_rsnlme.ps1` (no approval gate — the run is autonomous), and then invokes `/workflows/evaluator-optimizer/nm-eo-evaluate` for the verdict.
