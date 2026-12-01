# Run findings: council / dataset4-r6

Recorded, not applied — this session has seen the rung's score.

## A — Architecture

### A1. The decisive stage-2 comparison can rest on an unconfirmed optimum, and no rule spends spare budget to confirm it
**Severity: high — it decided the run's only structural miss.**

Finalist A (1-cmt, lag-IIV, CL–V block) had a best -2LL of -656.04 at RetCode 3. Its other starts landed at -526.24 twice (one a restart from its own final estimates) and at -339.40. Finalist B reached -712.15 at RetCode 1, with other starts at -699.46, -649.68 and -463.35. The ΔOFV of 56.1 was presented to the stage-2 reviewers and the Chairman as decisive. All five reviewers noted that the optima were not reproduced, and so did the Chairman, whose "one concrete next step" was multistart confirmation. The run ended at 27/30 fits with that step undone. The stage-2 step (orchestrator step 5) has no rule that fires when a finalist is `needs_perturbed_confirmation: yes` after its §5a re-fit, or when restarts disagree by more than the margin under decision.

**Suggested change:** In orchestrator step 5, if either finalist's best optimum is not reproduced within a few units by a second start, spend the remaining budget on more starts of the *losing* finalist (the side whose optimum, if under-reached, inflates the margin) before the vote. Put the per-finalist start spread in the dossier as a required field.

### A2. Risk-section promotion inserts a structure no advisor proposed, and the downstream gates treat it as equal to the proposals
**Severity: medium — the mechanism worked as designed, but it added the winning, wrong compartment.**

All five advisors proposed 1-cmt. Each listed 2-cmt only as the generic "what could be wrong". Step 4's promotion made 2-cmt finalist B with no rationale-only review, and it won 5/5. One advisor's stage-1 risk text named the specific confound ("absorption ... leaking into KA/V and possibly push the mild late flattening into looking like a second compartment"). The orchestrator tried to honour it by repeating the 1-vs-2-cmt comparison under other absorption models. Every one of those models still carried less absorption-IIV flexibility than the confound needs, so the check could not have falsified it.

**Suggested change:** When a promoted candidate adds a compartment, require the confound named in the risk sections to be tested on its own terms. Here that would be a 1-cmt model with richer absorption variability (e.g. a lag-IIV variant confirmed at its optimum, or a distributed-delay input). Record whether that test was run in the dossier.

### A3. The Borda-based `output/council/` schema has nothing to hold when stage-1 review is skipped
**Severity: low — cosmetic, but every column of the scoreboard is NA.**

The collapse plus promotion left exactly 2 candidates, so `nm-council-review` stage 1 never ran. `stage1_scoreboard.csv` was written with NA Borda fields and an `advanced_reason` outside the documented enum (`collapse_unanimous_5of5`, `promoted_from_risk_sections_5of5`).

**Suggested change:** Add these two `advanced_reason` values to the schema, and let the fit-report's Council section render "review skipped" instead of an NA table.

### A4. EDA shape cues can be written without a computed check
**Severity: medium — it would have reached all five advisors uncorrected.**

The first draft of `eda_notes.md` said "profiles rise immediately (no flat start in the plotted subjects)". The orchestrator wrote that without looking. Reading the raw CSV for the Naive-Fitter payload contradicted it, and a per-subject count found 9/74 delayed-onset subjects (a pre-Cmax sample < 20% of own Cmax). The note was corrected and logged under Addenda before the advisors saw it. `aw-eda-pmx` §2-A reads the absorption-order cue off the plots only.

**Suggested change:** Add a computed delayed-onset count to §3.3 (pre-Cmax samples < 20% of own Cmax at t > 0), so this cue has a number behind it like the phase and secondary-peak screens.

## B — Tooling

### B1. Lag-time IIV on RsNLME FOCE-ELS produces start-dependent objective values, even when restarted from the fit's own estimates
**Severity: high — OFV ranking among such fits is unreliable, and nothing warns about it.**

`B-2cmt-oral-lagiiv-blkclv-comb-restart` was initialised at the exact estimates of the -712.15 fit and converged at -463.35 (RetCode 2, `usable: yes`). The 1-cmt equivalent went from -656.04 to -526.24. Lag fits without IIV, and some transit fits, came back with a non-positive-definite Hessian and no SEs. `aw-rsnlme-execution` has no guidance on lag/Tlag-IIV non-smoothness, and the `needs_perturbed_confirmation` workflow assumes one perturbed start resolves the question.

