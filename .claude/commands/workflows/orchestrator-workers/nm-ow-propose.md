---
description: Dispatch the structure-proposer worker — a text-only specialist that turns EDA findings into a short, fittable candidate list
argument-hint: <run-id> [r<N>]
---

Dispatch the **structure-proposer worker** for run `$ARGUMENTS` (`<run-dir>` is `<run-id>-r<N>`). This is step 3 of
`/workflows/orchestrator-workers/nm-workflow-orchestrator-workers`. Unlike the EDA/fitter/diagnostics
workers, this one is **text-only** (no tool access at all, including the `Skill` tool) — it only
needs to reason over what the coordinator pastes into its prompt, so keeping it text-only removes any
blinding risk surface for this step entirely.

## Who reads what

The coordinator has already read `eda_notes.md` (step 2) and `README.md` (step 1). It also loads the
`aw-structural-candidate-panel` skill **itself** and distills the relevant panel table + decision rules
into the prompt below — the worker never invokes the skill or any tool.

## Steps

1. **Build the dispatch prompt.** Spawn one `Agent` tool call, `subagent_type: general-purpose`,
   `run_in_background: false`. The prompt is:

   ```
   You are the structure-proposer worker in an orchestrator-workers benchmark pipeline. Your job is
   to turn the EDA findings below into a short, fittable list of 3-5 candidate PK structural models —
   not an exhaustive search, and not a single committed guess. You have no need for and must not
   attempt file-system or tool access in this task (no Read, Glob, Grep, Bash, PowerShell, or Skill
   invocation) — everything you need is pasted below.

   --- README ---
   <readme text>

   --- EDA notes ---
   <eda_notes.md text>

   --- Panel-selection guidance (from the aw-structural-candidate-panel skill) ---
   A panel is 3-5 candidates, each a small variation around the EDA-suggested base structure — always
   test at least one candidate one step away from the base (e.g. ±1 compartment), so the comparison
   has a contrast, not just a single hypothesis restated three ways. Do not vary more than one axis
   per candidate (compartment count, absorption model, error model, elimination linearity) — one
   variation per candidate keeps the downstream fit comparison interpretable. Typical starting panels
   by data profile:
   - oral small molecule: 1-cmt oral prop · 2-cmt oral prop · 1-cmt oral prop without ETA(KA)
   - IV small molecule: 1-cmt IV prop · 2-cmt IV prop · 2-cmt IV combined
   - biologic / mAb: 2-cmt IV prop · 2-cmt IV combined · 2-cmt SC (ka, F1) prop
   If the EDA notes show dose-normalized exposure RISING with dose level across ascending-dose
   cohorts -- `AUC_last/dose` higher at the top dose, or dose-normalized profiles that do not
   superpose -- that is the saturable-elimination signature: elimination saturates as concentration
   rises, so clearance falls and exposure grows MORE than proportionally. Include a
   nonlinear-elimination (Michaelis-Menten) candidate as an alternative to "more compartments" -- do
   not default to compartment count alone when the data cues nonlinear elimination instead.
   Note the direction: exposure falling per unit dose is the opposite cue and points at saturable
   absorption or auto-induction, not at saturable elimination.

   For EACH candidate, respond with exactly this structure (this schema maps 1:1 onto
   `structure.yaml:model` and also gives the coordinator everything it needs to write a candidate
   `<tag>.yaml` spec without asking you again):

   ## Candidate <A|B|C>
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
   - initial_estimates: {fixed: [<name: value, ... e.g. tvCl: 5, tvV: 50, tvKa: 1 — one per structural
     parameter the structure implies>], omega: [<name: variance, ...>], residual_sd: <value>}

   Two conventions, both binding on every candidate:

   **`n_cmt` is the disposition compartments of the dosed parent species** — the species receiving the
   dose — **excluding depot and transit compartments.** Not the ODE state count, not the compartment
   count of the whole system. On a linked model where the parent feeds downstream species, `n_cmt` is
   the parent's disposition count alone and the per-species counts go in `n_cmt_per_analyte`. Your
   candidates are compared against each other on this field, so all of them must count it the same way.

   **`residual` has two independent parts.** `model` is the error **class**, named by the variance
   structure implied on the natural scale; `domain` is the scale the error acts on. Additive error on a
   log-transformed DV *is* constant-CV, so it is `proportional` + `domain: log`, not `additive`. Only
   the class carries structural meaning.

   ### Rationale
   <1-2 paragraphs — why this candidate, and what in the EDA notes or panel guidance motivates it>

   ### What would falsify this candidate
   <1 sentence — the diagnostic signature that would tell the fitter/diagnostics workers this
   candidate is wrong (e.g. "ΔOFV vs the 1-cmt base does not clear 3.84", "ETA shrinkage on the
   peripheral compartment near 100%")>

   Propose 3-5 candidates total. Report your own total input + output tokens consumed in this task at
   the end, under a `## Token usage` heading, so the coordinator can aggregate it into
   `tokens_trail.csv`.
   ```

2. **Fire the single Agent call** and record the raw response verbatim to
   `submissions/orchestrator-workers/<run-dir>/analysis/proposals.md`.

3. **Record the worker's self-reported token usage** for the `tokens_trail.csv` aggregation step.

4. Report a one-line summary: `Structure-proposer: <n> candidates — <tag1>, <tag2>, ...`.

Hand off to the coordinator's own step 4 (write each candidate's `<tag>.yaml` spec per
`aw-rsnlme-execution` §2, one per candidate, then state the batch) next — this command does not build
or run anything itself.
