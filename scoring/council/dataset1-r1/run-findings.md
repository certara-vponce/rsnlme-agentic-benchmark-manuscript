# Run findings: council / dataset1-r1

Scored 7/7 structural, 5/5 parameters PASS. The findings below are about the architecture and tooling, not the score.

## A — Architecture

### A1. Stage-1 rationale review ranked the wrong mechanism first; only the 2-finalist design saved the right one
**Severity: medium — the outcome was correct, but only because the finalist slot count was 2.**

In stage-1 review the MM candidate B took 4/4 first places (Borda mean 2.00). The correct linear 1-cmt C scored 1.50, ranked by only 2 reviewers because 3 of the 5 personas had proposed it and were withheld from reviewing it. Reviewers were persuaded by a weak EDA cue (26/40 log-concave, 3 significant), which the review prompt's "parsimony alone is not a reason to rank a candidate last" clause effectively amplified. The stage-2 fit vote then went 5/5 for C. With one finalist slot, or a three-way field where C ranked third, the run would have shipped an unidentifiable MM model.

The withholding rule also cut C's denominator to n=2 against B's 4. The mean-Borda correction keeps that from capping C's score, but variance still differs: a single reviewer decided half of C's rating.

**Suggested change:** record in the scoreboard which candidate stage 2 eventually picked against its stage-1 rank, and track that rate across runs. If a popular candidate is withheld from most reviewers (n_reviewers ≤ 2), consider letting it skip review and advance automatically.

### A2. EDA concavity framing pulled every EDA-informed advisor toward MM; the EDA-blind advisor was the only one off that axis
**Severity: low — expected behaviour of the groupthink probe, recorded for the ladder sweep.**

All 4 EDA-informed advisors named MM as their biggest risk, and the advisor who proposed MM, and every stage-1 reviewer, quoted the EDA's own "signature of saturable (MM) elimination" wording. The EDA's elimination bullet was worded more strongly than its evidence (3/40 significant). The naive fitter proposed 2-cmt from design priors; that candidate was eliminated, and the post-verdict probe confirmed it collapses (V2 → 0.04 L).

**Suggested change:** in `aw-eda-pmx` §4, require a cue backed by fewer than ~25% significant subjects to be worded as "weak cue; consistent with noise" in the bullet itself, not only in a parenthesis.

### A3. The eliminated 2-cmt candidate reached a fit only through the autonomy §2.4 probe, after the verdict
**Severity: low — closed in-run, but the council has no built-in step that does it.**

The panel skill's "±1 compartment" bracket is not part of the council protocol, so the `n_cmt` axis would have been unfitted and rated `low` without the post-verdict probe. That probe (A-2cmt) cost one 30 s fit and turned the axis into a fitted, degenerate loser.

**Suggested change:** after stage 2, auto-fit any stage-1-eliminated candidate whose closed-form cost is under ~1 min, purely for the coverage record. This would not be a vote input.

### A4. Naive-fitter prompt carried an excerpt of the raw CSV, not the whole file
**Severity: low — deliberate prompt-size deviation, persona's EDA-blindness unaffected.**

The orchestrator passed the README plus the header and the first 6 of 40 subjects (verbatim), and stated the truncation in the prompt. The full 633-row CSV would have added about 25k tokens per dispatch. The deviation is recorded in `analysis/council/round1/collapse.md`.

**Suggested change:** sanction an excerpt in `nm-council-advisors.md`, e.g. "README + header + first N subjects", so runs don't diverge on this.

## B — Tooling

### B1. `fit_candidate.R` did not parse: every RsNLME fit failed (FIXED IN SESSION)
**Severity: high — every non-dry-run RsNLME fit on commit c646e01 failed.**

[scripts/rsnlme/fit_candidate.R:775-776](scripts/rsnlme/fit_candidate.R#L775-L776), introduced in e897bea: a top-level `x <- if (...) "a"` followed by `else …` on the next line is an R syntax error (`unexpected 'else'`). `-DryRun` succeeds because Rscript evaluates expression by expression and quits before reaching line 775, so the dry run gives false assurance. Both finalists' first launches died with exit 1 before any estimation.

**Fixed in session:** wrapped the expression in parentheses, with no behaviour change. All R scripts under `scripts/rsnlme/`, `submissions/scripts/` and the VPC skill now parse.

**Suggested change:** add a `parse()` check over every `.R` file to the driver smoke test (`scripts/rsnlme/tests/driver_smoke.ps1`) and to a pre-commit hook.

### B2. `vpc_candidate.R` render step breaks on any path with spaces; `vpc_summary.yaml` was never written (FIXED IN SESSION)
**Severity: medium — the VPC silently loses `vpc_performed` on a space path.**

At [scripts/rsnlme/vpc_candidate.R:545](scripts/rsnlme/vpc_candidate.R#L545), `system2()` passes `render_args` unquoted, so `vpc_render.R` received a split path and exited with status 5. The script then aborts before writing `vpc_summary.yaml`, and `rsnlme_to_outputs.R` keys `vpc_performed` off that file. A manual render of the same `.rds` worked.

**Fixed in session:** `shQuote(render_args, type = "cmd")`. The re-run 1000-replicate VPC completed through the launcher and wrote the summary.

### B4. No PowerShell tool in this harness; every launcher and helper went through Bash → `powershell -File`
**Severity: low — worked, but contradicts CLAUDE.md §3/§8.**

`append_token_row.ps1` also needed `-ExecutionPolicy Bypass` because the default execution policy refused it. In bash, a path built as `"$R\\$t"` passed a literal `$t` through, which wasted two VPC launches. Using `cygpath -w` on the full path fixed it.

**Suggested change:** document `-ExecutionPolicy Bypass` and the `cygpath -w` pattern for harnesses without a PowerShell tool.

### B5. `rmarkdown` picks up a bundled pandoc 2.5 from PATH
**Severity: low — the EDA knit failed until `RSTUDIO_PANDOC` was set.**

`rmarkdown::find_pandoc()` resolved `<strawberry-perl>/bin/pandoc` (version 2.5, below the required 2.8). The `aw-eda-pmx` skill doesn't mention `RSTUDIO_PANDOC`; only `aw-submission-output` §4 does.

**Suggested change:** add the same `RSTUDIO_PANDOC` note to `aw-eda-pmx` §6.

## C — Scoring and contract

### C1. Confidence rules vs. structurally determined axes
**Severity: low — a question, not a defect.**

The rule "never fitted → low" conflicts with axes the design itself settles (absorption for a documented IV bolus; multi_analyte with one DVID). This run rated those `high` and explained why in `basis:`.

**Suggested change:** decide at contract level whether design-determined axes are exempt from "never fitted → low", and state it in CONTRACT §3.1a.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| B1 | Tooling | high | Add a parse-check of all R scripts to the smoke test; fixed in session |
| A1 | Architecture | medium | Track stage-1 vs stage-2 rank reversals; review the withheld-popular-candidate case |
| B2 | Tooling | medium | system2 quoting in vpc_candidate.R; fixed in session — add a space-path test |
| A2 | Architecture | low | Make EDA wording of weak cues explicit in the bullet itself |
| A3 | Architecture | low | Auto-fit cheap eliminated candidates for coverage after stage 2 |
| A4 | Architecture | low | Sanction a raw-CSV excerpt for the naive fitter |
| B4 | Tooling | low | Document the Bash-only harness pattern (ExecutionPolicy, cygpath) |
| B5 | Tooling | low | Add the RSTUDIO_PANDOC note to aw-eda-pmx |
| C1 | Scoring | low | Decide on design-determined confidence axes |
