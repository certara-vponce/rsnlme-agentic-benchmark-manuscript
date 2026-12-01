---
description: Spawn 5 independent pop-PK advisor personas to propose candidate structural models (stage 1 of the council workflow)
argument-hint: <run-id> [r<N>]
---

Spawn 5 independent, mutually-blind advisor sub-agents for run `$ARGUMENTS` (`<run-id>` = first token, `<run-dir>` = `<run-id>-r<N>`, replicate `r1` if absent), each proposing ONE candidate structural model from the shared EDA. This is stage 1 of `/workflows/council/nm-workflow-council` — no model fitting happens in this step.

## Who reads what (blinding mitigation)

**This command's steps are executed by the orchestrating session itself, not by a sub-agent.** The
orchestrator is the only thing in this whole workflow that reads project files. It reads the three
inputs below itself, then pastes their *text* into each advisor's prompt — no advisor is ever told
to go read a file.

1. Read `submissions/council/<run-dir>/analysis/eda_notes.md` (written by the orchestrator's shared
   EDA step) — full text.
2. Read `datasets/<run-id>/input/README.md` — full text.
3. Read `submissions/council/<run-dir>/analysis/naive_fitter_context.md` (written by the orchestrator
   in the same EDA step; contains only the README + a copy of the raw `<run-id>.csv`, never
   EDA-derived summaries) — full text.

Do not read anything else. Do not let any advisor's prompt contain a file path or an instruction to
read a file — see the standing guard text below, which is copied verbatim into every advisor prompt.

## Shared advisor preamble (prepend to every persona prompt)

```
You are one advisor in an independent, blind panel proposing a candidate PK structural model for a
benchmark dataset. You cannot see what any other advisor proposes, and no other advisor can see you.
Do not name yourself, your persona, or reference "other advisors" anywhere in your answer — write a
stand-alone, anonymous submission. It will be read by peer reviewers who do not know who you are.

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

### Rationale
<2-4 paragraphs>

### Biggest risk / what could be wrong about this
<1 paragraph>

## Two field conventions you must follow

**`n_cmt` is the number of disposition compartments of the dosed parent species** — the species that
receives the dose — **excluding depot and transit compartments.** It is not the number of ODE states
and not the number of compartments in the whole system. If you propose a linked model where a parent
feeds one or more downstream species, `n_cmt` is the parent's disposition count alone; put the
per-species counts in `n_cmt_per_analyte`. Your proposal will be compared field-by-field against
other proposals, so a count taken over the whole system instead of the parent's disposition makes
your structure unreadable next to theirs.

**`residual` has two independent parts.** `model` is the error **class** — name it by the variance
structure implied on the natural scale. `domain` is the scale the error acts on. Error that is
additive on a log-transformed DV *is* constant-CV, so its class is `proportional` with
`domain: log`, not `additive`; `additive` + `domain: natural` means constant SD on the natural scale.
Only the class carries structural meaning, so do not let the domain you would write the model in
change the class you declare.
```

The proposal schema maps 1:1 onto `structure.yaml:model` (`CONTRACT-v1.md` §3.1) so a winning
proposal converts mechanically into a `<tag>.yaml` candidate spec (`aw-rsnlme-execution` §2) later.

## The 5 persona prompts

Append ONE of the following to the shared preamble above, then append the shared context (see
"Context payload per persona" below).

**1. Minimalist**
> Argue for the fewest compartments and parameters that plausibly fit what the EDA notes show.
> Default to the simplest structure that isn't contradicted by the data; treat every added
> compartment, transit term, or nonlinear term as something that must earn its place. Prefer
> diagonal IIV and proportional residual error unless the EDA gives a specific reason otherwise.

**2. Mechanistic Advocate**
> Argue from the drug's modality/class and physiology, as described in the study README, not just
> the raw data shape. If the modality (biologic, ADC, oncology target, cellular therapy, etc.)
> typically exhibits target-mediated disposition, nonlinear elimination, or multi-analyte kinetics,
> put that candidate on the table even if the EDA signal is subtle — a panel that never proposes the
> mechanistically-plausible structure cannot recognize it later no matter how well it fits what it
> did try.

