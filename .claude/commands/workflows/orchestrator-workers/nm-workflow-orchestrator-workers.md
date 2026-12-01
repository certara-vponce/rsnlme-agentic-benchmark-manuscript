---
description: Run the orchestrator-workers workflow against a benchmark dataset — coordinator dispatches EDA / structure-proposer / fitter / diagnostics specialist workers, each in its own context, then synthesizes
argument-hint: "<run-id> [r<N>]"
---

Run the **orchestrator-workers** benchmark workflow against `datasets/<run-id>/input/`. `$ARGUMENTS`
is `<run-id> [r<N>]` (e.g. `dataset4 r2`); the replicate defaults to `r1`, and the engine is always
RsNLME. This architecture answers the structural-model question by **decomposition + delegated
execution**: a coordinator (this session) dispatches four specialist sub-agents (EDA,
structure-proposer, fitter, diagnostics), each with its own context, then synthesizes their reports
into a final model — instead of single-react's one-agent ReAct loop, council's independent-vote
consensus, or evaluator-optimizer's critique loop. The workflow reads only the blinded `input/`
bundle, never `truth/` or `code/`.

**Distinguishing feature vs. council/evaluator-optimizer:** those two architectures keep every
sub-agent **text-only** (pure text-in/text-out, no tool access) as a blinding-simplicity choice. Here,
the EDA, fitter, and diagnostics workers get **real tool access** and actually execute their subtask
inside their own scoped context (EDA runs R; the fitter invokes RsNLME directly) — the coordinator's
job is decomposition and synthesis, not relaying pasted text for every step. Only the
structure-proposer worker stays text-only (it has no need for file access).

Load `aw-engine-selection` first: its §2 lists the skills this workflow uses (the shared layer plus
`aw-rsnlme-execution`). Invoke each before the relevant step.

**Run directory.** `<run-dir>` is `<run-id>-r<N>` (first run `-r1`). **Every
`submissions/orchestrator-workers/<run-dir>/` path below, including every path you hand to a worker,
means that directory.** Never overwrite an existing run directory — pick the next free `r<N>`.

---

## Blinding guard (enforce before anything else)

This workflow is **blinded**. It may read **only** `datasets/<run-id>/input/` (the `<run-id>.csv`,
`README.md`, `dps.xlsx`) and its own `submissions/orchestrator-workers/<run-dir>/` tree. It must
**never** read any answer-key path:

- `datasets/<run-id>/truth/` or `datasets/<run-id>/code/` (the sealed truth + generator).
- Any document that names the true per-dataset structure.
- **Any other run's `submissions/` or `scoring/` output — another architecture's, another replicate
  of this dataset, or another dataset's, including one already scored.** This is not sealed truth, but
  it is another, independent workflow's own reasoning/decisions on the same dataset; reading it before
  your own submission is final contaminates the cross-architecture comparison the benchmark exists to
  make. Directory names are content too (candidate directories encode the structural hypothesis), so
  do not list another run's `analysis/` either. If you need cross-architecture comparison, that is a
  post-hoc analysis task, never part of a fitting run. This applies to every tool-using worker
  dispatched by this file too — each worker's own scoping instruction
  (`nm-ow-eda.md`/`nm-ow-fit.md`/`nm-ow-diagnose.md`) must carry the same restriction, not just the
  orchestrating session.

**Pre-check:** before step 0, confirm none of the above has been read in this session. If a sealed
path has already been read, **stop and report**: the run is no longer blind and its result is not
valid. If you are developing or debugging this workflow itself, any `submissions/`/`scoring/`/
`leaderboard/leaderboard.csv` output from a test run is a **development artifact, not a scored
result**: use a throwaway run-id or clean up afterward.

### Multi-agent blinding surface

