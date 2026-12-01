# Run findings: orchestrator-workers / dataset4-r2

Recorded, not applied. This session has seen the rung's score. The scored misses are analysed in `self-assessment.md`; this file covers the architecture and tooling observations.

## A — Architecture

### A1. The usable gate plus the no-retry rule permanently discards a converged fit whose only defect is a non-invertible Hessian
**Severity: high — it removed the panel's correct structure and redirected the rest of the run.**

Candidate C (1-cmt + Tlag) converged on RetCode 1 from two starts. The two optima were Δ0.23 apart with estimates within 2%. It improved −2LL by 26 over its no-lag base and was flagged `usable: no` solely for missing SEs (`dpotrf` Cholesky failure).

Three rules acted in sequence:
- `nm-ow-fit.md` (as adapted for RsNLME) says exit 4 means "report as-is, no retry".
- Panel §4 says no retry with different initials.
- §6 item 1 filters it.

Nothing in the pipeline asks whether a stable no-SE fit can be repaired, for example by dropping the dominant ETA (ω²Ka 2.16), adding a block, or reparameterising. Its residuals were never even plotted, because the fitter renders diagnostics only for usable fits. Contrast L, K and D, whose no-SE or flat-likelihood fits moved materially between starts (Cl2 16→14, Km 4.3→2.4, Ka 9→124). Those are genuinely degenerate.

**Suggested change:**
- Use the §5a perturbed start to classify `usable: no (no SEs)` as *stable* or *unstable*.
- For a stable one with ΔOFV > 10 over its nested base, permit one sanctioned repair variant within budget, and render its diagnostics regardless.
- Apply this in `aw-rsnlme-execution` §4b, `aw-structural-candidate-panel` §4/§6.1 and `nm-ow-fit.md`.

### A2. Step 4a permits one extension, but the coordinator picks which reviewer-named assumption to test with no rule
**Severity: medium — the choice decided the outcome here.**

The text-only reviewer listed 12 assumptions, 6 testable by a single fit. The coordinator chose #5 (1 vs 2 cmt at transit n=4) over #1 (transit vs Tlag with the Cl–V block). #1 would have re-opened the absorption axis that ultimately failed.

No ordering exists among the reviewer's items. Prioritising the scored structural axis "most conditional on a degenerate rejection" would have picked #1, because the reviewer itself flagged C as degenerate.

**Suggested change:** give step 4a a deterministic priority. Test first the assumption whose rejected alternative the reviewer marked degenerate and that sits on a scored axis.

### A3. "One-pass, no loop-back" no longer describes how the architecture behaves under the autonomy contract
**Severity: medium — the documented property is false, and the confidence caveat keyed to it misleads.**

The proposer's batch was 4 candidates (A–D). The coordinator then authored 11 more (E–O) through §2.4 / §6.2b / §6.2c triggers and step 4a, across four dispatch waves. Transit absorption, the Cl–V block and the stage-count probes all came from the coordinator, not the proposer.

The workflow text says any axis the proposer left out is untested "for the whole run". In practice the coordinator is an iterative model-builder, and its own extensions are reviewed by nothing except the one-shot step 4a.

**Suggested change:** describe the actual loop in the orchestrator, either by naming the coordinator's extension waves as an explicit stage or by routing extension design back through the proposer. Restate the confidence caveat accordingly.

### A5. Diagnostics dispatches cost about 80k tokens each, mostly skill loading
**Severity: low — budget, not correctness.**

Eleven diagnostics dispatches averaged about 85k harness tokens each, against self-reports of about 45k. Each loads `aw-rsnlme-execution` and `aw-fit-diagnostics` in full. O received no diagnostics dispatch for time reasons, so its `visual_flags` are the fitter's printed statistics only.

**Suggested change:** consider one diagnostics worker per wave covering several candidates, or a trimmed diagnostics brief.

## B — Tooling

