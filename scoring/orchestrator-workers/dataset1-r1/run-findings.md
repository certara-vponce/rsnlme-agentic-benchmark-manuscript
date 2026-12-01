# Run findings: orchestrator-workers / dataset1-r1

Result: 7/7 structural, 5/0/0 parameters. 13/30 fits, 24 sub-agent dispatches, all with harness-measured tokens.
None of the items below caused a scored miss.

## A — Architecture

### A2. The proposer and the 4a reviewer are labelled "text-only", but both made one tool call
**Severity: low — the call was the harness's own hand-back mechanism, not file access, but the stated property cannot be checked from the `tool_uses` count.**

The harness reported `tool_uses: 1` for both the structure-proposer and the selection reviewer. Neither prompt requested tools; the call is evidently the hand-back.

**Suggested change:** note in `nm-ow-propose.md` and step 4a that one tool use (the hand-back) is expected. A spot-check should then look for >1.

### A3. Step 4a's "add at most one candidate" is ambiguous when the review names several testable assumptions
**Severity: low — this run read it as one candidate per assumption (4 extension fits, budget ample); a different reading would have tested one.**

The review listed 8 assumptions, 4 of which were single-fit testable. Step 4a says "fit it, add at most one candidate, re-run step 6 once". That does not say whether the limit is one candidate per assumption or one in total.

**Suggested change:** state the scope explicitly, e.g. "at most one fit per named assumption, subject to the §3 budget".

### A4. There is no rule for diagnostics workers on extension fits; this run skipped them
**Severity: low — the extension fits were 2 degenerate collapses, 1 confirmation and 1 non-competitive candidate, and the fitter reports carried enough.**

Step 5 pairs every fitter with a diagnostics worker. Step 4a's extension does not say whether G, H, I and J need diagnostics dispatches. This run did not dispatch them, saving about 280k tokens. EXPLORE `visual_flags` for those rows therefore come from the fitter reports (CWRES exceedance and loess max) or read "not assessed (degenerate)".

**Suggested change:** say whether diagnostics are required for extension fits, or only for those that become competitive.

### A5. Diagnostics workers can't evaluate cross-candidate EDA triggers on their own
**Severity: low — the coordinator worked around it by pasting candidate A's −2LL into later prompts.**

T1, T2 and T3 compare against another candidate's OFV, but each worker is scoped to its own directory. The first A-diagnostics worker had to report them "not assessable".

**Suggested change:** have the coordinator paste the reference model's −2LL into every diagnostics dispatch, or mark cross-candidate triggers as coordinator-evaluated in the EDA template.

### A6. On this design the selection turned on the coordinator's rule choice, and only the 4a review challenged it
**Severity: medium — χ² (6.45 > 5.99) and AIC both pointed to the saturable model; only the identifiability rule in the panel skill §6 picked the correct linear one.**

Two diagnostics workers and the EDA's T3 also argued for linear, but with different thresholds: T3 uses 6.6 while the panel skill uses 5.99, and the review flagged the mismatch. The outcome depended on the coordinator reading the "two coherent stopping points" rule correctly.

**Suggested change:** reconcile the EDA trigger thresholds with the panel skill's χ² rule, or have the EDA template cite the panel's numbers instead of inventing its own.

## B — Tooling

### B2. Bash strips backslashes from `scripts\run_rsnlme.ps1`, so three workers' first call failed
**Severity: low — the failures happened before the engine started and nothing was estimated, but each one cost a turn.**

Three fitter workers (A, B, C) used the backslash form from the skill text. They got "argument 'scriptsrun_rsnlme.ps1' does not exist" or exit 127.

**Suggested change:** use forward slashes in the `aw-rsnlme-execution` §3 invocation example, or note that it is PowerShell-tool syntax.

### B3. `write_qpc.R` coverage and the launcher's VPC coverage disagree, which confused two workers
**Severity: low — likely by design (QPC is prediction-corrected, the render is uncorrected), but nothing says so.**

On A (1000 replicates), `vpc_summary` gives p50 coverage 0.933 and p95 1.0, while `qpc_stats.csv` gives cov_p50 0.933 and cov_p95 0.933. On D (200 replicates) the render's only miss was p50 at 8–12 h, but QPC reported cov_p50 1 and cov_p95 0.933. Two diagnostics workers flagged this as a possible script bug.

**Suggested change:** print "prediction-corrected" in `write_qpc.R`'s console line and in the `qpc_stats.csv` header, and state in `aw-vpc` §5a that its coverage is not comparable with the uncorrected render.

