# Run findings: evaluator-optimizer / dataset1-r1

Scored 7/7 structural and 5/0/0 on parameters. None of the items below caused a scored miss. They are things the run exposed about the architecture and tooling.

## A — Architecture

### A1. One candidate per iteration cannot judge a saturable proposal, which needs a linear reference
**Severity: medium — without the extra comparator the Evaluator would have had no baseline, and the loop would have spent iteration 2 just to obtain one.**

The iteration-1 Generator proposed pure Michaelis–Menten (iter1-1cmt-iv-mm-prop). Two rules require a saturable candidate to be ranked against the best linear one: `aw-structural-candidate-panel` §6.2a ("compare a saturable candidate against the best linear candidate") and EDA trigger T2 (ΔOFV vs linear). `nm-workflow-evaluator-optimizer` step 3 has the orchestrator build and fit exactly the proposal. The orchestrator also fitted iter1-1cmt-iv-lin-prop, because the Generator's own "Biggest risk" section named that single-fit probe, and justified it under `aw-autonomous-execution` §2.4. The Evaluator then **accepted the comparator, not the proposal**. The workflow text does not say whether an iteration may contain more than the proposed candidate, so this is a judgement the next run may make differently. That would be a comparability risk across EO replicates.

**Suggested change:** in `nm-workflow-evaluator-optimizer` step 3.2, state explicitly that when a proposal changes the elimination or compartment axis, the iteration also fits the nested or simpler reference on that axis if no earlier iteration fitted it. Say that the Evaluator may accept either.

### A2. Workflow order makes the VPC precede an ACCEPT it cannot anticipate on iteration 1
**Severity: medium — the ACCEPT was issued before its own conditioning evidence existed, and the follow-up had no defined step.**

Step 3.4 says to run the VPC "when this iteration is the last the budget allows, or when the Evaluator's previous critique makes an ACCEPT likely". On iteration 1 neither applies, so the VPC was skipped ("NOT RUN — not at the final choice"). The Evaluator then returned ACCEPT conditioned on a VPC/QPC it had not seen (re-open if cov_p50 < 0.80 or pen_drift largest). The orchestrator ran the VPCs (both 1-cmt fits, 1000 replicates) and the §2.4 2-cmt probe after the ACCEPT. It returned them to the same Evaluator via SendMessage as an "iteration 1 addendum", and the Evaluator confirmed. No workflow step describes this round-trip.

**Suggested change:** add a post-ACCEPT "confirmation" sub-step. After an ACCEPT issued without a VPC, run the final-choice VPC/QPC and send it to the persistent Evaluator once for confirm/revise. Record it in accept_trace. That makes the evidence order (diagnostics → VPC → verdict) hold on iteration 1 too.

### A3. The §2.4 one-probe-per-trigger rule left the combined-error axis untested with 25 of 30 fits unused
**Severity: low — no consequence here (residual class passed), but the confidence rating is forced to `low` by an unfitted cheap probe.**

The Evaluator declined both 2-cmt and combined error on expected value. §2.4 adds "at most one candidate" for the trigger, so only 2-cmt was fitted. A combined-error fit costs about 25 s on this engine.

**Suggested change:** clarify whether "at most one candidate per trigger" means per named probe or per critique. Per named probe, capped by budget, seems intended once the cap is 30.

## B — Tooling

### B1. The default execution policy blocks every `powershell -File` helper invoked from the Bash tool
**Severity: medium — every token-trail append failed silently-loud until `-ExecutionPolicy Bypass` was added; a less careful run would have dropped checkpoints.**

This session had no PowerShell tool, only Bash. `powershell -NoProfile -File .claude/scripts/append_token_row.ps1 ...`, exactly as written in the orchestrator, failed with "running scripts is disabled on this system" (UnauthorizedAccess). The same applies to `scripts/run_rsnlme.ps1`. Everything worked with `-ExecutionPolicy Bypass`.

**Suggested change:** add `-ExecutionPolicy Bypass` to every `powershell -File` invocation in the orchestrators and skills. Alternatively, have CLAUDE.md §3 state the fallback when the PowerShell tool is absent.

### B2. pandoc on PATH is 2.5 (Strawberry Perl), so `rmarkdown::render` fails for the EDA report
**Severity: low — loud failure, fixed with RSTUDIO_PANDOC, but the EDA skill does not mention it.**

`rmarkdown::find_pandoc()` resolved `<strawberry-perl>/bin` (pandoc 2.5), and render failed with "pandoc version 2.8 or higher is required". `aw-submission-output` §4 documents the RSTUDIO_PANDOC fix for the fit report. `aw-eda-pmx` §5.2/§6 does not, so the EDA knit hits it first.

**Suggested change:** copy the RSTUDIO_PANDOC snippet into `aw-eda-pmx` §6. Better, put it in a shared render helper both skills call.

