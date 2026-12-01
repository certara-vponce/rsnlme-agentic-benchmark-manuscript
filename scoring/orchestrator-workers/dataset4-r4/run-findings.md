# Run findings: orchestrator-workers / dataset4-r4

Recorded, not applied: this session has seen the rung's score and edited no skill, workflow or script.

## A — Architecture

### A1. The step-6.1 "usable" filter silently removes converged fits whose only defect is a failed SE step
**Severity: high — it removed the panel's lag-time candidate from ranking, and with it the absorption axis.**

C-1cmt-oral-tlag-comb converged to the same optimum from two starts (−516.02 / −515.78, plausible estimates) and was
excluded only because the sandwich SE step failed (`non.pos. def. numerical Hessian`). The orchestrator's step 6.1 says
"filter out candidates that failed to converge"; on RsNLME the operative test became `usable: yes`, which folds "no SEs"
into "failed". `aw-fit-diagnostics` §5 says a converged run with a failed covariance step should be reported as "no SEs
available", not discarded. The same gate removed F and I (2-cmt transit) and H. Four of fourteen structures, including
every lag candidate, never reached the ranking.
**Suggested change:** in all four orchestrators' step 6.1 and in `aw-engine-selection` §3's acceptance row, separate
"converged, estimates plausible, no SEs" (rankable, flagged) from "unusable" (non-finite, non-positive, > 1e6). Have
the fitter worker report the two states differently.

### A2. Coordinator extensions are unbounded in direction and spent the budget on one axis
**Severity: medium — 14 of 30 estimation runs went to transit count and transit × n_cmt; lag was never retried.**

After the one-pass batch, every extension came from worker recommendations (§2.4 / §6.2a). Each recommendation pointed
at the most recent winner's neighbourhood (more transit compartments, 2-cmt with transit, a block on that). No
recommendation reopened an excluded axis, because no worker diagnosed the excluded candidate (C got no diagnostics
dispatch: "not diagnosable"). The architecture's "one structural attempt per candidate" was nominally kept, but the
coordinator became a de facto hill-climber.
**Suggested change:** in `nm-workflow-orchestrator-workers.md` step 6, require that before extension rounds begin, any
candidate excluded only for a missing SE step gets one re-attempt (or a diagnostics dispatch). Also cap extensions along a
single axis (e.g. at most two transit counts) until each excluded axis has been revisited.

### A3. The step-4a reviewer's highest-value items arrive after the budget is gone
**Severity: medium — the reviewer named the lag re-test as "testable by one fit" when 1 slot remained.**

Step 4a runs after synthesis, when the extension rounds have already consumed the budget. Here it flagged C as
degenerate and the n_cmt × absorption confound (items 3, 5, 6), but only one fit remained. That slot went to the solver
check (item 1).
**Suggested change:** reserve a fixed share of the fit budget (e.g. 3 runs) for step-4a-indicated fits, or run a first
review pass right after the one-pass batch, before any extension.

## B — Tooling

### B1. Transit (ODE) fits are strongly start-dependent in −2LL at near-identical estimates
**Severity: high — single ΔOFV of 15–40 within the transit family are uninterpretable, and they drove two decisions.**

| Model | Start 1 | Start 2 | Start 3 |
|---|---|---|---|
| J (1-cmt transit8) | −578.34 | −594.30 | −584.26 (no SEs) |
| K (2-cmt transit8) | −607.39 | −638.22 (no SEs) | −615.40 |
| L (1-cmt transit12) | −565.64 | −605.61 | — |
| M (2-cmt transit8 + block) | −640.80 | −655.76 (no SEs) | — |

The estimates move by under 5% between starts, and the shift is mostly in the proportional/additive residual split. The
closed-form pairs (A, B, D) reproduce to 0.001. M re-fitted under DVERK reproduced −640.79, so this is not ODE solver
tolerance. The likeliest suspects are the inner (eta) optimisation or the FOCE-ELS approximation with a large MTT IIV.
**Suggested change:** a dev investigation. Fit one transit model from a grid of starts with MatrixExponent and DVERK, and
under FOCE-ELS and Laplacian, and characterise the spread. Until then, `aw-rsnlme-execution` §9 should warn that transit
ΔOFV below ~30 needs replicated starts. Consider whether `fit_candidate.R` should expose the inner-optimisation
tolerance.