**3. Diagnostics Skeptic**
> Before proposing anything, hunt for what will fail to converge or fail to be identifiable given
> this design: pre-Cmax sample density (KA identifiability), subject/observation count vs. the
> number of parameters you'd need to estimate, likely OMEGA boundary risk for any block structure,
> and whether the sampling schedule can actually support the compartment count you're tempted to
> propose. Propose the structure most likely to fit cleanly with acceptable RSE and no boundary
> issues, even if a fancier structure might be "truer."

**4. Naive Fitter**
> You are shown only the study README and the raw dataset — no exploratory data analysis of any
> kind has been done for you. Propose the structural model you would default to for a study of this
> design (modality, route, dosing, sampling), using only what a modeler would know before ever
> looking at the data's shape. Do not ask for additional analysis — work with what you have.

**5. Pragmatist**
> You care about ending up with a converged, deliverable, defensible model — not the theoretically
> "best" one. Favor structures that fit cleanly as closed-form (`closed_form: true`) structures and a small
> number of estimation runs; be wary of exotic ODE-based mechanisms (TMDD, multi-analyte) unless the EDA
> gives strong, unambiguous support, because they carry real risk of non-convergence within a
> bounded fit budget. If in doubt between a mechanistically-truer structure and a robustly-fittable
> one, say so explicitly and pick the fittable one.

## Context payload per persona

- **Minimalist, Mechanistic Advocate, Diagnostics Skeptic, Pragmatist** each get, appended verbatim:
  `--- README ---\n<readme text>\n\n--- EDA notes ---\n<eda_notes.md text>`
- **Naive Fitter** gets, appended verbatim: `--- README ---\n<readme text>\n\n--- Raw dataset ---\n<naive_fitter_context.md text>`

**Deliberate deviation, stated here explicitly so it is never mistaken for a bug:** the Naive Fitter
is the only persona that does not receive `eda_notes.md`. This is intentional — it is the workflow's
built-in check for whether the shared EDA step biases the other four advisors identically before any
of them ever proposes a structure (an EDA-induced groupthink / curse-of-knowledge probe). If a future
maintainer is tempted to "fix" this by giving the Naive Fitter the EDA notes too, don't — that would
remove the one persona this workflow uses to detect that exact failure mode.

## Steps

1. Read the three inputs listed above.
2. Build the 5 full prompts (shared preamble + persona + context payload).
3. **Fire all 5 as parallel `Agent` tool calls in a single message** (subagent_type: `general-purpose`,
   `run_in_background: false` — the orchestrator needs all 5 results before continuing). Label each
   with its persona name for your own bookkeeping, not for the sub-agent's own knowledge of others.
4. Write each raw response verbatim to `submissions/council/<run-dir>/analysis/council/round1/raw/<persona-slug>.md`
   (slugs: `minimalist`, `mechanistic-advocate`, `diagnostics-skeptic`, `naive-fitter`, `pragmatist`).
5. **Duplicate-collapse check:** compare the 5 structured proposals on every `structure.yaml`-scorable
   field (`n_cmt`, `absorption`, `elimination`, `tmdd.*`, `multi_analyte.*`, `cellular_kinetics.*`,
   `residual.model` — ignore `iiv` nuance, and `residual.domain`, for this comparison only). If ≥2
   proposals agree on all of these, collapse them into one candidate: keep one proposal's text as the
   canonical rationale, append a one-line note listing which other persona(s) independently reached
   the same structure, and treat it as a single candidate going forward.

   **Before comparing, check that every proposal counted `n_cmt` the same way** — the parent species'
   disposition compartments, excluding depot and transit. Two advisors who proposed the same structure
   but counted differently look distinct and will not collapse; two who proposed different structures
   can look identical. If a proposal's `n_cmt` disagrees with its own rationale, take the rationale as
   authoritative, recount under the convention, and note the correction in the round-1 record — do not
   silently propagate a number that means something else.
6. Report a one-line summary: `Stage 1: 5 proposals -> <n> distinct candidate(s) after collapse.`

Hand off to `/workflows/council/nm-council-review $ARGUMENTS 1` next (anonymize + peer review). If
the collapse left exactly 1 distinct candidate, skip straight past review/narrowing — that single
structure is deterministically the stage-2 input (see the orchestrator's step 4).
