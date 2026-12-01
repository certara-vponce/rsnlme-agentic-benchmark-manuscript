# Run findings: council / dataset4-r1

Recorded only; nothing applied (this session has seen the rung's score). Scored misses are analysed in
`self-assessment.md`; items below cross-reference it where they overlap.

## A — Architecture

### A1. The risk-section promotion rule introduced the winning, wrong structure, and nothing tested the promoted challenger's advantage
**Severity: high — it decided the absorption and (indirectly) the n_cmt axes.**

Stage 1 was 5/5 unanimous on the correct structure; with one candidate the run would have taken the
"unanimous convergence" path. The orchestrator's step-4 harvest promoted transit absorption (named in 5/5
risk sections) as finalist B. B then won every -2LL comparison, the stage-2 vote 5/5, and the Chairman named
the promotion as "the council's key blind-spot catch". Nothing in stage 2 asks whether the promoted
challenger's OFV advantage is robust (e.g. to estimation method) before it overturns a unanimous proposal.
The promotion fires whenever 2+ advisors share a risk — and advisors almost always list an alternative.

**Suggested change:** when a promoted candidate (zero proposers) displaces a unanimous proposal, require
the decisive comparison to be confirmed by a second, independent criterion beyond OFV (likelihood method,
simulation-based check) before the Chairman may select it; record it as an explicit Chairman checkpoint.

### A2. Stage-2 refinement happened in the orchestrator, outside every review, and was applied asymmetrically
**Severity: medium — 26 of 30 fits were orchestrator-chosen extensions nobody reviewed.**

The workflow spec has the council vote between two finalists as proposed; in practice §2.4/§6.2 triggers
grew B's lineage through 2-cmt, n = 3→20 and a CL–V block (19 fits), while A got one catch-up fit (2-cmt +
block) only because the last budget slot remained. Reviewers voted on the refined B vs a once-refined A. The
council architecture has no stage where the extension path is reviewed, and no rule that both finalists
receive the same extensions.

**Suggested change:** specify in the council orchestrator that panel-extension candidates are applied
symmetrically to both finalists (or that the vote is held before extensions and extensions are applied only
to the winner), and budget accordingly.

## B — Tooling

### B1. Sandwich standard errors fail on every lag and transit fit; the plausibility gate then refuses converged, sensible fits
**Severity: high — 10 of 30 budget slots went to fits that were usable in all but the covariance matrix.**

Every early fit of both families (`A-1cmt-oral-tlag-*`, `B-1cmt-transit3-*`) converged (RetCode 1–2,
reproducible optima from perturbed starts) with plausible estimates, but `nlme7engine.log` reports "Hessian
based standard error computation failed in Cholesky factorization step ... Sandwich std error computation thus
also fails", while "Score based std error successful" had already computed SEs. `fit_candidate.R` keeps only
the sandwich result, so `theta.csv` Stderr is blank and the gate exits 4. Switching the engine to
`std_err: Fisher-Score` made the same optima usable. The driver discards SEs the engine computed.

**Suggested change:** when the requested sandwich step fails but score-based SEs exist, have
`fit_candidate.R` record both (`std_err_requested`, `std_err_used`, a `quality_flags` note) rather than
reporting "no standard errors"; decide at the contract level whether that counts as a refused covariance step
(see C1).

### B2. `fast_optimization: false` and `std_err` are spec settings outside the unified-settings table
**Severity: low — no harm here, but the settings drift silently.**

`aw-engine-selection` §4 lists the covariance step as "sandwich, set in fit_candidate.R" but the spec lets a run
override it; this run used Fisher-Score for all ranked fits and recorded it in `run_meta.yaml`
(`std_err_method`, `std_err_deviation`) by hand. Nothing in the adapter writes it.

**Suggested change:** `rsnlme_to_outputs.R` should copy `std_err` (and `fast_optimization`) from
`fit_summary.yaml` into `run_meta.yaml` so cross-run comparisons see deviations.

### B3. Stage-count profile of the transit chain is non-smooth; RsNLME transit fits with n ≥ 10 land in a different basin
**Severity: medium — makes `n_transit` selection look decisive when it may be an optimizer artefact.**