### B4. `write_qpc.R` doesn't print the weighted penalty contributions
**Severity: low — the 1000-replicate worker could not name the "largest weighted penalty" the panel skill §1c asks for.**

The panel skill gives the weights, but the output only has raw `pen_*` values.

**Suggested change:** add `w_pen_*` columns, or a `largest_weighted_penalty` field.

### B5. The VPC launcher's `vpc/` directory is fixed, so a finalist screen and the final VPC overwrite each other
**Severity: low — worked around by having the 200-replicate workers rename `vpc` → `vpc_n200`.**

The panel skill §1c wants a 200-replicate VPC per finalist and then a 1000-replicate VPC on the winner, in the same run directory. `vpc_candidate.R` always writes `vpc/` and `vpc_summary.yaml`. The 1000-replicate run also deleted and replaced the top-level `predcheck*`/`predout` tables.

**Suggested change:** add an `-outsub` argument, or name the output `vpc_n<reps>/`.

### B6. `append_token_row.ps1` needs `-ExecutionPolicy Bypass`, which the orchestrator snippet omits
**Severity: low — the first call failed with "running scripts is disabled on this system".**

**Suggested change:** add `-ExecutionPolicy Bypass` to the snippet in every orchestrator.

### B7. The fit-report render snippet's `-replace '\\','/'` broke when written through a Bash heredoc, and the RStudio pandoc search returns the first match
**Severity: low — fixed locally with `.Replace('\','/')`. Only one RStudio pandoc exists here (the quarto one); the EDA worker noted the system pandoc is 2.5.**

**Suggested change:** use `.Replace()` in the `aw-submission-output` §4 snippet, and pick the newest pandoc by version.

### B8. A combined-error fit can finish above its nested proportional sub-model, and nothing flags it
**Severity: low — the plausibility gate refused it for no SEs, which was correct, but the impossible likelihood ordering went unflagged.**

E reached −2LL 1232.375 and I reached 1232.403, both above A's 1232.365, even though each nests A. Only the step-4a reviewer noticed.

**Suggested change:** none needed in the gate. Consider a note in `aw-fit-diagnostics` §10 that a nested superset finishing above its sub-model is a non-optimum signature.

## C — Scoring and contract

### C1. The "never fitted → low" floor conflicts with design-determined axes
**Severity: low — this run rated `absorption: high` (IV bolus stated in the README) and `multi_analyte`/`cellular_kinetics: high` on the contract example's precedent.**

CONTRACT §3.1a and `aw-submission-output` §2 say an axis never fitted is `low`. No absorption alternative is meaningful on IV bolus data, and the contract example itself rates the never-fitted `multi_analyte` as `high`.

**Suggested change:** add an explicit exemption to §3.1a for axes fixed by the study design (route, analyte count).

### C2. The token trail's main-thread figure is dominated by cache re-reads
**Severity: low — total 44.4M, of which 42.6M is main-thread; sub-agents, measured by the harness, were 1.78M.**

The coordinator's main-thread number grows with every turn's full-context re-read, so `tokens_total` compares poorly across architectures that differ in turn count.

**Suggested change:** a contract-level question: should `tokens_total` separate cached input?

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A6 | EDA triggers vs panel rules | medium | Reconcile T3's 6.6 with the panel's χ² 5.99; have the EDA cite panel thresholds |
| A2 | Text-only workers | low | Document that 1 tool use (the hand-back) is expected |
| A3 | Step 4a | low | Clarify "at most one candidate" scope |
| A4 | Step 4a | low | Say whether extension fits need diagnostics workers |
| A5 | Diagnostics prompts | low | Paste the reference −2LL, or mark cross-candidate triggers coordinator-only |
| B2 | `aw-rsnlme-execution` §3 | low | Use forward slashes in the invocation example |
| B3 | `write_qpc.R` / `aw-vpc` | low | Label QPC coverage as prediction-corrected |
| B4 | `write_qpc.R` | low | Emit weighted penalties |
| B5 | `vpc_candidate.R` | low | Make the VPC output subdirectory configurable |
| B6 | Token helper snippet | low | Add `-ExecutionPolicy Bypass` |
| B7 | Render snippet | low | Use `.Replace()`; choose the newest pandoc |
| B8 | `aw-fit-diagnostics` | low | Flag a superset model finishing above its sub-model as a non-optimum |
| C1 | CONTRACT §3.1a | low | Exempt design-determined axes from the "never fitted → low" floor |
| C2 | Token contract | low | Decide whether `tokens_total` separates cached input |
