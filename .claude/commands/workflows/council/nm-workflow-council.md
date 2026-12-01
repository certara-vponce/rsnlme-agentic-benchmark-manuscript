---
description: Run the council workflow against a benchmark dataset — shared EDA → 5-advisor independent proposals → anonymized peer review → fit-informed vote → chairman verdict → conformant submission
argument-hint: "<run-id> [r<N>]"
---

Run the **council** benchmark workflow against `datasets/<run-id>/input/`, where `<run-id>` is the
first token of `$ARGUMENTS` (e.g. `dataset4`). The engine is always RsNLME. This architecture
answers the structural-model question by **independent proposal + anonymized peer review +
consensus** (inspired by Karpathy's `llm-council` pattern) instead of single-react's one-agent
ReAct loop. The workflow reads only the blinded `input/` bundle, never `truth/` or `code/`.

Load `aw-engine-selection` first: its §2 lists the skills this workflow uses (the shared layer plus
`aw-rsnlme-execution`). Invoke each before the relevant step.

---

## Blinding rule (enforce before anything else)

This workflow is **blinded**. It may read **only** `datasets/<run-id>/input/` (the `<run-id>.csv`,
`README.md`, `dps.xlsx`) and its own `submissions/council/<run-dir>/` tree. It must **never**
read:

- `datasets/<run-id>/truth/` or `datasets/<run-id>/code/` (the sealed truth + generator).
- Any document that names the true per-dataset structure.
- **Any other run's `submissions/<arch>/` or `scoring/<arch>/` output — another architecture, another
  replicate, or the same dataset already scored.** This is not sealed truth, but it is another,
  independent workflow's own reasoning on the same dataset; reading it before your own submission is
  final contaminates the cross-architecture comparison the benchmark exists to make. Directory names
  count: a sibling run's candidate directory names encode its structural hypothesis, so do not list
  another run's `analysis/`. Cross-architecture comparison is post-hoc analysis, never part of a
  fitting run.

Do not `cat`/`Get-Content`/`Rscript -e` a truth file either. The sanctioned reader of truth is
`submissions/scripts/score_submission.R`, at step 11.

**Pre-check:** before step 0, confirm none of the above has been read in this session. If a sealed
path has already been read, **stop and report**: the run is no longer blind and its result is not
valid.

**A dev/test run is not a scored result.** If you exercise this workflow while developing it, use a
throwaway run-id or clean up afterward; don't let it coexist with or overwrite a real submission.

### Multi-agent blinding surface — hard rule

This workflow spawns many sub-agents (5 advisors, up to 5 stage-1 reviewers, up to 5 stage-2
reviewers, 1 chairman, occasionally 1 tie-breaker). **The orchestrating session — the one following
this file — is the only agent in the entire workflow that ever touches the filesystem**, with one
deliberate, bounded exception: stage-2 reviewers and the
Chairman have narrow, path-scoped `Read` access to the two finalists' rendered diagnostic PNGs only
(`nm-council-review.md`'s and `nm-council-chairman.md`'s BLINDING blocks name the exact paths). This is not a return to general tool access; advisors, stage-1 reviewers, and
the tie-breaker remain fully text-only. Except for that one case, no sub-agent is ever given a file
path or told to "go read X." Every fact a sub-agent needs is pasted as literal text into its own
prompt by the orchestrator, which alone reads `datasets/<run-id>/input/`. Sub-agents are otherwise
pure text-in/text-out: they never call Glob/Grep/Bash/PowerShell, and they never write to disk — the
orchestrator is the sole writer of every `analysis/council/...` and `output/council/...` file, built
from each sub-agent's returned text. Every sub-agent prompt used by
`/workflows/council/nm-council-advisors`, `nm-council-review`, and `nm-council-chairman` also
carries its own explicit "do not attempt file-system access" line (narrowed, not removed, for
stage-2 reviewers and the Chairman) as defense in depth.

---

## Token-trail helper (use after each major step)

The `tokens_trail.csv` must be populated as the workflow progresses, not retroactively at the end.
After completing each of steps 1, 2, 3, 5, 6, 7, 8, 9, and 11, append a row using this PowerShell
snippet (substitute the actual step label).

> **Two deliverables, not one — the second is the one that gets forgotten.**
> `tokens_trail.csv` (the snippet below) is **main-thread only**. Every sub-agent this workflow
> spawns is invisible to it, so you must **also** record each dispatch's own **harness-measured
> `subagent_tokens`** — the figure the harness reports when that dispatch completes, not anything the
> sub-agent states about its own usage — and accumulate those into `output/tokens_trail_note.md`.
> **Use the measured figure, not a worker self-report**: a real orchestrator-workers run found
> self-reports unreliable in both directions (understating a text-only worker ~5x, overstating a
> long-polling one 2-4x, with the error's sign depending on dispatch shape), so no correction factor
> helps. If a sub-agent's dispatch prompt also asks it to
> self-report, keep that only as a sanity check beside the measured figure, never in place of it.
> **That measured number exists only in the live session and is gone the
> instant the session closes** — there is no retroactive fix, so do it as you go, never at the end.
> Skipping it loses the figure permanently — sub-agent usage exists only in the live session and
> cannot be reconstructed once it closes. See CONTRACT-v1.md §3.3.

```powershell
# From the project root, with LITERAL values.
powershell -NoProfile -File .claude/scripts/append_token_row.ps1 -Arch council -RunDir <run-dir> -Step <step-label>
# step labels, e.g. "council_stage1_proposals", "council_chairman", "output_files", ...
```

It reads the session from `CLAUDE_CODE_SESSION_ID`, refuses a zero total, and warns when a row
repeats the previous row's cumulative total (two steps appended together).

Each call reports the session's **cumulative** main-thread total, so successive rows are running
totals and need no differencing. They do **not** absorb the sub-agent fan-out: Task-tool sub-agents
leave no records in the session transcript and no sidechain file, so bespoke aggregation via
`tokens_trail_note.md` **is** required (see the callout above). At the end,
`run_meta.yaml:tokens_total` = the final `cumulative_tokens` **+** the note's grand total, and only
then may `tokens_scope` read `complete`.

---

## Engine selection (settle this before step 0)

Load the `aw-engine-selection` skill now. It parses the replicate (`r<N>`, default `r1`) out of
`$ARGUMENTS`, fixes `<run-dir>` = `<run-id>-r<N>`, and lists the skills this run loads. The engine is
always `rsnlme`; the step → command table in its §3 is the authority for every engine-bound step
below.

The advisors propose **structures**, not control streams, so their deliberation is unaffected by
the engine. One engine-related point does reach them: an ODE-bound candidate (saturable elimination,
transit chains) costs one to two orders of magnitude more than a closed-form one — state that cost
when a finalist is chosen rather than discovering it mid-fit.

---

## 0. Setup

1. **Resolve `$ARGUMENTS`** to a `run-id` (e.g. `dataset4`) and a replicate (`r1` if absent), so
   `<run-dir>` = `<run-id>-r<N>`. Verify `datasets/<run-id>/input/` exists and contains
   `<run-id>.csv` and `README.md`.
2. **Scaffold submission directories** (idempotent). **Every `submissions/council/<run-dir>/`
   path below** is this directory:
   - `submissions/council/<run-dir>/analysis/council/round1/raw/`
   - `submissions/council/<run-dir>/analysis/council/round2/votes/`
   - `submissions/council/<run-dir>/output/control/`

   Capture the commit now, at directory creation, and hold it for `run_meta.yaml`:
   ```powershell
   $gitCommit = (& git rev-parse --short HEAD)
   ```
   The output helper writes both instrument fields: `methodology_version` from the required
   `--methodology-version v7` argument you pass it (plus `--replicate <N>` for a repeated cell),
   `git_commit` from the repository. Hold the hash above to check its value against — if they differ, the repository moved mid-run, which is a
   comparability event to report rather than record silently. Neither value is decided at the end and
   neither is ever backfilled: they say what this run ran against, which a finished run cannot state
   honestly and no output artifact can recover.
3. **Copy the dataset** into `submissions/council/<run-dir>/analysis/`, then translate it for the
   engine per `aw-rsnlme-execution` §1 (`scripts/rsnlme/nm_to_nlme_data.R`, with the explicit
   censoring flag the dataset needs).
   **Build the source path absolute, and run the copy on its own.** A bare relative `datasets/...`
   source can be refused by the harness's working-directory guard even though the path is inside the
   project, and unrelated statements chained after it then silently do not run.
   ```powershell
   $csv = Join-Path (Get-Location) "datasets/<run-id>/input/<run-id>.csv"
   Copy-Item $csv "submissions/council/<run-dir>/analysis/"
   ```
4. **Start `tokens_trail.csv`** in `submissions/council/<run-dir>/output/`:
   ```powershell
   powershell -NoProfile -File .claude/scripts/append_token_row.ps1 -Arch council -RunDir <run-dir> -Init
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

Then read the first few lines of `<run-id>.csv` (the comment header + column names). Confirm the
column set (C, ID, TIME, DV, AMT, EVID, MDV, CMT, DVID, RATE, ADDL, II + covariates). Keep this
README text — it is pasted into every advisor's prompt in step 3, so no sub-agent has to read it.

**→ Append token-trail row** (step label `"read_brief"`).

---

## 2. EDA (shared, once)

Load the `aw-eda-pmx` skill. Perform the standard EDA on the dataset — `aw-eda-pmx` produces **two**
deliverables from one computation: `submissions/council/<run-dir>/analysis/eda_notes.md`
(agent-facing, no page budget — do not truncate it to fit an old "1 page" convention) and
`analysis/eda-report.html` (human-facing), exactly as single-react does. Do **not** look at `truth/`.

Additionally, write `submissions/council/<run-dir>/analysis/naive_fitter_context.md` containing
**only** the README text (already read in step 1) and the raw `<run-id>.csv` text — no EDA-derived
summary statistics or interpretation. This is the deliberately EDA-blind payload for one of the five
advisors in step 3 (see that step for why).

**→ Append token-trail row** (step label `"eda"`).

---

## 3. Stage-1 proposals — 5 independent advisors

Invoke `/workflows/council/nm-council-advisors <run-id>`. It spawns 5 parallel sub-agents (persona
prompts already inlined with the EDA/README/raw-CSV text you hold from steps 1–2), collects their
raw structured proposals into `analysis/council/round1/raw/`, and runs the duplicate-collapse check.

**→ Append token-trail row** (step label `"council_stage1_proposals"`).

---

## 4. Stage-1 narrowing — anonymized peer review

The narrowing advances two finalists, and the second slot is **reserved for a different mechanism
class** whenever the proposals contain one (`/workflows/council/nm-council-review` steps 3a–3c). Expect
the two finalists to straddle the mechanism axis rather than being the two best-liked candidates, and
expect the report to name the reservation when it fired. Rationale-only review is the weakest step in
this workflow — it ranks text before any data has spoken — so the panel's majority preference is not
allowed to decide, by itself, which mechanisms get fit-tested.

**First, two checks that run whether or not narrowing does (both findings from an earlier council run, where five
advisors each named the same unproposed alternative and no mechanism could fit it):**

- **Harvest the `### Biggest risk` sections.** If **2 or more** advisors' risk sections name the same
  structural alternative and no surviving candidate tests it, **promote it to a candidate
  automatically** (at most one promotion per run; write it up as an extra candidate in
  `analysis/council/round1/`, marked `promoted from risk sections: <advisor count>`). It then goes
  through the normal collapse count below, so the council — not the orchestrator — decides.
- **Report the mechanism-class census as its own fact:** `Mechanism classes represented: <n>
  (<list>)`; with one class, add `reservation inapplicable`. A one-class panel is a finding about the
  panel and must not read like one where the reservation worked. Record it in
  `analysis/council/round1/` and in `structure.yaml:notes`.

If the collapse check (after any promotion) left **1** distinct candidate, skip to step 6 with that single structure (no
review needed — record this explicitly, it feeds the Chairman's "unanimous convergence" shortcut).

If it left exactly **2**, skip straight to step 6 with both as the finalists — no rationale-only
review round is needed to narrow further.

Otherwise (3–5 distinct candidates), invoke `/workflows/council/nm-council-review <run-id> 1`. It
anonymizes the candidates, spawns up to 5 reviewer sub-agents, aggregates by Borda count, applies
the tie-break cascade if needed, and writes `analysis/council/round1/scoreboard.csv` with the 2
finalist letters.

**→ Append token-trail row** (step label `"council_stage1_review"`).

---

## 5. Stage-2 fit — the two finalists

Load the `aw-rsnlme-execution`, `aw-fit-diagnostics`, and `aw-vpc` skills.

For each of the 2 finalists (or the 1 unanimous candidate — fit only once in that case):
1. Convert its structured proposal into a `<letter>-<tag>.yaml` spec (`aw-rsnlme-execution` §2),
   named e.g. `A-2cmt-iv-prop` so the finalist letter stays traceable through `analysis/`; the
   proposal schema maps 1:1 onto the spec's `structure:` / `residual:` / `iiv:` blocks. Write it to
   `analysis/<letter>-<tag>/<letter>-<tag>.yaml`.
2. **State both specs and proceed — do not ask.** This run is autonomous
   (`aw-autonomous-execution` §2.1; invoke that skill at the start of the workflow). Print each
   finalist's tag, structure summary, `initial_estimates:`, IIV terms and error model, then fit both. Autonomy removes the pause, not the disclosure. A hard ceiling
   of **30 estimation runs** applies to the whole run (§3; counting rules in
   `aw-rsnlme-execution` §9), and if neither finalist
   converges, apply §2.2's recovery-then-best-effort policy rather than escalating.

3. Run each with `powershell -File scripts\run_rsnlme.ps1 -spec <tag>.yaml -rundir <run-directory>
   -cores 4` (`aw-rsnlme-execution` §3), then summarize: read `fit_summary.yaml`, `theta.csv` and
   `omega.csv` (§4) and render the GOF/CWRES/ETA panels from `residuals.csv` and `Eta.csv` (§6) into
   `analysis/<letter>-<tag>/diagnostics/`. Accept a fit on `usable: yes`, not on the return code alone.
4. If a finalist fails to converge or is unusable, apply the same targeted-modification-then-stop-at-3
   rule as single-react step 4 (a modified spec in a new tag directory), within the run's fit-budget ceiling
   (`aw-autonomous-execution` §3) rather than against a human-intervention budget.
5. **VPC on the finalists, before the stage-2 vote.** The finalists *are* the final choice, so this
   is the one point where a VPC is run — not per candidate earlier. Run a **200-replicate** VPC on
   each converged finalist and compute its QPC per `aw-structural-candidate-panel` §1c
   (`submissions/scripts/write_qpc.R` → `<run dir>/vpc/qpc_stats.csv`; the simulation is
   `run_rsnlme.ps1 -Mode vpc`, `aw-rsnlme-execution` §7): `qpc_score` with its largest penalty, and
   `cov_p50`. A systematic misfit is `cov_p50` below 0.80. The winning finalist then gets the
   1000-replicate VPC that is promoted (`aw-vpc` §5).
5a. **GOF/CWRES/IIV, read on every candidate — not only the finalists.** Step 3's
   summarize step renders the panel for each fit, so check each against
   `aw-structural-candidate-panel` §1d's three conditions — CWRES magnitude, a named
   CWRES-vs-PRED trend/GOF bow, or >30% shrinkage on a term decisive for that candidate's structural
   claim — and record the result as `visual_flags`. Where a condition holds on a candidate that is
   still in play, the indicated response is a further candidate aimed at that signature.
5b. **Both are inputs to the vote, not filters on it.** A finalist exceeding either number is **still
   voted on**, with the figures stated in its dossier — reviewers weigh them. Do not withhold a
   finalist from the vote on this basis, and do not return to stage-1 automatically. Track which
   numbers were exceeded for the dossier (step 6 below reuses this list). Weigh them in the order
   `aw-structural-candidate-panel` §6 sets out: GOF/CWRES/ETA first, then minimization success
   and RSEs, then the OFV/AIC/BIC ranking, then QPC as the tie-breaker. If the Chairman selects a
   finalist that exceeded one, or one with a clearly worse QPC, the verdict must say why that did not
   change the choice.

5c. **§6.2b's coverage requirement is binding, unlike 5/5a.** If a finalist added a compartment and
   that compartment's own IIV shows >50% ETA shrinkage, sits at a near-zero boundary, or has no
   standard errors, a nonlinear-elimination candidate **must be fitted and entered
   into the comparison** before the Chairman's verdict — use the contested-elimination path (step 7)
   if the eliminated stage-1 field already contains one, otherwise generate it. This costs at most one
   extra estimation run and does not decide the vote: once fitted, the linear finalist may still win.

All working runs stay in `analysis/<letter>-<tag>/`. Never write to `output/` yet.

**→ Append token-trail row** (step label `"council_stage2_fit"`).

---

## 6. Stage-2 review — fit-informed vote

Skip this step if step 4 produced a single unanimous candidate (nothing to vote between) — go
straight to step 7 with the Chairman writing the "unanimous convergence" shortcut verdict instead of
a contested one.

Otherwise, build one anonymized dossier per finalist — structure + rationale excerpt from stage 1,
plus its real diagnostics from step 5's summarize step (OFV, convergence
status and `usable`, condition number, any RSE/shrinkage/boundary flags), **plus its `qpc` result from
step 5's VPC (score, largest penalty, `cov_p50` — lower score is better; it breaks a tie OFV cannot,
panel §6 item 4) and its `visual_flags` result from step 5a's GOF/CWRES/IIV check** (or
`FLAGGED — VPC misfit (cov_p50 < 0.80)` / `FLAGGED — GOF/CWRES/IIV` per step 5b, naming whichever
number was exceeded and by how much) — written to
`analysis/council/round2/finalist-<letter>.md`, scrubbed of the spec filename/tag (which could
leak the finalist's identity). Also copy each finalist's rendered diagnostic PNGs (from step 5's
summarize step, at `analysis/<letter>-<tag>/diagnostics/*.png`) **and its VPC PNG** (from
`analysis/<letter>-<tag>/vpc/`) to an anonymized path,
`analysis/council/round2/finalist-<letter>-plots/{gof,cwres,eta,vpc}.png` — same reason as the
dossier text: the real `<tag>` could leak the finalist's identity. A flagged finalist gets the same
dossier treatment and **still goes to the vote** — the flag is evidence for the reviewers to weigh,
not a reason to withhold the candidate from them.

Invoke `/workflows/council/nm-council-review <run-id> 2`. It spawns 5 reviewer sub-agents (all
personas, no exclusion this round), collects one vote each with a diagnostics-cited justification,
and writes the advisory tally to `analysis/council/round2/tally.md`.

**→ Append token-trail row** (step label `"council_stage2_review"`).

---

## 7. Chairman synthesis

Invoke `/workflows/council/nm-council-chairman <run-id>`. It reads the full deliberation record
(all stage-1 candidates, the scoreboard, both finalists' diagnostics, the stage-2 votes), spawns one
Chairman sub-agent normally forced to pick one of the two already-fitted finalists, and writes
`analysis/council/verdict.md` (chosen structure; where the council agreed/clashed; blind spots
caught; one concrete next step).

**Handle a `## Contested elimination` verdict before appending the de-anonymization
key.** The Chairman may, at most once per run, decline to pick and instead name a stage-1-eliminated
candidate **or a named, falsifiable, unfitted alternative** (e.g. an untested error model) it judges
deserves a guaranteed fit-test (bounded escape hatch — see
`nm-council-chairman.md` for the exact trigger). If `analysis/council/verdict.md` contains this
section instead of a normal verdict:

1. Identify the named candidate's original stage-1 proposal
   (`analysis/council/round1/candidate-<letter>.md`). If the Chairman named an **unfitted
   alternative that was never proposed** (`**Candidate:** new -- <structure>`), build it from the
   Chairman's own one-line structure on the winning finalist's base, label it with the next free
   letter, and write its `candidate-<letter>.md` yourself before fitting.
2. Fit it exactly like a normal finalist, following step 5's procedure: write the
   `<letter>-<tag>.yaml` spec, state it (no approval gate — the run is autonomous), run it with
   `run_rsnlme.ps1`, and summarize it. Name the run `<letter>-<tag>` as usual.
3. Run a VPC on it and record both step 5/5a numbers (VPC misfit and GOF/CWRES/IIV), weighed per
   step 5b. Build its anonymized dossier and copy its diagnostic + VPC PNGs, same format as the
   original two finalists — `analysis/council/round2/finalist-<letter>.md` and
   `.../finalist-<letter>-plots/{gof,cwres,eta,vpc}.png`. There is no stage-2 vote for this third
   candidate (it skipped the vote); the dossier says so plainly rather than inventing one.
4. **Re-invoke `/workflows/council/nm-council-chairman <run-id>` a second time.** With 3 finalist
   dossiers now present, the command automatically switches to its final-round prompt, which has no
   escape hatch available — its output this time is the run's binding verdict. This overwrites
   `analysis/council/verdict.md` with the final text.
5. **This can happen at most once per run** — the final-round prompt cannot itself return another
   `## Contested elimination`, so this branch is never re-entered. Record the detour in
   `structure.yaml:notes` and count the extra fit toward `n_rsnlme_runs` (step 9) and toward the
   run's fit-budget ceiling (`aw-autonomous-execution` §3). There is no approval gate on this detour —
   it proceeds automatically, same as step 5.
6. **Append an extra token-trail row** (step label `"council_chairman_contested_refit"`) after this
   detour, in addition to the normal `"council_chairman"` row below.

Once a normal (non-contested, or final-round) verdict exists, append the letter→persona
de-anonymization key to `analysis/council/verdict.md` using `round1/key.md`.

**→ Append token-trail row** (step label `"council_chairman"`).

---

## 8. Final model selection

The Chairman's verdict names the winning finalist. State the rationale in one paragraph (drawing
from the verdict text — do not re-decide independently). Copy the winning finalist's run artifacts
into `submissions/council/<run-dir>/output/control/`:

```powershell
$src = "submissions/council/<run-dir>/analysis/<winning-letter>-<tag>"
$dst = "submissions/council/<run-dir>/output/control"
Copy-Item "$src/<winning-letter>-<tag>.pml" "$dst/<winning-letter>-<tag>.pml"
Copy-Item "$src/residuals.csv" "$dst/residuals.csv"   # fit-report diagnostics read these (aw-rsnlme-execution §5-6)
Copy-Item "$src/Eta.csv"       "$dst/Eta.csv"
Copy-Item "$src/omega.csv"     "$dst/omega.csv"
Copy-Item "$src/theta.csv"     "$dst/theta.csv"
```

**Promote the winning finalist's VPC.** Step 5 ran a VPC on every converged finalist;
per `aw-vpc` §5, promoting the *winner's* VPC to `output/vpc/` (PNG + matching `manifest.csv`
row) is required, not optional, once one was performed for it.