This workflow spawns 4 kinds of specialist worker (EDA, structure-proposer, one fitter + one
diagnostics per candidate). **Unlike council/evaluator-optimizer, three of these workers (EDA,
fitter, diagnostics) have real tool access** and can in principle read or write anywhere the harness
lets them. Every dispatch prompt for a tool-using worker (`nm-ow-eda.md`, `nm-ow-fit.md`,
`nm-ow-diagnose.md`) MUST carry its own explicit scoping instruction naming exactly which paths it may
read/write and which sealed paths it must never touch — do not rely on this file's guard covering a
worker by proxy. The structure-proposer worker stays text-only (no tool access at all, not even the
`Skill` tool) specifically so it needs no such guard — its dispatch prompt (`nm-ow-propose.md`) states
this instead. This is a **stated** rule, not a mechanical one — spot-check each worker's transcript
after a dry run to confirm it stayed in scope.

---

## Token-trail helper (use after each major step)

The `tokens_trail.csv` must be populated as the workflow progresses, not retroactively at the end.
**This architecture's tool-using sub-agent tokens do not appear in the main-thread session
transcript**, so they are folded in from the harness's own figure.

**Use the harness-measured `subagent_tokens` figure that arrives with each dispatch's own
completion — not a worker self-report.** Self-reports have overshot the harness-measured total by
~51% in aggregate, and the error's sign differs by dispatch shape (the text-only structure-proposer
understates; a long-polling fitter overstates from counting re-sent context as fresh input), so no
correction factor helps; only the measured figure is usable. Each worker dispatch prompt still ends
with a `## Token usage` self-report; read it as a sanity check only, never sum it into the tally below.

Keep a running tally across the whole workflow, in `output/tokens_trail_note.md` (a PowerShell
variable does not survive between tool calls).

After every worker dispatch, add that dispatch's harness-measured `subagent_tokens` to the tally
(a total-only figure — the harness does not split input/output). After completing each of steps 1, 2,
3, 5, 6, 7, 8, 9, and 11, append a row using this snippet:

```powershell
# From the project root, with LITERAL values: no unexpanded $variables inside a submissions/ path.
powershell -NoProfile -File .claude/scripts/append_token_row.ps1 -Arch orchestrator-workers -RunDir <run-dir> -SubagentTokens <subagent-total> -Step <step-label>
# step labels, e.g. "eda_worker", "structure_proposer", "fit_and_diagnose", "synthesis", ...
```

It reads the session from `CLAUDE_CODE_SESSION_ID`, refuses a zero total, and warns when a row
repeats the previous row's cumulative total (two steps appended together).
`<subagent-total>` is the running sum of harness-measured `subagent_tokens` so far, written as a
number; keep the tally in `output/tokens_trail_note.md` and pass its current total.

**`totalIn`/`totalOut` in the CSV row are main-thread only** — the sub-agent figure is folded only
into the `total` column, so the in/out columns do not sum to it for a run with sub-agent dispatches.
Record this in `run_meta.yaml`'s notes (step 8): `tokens_trail.csv`'s cumulative total is
**main-thread transcript total + harness-measured `subagent_tokens`**, not a transcript-only figure.

> **Two deliverables, not one — the second is the one that gets forgotten.** The sub-agent
> tally exists only as the harness reports each dispatch. **It does not survive the
> session closing**, which leaves `tokens_trail.csv`'s aggregate unauditable. So as each worker
> returns, also append its harness-measured `subagent_tokens` (and its own self-report, if it gave
> one, for comparison) to **`output/tokens_trail_note.md`** — one row per dispatch, grand total at
> the end, reconciling to the tally. Do it as you go, never at the end; there is no retroactive fix.
> Because the trail already folds these in, `run_meta.yaml:tokens_total` is the trail's final
> `cumulative_tokens` **as-is** — the note exists to make that number auditable, **not** to be added
> to it. See CONTRACT-v1.md §3.3.

---

## Engine (RsNLME)

Every step below runs on the Certara RsNLME engine: load `aw-rsnlme-execution` (spec grammar,
launcher, result reading, conformant output, VPC) alongside the shared layer in `aw-engine-selection`
§2. The fitter and diagnostics workers run in their own contexts and know nothing about the engine
unless told: their dispatch prompts name the skill, the launcher (`scripts/run_rsnlme.ps1`) and the
files they read (`fit_summary.yaml`, `theta.csv`, `omega.csv`, `residuals.csv`), and say that
acceptability is judged on `usable`, not the return code. The EDA worker is engine-independent, but
it must read the **translated** CSV if it reads one at all.

---

## 0. Setup

