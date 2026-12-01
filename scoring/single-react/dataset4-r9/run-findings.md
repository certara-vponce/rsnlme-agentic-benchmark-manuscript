# Run findings: single-react / dataset4-r9

Recorded, not applied. Scored misses are explained in `self-assessment.md`. This file covers the architecture, the tooling and the contract.

## A — Architecture

### A1. The candidate panel never revisits an axis once a later candidate changes the axis it was tested under
**Severity: high — it produced the `n_cmt` miss on this run (see self-assessment).**

The 1-vs-2-cmt test was run under first-order absorption (fits #1/#2). Absorption then moved to a transit chain (#8–#21). The only 1-cmt comparator on the new absorption (`1cmt-transit9-comb`, #25) came back unusable, with no SEs. It was fitted only because §6.2b's converse rule required it. Nothing in `aw-structural-candidate-panel` §1/§6 says that a decision taken under one absorption model must be re-checked once absorption changes. The single-react loop has no reviewer to notice it either.

**Suggested change:** add to panel §6 a "re-bracket" rule. When the winning candidate differs from the base on an axis other than the one under test, re-fit the ±1-cmt bracket on the winner's absorption and error model before finalising.

### A2. An unusable comparator silently counts as "fitted" for the coverage rules
**Severity: high — the §6.2b converse and the tlag comparator were both satisfied by fits that measured nothing.**

`1cmt-oral-tlag-comb` (#3), `1cmt-transit9-comb` (#25) and `1cmt-transit9-lpmm-comb` (#26) all hit the no-SE plausibility gate. Panel §4 says "do not retry a failed candidate", so none was retried. Yet each was the decisive comparator for its axis.

`aw-rsnlme-execution` §3's exit-code table says a different initial-estimate set is a legitimate second attempt for exit 3 only, not exit 4.

Note: #3 had the structure that the score report later showed to be the truth structure.

**Suggested change:** in panel §4/§6.2b and `aw-autonomous-execution` §2, an exit-4 (converged, no SEs) comparator on a decisive axis gets one perturbed retry. If it is still unusable, its point estimate and −2LL are reported beside the winner, and the axis confidence is capped at `low`.

### A3. Confidence rule "alternative fitted and rejected on a clear margin" ignores mismatched IIV between the alternatives
**Severity: medium — it produced a `high`-confidence miss on `absorption`.**

Transit candidates carried IIV on MTT (the whole delay), while the tlag candidates carried IIV on Ka only, none on Tlag. The 84-point margin therefore compared variability structures as much as input mechanisms. `aw-submission-output` §2's rating rule and CONTRACT §3.1a do not ask whether the compared alternatives had comparable random-effect flexibility.

**Suggested change:** add to the rating rule: `high` requires the rejected alternative to carry IIV on its own distinguishing parameter (here, Tlag).

## B — Tooling

### B1. The RsNLME ODE transit likelihood surface is rough enough to change the ranking
**Severity: high — identical structures gave −2LL spreads of ~15 points, and the n_transit profile is non-smooth.**

- **Same model, different starts.** `2cmt-transit9-comb` gave −621.16 from the default start and −635.52 from a perturbed start (no SEs). Restarting from the −635.52 point gave −620.45.
- **Non-smooth n profile.** n=8 −617.4, n=9 −621.2, n=10 −584.5, n=12 −567.8. Each of n=10 and n=12 was reproduced from two starts. The 37-point step from n=9 to n=10 is not a plausible likelihood profile.
- **Implausible SEs on some usable fits.** `2cmt-transit2-comb-pert` and `2cmt-transit5-comb` have MTT RSE below 1% and condition numbers of 3370 and 2334.

Possible causes: InnerAD with DVERK tolerances on a 10–13-state ODE, or the MTT-IIV interaction with the Erlang onset. Either way, panel §5a's single perturbed re-fit cannot certify an optimum on this engine/model class.

**Suggested change:** a dev session should profile one transit model across engine options (`fast_optimization` off; a tighter ODE `rtol`; `ode: DVERK` vs `AutoDetect`) on a throwaway run-id. Until then, `aw-rsnlme-execution` §9 should state that transit fits need ≥2 perturbed starts.

### B2. The sandwich covariance step fails systematically for OMEGA blocks on transit models
**Severity: medium — a significant, reproducible structural improvement could not be submitted.**

`block_params: [Cl, V]` on transit fits:
- n=9: −643.22, reproduced from two starts to 0.0002.
- n=7: −637.22.

All three had an empty `Stderr` column. The same block on first-order absorption (#5) was usable, with r = 0.83 and Δ −34.7. The gate is right to refuse a fit without SEs. But the result is that the more correct IIV structure is untransmittable, and the scored OMEGA(V) came out +214%.

**Suggested change:** investigate whether `std_err: Hessian` (or `Fisher`) succeeds where `Sandwich` fails on these fits. If one does, document it as a sanctioned fallback in `aw-rsnlme-execution` §4b.

### B3. `rsnlme_to_outputs.R` does not populate `output/control/`
**Severity: low — caught by validation, cost one manual step.**

After the adapter ran, `output/control/` existed but was empty. `aw-rsnlme-execution` §5 says to put the `.pml`, the spec and the four diagnostic CSVs there, but the adapter does not do it, while it does promote the VPC files. The fit report's diagnostics depend on these files.

**Suggested change:** have the adapter copy `<tag>.pml`, `<tag>.yaml`, `residuals.csv`, `Eta.csv`, `omega.csv` and `theta.csv` into `output/control/`.

### B4. QPC at 200 replicates vs 1000 replicates differs by 0.07 on the same fit
**Severity: low — it does not change this run's decision, but it weakens the 0.02 tie-break margin.**

For `2cmt-transit9-comb`, `analysis/.../vpc200/qpc_stats.csv` gives 0.265, while the 1000-replicate `output/vpc/qpc_stats.csv` gives 0.192 (seed 1234 both). The panel's 0.02 margin was calibrated on seed-to-seed noise at 200 replicates (SD ≈ 0.005). The replicate-count dependence is an order of magnitude larger. That is fine for ranking finalists at equal replicate counts, but the leaderboard QPC and the finalist QPC are not the same statistic.

**Suggested change:** note in `aw-vpc` §5a and panel §1c that QPC depends on replicate count, so only compare at an equal count.

### B5. The EDA scaffold's nominal-time assignment breaks on an observation at TIME = 0
**Severity: low — it surfaced as a `loess` NA/Inf crash and was fixed in the run's own Rmd.**

`aw-eda-pmx` §3.0 assigns on log time with no rule for TIME = 0 observations. The first knit died in `simpleLoess` on `log(0)`. The fix used here was to floor at 0.01 h for assignment and drop TIME ≤ 0 from the log-time detectors.

**Suggested change:** state that floor (or an explicit exclusion) in §3.0/§3.3a.

## C — Scoring and contract

### C1. `absorption` vocabulary has no value for "first-order with lag", so lag vs transit is a pass/fail cliff
**Severity: medium — a contract-level design question.**

A lag-time model is declared `first_order` (with `n_transit: 0`). A 10-stage Erlang chain is declared `transit`. Kinetically the two converge as n grows. On this run the near-lag transit model scored a structural FAIL and also lost Ka/ALAG1 parameter mapping entirely. The contract has no `tlag` field, so the structure file cannot say "delay present, mechanism uncertain".

**Question for contract-level decision:** add a `tlag: bool` structural field, or treat `transit` with large n as equivalent to `first_order` + lag for scoring? Either would make this axis measure mechanism recognition rather than a vocabulary boundary.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Panel §6 | high | Re-run the ±1-cmt bracket after the absorption/error axis changes |
| A2 | Panel §4 / autonomy §2 | high | One perturbed retry for an exit-4 decisive comparator, and a confidence cap if it stays unusable |
| B1 | RsNLME transit fits | high | Profile ODE/optimizer options; require ≥2 perturbed starts for transit |
| A3 | Confidence rule | medium | `high` requires the rejected alternative to carry comparable IIV |
| B2 | RsNLME SEs | medium | Test a Hessian/Fisher SE fallback for OMEGA blocks on ODE models |
| C1 | Contract §3.1 | medium | Decide how lag vs transit is represented and scored |
| B3 | rsnlme_to_outputs.R | low | Copy the `.pml`/spec/diagnostic CSVs into `output/control/` |
| B4 | aw-vpc / QPC | low | Document the replicate-count dependence of QPC |
| B5 | aw-eda-pmx §3.0 | low | Specify TIME = 0 handling for log-time assignment and detectors |