### B2. `fit_summary.yaml` reports `omega_block: no` for a subset block
**Severity: low — documented in the skill, but a worker read it as a bug.**

For M (`block_params: [Cl, V]`), `fit_summary.yaml` has `omega_block: no`, `omega_block_params: [Cl, V]`,
`iiv_structure: mixed`. The skill says to copy `iiv_structure`, but the M fitter worker flagged `omega_block: no` as a
summary bug.
**Suggested change:** rename `omega_block` to `omega_block_full`, or drop it in favour of `iiv_structure`.

### B3. `-Mode vpc` overwrites the 200-replicate finalist artifacts when the 1000-replicate VPC runs in the same directory
**Severity: low — caught by hand. A run that misses it loses the finalist QPC that the selection used.**

The 1000-replicate VPC on M overwrote `vpc/<tag>_vpc_data.rds`, the PNG, the stats CSV and the manifest row from the
200-replicate finalist run. The 200-replicate `qpc_stats.csv` survived only because the coordinator renamed it first.
**Suggested change:** include the replicate count in the VPC output stems, or write to `vpc/rep<N>/`.

### B4. The QPC coverage figures from `write_qpc.R` differ from the VPC summary's coverage for the same `.rds`
**Severity: low — two "cov_p50" numbers for one model in one run (J: 0.833 in the VPC summary, 1.0 in qpc_stats.csv).**

This is expected, because QPC is prediction-corrected and uses its own bins, but nothing says so beside the numbers.
Workers reported both and called it a discrepancy.
**Suggested change:** name the QPC columns `qpc_cov_p50`, or add a note line to `write_qpc.R`'s output.

### B5. The fitter worker for E passed a project-relative `-spec` path and the launcher refused it
**Severity: low — one wasted launcher call, no estimates.**

The dispatch prompt said "bare filename", and the worker still passed a path. "Spec file not found" was clear, so the
cost was small.
**Suggested change:** have `run_rsnlme.ps1` accept a path whose leaf exists in `-rundir`, or reword its error to "pass
the bare filename".

## C — Scoring and contract

### C1. `n_vpc_candidates` semantics are ambiguous for a finalist screen
**Severity: low — this run wrote 3 (finalist 200-replicate VPCs) where the adapter seeded 1 (the promoted VPC).**

The field is described both as "candidates that received a VPC" and, in the adapter, as the count it can see.
**Suggested change:** pin the definition in CONTRACT §3.3 and have `rsnlme_to_outputs.R` count the `vpc_summary.yaml`
files under `analysis/`.

### C2. The `tokens_trail` main-thread component is dominated by cache reads
**Severity: low — tokens_total 68.9M, of which harness-measured sub-agents are 2.2M.**

The helper's main-thread total grows with every turn's re-read context. The figure is comparable across runs only to
the extent that turn counts are similar.
**Suggested change:** a contract-level decision on whether `tokens_total` should exclude cache reads, or carry them in a
separate column.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture (step 6.1, all orchestrators) | high | Rank "converged, no SEs, plausible" fits as flagged instead of excluding them |
| B1 | Tooling (RsNLME transit fits) | high | Investigate the 15–40-point start-dependence of −2LL; warn in §9 meanwhile |
| A2 | Architecture (OW extensions) | medium | Revisit excluded axes before extension rounds; cap extensions per axis |
| A3 | Architecture (step 4a timing) | medium | Reserve budget for reviewer-indicated fits, or review before extensions |
| B2 | Tooling (fit_summary) | low | Rename or drop `omega_block` for subset blocks |
| B3 | Tooling (VPC paths) | low | Make VPC output stems replicate-specific |
| B4 | Tooling (QPC labels) | low | Label QPC coverage distinctly from VPC coverage |
| B5 | Tooling (launcher) | low | Accept or clearly reject a pathed `-spec` |
| C1 | Contract | low | Pin `n_vpc_candidates` and count it in the adapter |
| C2 | Contract | low | Decide whether cache reads belong in `tokens_total` |

Blinding / scope drift: every worker's reported file list stayed inside its own candidate directory (plus `.claude/skills/`
and the shared scripts it was told to execute). One diagnostics worker grepped `submissions/scripts/*qpc*.R` for penalty
weights, which is shared tooling, not another run. No worker reported touching `datasets/` or another run directory. I did
not spot-check the transcripts beyond the workers' own reports.