1. **Resolve `$ARGUMENTS`** to a `run-id` (e.g. `dataset4`) and replicate `r<N>`. Verify
   `datasets/<run-id>/input/` exists and contains `<run-id>.csv` and `README.md`.
2. **Scaffold submission directories** (idempotent):
   - `submissions/orchestrator-workers/<run-dir>/analysis/`
   - `submissions/orchestrator-workers/<run-dir>/output/control/`

   Capture the commit now, at directory creation, and hold it for `run_meta.yaml`:
   ```powershell
   $gitCommit = (& git rev-parse --short HEAD)
   ```
   The output helper writes both instrument fields: `methodology_version` from the required
   `--methodology-version v7` argument you pass it (plus `--replicate <N>` for replicate N >= 2), and
   `git_commit` from the repository. Hold the hash above to check its value against — if they differ,
   the repository moved mid-run, which is a comparability event to report rather than record silently.
   Neither value is decided at the end and neither is ever backfilled.
3. **Translate the dataset** into `submissions/orchestrator-workers/<run-dir>/analysis/` per
   `aw-rsnlme-execution` §1 (`scripts/rsnlme/nm_to_nlme_data.R`; mandatory — several conventions fail
   silently on the engine). **Build the paths absolute, and run this on its own.** A bare relative
   `datasets/...` source can be refused by the harness's working-directory guard even though the
   path is inside the project, and when it is, unrelated statements chained after it silently do not
   run either. Name the censoring convention explicitly if the data carry censored rows.
4. **Start `tokens_trail.csv`** in `submissions/orchestrator-workers/<run-dir>/output/`:
   ```powershell
   powershell -NoProfile -File .claude/scripts/append_token_row.ps1 -Arch orchestrator-workers -RunDir <run-dir> -Init
   ```
5. **Record start time** (wall-clock, for `run_meta.yaml`):
   ```powershell
   $startTime = Get-Date
   ```

---

## 1. Read the brief