### B3. A `---` line in an Evaluator critique breaks the fit-report render
**Severity: medium — any EO run whose critique (or the orchestrator's addendum) contains a bare `---` line fails at the fit-report step.**

`fit-report-template.Rmd`'s `evaluator-optimizer-loop` chunk pastes `output/evaluator-optimizer/critiques.md` with `results='asis'`. A `---` separator followed by text was parsed by pandoc as a YAML metadata block: "Error parsing YAML metadata at fit-report.knit.md (line 256) … did not find expected <document start>". The workaround was to replace it with `***` in the output copy.

**Suggested change:** have the template escape or convert leading `---` lines when it inlines critiques.md and accept_trace.md, or render them inside a fenced block.

### B4. `git_commit` records HEAD at output time, so another session's commits in the same clone change it mid-run
**Severity: medium — the instrument field silently describes a later state than the one the run started under.**

The orchestrator captured `16e71cc` at setup (10:14:15). Another session committed `8cb8934` and `455c715` at 10:15–10:16, before this run's first fit at 10:23. `rsnlme_to_outputs.R` then wrote `git_commit: "455c715"`. A filtered diff showed no file outside `submissions/`, `scoring/` and session logs changed, so the instrument was identical. The run disclosed the event in structure.yaml notes and the fit report instead of editing the field. Concurrent sessions in one clone make this routine, not exceptional.

**Suggested change:** add an optional `--git-commit` to the output adapters, used when the captured value is passed. Or have the adapter warn when HEAD differs from a commit stamped into the run dir at scaffold time.

### B5. `rsnlme_to_outputs.R` writes `n_vpc_candidates: 1` when two candidates were VPC'd
**Severity: low — corrected by hand; the field counts only the final model's VPC.**

Both iter1-1cmt-iv-lin-prop and iter1-1cmt-iv-mm-prop have a `vpc_summary.yaml`, but the adapter seeded 1. It was changed to 2 by hand, which is the contract meaning: candidates that got a VPC before promotion.

**Suggested change:** count `vpc_summary.yaml` files under `analysis/`, the same way `fit_count.R` counts fits.

### B6. The project root contains spaces, so every RsNLME fit ran serially on 1 core
**Severity: low — the fits are fast at this scale, but CLAUDE.md §3 says the root "must contain no spaces" and the clone violates it.**

The root is `…/OneDrive - Certara/Desktop/…`. The launcher printed `parallel_method: None, num_cores: 1` for every fit. Results are unaffected, as documented.

**Suggested change:** either relocate the clone or relax the CLAUDE.md wording to "should", noting the serial fallback.

## C — Scoring and contract

### C1. The "never fitted → low" floor rates a design-fixed axis (IV bolus absorption) as `low`, which reads as "correct but hedged"
**Severity: low — calibration-signal noise, not a defect.**

`absorption: none` is fixed by the README (IV bolus into central, no depot). No alternative is plausible, so none was fitted, and CONTRACT §3.1a forces `low`. The score report lists it under "correct but hedged". Across the ladder this will make every IV rung look under-confident on absorption.

**Suggested change (contract question):** allow `high` when the axis is determined by the documented design rather than by a fit, with `basis:` stating so. Alternatively, exclude design-fixed axes from calibration.

### C2. Guidance conflict on fitting a saturable candidate on a single-dose-level design
**Severity: low — the run resolved it sensibly, but the guidance points both ways.**

`aw-structural-candidate-panel` §1a: on one dose level a saturable model "is generally not identifiable… Do not fit one blindly". `aw-eda-pmx` §4 still tells the EDA to recommend one when the shape cue (concavity) is present. Here the EDA recommended it, the Generator proposed it, and the fit confirmed non-identifiability (Km ~5× Cmax, Vmax–Km correlation 0.994). It cost about 20 s and two fits.

**Suggested change:** reconcile the two. On a single dose level, a shape cue may justify one saturable probe, with the expected outcome stated up front (identifiable or not), rather than "do not fit".

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture | medium | Let an EO iteration fit the simpler reference on the axis a proposal changes; say either may be accepted |
| A2 | Architecture | medium | Add a post-ACCEPT VPC confirmation round-trip to the persistent Evaluator |
| A3 | Architecture | low | Clarify §2.4 "one candidate per trigger" vs per named probe |
| B1 | Tooling | medium | Add `-ExecutionPolicy Bypass` to all `powershell -File` invocations |
| B2 | Tooling | low | Document the RSTUDIO_PANDOC fix in aw-eda-pmx (or a shared render helper) |
| B3 | Tooling | medium | Escape `---` lines when the fit-report template inlines EO markdown |
| B4 | Tooling | medium | Let the adapter take the scaffold-time commit, or warn on HEAD drift |
| B5 | Tooling | low | Count all `vpc_summary.yaml` files for `n_vpc_candidates` |
| B6 | Tooling | low | Fix the space in the clone path or relax the CLAUDE.md rule |
| C1 | Contract | low | Allow a design-fixed axis to be rated above `low` |
| C2 | Skills | low | Reconcile panel §1a with EDA §4 on single-dose saturable probes |