**→ Append token-trail row** (step label `"output_files"` — shared with step 9, appended once after
both are done).

---

## 9. Write conformant output files

Invoke `aw-submission-output` §§2-6 for the full procedure (`parameters.csv`/`run_meta.yaml` via
`submissions/scripts/rsnlme_to_outputs.R`, `aw-rsnlme-execution` §5). Use `--arch council` throughout. This
architecture's deltas from that skill's generic version:

- **`structure.yaml` `notes:`** — name the runner-up finalist and its OFV. If the Chairman's
  contested-elimination escape hatch fired this run (step 7), add a second line naming it explicitly,
  e.g. *"Chairman contested stage-1's elimination of candidate D (2-cmt linear+MM, TMDD;
  dose-normalized-AUC signal neither finalist's diagnostics addressed); D was fit-tested (OFV 1204.6)
  and lost the final call to B."* — this is the only record of whether a run used the escape hatch.
- **Two council-specific `confidence:` rules**, on top of `aw-submission-output` §2's general one:
  **council agreement is not evidence** (a unanimous 5/5 vote for a structure whose alternative was
  never fit-tested is still `low` on that axis — five personas sharing one EDA and one panel skill
  can agree and all be wrong together, exactly the failure mode this architecture exists to test;
  rate the *data*, not the vote), and **use the deliberation record honestly** (an advisor's mechanism
  raised in stage 1 but dropped before fitting caps that axis at `medium`, and `basis:` should say
  why).