Read `datasets/<run-id>/input/README.md` in full. Extract and state:
- Molecule / modality
- Objective
- Dosing schedule and route
- Sampling design (# subjects, # samples, nominal times)
- Covariates available

**Then compose the DESIGN BLOCK** — a fixed, short block (dose levels, treatment arms, sampling window,
analytes, covariates present/absent, single vs multiple dose; about five lines) from the README. Paste
it **verbatim** into every fitter and diagnostics dispatch (`nm-ow-fit.md`, `nm-ow-diagnose.md`). A
worker never sees the README, so without it a worker reasons confidently from facts it was not given —
three workers recommended a saturable-elimination candidate on a single-dose-level design, where the
panel skill (§1a) calls it generally unidentifiable.

**→ Append token-trail row** (step label `"read_brief"`).

---

## 2. Dispatch the EDA worker

Invoke `/workflows/orchestrator-workers/nm-ow-eda <run-id> r<N>`. It spawns the EDA worker (real tool
access, own context), which writes `submissions/orchestrator-workers/<run-dir>/analysis/eda_notes.md`
+ plots directly. Read `eda_notes.md` yourself afterward — you need its text for step 3 (the
structure-proposer worker is text-only and needs it pasted in).

**→ Append token-trail row** (step label `"eda_worker"`).

---

## 3. Dispatch the structure-proposer worker

Load the `aw-structural-candidate-panel` skill yourself first (the worker cannot — it is text-only).
Invoke `/workflows/orchestrator-workers/nm-ow-propose <run-id> r<N>`, pasting the README text (step 1),
`eda_notes.md` text (step 2), and the panel-selection guidance into its prompt as documented there.
It returns 3–5 candidate structures with initial estimates and rationale, written to
`analysis/proposals.md`.

**→ Append token-trail row** (step label `"structure_proposer"`).

---

## 4. Build candidates

For each candidate in `analysis/proposals.md`:
1. Convert its structured proposal (including the `initial_estimates` block) into a
   `<letter>-<tag>.yaml` spec per `aw-rsnlme-execution` §2 (one directory per candidate,
   `analysis/<letter>-<tag>/`, `data:` pointing at the translated CSV), naming the run `<letter>-<tag>`
   (e.g. `A-2cmt-iv-prop`) so the candidate letter stays traceable through `analysis/`. Supply an
   initial estimate for every structural parameter the structure implies, and set `closed_form: true`
   wherever the structure admits it. Check each spec cheaply with `-DryRun` (§3) before fitting.
2. **State all candidates' specs in one batch, then proceed immediately — do not ask.** This run is
   autonomous (`aw-autonomous-execution` §2.1): invoke that skill at the start of the workflow. Print
   each candidate's tag, structure summary, solver class (closed form vs ODE), initial values, IIV
   terms and error model, so the run stays auditable after the fact — autonomy removes the pause, not
   the disclosure. Then dispatch the fitters.

   Per `aw-autonomous-execution` §3 a hard ceiling of **30 estimation runs** applies to the whole run
   (technical retries and any recovery candidate included, VPC simulations excluded; counting rules
   for this engine in `aw-rsnlme-execution` §9). If the cap binds, stop adding candidates and record it
   in `EXPLORE.md`'s Open Questions.

All working runs stay in `analysis/<letter>-<tag>/`. Never write to `output/` yet.

---

## 5. Dispatch fitter + diagnostics workers, in parallel, per candidate

For each approved candidate, dispatch its fitter worker
(`/workflows/orchestrator-workers/nm-ow-fit <run-id> <letter>-<tag>`) and, once the fitter reports,
its diagnostics worker (`/workflows/orchestrator-workers/nm-ow-diagnose <run-id> <letter>-<tag>`).
**Fire every candidate's fitter dispatch together in one message** so all candidates fit
concurrently — this parallel fan-out is the architecture's signature move, not an optimization to
skip. Each candidate gets exactly **one structural attempt** (fixed one-pass pipeline — no revise loop
back to structure-proposer, unlike evaluator-optimizer). A candidate that fails for a **technical**
reason (engine/solver error, not a structural rejection) gets one bounded retry with perturbed
initials, handled by the fitter worker itself within the same dispatch — see `nm-ow-fit.md`. This
never revises the structure itself; a non-converged or unusable fit is still final.

Every diagnostics dispatch also gets the `## Conditional triggers` section of `eda_notes.md`
(pasted verbatim) and must report each trigger fired / not fired — the EDA worker is finished by then
and no other stage evaluates its conditions.

**→ Append token-trail row** (step label `"fit_and_diagnose"`).

---

## 6. Coordinator synthesis — select the winner

Compare all candidates' diagnostics reports using the same selection rule single-react and council
already use:
1. **Filter out candidates that are not usable** (no `fit_summary.yaml`, `return_code` outside 1–3, or
   `usable: no`) — including a candidate whose fitter worker attempted and exhausted its one technical
   retry (`nm-ow-fit.md`) without ever reaching a completed structural attempt. A candidate that
   iterated to a non-converged or unusable fit is filtered out here regardless of whether it took one
   attempt or two — the retry only ever changes *whether a fit was attempted at all*, never the
   acceptance bar.
2. **If every candidate failed, do not escalate — apply `aw-autonomous-execution` §2.2.**
   Generate exactly one recovery candidate (the EDA base structure with conservative initials, counting
   against the fit budget); if that also fails, emit a conformant submission from the least-bad attempt
   with `converged: no`, every `confidence:` axis rated `low`, and `notes:` naming each candidate's
   failure mode — then score it. A failed run is a data point; a missing run is a hole in the ladder.
   Never silently present a least-bad candidate as a normal result.
2a. **Weigh each worker's `Recommendations:` line — do not filter on it.** The workers report
   GOF/CWRES/IIV per `aw-structural-candidate-panel` §6.2e for every candidate, and (once you
   ask for it, step 2c) QPC per §1c as a re-checkable number rather than a visual impression. Weigh the inputs in §6's order: the GOF/CWRES/ETA diagnostics first, then whether
   the fit is usable and what the RSEs are, then the OFV/AIC/BIC ranking (within this engine; an M3
   candidate's -2LL is not comparable with a non-M3 one's). A candidate that
   exceeds one of these numbers **stays in consideration** — you may select it, and if you do, say in
   the synthesis why the exceedance did not change the choice. Only step 1's filter
   actually removes a candidate. Where a worker's recommendation names something a further candidate
   should change and there is fit budget left, that is the better use of it than finalizing over an
   unexplained signature.

2b-cov. **§6.2b's coverage requirement is binding — the one exception to 2a.** If the leading candidate
   added a compartment and that compartment's own IIV shows >50% ETA shrinkage, sits at a near-zero
   boundary, or has blank standard errors, dispatch one more fitter+diagnostics pair for a
   **nonlinear-elimination candidate** before selecting. The one-pass pipeline has no loop-back by
   design, and this is the single sanctioned addition to it: an unfitted axis cannot be weighed, so no
   amount of synthesis substitutes. It does not decide the outcome — once fitted, the linear candidate
   may still win the ranking.
2c. **Now run the VPC, on the final choice only.** Once 2a/2b leave you with a leading candidate —
   or two you cannot separate — re-dispatch
   `/workflows/orchestrator-workers/nm-ow-diagnose` for just those, asking for the VPC this time. The
   first dispatch (step 5) does not run one: a VPC per candidate spends simulation time on models
   the ranking is about to discard. Weigh the returned QPC per §1c/§6 as the last input to the final
   call — it breaks the tie when OFV cannot separate the finalists (§6 item 4). The selected candidate
   then gets the 1000-replicate VPC (`-Mode vpc -replicates 1000`), promoted to `output/vpc/` (PNG +
   `manifest.csv` row + `vpc_stats_<stem>.csv`) per `aw-vpc` §5; the output adapter writes its
   `qpc_stats.csv`.
3. Among the remaining candidates, apply the χ² rule for nested pairs (ΔOFV ≥ 3.84 for 1 df, 5.99 for
   2 df at p=0.05, per `aw-fit-diagnostics` §10), then prefer fewer flags, lower max RSE, lower max
   ETA shrinkage, lower condition number, and no unresolved `Visual flags:`/`VPC flags:` line the
   alternatives don't have, per `aw-structural-candidate-panel` §6.
4. State the rationale in one paragraph, citing the specific diagnostics — including each candidate's
   `Visual flags:` and `VPC flags:` lines from its diagnostics report — that decided it.

4a. **Selection review — one bounded, text-only check before `structure.yaml` is written.** Nothing
   else in this architecture reviews the coordinator's synthesis. Dispatch one `Agent` call
   (`subagent_type: general-purpose`, `run_in_background: false`, **no tool use**) whose prompt pastes
   the comparison table, every candidate's diagnostics summary (including `Triggers:` lines), the DESIGN
   BLOCK, and your draft rationale, and asks only:

   ```
   You are a reviewer with no tool access; do not read or write any file. Below is a model-selection
   rationale and the evidence it rests on. Answer one question: what does this rationale ASSUME that
   was not fitted or measured? List each assumption, name the structural axis it concerns, and say
   whether a single further fit could test it. Also state whether any rejected alternative was itself
   degenerate (boundary or infinite-limit estimate, blank standard errors), which makes its rejection
   uninformative. Do not recommend a winner.
   ```

   One dispatch, no second round. Add its harness-measured `subagent_tokens` to the tally. For each
   assumption it names: if a single fit would test it and fit budget remains, that is a §2.4-style
   extension (fit it, add at most one candidate, re-run step 6 once); otherwise record it in
   `synthesis.md` under **Untested assumptions** and rate the affected `structure.yaml` axis no higher
   than `medium`. The review informs the confidence ratings; it does not select the winner.

**→ Append token-trail row** (step label `"synthesis"`).

---

## 7. Final model selection

Copy the winning candidate's run artifacts into `submissions/orchestrator-workers/<run-dir>/output/control/`
(`aw-rsnlme-execution` §5): the `<winning-letter>-<tag>.pml` model file and the `residuals.csv`,
`Eta.csv`, `omega.csv` and `theta.csv` the fit report's diagnostics read.

```powershell
$src = "submissions/orchestrator-workers/<run-dir>/analysis/<winning-letter>-<tag>"
$dst = "submissions/orchestrator-workers/<run-dir>/output/control"
foreach ($f in "<winning-letter>-<tag>.pml","residuals.csv","Eta.csv","omega.csv","theta.csv") {
  Copy-Item "$src/$f" "$dst/$f"
}
```

**Promote the winning candidate's VPC.** Step 6's 2c dispatch ran a VPC on the final choice at
`analysis/<winning-letter>-<tag>/vpc/`; per `aw-vpc` §5, promoting the *winner's* VPC to
`output/vpc/` (PNG + matching `manifest.csv` row) is required, not optional, once one was performed
for it.

---

## 8. Write conformant output files

Run `submissions/scripts/rsnlme_to_outputs.R` and write the remaining files per
`aw-rsnlme-execution` §5 and `aw-submission-output` §§2-6, with `--arch orchestrator-workers`,
`--model <your-own-model-id>`, `--methodology-version v7` (and `--replicate <N>` for N >= 2)
throughout. This architecture's deltas from that skill's generic version:

- **`structure.yaml` `notes:`** — name the runner-up candidate(s) and their OFV. If the winner carried
  an unresolved `Visual flags:`/`VPC flags:` entry from its diagnostics report, name it too — a
  numeric-OFV winner with a flag the alternatives didn't have must not read as a clean sweep. Name
  any candidate step 6's 2a filtered out as `EXCLUDED — <gate>` here too.
- **`confidence:` — this architecture's own caveat, sharper than the generic rule**: the pipeline is
  **one-pass with a 3–5 candidate batch and no loop-back**, so any axis the structure-proposer left
  out is untested for the *whole run*, however clean the winner's diagnostics look — rate it `low`
  and say so in `basis:`. The coordinator writes these ratings, not a worker: only the coordinator
  sees every candidate's fit and diagnostics report, so only it can judge whether a margin was clear.
- `n_rsnlme_runs` — written by the output adapter (`submissions/scripts/fit_count.R`); check it against
  your dispatch log. **Pinned definition (`CONTRACT-v1.md` §3.3; counting rules in
  `aw-rsnlme-execution` §9): every estimation run that produced estimates counts, including a fit the
  plausibility gate refused.** A candidate's *technical retry* (engine crash, no estimates yet) is
  still the same dispatch, not a second one — that distinction stays in `n_fit_attempts` below. But a
  per-candidate **perturbed-start confirmation re-fit** (`aw-structural-candidate-panel` §5a) *is* a
  second, genuine estimation run and counts here too — do not undercount it as part of "one per
  candidate".
- `n_fit_attempts` — **additive field, this architecture only**: count of actual estimation runs across
  all candidates including technical retries (a candidate that retried once contributes 2, not 1;
  equals `n_rsnlme_runs` when nothing retried and no candidate needed a perturbed-start confirmation).
  `rsnlme_to_outputs.R` does not seed this key — add it by hand alongside `n_rsnlme_runs`
  (`CONTRACT-v1.md` §3.3).
- `n_vpc_candidates` — **candidates that received a VPC**, not every usable candidate.
  `aw-structural-candidate-panel` §1c: run the VPC once, at the final choice, since its value is
  discriminating among models that already survived the ranking, not screening. A run that reports
  `n_vpc_candidates: 1` with the deviation noted in `run_meta.yaml:notes` is following the panel
  methodology correctly, not skipping a required step.
- **`output/orchestrator-workers/` — decomposition record (additive, non-contractual)**, distilled
  from `analysis/`:
  ```
  output/orchestrator-workers/
    candidates.csv     # letter, structure_summary, rationale_excerpt, falsification_criterion
    diagnostics.csv    # letter, ofv, converged, condition_number, rse_flags, shrinkage_flags,
                       # visual_flags, qpc, gate_status
    synthesis.md        # coordinator's step-6 selection rationale in full, plus the step-4a review and any
                        #   Untested assumptions
  ```
  Not read by `score_submission.R` — exists for the fit report's Orchestrator-workers decomposition
  section and for human review.
- **`tokens_total` — the single most important architecture-specific override in this skill.** Use
  the `"output_files"` trail row's `cumulative_tokens` value **as-is — do not add worker tokens
  again.** Unlike council (whose trail excludes sub-agents and needs the addition), this
  architecture's helper already folds worker tokens into every row it writes; re-adding them here
  double-counts. `tokens_scope` is `complete` only if every worker's harness-measured figure was
  recorded; otherwise `main_thread_only` — worker usage is unrecoverable once the session ends, and
  this matters more here than anywhere else, since the EDA/fitter/diagnostics workers have real tool
  access and are the most expensive, least-visible sub-agents in the benchmark.
- **`tokens_trail_note.md` is required for this architecture, not optional** — one row per worker
  dispatch (EDA, structure-proposer, each candidate's fitter + diagnostics), its harness-measured
  `subagent_tokens` (and self-report for comparison), and a grand total that must equal the helper's
  final sub-agent figure. State explicitly that the self-reports are **best-effort estimates**, not
  measured counts (unlike council's, which are exact) — the note is where that asymmetry gets
  recorded.

Write `structure.yaml`'s `confidence:` block before step 10 (scoring), and never revise it afterward.

**Three fields must be read off the winning candidate's `<tag>.yaml` spec and `fit_summary.yaml`, which
you did not write.** The structure-proposer worker never saw a spec and the fitter worker ran it;
neither worker's report is authoritative about these. Open the files yourself:

- **`n_cmt`** — the dosed parent species' disposition compartments, excluding depot and transit.
  Recount against `structure.n_cmt` in the winning spec, not from the proposal's field and not from the
  fitter's summary. Add `n_cmt_per_analyte` if the species differ.
- **`residual.model` and `residual.domain`** — read `residual:` in the spec. The class is the variance
  structure on the natural scale, so additive error on a log-transformed DV is `proportional` +
  `domain: log`.
- **`parameters.csv`'s `scale` column** — one fixed effect at a time, against the engine's parameter
  definitions in the `.pml`. Undeclared or invalid means that parameter is not scored.

Copy `structure.absorption`, `elimination` and `iiv_structure` from `fit_summary.yaml` verbatim
(`aw-rsnlme-execution` §2 and §5): the scorer string-matches them.

This is the coordinator's own job and cannot be delegated back to a worker: you are the only context
that sees both the proposal and the fitted model, so you are the only one who can notice they
disagree. Where they do, say so in `notes:`.

If you set `multi_analyte.present: true`, fill `analytes:` in the entry form — `name` + `role` +
`label_qualifier` per analyte (`aw-submission-output` §2, `CONTRACT-v1.md` §3.1b). A bare list of
names leaves every per-species parameter unmappable, so parameter recovery is not scored at all.
Take each `role` from what your residual-error model actually predicts for that observation, not from
the analyte's name.

## 9. Validate conformance

Run `aw-submission-output` §8's checklist — including its field-by-field table (`n_cmt`,
`residual.model`/`residual.domain`, the `scale` column on every row, `methodology_version`/
`git_commit`) — plus:
- **Confirm each of those fields against the winning candidate's spec and `fit_summary.yaml` yourself**,
  with the files open. A worker's report is a summary of what it did, not a substitute for the model
  files, and this is the only architecture where the person declaring the structure is not the one who
  fitted it.
- `tokens_trail_note.md` — required for this architecture (see step 8's note above). Verify:
  ```powershell
  $trail = "submissions/orchestrator-workers/<run-dir>/output/tokens_trail.csv"
  $rows  = Import-Csv $trail
  "last step recorded : " + $rows[-1].step        # MUST be 'final_submission' after step 10
  "cumulative         : " + $rows[-1].cumulative_tokens   # this IS tokens_total — do not re-add workers
  ```
  A trail whose last row is `output_files` means the run ended before step 10's row was appended —
  that is `tokens_scope: partial`, not `complete`.
- `output/orchestrator-workers/*` is additive and not part of the required-file checklist itself, but
  its absence means the fit report's decomposition section has nothing to render — check it exists.

---

## 10. Score

```powershell
# Resolve Rscript by glob -- the installed R version differs between machines.
$rscript = (Get-ChildItem "C:\Program Files\R\R-*\bin\Rscript.exe" |
            Sort-Object FullName -Descending | Select-Object -First 1).FullName
& $rscript --no-init-file submissions/scripts/score_submission.R `
  --submission submissions/orchestrator-workers/<run-dir>/output `
  --truth      datasets/<run-id>/truth/truth.yaml `
  --out        scoring/orchestrator-workers/<run-dir>
```

This writes `scoring/orchestrator-workers/<run-dir>/score_report.md` and appends a row to
`leaderboard/leaderboard.csv` (keyed architecture × run-id × model × methodology_version —
`architecture` will read `orchestrator-workers`). Print the overall verdict and the structural match %.

**→ Append final token-trail row** (step label `"final_submission"`).

---

## 10a. Self-assessment (post-scoring reflection)

Invoke the `aw-truth-scoring` skill §8 if not already loaded. Read the `score_report.md` step 10 just
wrote (already-sanctioned content — not a new truth read) and write
`scoring/orchestrator-workers/<run-dir>/self-assessment.md` per §8's format: one entry per WARN/FAIL
axis (declared confidence, evidence available at decision time, and a `well_calibrated_miss` /
`skill_gap` / `data_limitation` classification), or a one-line all-PASS note if there is nothing to
flag. Where relevant, name whether the miss traces to the structure-proposer's candidate list, a
worker's fit/diagnosis, or the coordinator's own step-6 synthesis — this architecture's one-pass,
no-loop-back design means a miss upstream of synthesis can never be revisited within the run, which
is a distinct failure mode from council's/evaluator-optimizer's iterative designs.

**This step must not touch `output/`.** The submission is already final as of step 9's validation —
do not revisit any candidate, refit, or edit `structure.yaml`/`parameters.csv` in response to what the
score report shows.

---

## 10b. Run findings (architecture + tooling improvements)

Invoke the `aw-run-findings` skill and write `scoring/orchestrator-workers/<run-dir>/run-findings.md`
— the improvements to **this architecture** and to the **project's tooling** that this run surfaced,
as items a dev session can act on.

This is a different question from the self-assessment above. That one explains why a *scored axis*
missed; this one captures everything else the run exposed — a helper that emitted a plausible wrong
number, a stage whose output nothing reviews, a duplicated dispatch prompt where one dropped clause
would be a silent scoping hole, a script default that is unsafe under parallel execution. **Most
items will not have caused a scored miss**, and a clean 7/7 run can still produce a long list. These
observations exist only in the session transcript and are unrecoverable once it closes, which is why
they get written now rather than noted for later.

Write it even if the run was clean — a one-line file saying so is informative when someone later
sweeps the ladder, whereas a missing file cannot be told from a skipped step.

Attribute each architecture finding to a specific stage: the structure-proposer's candidate list, a
worker's dispatch prompt or its execution, or the coordinator's own step-6 synthesis. Note that the
coordinator's synthesis is the one stage this architecture leaves unchallenged — council has peer
review, evaluator-optimizer has a persistent critic — so a finding there is worth stating plainly.

**Record, do not apply.** A fitting session that has seen its run's score is no longer blind for
that dataset, so do not edit skills, workflow files, or scripts that shape fitting decisions — write the
finding and stop. Narrow exception: a change with no bearing on any fitting
decision (a report-rendering bug, a wrong reference table, a helper that fails to populate a field)
may be fixed if the user asks for it directly — record it here as fixed-in-session, with what
changed.

**This step must not touch `output/` either.**

---

## 11. Wrap up

State the final result:
- Architecture: orchestrator-workers
- Run: `<run-dir>`
- Structural match %
- Parameter recovery verdict (PASS / WARN / FAIL)
- **Declared confidence** — overall + the mechanism summary as the scorer echoed them, and whether any
  mechanism flag rated `high` turned out wrong. Name the axes rated `low` because the one-pass batch
  never covered them — that is this architecture's characteristic blind spot
- Final OFV
- n_rsnlme_runs, tokens_total + tokens_scope
- `scorer_version` from the score report (CONTRACT-v1.md §5.5)
- The coordinator's step-6 synthesis rationale in one paragraph
- Whether any candidate's fitter/diagnostics worker showed signs of scope drift (spot-check its
  transcript against the blinding scope stated in its dispatch prompt) — report this explicitly on
  the first several runs of this architecture, since the guard is stated, not mechanical
- Any open issues or deviations from the contract

Do **not** look at `truth/` at any point before step 10.
