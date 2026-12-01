# Run findings: evaluator-optimizer / dataset1-r2

Clean run: 7/7 structural, 5/5 parameters PASS, 3 of 30 fits, ACCEPT at iteration 1. The items below are friction and design questions seen while executing, not causes of a miss.

## A — Architecture

### A1. An iteration-1 ACCEPT is issued without the VPC the ACCEPT is supposed to rest on
**Severity: medium — the Evaluator had to ACCEPT conditionally, and a second Evaluator round was needed to close it.**
Step 3.4 runs the VPC only "when this iteration is the last the budget allows, or when the Evaluator's previous critique makes an ACCEPT likely". On iteration 1 neither holds (there is no previous critique), so the Evaluator saw `VPC: NOT RUN` and issued an ACCEPT that it explicitly made conditional on the final-choice cov_p50 and pen_drift. The orchestrator then ran the VPC after the ACCEPT and re-addressed the Evaluator by SendMessage to confirm it (cumulative Evaluator tokens 67,521 -> 74,274). On RsNLME a 1000-replicate VPC of a closed-form fit took 15.6 s.
**Suggested change:** run the VPC on any converged, usable iteration whose GOF raises no §1d flag (or always, for closed-form fits), so an ACCEPT never comes before its own predictive check. Or add an explicit "post-ACCEPT VPC -> Evaluator confirmation" sub-step to the workflow file, so the round this run improvised is defined.

### A2. The autonomy §2.4 probe fires after the loop has exited, and the workflow does not say who judges it
**Severity: low — handled here by re-routing to the persistent Evaluator, but that was improvised.**
The Generator named a fully specified 2-cmt probe (Q ~5, V2 ~15), and the Evaluator declined it on expected value. Autonomy §2.4 then requires fitting it (≥25% budget left), but step 3.6 had already sent the loop to selection on ACCEPT. The orchestrator fitted the probe outside the loop (`probe-2cmt-iv-prop`, degenerate: V2 0.05 L, no SEs, plausibility gate exit 4) and gave it to the Evaluator in its confirmation round. Had the probe won, nothing in the workflow says whether the loop reopens, whether the Evaluator rules on it, or whether §6 ranking overrides the ACCEPT.
**Suggested change:** state in step 3.6/§4 that rule-fired fits (§5a confirmation, §2.4 probe) run before the loop exits and go to the persistent Evaluator for a verdict, under the ACCEPT's own pre-committed adoption rule.

### A3. The confidence rules force hedged ratings on axes the evidence settled
**Severity: low — calibration data only; no scored effect.**
Under the rules, `residual` had to be `low` because no alternative error class was fitted, and `n_cmt` could be no better than `medium` because the losing 2-cmt fit was degenerate. Yet a peripheral volume collapsing to the boundary (V2 -> 0 with Δ-2LL 0.003) is itself direct evidence that the extra compartment is unsupported. The score report lists three "correct but hedged" axes. On a rung where iteration 1 is accepted, the EO architecture structurally never fits an alternative error class, so `residual: low` will recur on every clean rung.
**Suggested change (contract-level question):** decide whether a collapsed-to-boundary alternative counts as "fitted and rejected" for `n_cmt`, and whether the EO workflow should fit a combined-error alternative before ACCEPT, so `residual` can be rated on evidence.

## B — Tooling

### B1. `.claude/scripts/append_token_row.ps1` fails under the default execution policy when invoked as written
**Severity: medium — a token checkpoint that silently fails to append cannot be recovered afterwards.**
The workflow's literal command `powershell -NoProfile -File .claude/scripts/append_token_row.ps1 ...` failed with `UnauthorizedAccess` (execution policy) in this session. It needed `-ExecutionPolicy Bypass`. This session also had no PowerShell tool (CLAUDE.md §3 assumes one), so every launcher call went Bash -> `cmd //c "powershell ... -ExecutionPolicy Bypass ..."`. A loop that built the `-rundir` path from a bash variable failed with "The system cannot find the path specified" (no fit consumed); literal paths worked.
**Suggested change:** add `-ExecutionPolicy Bypass` to every documented `powershell -File` invocation (token helper and launchers), and document the Bash -> `cmd //c` form, with literal paths, for sessions without a PowerShell tool.

### B2. An old pandoc on PATH (a Strawberry Perl install) shadows RStudio's, so a bare EDA knit fails
**Severity: low — one failed render.**
`rmarkdown::render` found `<strawberry-perl>/bin/pandoc` (< 2.8) and refused. Setting `RSTUDIO_PANDOC` inside the R call after `pandoc_available()` had already run did not help, because rmarkdown caches the lookup. It had to be set in the environment before R started. `aw-submission-output` §4 documents RSTUDIO_PANDOC; `aw-eda-pmx` §5.2/§6 does not.
**Suggested change:** add the RSTUDIO_PANDOC instruction (set before R starts) to `aw-eda-pmx` §6.

### B3. `fit-report-template.Rmd` breaks if `critiques.md` contains a `---` line
**Severity: medium — the render fails, and the obvious workaround is to edit the deliberation record.**
The evaluator-optimizer section `cat()`s `critiques.md` raw into the document. A markdown horizontal rule (`---`) in the critique record was parsed by pandoc as a YAML metadata delimiter: `Error parsing YAML metadata ... could not find expected ':'`, pandoc error 64. Fixed for this run by writing the rule as `***` (no content change).
**Suggested change:** in the template, replace `^---$` lines with `***` (or indent the text) before `cat()`, in every architecture's deliberation section.

### B4. The RsNLME VPC launcher has no output-directory option, but the EO workflow asks for a per-iteration `--out`
**Severity: low — no harm with one finalist.**
Step 3.4 says to pass `--out` for Phase 2/3 so one iteration's VPC does not overwrite another's. `run_rsnlme.ps1 -Mode vpc` writes only to `<rundir>/vpc` and has no such option. It also cannot keep a 200-replicate finalist VPC and a 1000-replicate promoted VPC side by side. This run did one 1000-replicate VPC, computed QPC from it, and copied it into `analysis/eo/iter1/vpc/`.
**Suggested change:** either add `-out` to the VPC mode, or note in the EO workflow's RsNLME overlay that VPCs live in each candidate's own `vpc/` (already per-iteration, since each iteration has its own run dir).

## C — Scoring and contract
No scorer issues observed. A3 is the one contract-level question.

## Triage
| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | EO workflow step 3.4 | medium | Run the VPC before any ACCEPT, or define the post-ACCEPT confirmation round |
| A2 | EO workflow step 3.6 / §4 | low | Route rule-fired fits to the Evaluator before loop exit |
| A3 | Contract §3.1a / EO | low | Decide how degenerate alternatives and untested error classes affect confidence |
| B1 | Token helper / launchers | medium | Add `-ExecutionPolicy Bypass`; document the Bash -> cmd form |
| B2 | aw-eda-pmx §6 | low | Document RSTUDIO_PANDOC for the EDA knit |
| B3 | fit-report-template.Rmd | medium | Escape `---` in pasted deliberation records |
| B4 | run_rsnlme.ps1 / EO overlay | low | Add VPC `-out`, or document the per-run-dir convention |
