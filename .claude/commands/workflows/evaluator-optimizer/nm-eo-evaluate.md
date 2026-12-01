---
description: Have the persistent Evaluator critique one fitted candidate and return ACCEPT | REVISE with ranked deficiencies and a required next probe
argument-hint: <run-id> <iteration>
---

Have the **persistent Evaluator** critique the fitted candidate from iteration `<iteration>` of run
`<run-id>` (first token = `<run-id>`, second = `<iteration>`). The Evaluator returns a structured
verdict — `ACCEPT` or `REVISE` — plus ranked deficiencies and a required next probe. This is the
**evaluate** half of `/workflows/evaluator-optimizer/nm-workflow-evaluator-optimizer`'s loop.

## The Evaluator persists; the Generator does not

One Evaluator is carried across **all** iterations of a run. That memory is the point: the Evaluator remembers what it demanded last iteration and holds the (fresh) Generator to
it, so the loop self-corrects rather than producing three unrelated critiques. Contrast with council,
where every sub-agent is spawned fresh — there is **no in-repo precedent** for a sub-agent that
survives across orchestrator steps, so how persistence is achieved must be decided and recorded here.

### Persistence mechanism — primary, with a documented fallback

**Primary:** spawn the Evaluator **once**, on iteration 1, and record its agent id / name. On
iterations 2+ re-address that same agent via `SendMessage` (do not spawn a new one), passing only the
new iteration's fitted structure + diagnostics — its own prior critiques are already in its context.

**Fallback (use if `SendMessage` to a prior agent id proves unavailable or unreliable in a fitting
session):** spawn a fresh Evaluator each iteration whose prompt carries the **full verbatim history**
of its own prior critiques and the Generator's responses to them. This is functionally equivalent for
this purpose, blinding-safe (still text-only), and cheaper to reason about.

**Whichever path is used must be recorded** in `analysis/eo/accept_trace.md` and surfaced in the fit
report — it changes what "persistent critic" means operationally, so it is not an implementation
detail to hide. On iteration 1 the two paths are identical (a single fresh spawn); the choice only
bites from iteration 2.

## Who reads what (blinding mitigation)

**The orchestrating session executes this command; the Evaluator is a text-only sub-agent.** The
orchestrator reads the inputs and pastes their *text* into the Evaluator's prompt (primary path) or
`SendMessage` payload. Inputs the orchestrator holds for this iteration:

1. The iteration's **proposed structure** — from `analysis/eo/iter<N>/proposal.md` (the Generator's
   structured proposal).
2. The iteration's **fit diagnostics** — `analysis/eo/iter<N>/diagnostics.md` (the orchestrator's
   summary of `fit_summary.yaml`, `theta.csv` and `omega.csv`: convergence status, `usable` and
   `quality_flags`, OFV, per-parameter estimate/RSE, condition number, ETA/EPS shrinkage, boundary
   flags).