- `n_rsnlme_runs` — written by the output adapter (`fit_count.R`); check it against this floor.
  **Pinned definition (`CONTRACT-v1.md` §3.3): every estimation run that
  produces its own `fit_summary.yaml` with estimates counts (`aw-rsnlme-execution` §9), including a per-finalist perturbed-start confirmation re-fit**
  (`aw-structural-candidate-panel` §5a) if one was run. Floor of **≥2** (both finalists fit,
  unless the unanimous-convergence shortcut fired), **≥3** if the contested-elimination escape hatch
  fired — add one more for every perturbed-start confirmation actually performed on top of that floor.
- `n_vpc_candidates` — how many finalists got a VPC at step 5 (2, or 3 if the contested-elimination
  detour fired).
- **`output/council/` — deliberation record (additive, non-contractual)**, distilled from
  `analysis/council/`:
  ```
  output/council/
    candidates.csv         # letter, persona (de-anonymized), structure_summary, rationale_excerpt
    stage1_scoreboard.csv  # letter, borda_sum, borda_mean, n_reviewers, mechanism_class,
                           #   firsts, lasts, advanced, advanced_reason
    stage2_diagnostics.csv # finalist_letter, ofv, converged, condition_number, rse_flags, shrinkage_flags
    stage2_votes.csv       # finalist_letter, votes_for, voter_personas
    verdict.md             # Chairman's full text + de-anonymization appendix
  ```
  Not read by `score_submission.R` — exists for the fit-report's Council Deliberation section
  (fill in that section of `fit-report.Rmd`) and for human review.
