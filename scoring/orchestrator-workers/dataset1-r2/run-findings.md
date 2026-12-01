# Run findings: orchestrator-workers / dataset1-r2

The run was clean: 7/7 structural, 5/5 parameters PASS, 12 of 30 fits, 17 worker dispatches. The
items below are architecture and tooling observations. None of them caused a scored miss.

## A — Architecture

### A1. The coordinator's §6.2-family extensions rely on judgement, and one was nearly skipped
**Severity: medium. A degenerate 2-cmt rejection almost went into synthesis as the only 2-cmt evidence.**

B (2-cmt) converged with V2 = 0.012 L and no SEs. No diagnostics worker was dispatched for it,
because the fitter reported it unusable. The only reason it was re-tested (F, from distribution-phase
initials) is that A's 200-replicate VPC worker said a 2-cmt candidate should be compared on the
mid-interval. The orchestrator file has no rule that says "a degenerate alternative on an axis must
be re-fitted from a different start before that axis is rated". §6.2b covers only the case where the
*winner* adds a compartment. The step 4a reviewer then confirmed that all three 2-cmt fits were
degenerate, but by then the confidence cap was the only lever left.

**Suggested change:** in `nm-workflow-orchestrator-workers.md` step 6, add one line. When the only fit
on an axis is degenerate (a boundary collapse or refused SEs), one re-start from materially different
initials is owed before the axis is closed, and it counts against the budget.

### A2. Diagnostics dispatches for unusable or degenerate candidates are undefined
**Severity: low. The coordinator skipped three diagnostics dispatches (B, F, G) by its own judgement.**

`nm-ow-diagnose.md` says to report `Diagnosable: no` for a non-converged candidate. It does not
address RsNLME "converged but unusable" (exit 4), or a usable fit that reproduces another candidate
exactly (F). The coordinator skipped all three to save about 70k tokens per dispatch, and recorded
the skips in `EXPLORE.md` and `tokens_trail_note.md`. Another run might dispatch them, which makes
`tokens_total` less comparable across replicates.

**Suggested change:** state the rule explicitly. One option: skip diagnostics when `usable: no` and
record the skip. The other: always dispatch, with a 1-paragraph `Diagnosable: no` report.

## B — Tooling

### B1. `write_qpc.R` coverage columns read as mislabelled next to the launcher's VPC stats
**Severity: low. A worker flagged a "bug" that is two different statistics.**

C's VPC worker reported `cov_p50`/`cov_p95` "mislabelled" because `qpc_stats.csv` (prediction-corrected,
fixed QPC bins) disagreed with the launcher's `vpc_stats_*_npc_tad.csv` (uncorrected, render bins).
A's 1000-rep worker gives one example: launcher coverage 1/0.933/1 against QPC 1/0.933/0.933. Both
outputs are correct, but nothing in either file says which binning or correction it used.

**Suggested change:** add `pc` and `binning` columns, or a header comment, to `qpc_stats.csv`, and
add one sentence to `aw-vpc` §5a saying the two coverage sets are not expected to match.

### B2. `qpc_stats.csv` carries raw penalties only, not weighted contributions
**Severity: low. Workers cannot name the "largest weighted penalty" the panel skill asks for.**

Two of three VPC workers said they could not compute weighted penalties ("weights not exposed"). The
coordinator applied 0.35/0.20/0.15/0.10/0.10/0.10 from `aw-structural-candidate-panel` §1c by hand.

**Suggested change:** have `write_qpc.R` emit `w_<pen>` contribution columns, or a
`largest_weighted_penalty` field.

### B3. `vpc_summary.yaml` is written to the candidate root, not `vpc/`
**Severity: low. Three workers each reported it as unexpected.**

`aw-rsnlme-execution` §7 does not say where the file lives. Dispatch prompts that said
"`vpc/vpc_summary.yaml`" sent workers looking in the wrong place.

**Suggested change:** document the location in §7, or move the file into `vpc/`.

### B4. The orchestrator's token-trail snippet fails under the default execution policy
**Severity: low. First call failed: "running scripts is disabled on this system".**

`powershell -NoProfile -File .claude/scripts/append_token_row.ps1 ...` fails on this machine without
`-ExecutionPolicy Bypass`. The same applies to `run_rsnlme.ps1` when it is called from bash.

**Suggested change:** add `-ExecutionPolicy Bypass` to every launcher and helper invocation in the
orchestrator and engine skills.

### B5. The worker dispatch template hard-codes R 4.5.1
**Severity: low. The installed R is 4.6.1.**

`nm-ow-eda.md` names `C:\Program Files\R\R-4.5.1\bin\Rscript.exe`. The coordinator substituted the
globbed path in the dispatch, but a verbatim copy would have failed.

**Suggested change:** replace it with the glob-resolution instruction from CLAUDE.md §3.

## C — Scoring and contract

None.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture (step 6) | medium | Owe one re-start before closing an axis whose only fit is degenerate |
| A2 | Architecture (nm-ow-diagnose) | low | Define diagnostics dispatch for `usable: no` / duplicate-optimum candidates |
| B1 | Tooling (write_qpc.R / aw-vpc) | low | Label QPC coverage as pc/fixed-bin; note it differs from launcher stats |
| B2 | Tooling (write_qpc.R) | low | Emit weighted penalty contributions |
| B3 | Tooling (run_rsnlme VPC) | low | Document or move `vpc_summary.yaml` location |
| B4 | Tooling (orchestrator snippets) | low | Add `-ExecutionPolicy Bypass` to .ps1 invocations |
| B5 | Tooling (nm-ow-eda.md) | low | Replace hard-coded R 4.5.1 path with glob resolution |