**Suggested change:** Document this in `aw-rsnlme-execution` §2 and §4. With Tlag IIV, rank only on the best of ≥ 3 starts and report the spread. Alternatively, try a smooth delay (Savic transit with IIV) or a different estimation method (e.g. Laplacian or QRPEM) as a cross-check.

### B2. A VPC is refused for a converged finalist whose only flag is "needs perturbed confirmation"
**Severity: medium — it forces an override that then records the finalist as unusable.**

Finalist A's `fit_summary.yaml` had `usable: no` solely because of RetCode 3 + `needs_perturbed_confirmation: yes`, with complete SEs and condition number 312. `run_rsnlme.ps1 -Mode vpc` refused it until `-AllowUnusableFit` was passed. The mandatory finalist VPC needed a flag documented as being for "a documented failure".

**Suggested change:** In vpc mode, let `needs_perturbed_confirmation` pass with a warning, distinct from the plausibility-gate failures.

### B3. VPC PNG titles embed the run tag, so the anonymized stage-2 plots carry finalist identity
**Severity: low — on this run the tag only restated what the dossier already disclosed (letter and compartment count).**

`vpc_<tag>_overall_npc.png` is titled "VPC - B-2cmt-oral-lagiiv-blkclv-comb-pert (...)". It was copied to `round2/finalist-B-plots/vpc.png`, which the anonymization step exists to scrub.

**Suggested change:** Add a `--title` option to `vpc_render.R` and its RsNLME caller, or have the council copy step re-render untitled.

### B4. `iiv.values` count semantics differ between `block: true` and `block_params`, and the error only shows at run time
**Severity: low — caught before estimating, so no budget was spent.**

With `block_params: [Cl, V]` I supplied 5 values (a lower triangle), and the driver refused: "5 value(s) for 4 parameter(s)". `block: true` accepts the lower triangle, but `block_params` takes one variance per parameter, with the covariance seeded at a correlation of 0.1. As a result, a restart could not carry the fitted covariance (0.0775).

**Suggested change:** Accept an optional `covariances:` field (or a lower triangle) for `block_params`, so restarts can reproduce a fitted block exactly.

### B5. EDA outlier detector is structurally uninformative at ≤ 8 samples per subject
**Severity: low — the skill's calibration rule handled it, but the rule wasted a pass.**

The per-subject `loess(degree = 2)` at spans 0.5–1.0 gave residual SD ~0 and flagged 0 at every span. With 6–8 points the fit interpolates.

**Suggested change:** In `aw-eda-pmx` §3.3a, switch to a pooled log-time smooth or a leave-one-out residual when the median number of samples per subject is below ~10.

## C — Scoring and contract

### C1. Main-thread token totals dwarf sub-agent totals, which suggests the trail counts cache reads
**Severity: medium — `tokens_total` may not measure what the leaderboard implies.**

The trail's `output_files` cumulative total was 65,428,371, against 735,659 for all 11 sub-agents combined (harness-measured). The session ran about 41 minutes. A main thread roughly 90× the size of five advisor dispatches each pasted the full EDA (and one the full CSV) is consistent with cache-read tokens being summed into `token_usage.py`'s `total`. Harness `subagent_tokens` may not count them the same way.

**Suggested change:** Verify whether `token_usage.py`'s total includes `cache_read_input_tokens`. If it does, report it separately so main-thread and sub-agent figures are on the same basis before they are added together.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture (stage 2) | high | Require confirmation starts on the losing finalist when optima don't reproduce; put the start spread in the dossier |
| B1 | Tooling (RsNLME) | high | Document Tlag-IIV multi-modality; best-of-≥3 starts or a smooth/alternative-method cross-check |
| A2 | Architecture (stage 1 promotion) | medium | Test the risk-section confound on its own terms before a promoted extra compartment can win |
| A4 | Architecture/EDA | medium | Computed delayed-onset count in aw-eda-pmx §3.3 |
| B2 | Tooling (VPC gate) | medium | Let `needs_perturbed_confirmation` pass vpc mode with a warning |
| C1 | Contract (tokens) | medium | Check whether main-thread totals include cache reads; align bases |
| A3 | Architecture (output schema) | low | Add skip-review `advanced_reason` values; render "review skipped" |
| B3 | Tooling (VPC title) | low | Untitled or relabelled VPC for anonymized dossiers |
| B4 | Tooling (spec) | low | Allow covariance initials with `block_params` |
| B5 | Tooling (EDA) | low | Pooled or LOO outlier detector for sparse subjects |