### B1. The main-thread token figure is dominated by cache reads, so `tokens_total` is not a cost measure
**Severity: medium — the leaderboard field is hard to interpret.**

`token_usage.py` reported main-thread totals rising from 2.56M (after reading the brief) to 62.6M, against harness subagent totals of 2.27M. The split columns read in 544 / out 644k, so roughly 61M of "total" is cache reads.

**Suggested change:** report cache-read tokens separately in the trail, or define `tokens_total` explicitly as including them.

### B2. `-Mode vpc` overwrites the finalist VPC artifacts in place when the 1000-replicate run follows the 200-replicate screen
**Severity: low — silent loss of selection evidence; worked around here by copying to `vpc200/`.**

Re-running `run_rsnlme.ps1 -Mode vpc` in M's directory overwrote:
- `vpc/<tag>_vpc_data.rds`
- `vpc/manifest.csv` (the 200-replicate row was dropped, not appended)
- the PNG and the stats file
- `vpc_summary.yaml`

The 200-replicate `vpc/qpc_stats.csv` was left in place, stale, beside the 1000-replicate data.

**Suggested change:** write the replicate count into the VPC output names or into a `vpc<N>/` subdir, or append to the manifest.

### B3. The `append_token_row.ps1` snippet fails under the default execution policy
**Severity: low — friction.**

The orchestrator's literal `powershell -NoProfile -File .claude/scripts/append_token_row.ps1 ...` failed with "running scripts is disabled on this system". `-ExecutionPolicy Bypass` was needed.

**Suggested change:** add the flag to the snippet in all four orchestrators.

### B4. `nm_diagnostic_plots.R` reports exit 1 through PowerShell because R writes to stderr
**Severity: low — every fitter had to explain away a false failure.**

Six of the fitters reported "exit 1, but all three PNGs were written" (ggcertara S3 message on stderr wrapped as a NativeCommandError).

**Suggested change:** suppress the startup messages in the script, or document the `cmd //c ... 2>&1` form for it as `aw-rsnlme-execution` §3 does for the launcher.

### B5. `fit_summary.yaml` reports `omega_block: no` for a subset block
**Severity: low — documented, but two workers still flagged it as a bug.**

This behaviour is documented in `aw-rsnlme-execution` §2. It still costs reviewer attention on every block candidate.

**Suggested change:** rename the field `omega_full_block`, or drop it in favour of `iiv_structure`.

## C — Scoring and contract

### C1. A lag time has no structural field, so lag vs no-lag is invisible to structural scoring
**Severity: low — contract question, not a defect.**

`structure.yaml` has `absorption: first_order` for both a plain and a lagged first-order model. The lag shows up only as a MISSING `theta_alag1` row. A submission declaring first-order without a lag scores the absorption axis PASS while missing a structural element the dataset was simulated with.

**Suggested change:** decide at contract level whether `tlag: bool` should be a scored structural field.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture / gate | high | Split no-SE "unusable" into stable vs unstable across starts; allow one repair variant for stable high-gain fits; always render their diagnostics |
| A2 | Architecture / step 4a | medium | Deterministic priority for the single 4a extension (degenerate-rejection, scored axis first) |
| A3 | Architecture / docs | medium | Document the coordinator's extension waves; revise the "one-pass" confidence caveat |
| A5 | Architecture / cost | low | Batch or trim diagnostics dispatches |
| B1 | Tooling / tokens | medium | Separate cache-read tokens in the trail or define them in `tokens_total` |
| B2 | Tooling / VPC | low | Stop the 1000-replicate VPC overwriting the 200-replicate finalist artifacts |
| B3 | Tooling / snippet | low | Add `-ExecutionPolicy Bypass` to the token-row snippet |
| B4 | Tooling / plots | low | Silence R stderr in `nm_diagnostic_plots.R` |
| B5 | Tooling / summary | low | Rename or drop `omega_block` for subset blocks |
| C1 | Contract | low | Decide whether a lag time is a scored structural field |