2-cmt + block: n6 -630.5, n8 -645.5, n10 -605.2, n12 -589.4 (warm-started from n8's estimates); diagonal: n8
-612.9, n12 -571.1, n20 -578.1. The n ≥ 10 fits move V2 to RSE 50–72% and Q down. A 40-point swing over two
stages is implausible for a smooth family.

**Suggested change:** a dev check of the generated transit PML for large n (DVERK tolerance / step control),
and guidance in `aw-rsnlme-execution` §2 to profile n with multi-start fits before trusting a peak.

### B4. `rsnlme_to_outputs.R` overwrote nothing wrong, but the 1000-replicate VPC overwrites the 200-replicate finalist artifacts in place
**Severity: low — the 200-rep QPC used for selection survives only because it was copied aside by hand.**

`-Mode vpc` writes `vpc/<tag>_vpc_data.rds`, `manifest.csv` and `vpc_summary.yaml` with fixed names, so the
promoted 1000-rep run replaced the 200-rep selection evidence (preserved manually in `<run>/vpc200/`).

**Suggested change:** include the replicate count in the VPC artifact names, or write to `vpc/rep<N>/`.

### B5. Execution policy blocks the token-trail helper unless `-ExecutionPolicy Bypass` is passed
**Severity: low — one failed call, absorbed.**

`powershell -File .claude/scripts/append_token_row.ps1` failed with "running scripts is disabled on this
system"; every orchestrator snippet omits `-ExecutionPolicy Bypass`. (This session also had no dedicated
PowerShell tool; launchers were run via `powershell -NoProfile -ExecutionPolicy Bypass -File` from Bash
without incident.)

**Suggested change:** add `-ExecutionPolicy Bypass` to the documented helper/launcher invocations.

### B6. EDA knit fails without `RSTUDIO_PANDOC`; PATH pandoc is 2.5 (a Strawberry Perl install)
**Severity: low — one failed knit.**

`rmarkdown::render` resolved `<strawberry-perl>/bin/pandoc` (2.5 < 2.8). Setting
`RSTUDIO_PANDOC` to RStudio's quarto tools directory fixed it; `aw-eda-pmx` does not mention it (the
submission-output skill does). The `here` package is also not installed though the house-style scaffold
references `here::here()`.

**Suggested change:** put the `RSTUDIO_PANDOC` step in `aw-eda-pmx` §6; relative `lib/` paths instead of `here`.

## C — Scoring and contract

### C1. The high-confidence rule does not say whether a fallback covariance matrix counts as a refused covariance step
**Severity: medium — produced this run's only "confident miss" (absorption declared high).**

CONTRACT §3.1a / `aw-submission-output` §2 forbid `high` when the losing alternative's fit had "a refused
covariance step". The lag fits' sandwich step was refused; Fisher-score SEs were then obtained. I read that as
cured and rated absorption `high`. See self-assessment (absorption).

**Suggested change:** state explicitly that a fallback covariance (Fisher-score) still
counts as refused for the purpose of the `high` rating.

### C2. A non-zero observation at the dose instant is classified as a "localized defect" and its exclusion is mandated as the primary fit
**Severity: high — removed the only record carrying the additive-error signal; residual axis scored FAIL.**

`aw-eda-pmx` §1c-i flags it as a fitting hazard (remedy: fixed additive floor), but `aw-autonomous-execution`
§2.6 then made the excluded fit primary because the record was "localized" by a rule (EVID=0 & TIME=0). The
two guidances conflict; see self-assessment (residual.model).

**Suggested change:** in §2.6, a positive DV at a model-predicted zero is not a defect by itself; require an
independent inconsistency before exclusion, and default to keeping the record with a combined error model.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture (promotion → Chairman) | high | Require a non-OFV confirmation before a zero-proposer promoted candidate displaces a unanimous proposal |
| C2 | Contract / autonomy §2.6 + EDA §1c | high | Stop treating a positive DV at predicted zero as a localized defect; keep it with combined error |
| B1 | Tooling (fit_candidate.R) | high | Record score-based SEs when sandwich fails instead of reporting "no standard errors" |
| A2 | Architecture (stage-2 extensions) | medium | Apply panel extensions symmetrically to both finalists, or vote before extending |
| B3 | Tooling (transit PML, large n) | medium | Investigate the non-smooth n profile; require multi-start profiling of n_transit |
| C1 | Contract §3.1a | medium | A fallback covariance matrix still counts as a refused covariance step for `high` |
| B2 | Tooling (adapter) | low | Copy std_err / fast_optimization into run_meta.yaml |
| B4 | Tooling (VPC naming) | low | Put the replicate count in VPC artifact names |
| B5 | Tooling (docs) | low | Add `-ExecutionPolicy Bypass` to helper/launcher snippets |
| B6 | Tooling (EDA env) | low | Document RSTUDIO_PANDOC in aw-eda-pmx; drop `here` dependency |
