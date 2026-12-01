# Run findings: single-react / dataset1-r2

The run was clean: 7/7 structural and 5/5 parameters, 10/30 fits, no human intervention. The items below are friction and quiet-failure risks observed while executing it. Nothing was applied in-session.

## A — Architecture

### A1. EDA concavity cue and the "single dose level → saturable not identifiable" rule pull in opposite directions
**Severity: medium — ambiguous guidance on the most-missed axis; resolved here by judgment.**

The structural-candidate-panel skill (§1a) says that with one dose level a saturable model "is generally not identifiable… do not fit one blindly". The EDA skill (§4) asks for the elimination axis to be read from within-profile curvature. Here the EDA found concave day-1 decline (k 1–6 h < k 6–24 h in 29/40 subjects, p = 0.006), so C and D were fitted. Pure MM then improved −2LL by 4.4 with an unlocated Km (51 mg/L, above the observed maximum of 19).

The skills do not say whether within-profile curvature on a single dose level is a sufficient cue to fit MM. The panel table (§2) lists "IV small molecule" without a nonlinear candidate. A different run could reasonably skip the axis, which changes `elimination` confidence and the `Nonlinear-elimination candidate:` provenance across replicates.

**Suggested change:** Add one line to panel §1a. Within-profile concavity across a wide concentration range (a span of ≥ 2 decades at one dose level) is a cue to fit MM; expect Km to be weakly located, and rate elimination ≤ medium either way.

### A2. EDA §3.3 day-1 "phases" heuristic is not defined for IV bolus concavity
**Severity: low — required ad hoc additions to the EDA.**

The EDA skill's phase cue counts log-linear segments assuming convex (multi-compartment) curvature. The opposite sign (concave, the MM signature) has no named statistic. I added a per-subject early/mid/late slope table and a binomial count. The binomial count was the strongest structural evidence in the run.

**Suggested change:** Add the slope-window comparison (mid vs late k, count, sign test) to aw-eda-pmx §3.3 as the elimination-linearity cue for single-dose-level designs.

## B — Tooling

### B1. Bash-launched PowerShell scripts fail on the default execution policy
**Severity: low — a one-off cost, but every token-trail append fails silently without the flag.**

`powershell -NoProfile -File .claude/scripts/append_token_row.ps1 …`, as written in the orchestrator, failed with "running scripts is disabled on this system". It needed `-ExecutionPolicy Bypass`. `run_rsnlme.ps1` would hit the same error.

**Suggested change:** Add `-ExecutionPolicy Bypass` to every documented `powershell -File` invocation (orchestrators, aw-rsnlme-execution §3).

### B2. renv library lacks the packages the EDA and report need; `--no-init-file` is the only working path
**Severity: low — known, but undocumented for the EDA knit.**

Under renv, `PKNCA`, `rmarkdown`, `ggplot2` and `dplyr` were not installed ("packages recorded in the lockfile are not installed"). The user library has them. The EDA §6 says to install through renv, while CLAUDE.md says to use `--no-init-file` for ad hoc calls. The two conflict for the knit.

**Suggested change:** State in aw-eda-pmx §6 that the knit runs with `--no-init-file` and RSTUDIO_PANDOC set (the same recipe as aw-submission-output §4).

### B3. PKNCA estimability guard: the IV-bolus C0 back-extrapolation fails silently on noisy first samples
**Severity: medium — would have published a half-NA NCA table without the guard.**

The skill's IV-bolus instruction ("back-extrapolate C0 from the first two log-concentrations") is undefined when those two samples rise. Here they rose in 20/40 subjects (residual CV ~21%). Setting C0 = NA in those subjects made PKNCA drop AUC for 50% of them. The §3.7 coverage guard caught it.

**Suggested change:** Specify a fallback in aw-eda-pmx §3.7 (C0 = first observation, or a log-linear fit over the first 3–4 points) and count the subjects that use it.

### B4. rsnlme `combined` error degenerates to a no-SE "unusable" fit when the additive component is unsupported
**Severity: low — correct gate behaviour, but it costs a fit and caps residual confidence.**

On both the 1-cmt and MM fits, the additive SD went to about 0.001 mg/L and SEs failed (exit 4). The confidence rules then forbid `high` on residual, because the losing alternative is "degenerate", even though the outcome (proportional) is unambiguous.

**Suggested change:** Consider treating "additive SD → ~0 with ΔOFV ≈ 0" as a clean rejection for confidence purposes, or note in aw-structural-candidate-panel that this pattern is expected.

## C — Scoring / contract

None.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | panel §1a / §2 | medium | Say whether within-profile concavity on one dose level warrants an MM candidate |
| A2 | aw-eda-pmx §3.3 | low | Add a slope-window (concavity) statistic for elimination linearity |
| B1 | orchestrators / launchers | low | Add `-ExecutionPolicy Bypass` to documented `powershell -File` calls |
| B2 | aw-eda-pmx §6 | low | Document the `--no-init-file` + RSTUDIO_PANDOC knit recipe |
| B3 | aw-eda-pmx §3.7 | medium | Define the C0 fallback when the first two IV-bolus samples do not decline |
| B4 | panel / confidence rules | low | Treat a collapsed additive component as a clean rejection of combined error |
