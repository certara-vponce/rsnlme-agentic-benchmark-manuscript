# Run findings: orchestrator-workers / dataset4-r5

Recorded, not applied: this session has seen the run's score, so it is no longer blind for this rung.
See self-assessment.md for the scored-axis attribution; the items below are the architecture,
tooling and contract observations.

## A — Architecture

### A1. The usability gate silently removed a candidate whose only defect was a failed sandwich SE step
**Severity: high — it decided the structural outcome of this run.**

- **What happened:** D-1cmt-oral-comb-tlag converged (RetCode 1) to finite, plausible estimates on
  two starts (−516.019 and −516.020).
- **Why it was unusable:** `fit_summary.yaml` marked it `usable: no` because the Stderr column was
  empty. `nlme7engine.log` shows "Score based std error successful", then "Hessian based standard
  error computation failed in Cholesky … infohess 9 … Sandwich std error computation thus also
  fails".
- **How the gate treats it:** the gate (`fit_candidate.R`) folds this into the same `usable: no` as
  a negative Km or a 1e59 sigma. `aw-structural-candidate-panel` §6.1 then filters it out
  ("not converged, or not usable"), and `rsnlme_to_outputs.R` refuses to write it.
- **Unacted recommendation:** the D diagnostics worker recommended a non-sandwich SE refit, but
  there is no sanctioned path for that in the spec (`std_err` is the only knob) or in the budget
  rules.

**Suggested change:**
- Split the gate's verdict into `degenerate` (non-finite, non-positive, or at a bound) and
  `se_failed` (estimates plausible, SE step failed).
- Let an `se_failed` fit be ranked on −2LL and AIC/BIC as a comparator.
- Add a non-estimating `-Mode stderr` (re-evaluate SEs at the fitted values with `std_err: Hessian`
  or `Fisher`) that does not count against the budget, like a VPC.

### A2. Cross-family −2LL gaps were taken at face value when one family carried ω² ≈ 2 on an absorption parameter
**Severity: medium — a plausible mechanism for a wrong ranking, unverified.**

- The first-order and Tlag fits carried ω²Ka of 1.0–2.2.
- The transit fits put the onset variability on MTT, with ω² around 0.47.
- The transit family won by 70–90 −2LL units.
- FOCE-ELS linearises around the EBEs. With a very wide eta on a parameter that controls onset, the
  quality of that approximation may differ systematically between the two families.

No rule asks for a likelihood-method check (Laplacian, or QRPEM importance sampling) before ranking
families whose ω² differ this much.

**Suggested change:**
- Add a question for maintainers in `aw-structural-candidate-panel` §5 (comparability): when the
  finalists' decisive families differ by more than about 50 units and one carries ω² > 1 on its
  distinguishing parameter, re-evaluate both at their optima under a second likelihood method before
  ranking.
- Validate the idea on a dev rung before adopting it.

### A3. Extension budget went to the −2LL gradient (stage-count profile), not to the diagnostics workers' named probes
**Severity: medium — 8 of 30 runs spent on n_transit, and 2 of the D worker's 3 probes never fitted.**

- **Never fitted:**
  - Tlag + IIV on Tlag. The D worker recommended it explicitly, and the EDA trigger T5 branch named
    it.
  - A non-sandwich SE run on D.
- **What the budget went to instead:**
  - The transit stage-count profile: n = 1, 3, 5, 6, 9, 12, 15, plus multi-starts.
  - 10 perturbed-start confirmations (B3).
- **Why it happened:** §2.4 of `aw-autonomous-execution` orders the extension triggers, but nothing
  stops a coordinator from following the steepest −2LL descent inside one family. That is how this
  run walked away from the lag family after one gated fit.

**Suggested change:** in `aw-autonomous-execution` §2.4, require that every probe named in a
diagnostics worker's `Recommendations:` line is fitted (or explicitly declined, with the reason)
before the coordinator runs more than two further candidates within a single parameter's profile.

### A4. The coordinator ran 15 of 30 fits itself rather than through fitter workers
**Severity: low — an architecture deviation, made for token cost, with no correctness effect.**

- **What the coordinator ran:**
  - All perturbed-start confirmations (10).
  - Five structural candidates: P, Q, R, S and T.
- **What this cost the record:** those fits have no per-candidate fitter report, and diagnostics
  were rendered for them in bulk.
- **Why it was done:** fitter dispatches cost about 75k harness tokens each.

**Suggested change:** state in the orchestrator whether confirmation re-fits belong to the fitter
worker or the coordinator. A shared "batch fitter" worker taking several specs per dispatch would
keep the decomposition without paying about 75k per fit.