- **`tokens_total`** — the `"output_files"` trail row's `cumulative_tokens` **plus** every sub-agent's
  own reported usage, polled as the run proceeded and recorded in `tokens_trail_note.md` (required
  for this architecture, not optional — one table per stage: advisors, stage-1 reviewers, stage-2
  reviewers, chairman; each sub-agent's own reported `subagent_tokens`; a subtotal per stage; a grand
  total). `tokens_scope` is `complete` only if every sub-agent was polled; otherwise
  `main_thread_only`. A declared total with no note behind it has turned out to be internally
  impossible before — write the note as you go, not retroactively.

Write `structure.yaml`'s `confidence:` block before step 11 (scoring), and never revise it afterward.

**Three fields come from the winning finalist's fitted spec, never from its advisor's proposal.**
The proposal was written by a text-only advisor who never saw the spec, and stage 2 may have
changed the model on the way to fitting it — so a field copied from `candidates.csv` can be a
description of something that was never fitted:

- **`n_cmt`** — the dosed parent species' disposition compartments, excluding depot and transit.
  Recount against the finalist's own `structure.n_cmt`. Advisors have declared the same system as 2 and as
  5 in the same round; the winning proposal's number is not evidence of what was fitted. Add
  `n_cmt_per_analyte` if the species differ.