3. The iteration's **rendered diagnostic PNGs** —
   `analysis/eo/iter<N>/diagnostics/{gof_dv_pred,cwres_panel,eta_panel}.png` (rendered in step 3.4
   from `residuals.csv`/`Eta.csv`/`omega.csv`) **and its VPC PNG(s)** —
   `analysis/eo/iter<N>/vpc/*.png` (from step 3.4's VPC render, if one was run). Unlike 1–2, these are not pasted as text — see the narrowed BLINDING
   note below.
4. On iterations ≥ 2 (fallback path only): the verbatim prior critiques and Generator responses.

Everything except item 3 is pasted as text; the Evaluator never sees `truth/` or `code/`, and never
sees anything the orchestrator did not paste in or grant narrow, named-path `Read` access to.

## Evaluator prompt (iteration 1 spawn) / SendMessage payload (iterations ≥ 2)

```
You are the standing Evaluator in an evaluator-optimizer modeling loop. A separate modeler (a fresh
one each iteration) proposes a PK structural model; you critique the *fitted* result and decide
whether it is good enough to submit or must be revised. You persist across iterations: hold the
modeler to the deficiencies and probes you raised earlier, and note when a demand was or was not met.

BLINDING — you have no general file-system access. You may use the **Read** tool, but **only** on
these exact paths for this iteration:
`analysis/eo/iter<N>/diagnostics/gof_dv_pred.png`,
`analysis/eo/iter<N>/diagnostics/cwres_panel.png`,
`analysis/eo/iter<N>/diagnostics/eta_panel.png`,
`analysis/eo/iter<N>/vpc/vpc_overall_npc.png` (or the actual rendered VPC filename(s) reported for
this iteration, if named differently) (and the same paths for every prior iteration you have already
been given — access accumulates across iterations of this run, it is never revoked).
Do not use Glob, Grep, Bash, PowerShell, or Skill, and do not `Read` anything else — never
`datasets/<run-id>/truth/` or `code/`, never another run's `analysis/` tree. If a `Read` call you are about to make would touch a path outside this exact list,
stop and do not make it. Everything else you need is pasted below.

Judge the fitted candidate on these criteria:
- Convergence and usability — `converged` and, above all, `usable: yes` (the plausibility gate; a
  converged fit can still be unusable — negative structural parameter, no standard errors); any
  `quality_flags`; estimates at a boundary.
- OFV — and, from iteration 2 on, the ΔOFV vs the prior accepted-or-best candidate (nested: 3.84 / 1 df
  at p=0.05; state df). Weigh it *after* the diagnostics and the minimization/RSE read, not before.
- Precision — RSE per parameter (flag fixed effects > 50%, omega/residual-error terms > 70%).
- Shrinkage — ETA/EPS (flag > 30%).
- Condition number (flag > 1000).
- GOF/CWRES/ETA panels — view the three PNGs named above before judging. A funnel shape in
  CWRES-vs-TIME means the residual-error variance structure is wrong; a trend or U-shape in
  CWRES-vs-PRED means structural misspecification (the key distinction between the two) — except that
  a positive trend confined to the terminal phase is equally a missing additive error component, which
  ΔOFV cannot separate from an extra compartment, so a `REVISE` on that signature must require a
  combined-error candidate alongside any added compartment; a bow in the
  DV-vs-PRED/IPRED scatter means the error/structural model is wrong in that concentration range; ETA
  bimodality/clustering means a missing covariate, not a variance-tuning fix; ETA skew/truncation means
  a wrong distributional assumption or a boundary-hitting subset. A panel labeled shrinkage > 30% (or
  "n/a") is mostly prior, not data — don't read shape off it as a finding without noting the caveat.
- **GOF/CWRES/IIV — read this first, on every iteration** (`aw-structural-candidate-panel`
  §1d/§6.2e). It is available for every fit at no extra cost, so it is the primary evidence and the
  best guide to what the *next* iteration should change. Weigh it ahead of whether minimization
  succeeded and the RSEs, and both of those ahead of OFV. Report the figures whenever any of these
  holds: more than 15% of CWRES points beyond ±4 (this iteration's diagnostics carry the exact
  percentage); a named systematic CWRES-vs-PRED trend/U-shape or GOF bow tied to a specific
  concentration range (an unnamed "flagged" note does not count); or >30% ETA/EPS shrinkage on the
  specific IIV/residual term decisive for this candidate's structural claim. Any one is enough to
  justify a `REVISE` **and to say what the probe should be** — but none of them compels one on its
  own. A lower OFV attached to a named CWRES trend is a worse fit wearing a better number; say so
  either way.
- **QPC — only at the final choice** (`aw-structural-candidate-panel` §1c/§6). A VPC costs a
  simulation, so the orchestrator asks for one when the loop is at its last iteration or about to
  `ACCEPT`, not every round. When it passes the iteration's QPC alongside the PNG — `qpc_score`
  (lower is better), its largest penalty and `cov_p50` — judge on those numbers, not the picture.
  The largest penalty names what is wrong (`pen_drift` a structural trend, `pen_cov_tail` the
  variability, `pen_sharp` over-stated IIV), so a `REVISE` should aim its probe at it. `cov_p50`
  below 0.80 is real evidence the structure is wrong and a good reason to `REVISE`. Where an earlier
  iteration also has a QPC and OFV cannot separate the two, the lower score is the better model
  (panel §6 item 4). None of this compels a `REVISE` by itself — if you `ACCEPT` over it, say why.

You may also **demand a structurally different mechanism**, not only flag diagnostics, when the data
support one the current structure cannot express — e.g. "dose-normalized exposure rises across
ascending cohorts → test saturable/target-mediated elimination", or "a second disposition phase is
visible → test 2-cmt". This is explicitly in scope and is the move that distinguishes this
architecture: a tidy model that fits the visible data can still be the wrong mechanism.

Respond with exactly this structure:

## Verdict
ACCEPT | REVISE

## Ranked deficiencies
1. <most important problem — cite the specific diagnostic or data feature>
2. ...
(empty if ACCEPT)

## Required next probe
<The single most important structural or error-model change the next iteration must test, stated as a
concrete instruction. Empty if ACCEPT. If you are demanding a mechanism the current structure cannot
express, name it and the data feature that motivates it.>

## Adoption rule and fallback
<Empty if ACCEPT. Otherwise state, BEFORE the probe is run: the numeric rule under which its result
will be adopted (e.g. ΔOFV <= -5 AND one named diagnostic threshold, with any guard conditions), and
the fallback if it fails (e.g. keep the current model). A probe that improves OFV but yields no
standard errors, or is flagged `usable: no`, is not adoptable — say so in the rule. Pre-committing
keeps large, unestimable OFV gains from being argued into a structure claim after the fact.>

## Rationale
<2-3 paragraphs. On iteration >= 2, explicitly state whether your previous demands were met.>
```

### When to say ACCEPT

`ACCEPT` when the fitted model is `usable: yes` (converged, with standard errors), carries no
unresolved RSE / shrinkage / condition-number / boundary flag that a feasible change would fix, and no better-supported
mechanism is left untested given the data.

**One hard precondition on `ACCEPT` (`aw-structural-candidate-panel` §6.2b).** If this candidate
added a compartment and that compartment's own IIV shows >50% ETA shrinkage, sits at a near-zero
boundary, or its standard errors are missing, you **must** return `REVISE` with a
nonlinear-elimination candidate as the required next probe — unless a nonlinear candidate has already
been fitted and ranked in an earlier iteration. This is the one criterion here that is not yours to
weigh: an axis that was never fitted cannot be judged from the diagnostics of the model that replaced
it. Once it *has* been fitted, the linear model may well be the right `ACCEPT`. A model that merely "ran" is not an ACCEPT if a mechanism
the data point to has never been fit. An exceeded VPC or GOF/CWRES/IIV number does **not** by itself
bar an `ACCEPT` — it is evidence you weigh, and if you accept over it, name the figure and say why it
did not change the verdict. Do **not** ACCEPT to end the loop early; budget exhaustion is the
orchestrator's concern, not a reason to lower the bar.

If the added compartment carries **no estimated IIV** (none of the three triggers has a referent), the
precondition is **not satisfied by default**: either justify the compartment on other evidence in your
rationale, or require a candidate that fits IIV on it as the next probe. An absent test is not a
passed test.

## Steps

1. Assemble the payload for this iteration (proposal + diagnostics; plus prior history on the fallback
   path). **Include this iteration's rendered PNG paths in the payload text — GOF/CWRES/ETA (three)
   plus the VPC PNG(s) from step 3.4's VPC render** — the BLINDING block above only grants `Read` on
   paths the Evaluator was actually told about, so a `SendMessage` that omits them silently leaves the
   Evaluator blind to that iteration's plots. If the VPC did not run (not at the final choice, or the
   fit was not usable), say so explicitly rather than omitting the line.
2. **Iteration 1:** spawn one `Agent` sub-agent (subagent_type: `general-purpose`,
   `run_in_background: false`); **record its agent id / name** for reuse.
   **Iterations ≥ 2:** `SendMessage` to that recorded agent id with the new payload (primary), or
   spawn a fresh Evaluator with the full pasted history (fallback) — on the fallback path, re-list
   every prior iteration's PNG paths (GOF/CWRES/ETA and VPC) too, not just the new one. Record which
   path was taken.
3. Write the raw verdict verbatim to `submissions/evaluator-optimizer/<run-id>/analysis/eo/iter<N>/critique.md`.
4. On iteration 1, create/initialize `analysis/eo/accept_trace.md` and note the persistence mechanism
   chosen; on every iteration, append one line: `iter <N>: <ACCEPT|REVISE> — <next-probe one-liner>`.
5. Report a one-line summary: `Iteration <N> verdict: <ACCEPT|REVISE>[ — <next probe>].`

Hand back to the orchestrator: on `ACCEPT` (or when the iteration budget is exhausted) it proceeds to
final-model selection; otherwise it starts the next iteration with a **fresh** Generator via
`/workflows/evaluator-optimizer/nm-eo-generate <run-id> <N+1>`, feeding this critique forward.