### A5. The coordinator's confidence rating broke the "no high over a degenerate loser" rule
**Severity: medium — this produced the run's "confident miss" on absorption.**

- The step-4a reviewer listed D as degenerate.
- `aw-submission-output` §2 forbids `high` in that case.
- The coordinator still rated absorption `high`, citing S, the usable 2-cmt + Tlag fit, as the clean
  comparator.

**Suggested change:** have the orchestrator's step 4a output a machine-checkable list of degenerate
rejected alternatives per axis. Validation (step 9) should then fail if any of those axes is rated
`high`.

## B — Tooling

### B1. Most RsNLME ODE fits end on RetCode 3, so perturbed-start confirmation is a recurring budget tax, and there is no rule for when the confirmation lands lower
**Severity: medium — 10 of 30 runs; the regress was unresolved for P, F, K and M.**

- P converged at −606.88 (RetCode 2). Its perturbed start reached −613.80 (RetCode 3, condition
  25,270).
- M (n = 9) gave three optima from three starts: −579.84, −618.29 and −634.81.
- `aw-rsnlme-execution` §3 says "rank the candidate if that fit agrees", but is silent when the
  confirmation lands *lower* and is itself RetCode 3. That case needs a third start, and so on.

**Suggested change:** define a stopping rule. For example: rank on the best optimum among k ≤ 3
starts, report the spread, and treat a spread above a few units as the multimodality finding, not as
a reason for further starts.

### B2. Transit stage count is structural, so a stage-count profile costs one fit per n
**Severity: low — design limitation.**

- `estimate_n_transit: true` is refused on the generated-PML route.
- Tlag is refused on that route too, so transit + lag cannot be fitted at all.
- The step-4a reviewer noted the continuous-n (gamma) form was unavailable.

**Suggested change:** none needed for scoring. Note it in `aw-rsnlme-execution` §2 as a known budget
cost when the stage count is uncertain.

### B3. The main-thread component of tokens_total is dominated by cached-context re-reads
**Severity: low — contract-field interpretability.**

- `append_token_row.ps1` reported a main thread of 56.1M against 1.80M from sub-agents.
- The main-thread figure grows with every turn's re-read context, so a long orchestrated run's
  `tokens_total` is mostly cache.

**Suggested change:** record a cache-excluded main-thread figure alongside the total, or document in
CONTRACT §3.3 that the field includes cache reads.

### B4. A PowerShell read-and-rewrite of tokens_trail_note.md corrupted a UTF-8 character
**Severity: low — fixed in-session.**

- `Get-Content -Raw` (ANSI default on PowerShell 5.1) followed by `WriteAllText` turned an em-dash
  into mojibake.
- Fixed by Edit in this session; no other output file was affected (checked).

**Suggested change:** add the read side to the BOM guidance in `aw-submission-output` §4: read with
`-Encoding UTF8`.

## C — Scoring and contract

### C1. A rung whose true model sits at the edge of FOCE identifiability
**Severity: medium — a contract-level question, not a defect.**

- The score report quotes truth's etalka at 2.38: a log-normal Ka spread of about ±150 % SD.
- Fitted under FOCE-ELS, the true structure produced a singular Hessian in exactly that direction on
  two starts.
- Under the current gate, any architecture following prescribed methodology on RsNLME will see the
  true model come back unusable.

**Question for maintainers:** is this rung measuring structural recovery, or the engine's SE
robustness for extreme IIV?

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture / gate | high | Split `usable` into degenerate vs se_failed; add non-estimating SE re-computation; rank se_failed fits |
| A2 | Architecture / ranking | medium | Cross-family second-likelihood check when ω² > 1 on the distinguishing parameter (validate first) |
| A3 | Architecture / budget | medium | Require worker-named probes before deep single-parameter profiling |
| A4 | Architecture | low | Decide who runs confirmation fits; consider a batch-fitter worker |
| A5 | Architecture / confidence | medium | Mechanical cap: degenerate rejected alternative → axis ≤ medium |
| B1 | Tooling / RsNLME | medium | Stopping rule for perturbed-start confirmation regress |
| B2 | Tooling / RsNLME | low | Document per-n cost of transit stage-count profiles |
| B3 | Tooling / tokens | low | Separate cache reads from main-thread token figure |
| B4 | Tooling / encoding | low | Fixed in-session; extend encoding guidance to reads |
| C1 | Scoring / contract | medium | Decide whether an extreme-IIV rung is fair under FOCE + SE gate |