- **`residual.model` and `residual.domain`** — read the finalist's spec `residual:` block. The class is the variance
  structure on the natural scale, so additive error on a log-transformed DV is `proportional` +
  `domain: log`.
- **`parameters.csv`'s `scale` column** — read the finalist's `.pml` parameterisation, one parameter at a time. Undeclared or
  invalid means that parameter is not scored.

If the winner's recounted `n_cmt` differs from what its proposal claimed, say so in `notes:` — that
divergence is part of the deliberation record, and the council's whole comparison ran on the proposal's
number.

If you set `multi_analyte.present: true`, fill `analytes:` in the entry form — `name` + `role` +
`label_qualifier` per analyte (`aw-submission-output` §2, `CONTRACT-v1.md` §3.1b). A bare list of
names leaves every per-species parameter unmappable, so parameter recovery is not scored at all.
Take each `role` from what the model's `observe()` statement actually predicts for that observation, not from the
analyte's name.

## 10. Validate conformance

Run `aw-submission-output` §8's checklist — including its field-by-field table (`n_cmt`,
`residual.model`/`residual.domain`, the `scale` column on every row, `methodology_version`/
`git_commit`) — plus:
- **`structure.yaml`'s `n_cmt` and `residual.*` match the finalist's spec, not `candidates.csv`.**
  Diff them against the deliberation record: where they differ, `notes:` has to say so. This is the one
  conformance check the other architectures do not need, because they are the only ones whose declared
  structure has a documented earlier version written by someone who never saw the control stream.
