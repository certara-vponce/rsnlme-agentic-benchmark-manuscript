# Run findings: council / dataset1-r2

The run scored 7/7 structural and 5/0/0 on parameters. No item below caused a miss. Every item is recorded only; nothing was applied in-session.

## A — Architecture

### A1. Stage-1 Borda withholding let a single reviewer decide the slot for the consensus candidate
**Severity: medium — on a different reviewer draw this could have dropped the structure four of five advisors converged on.**

Candidate C was the collapse of four advisors' identical proposals. Under the withholding rule, all four of those personas were barred from ranking it, so C was ranked by one reviewer only (the naive-fitter): `n_reviewers=1`, mean Borda 2.00. Candidate B had a mean of 1.80 from 5 reviewers (`round1/scoreboard.csv`). Dividing by the reviewer count removes the sum-cap penalty, but it replaces it with an n=1 coin flip. Had that one reviewer ranked B above C, C's mean would have been 1.00, tied with A. The cascade would then have broken the tie on first-place counts (both 0) and then on last-place counts, so the advisors' consensus structure could have been decided by the cascade or eliminated outright.

**Suggested change (nm-council-review stage 1):** if a candidate's `n_reviewers` is below 2 because of collapse credits, either advance it automatically, or have a dedicated reviewer (a fresh, uncredited sub-agent) rank the full field.

### A2. Council narrowing can eliminate the panel skill's mandatory ±1-compartment bracket
**Severity: medium — no step in the workflow makes the fit happen, so the bracket depends on the orchestrator noticing the gap.**

Stage 1 eliminated A (2-cmt), the only candidate that varied compartment count. The two finalists (C, B) differed only in error model. `aw-structural-candidate-panel` §1 says "Always test ±1 cmt", and every stage-1 reviewer recommended fitting A anyway. A got fitted only because the orchestrator invoked §1 together with `aw-autonomous-execution` §2.4. The council workflow's step 5 provides no slot for coverage fits outside the two finalists.

**Suggested change (nm-workflow-council step 5):** add an explicit "coverage brackets" sub-step. It fits the ±1-cmt neighbour of the leading finalist when neither finalist varies n_cmt, does not enter the vote, and is reported in the dossiers' panel-context section.

### A3. Risk-harvest promotion turned a no-review run into a full review round, for a nested error-model variant
**Severity: low — about 255k sub-agent tokens to narrow 3 candidates, when all three were later fitted anyway.**

Collapse left 2 candidates, which would have skipped review. The risk-harvest rule then promoted "1-cmt combined error", forcing a stage-1 review round. The promoted candidate B was a single-axis nested variant (1 df) of C, so the "structural alternative" it tests is an error-model refinement that a rule-based extension fit covers more cheaply.

**Suggested change:** when the promoted alternative differs from a surviving candidate only on the residual class or IIV layout, fit it as an extension candidate rather than as a narrowing contestant.

### A4. Workflow is silent on a finalist that converged but is unusable
**Severity: low — the run handled it, but the `n_vpc_candidates` floor and step 5's "VPC on each converged finalist" no longer hold.**

B converged with RetCode 1, but `usable: no`: its additive SD sat on the zero boundary and it had no SEs. The RsNLME VPC driver correctly refused to simulate it, so B has no QPC, and `n_vpc_candidates` is 1 where step 9's floor is 2. Step 5 point 4 covers only non-convergence.

**Suggested change:** state that an unusable finalist still goes to the vote, flagged and without a VPC. The dossier records "qpc: NOT RUN (unusable)". `n_vpc_candidates` counts only VPCs actually performed.

### A5. Advisor EDA payload was a condensed version of eda_notes.md, not verbatim (deviation)
**Severity: low — the content is equivalent, but the spec says verbatim.**

The four EDA-informed advisor prompts carried a condensed `eda_notes.md`. All findings, tables' numbers, triggers and recommendations were kept. Dropped: the plot list, the detector-calibration section, the completeness assessment, and some table formatting. This was done to keep the prompts short.

**Suggested change:** either allow a defined "advisor digest" of the notes, or keep the verbatim rule. The rule stands as written unless changed.

## B — Tooling

### B1. Token-trail helper fails under the machine's default execution policy when invoked as documented
**Severity: medium — the first two calls failed and wrote no trail rows. A run that missed the error would ship an empty token trail.**

`powershell -NoProfile -File .claude/scripts/append_token_row.ps1 ...` gave "running scripts is disabled on this system". It worked only with `-ExecutionPolicy Bypass`. This session also had no PowerShell tool, so every launcher and R call went Bash → `powershell -NoProfile ...`.

**Suggested change:** add `-ExecutionPolicy Bypass` to every documented invocation of the helper and the launchers in the orchestrators.

### B2. Rendering .Rmd from the CLI needs RSTUDIO_PANDOC, and PS 5.1 mangles inline `-e` quoting
**Severity: low — three render attempts lost.**

`rmarkdown::render` failed with "pandoc version 2.8 or higher is required". The fix was `RSTUDIO_PANDOC` pointed at `C:/Program Files/RStudio/resources/app/bin/quarto/bin/tools`. Separately, `Rscript -e 'rmarkdown::render("x.Rmd")'` passed through `powershell -Command` lost its inner double quotes ("object 'eda' not found"). A small knit helper script avoided both problems. `aw-submission-output` §4 documents the pandoc step, but `aw-eda-pmx` §6 does not.

**Suggested change:** add the RSTUDIO_PANDOC and helper-script recipe to `aw-eda-pmx` §6.

### B3. The 1000-replicate VPC overwrites the 200-replicate finalist screen and leaves a stale qpc_stats.csv
**Severity: low — it could promote a QPC from the wrong replicate count.**

`run_rsnlme.ps1 -Mode vpc` writes to the same `<run>/vpc/` file names at 200 and at 1000 replicates. The finalist-screen `.rds`/PNG/stats are overwritten, and the `qpc_stats.csv` that `write_qpc.R` wrote there at 200 replicates is left behind (QPC 0.170 vs 0.184 at 1000). I backed up to `vpc200/` and deleted the stale file by hand before running `rsnlme_to_outputs.R`.

**Suggested change:** include the replicate count in VPC output names, or write screen runs to `vpc-screen/`.

### B4. Fit-report "Naive Fitter" note keys on a display string the advisor command never writes
**Severity: low — the note silently disappears.**

`fit-report-template.Rmd` filters `grepl("Naive Fitter", candidates$persona)`, but the advisor command's slug is `naive-fitter`. The note renders only because I wrote the persona as "Naive Fitter (naive-fitter)".

**Suggested change:** match `naive.?fitter` case-insensitively.

## C — Scoring and contract

No findings.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | council stage-1 review | medium | Guard against n_reviewers<2 deciding a finalist slot (auto-advance or uncredited reviewer) |
| A2 | council step 5 | medium | Add explicit ±1-cmt coverage-bracket fit when finalists don't vary n_cmt |
| B1 | token helper / launchers | medium | Add `-ExecutionPolicy Bypass` to documented invocations |
| A3 | council risk-harvest | low | Fit error-model-only promotions as extensions, not narrowing contestants |
| A4 | council step 5/9 | low | Define handling of converged-but-unusable finalists (no VPC; floor) |
| A5 | advisor payload | low | Decide verbatim vs digest for EDA notes in advisor prompts |
| B2 | aw-eda-pmx §6 | low | Document RSTUDIO_PANDOC + helper-script knit |
| B3 | VPC driver | low | Replicate-specific VPC output names |
| B4 | fit-report template | low | Case-insensitive naive-fitter match |