- `tokens_trail_note.md` — required for this architecture (see step 9's note above); its grand total
  plus the trail's final `cumulative_tokens` must equal `run_meta.yaml:tokens_total` exactly. Verify:
  ```powershell
  $trail = "submissions/council/<run-dir>/output/tokens_trail.csv"
  $rows  = Import-Csv $trail
  "last step recorded : " + $rows[-1].step        # MUST be 'final_submission' after step 11
  "cumulative         : " + $rows[-1].cumulative_tokens
  ```
  A trail whose last row is `output_files` means the run ended before step 11's row was appended —
  that is `tokens_scope: partial`, not `complete`.
- `output/council/*` is additive and not part of the required-file checklist itself, but its absence
  means the fit-report's Council Deliberation section has nothing to render — check it exists.

---

## 11. Score

```powershell
# Resolve Rscript by glob -- never hardcode an R version.
$rscript = (Get-ChildItem "C:\Program Files\R\R-*\bin\Rscript.exe" |
            Sort-Object FullName -Descending | Select-Object -First 1).FullName
& $rscript --no-init-file submissions/scripts/score_submission.R `
  --submission submissions/council/<run-dir>/output `
  --truth      datasets/<run-id>/truth/truth.yaml `
  --out        scoring/council/<run-dir>
```

This writes `scoring/council/<run-dir>/score_report.md` and appends a row to
`leaderboard/leaderboard.csv` (`architecture` will read
`council`). Print the overall verdict and the structural match %.

**→ Append final token-trail row** (step label `"final_submission"`).

---

## 11a. Self-assessment (post-scoring reflection)

Invoke the `aw-truth-scoring` skill §8 if not already loaded. Read the `score_report.md` step 11 just
wrote (already-sanctioned content — not a new truth read) and write
`scoring/council/<run-dir>/self-assessment.md` per §8's format: one entry per WARN/FAIL axis (declared
confidence, evidence available at decision time, and a `well_calibrated_miss` / `skill_gap` /
`data_limitation` classification), or a one-line all-PASS note if there is nothing to flag. Where
relevant, name whether the miss originated in a candidate proposal, the stage-1 narrowing vote, or
the stage-2 fit-informed vote — this architecture's aggregation step is a distinct place a correct
proposal can be lost, separate from any individual advisor's reasoning.

**This step must not touch `output/`.** The submission is already final as of step 10's validation —
do not revisit the panel, refit, or edit `structure.yaml`/`parameters.csv` in response to what the
score report shows.

---

## 11b. Run findings (architecture + tooling improvements)

Invoke the `aw-run-findings` skill and write `scoring/council/<run-dir>/run-findings.md` — the
improvements to **this architecture** and to the **project's tooling** that this run surfaced, as
items a dev session can act on.

This is a different question from the self-assessment above. That one explains why a *scored axis*
missed; this one captures everything else the run exposed — a helper that emitted a plausible wrong
number, a stage whose output nothing reviews, a prompt whose wording steered a persona, a script
default that is unsafe. **Most items will not have caused a scored miss**, and a clean 7/7 run can
still produce a long list. These observations exist only in the session transcript and are
unrecoverable once it closes, which is why they get written now rather than noted for later.

Write it even if the run was clean — a one-line file saying so is informative when someone later
sweeps the ladder, whereas a missing file cannot be told from a skipped step.

Attribute each architecture finding to a specific stage: an advisor's proposal, the stage-1
anonymized narrowing, the stage-2 fit-informed vote, or the Chairman's synthesis. Findings about the
aggregation mechanism itself — a vote rule that discards a correct minority proposal, or an
anonymization step that leaks authorship — are the most valuable, since they are properties of the
architecture rather than of one persona's reasoning.

**Record, do not apply.** A fitting session that has seen its dataset's score is no longer blind for
that dataset, so do not edit skills, workflow files, or scripts that shape fitting decisions — write
the finding and stop. Narrow exception: a change with no bearing on any fitting
decision (a report-rendering bug, a wrong reference table, a helper that fails to populate a field)
may be fixed if the user asks for it directly — record it here as fixed-in-session, with what
changed, so the dev session does not re-triage it.

**This step must not touch `output/` either.**

---

## 12. Wrap up

State the final result:
- Architecture: council
- Run: `<run-dir>`
- Structural match %
- Parameter recovery verdict (PASS / WARN / FAIL)
- **Declared confidence** — overall + the mechanism summary as the scorer echoed them, and whether any
  mechanism flag rated `high` turned out wrong. Note the stage-2 vote margin alongside it: a
  unanimous vote on an axis rated `low` is the interesting case, not a contradiction
- Final OFV
- n_rsnlme_runs, tokens_total + tokens_scope
- `scorer_version` from the score report (CONTRACT-v1.md §5.5)
- The Chairman's one concrete next step (from `verdict.md`)
- Whether the Naive Fitter's EDA-blind proposal agreed with the EDA-informed four, and whether it
  survived to stage 2 — a direct signal on EDA-induced groupthink for this run
- **Whether the Chairman's contested-elimination escape hatch fired** (step 7), and if so, whether
  the contested candidate won or lost the final call — a direct signal on whether stage-1 narrowing
  is still discarding correct proposals when given a second chance to reconsider
- Any open issues or deviations from the contract

Do **not** look at `truth/` at any point before step 11.
