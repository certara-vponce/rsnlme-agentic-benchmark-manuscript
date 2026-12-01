# Run findings: orchestrator-workers / dataset4-r8

Recorded, not applied. This session has seen the rung's score.

## A — Architecture

### A1. An unusable candidate is dropped for good on a single start, while survivors are ranked on the best of several
**Severity: high — the panel's only candidate with the scored structure was removed this way (see self-assessment, n_cmt).**

Candidate A (1-cmt, first-order absorption + lag, IIV on Cl/V/Ka) returned finite estimates (Ka 4.8, ω²Ka 2.16, nothing at a bound) but failed the SE step (non-positive-definite Hessian), so exit 4 / `usable: no`. Three rules then removed it permanently:
- `nm-ow-fit.md` gives exit 4 no retry;
- `aw-structural-candidate-panel` §4 gives failed candidates no retry;
- §5a confirmation re-fits are only for survivors.

On this rung the likelihood surface was multimodal. Structure F gave −674.1 / −680.4 / −614.6 from three starts. Structure K gave −664.2 / −679.6 / −664.2. H moved from −444.5 to −677.3 between starts. So a single start was not a fair test of A, and A's −2LL also served as T1's reference for C.

**Suggested change:** in §4 / §5a and `nm-ow-fit.md`, allow one perturbed-start re-fit for a candidate whose only gate failure is the SE/covariance step (finite estimates, no bound hit). Otherwise rank it on −2LL/AIC with the exclusion stated rather than removing it. Do the same once any candidate in the run has shown start-dependent optima.

### A2. Nested extensions that land worse than the model they contain are not caught by any stage
**Severity: medium — they consumed 6 fits and produced no information.**

H (F + IIV on VP) and I (F + CL–V block) are supersets of F, but their first starts ended 236 and 217 −2LL points worse than F. I then failed twice more, including one start placed exactly at F's optimum (−461.2, −463.4).
- The fitter and diagnostics workers judged each fit in isolation, so "usable: yes" went through with no remark.
- Only the coordinator, and the step-4a reviewer, noticed the nested inconsistency.

**Suggested change:** have the coordinator, or a shared helper, check every nested pair automatically: a superset whose −2LL is above its subset's by more than about 1 should be flagged as an optimisation failure, not ranked. State this rule in the panel skill §5.

### A3. Per-candidate fitter/diagnostics dispatch costs about 75k tokens even for a 25-second confirmation re-fit
**Severity: low — a cost already paid.**

Each single-candidate fitter dispatch measured 71–76k harness tokens, mostly the `aw-rsnlme-execution` skill load. This run therefore batched confirmation re-fits into three multi-run dispatches (B2–I2; I3/J/K; K2/K3), which deviates from "one fitter per candidate". The total for 23 dispatches was 1.85M sub-agent tokens.

**Suggested change:** sanction a "confirmation batch" fitter dispatch for §5a re-fits in `nm-ow-fit.md`, with each run directory still scoped explicitly. Alternatively, give fitters a slim RsNLME launcher brief instead of the full skill.

### A4. The step-4a review's "add at most one candidate" binds harder than the budget
**Severity: low — design question.**

The review named about four single-fit-testable assumptions: 2-cmt transit, IIV layout, residual model, and flexible-absorption 1-cmt. Only one could be fitted (L), with 6 fits of budget left.

**Suggested change:** consider allowing up to N review-triggered fits while ≥25% of the budget remains, matching `aw-autonomous-execution` §2.4's expected-value rule.

## B — Tooling

### B1. `rsnlme_to_outputs.R` / `fit_count.R` counts a retry kept in a subfolder under the subfolder's name
**Severity: low — the count was right, the label is not.**

J's first attempt was moved by the worker to `J-.../attempt1/`. `n_rsnlme_runs` = 24 correctly includes it, but the printed list names it `attempt1`.

**Suggested change:** print the path relative to `analysis/`.

### B2. The RsNLME VPC writes `vpc_summary.yaml` to the run root, not to `vpc/`
**Severity: low.**

The diagnostics worker noted it. The promotion step found it anyway, but `aw-rsnlme-execution` §7 implies `vpc/`.

**Suggested change:** align the doc with the code (or the reverse).

### B3. Reading the fit-report template with PowerShell 5.1 `Get-Content -Raw` (no `-Encoding`) garbles its UTF-8
**Severity: low — caught before render.**

The template contains UTF-8 punctuation (em dashes); a default-encoding read/replace/write produced `â€”`. It was fixed by re-copying with `[IO.File]::ReadAllText(..., UTF8)`.

**Suggested change:** in `aw-submission-output` §4, give a UTF-8-safe snippet for filling the `FILL IN` header fields, not just for the render helper.

### B4. Combined-error residual split is unstable across starts in lag + IIV models on RsNLME
**Severity: medium — it drives the multimodality behind A1/A2.**

Across starts of the same structure:
- the proportional SD ranged 0.06–0.25;
- the additive SD ranged 0.012–0.077;
- −2LL moved by up to 217 points.

The degenerate optima all sit at high additive / low proportional error.

**Suggested change:** consider seeding confirmation re-fits from the incumbent's residual estimates by default. Also document that lag + IIV(Tlag) models on sparse pre-Cmax data are prone to this.

## C — Scoring and contract

### C1. IIV on the lag time has no truth counterpart, so it lands as an unmapped OMEGA row
**Severity: low — correct behaviour, noted for calibration.**

OMEGA(4,4) `IIV-ALAG1` was reported unmapped (not scored), and VP/Q as EXTRA. No action needed. This only records that IIV-layout differences are invisible to the structural score: `iiv` is not a scored axis.

## Triage
| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture / panel skill §4–§5a, nm-ow-fit.md | high | One perturbed re-fit (or rank with stated exclusion) for SE-step-only failures |
| A2 | Architecture / panel skill §5 | medium | Auto-flag nested supersets that land above their subset's −2LL |
| A3 | Architecture / nm-ow-fit.md | low | Sanction batched confirmation re-fit dispatches; slimmer fitter brief |
| A4 | Architecture / step 4a | low | Allow more than one review-triggered fit while budget ≥25% |
| B1 | fit_count.R | low | Print analysis-relative paths in the fit list |
| B2 | rsnlme VPC docs | low | Align the vpc_summary.yaml location (doc vs code) |
| B3 | aw-submission-output §4 | low | UTF-8-safe snippet for template header filling |
| B4 | RsNLME / panel skill | medium | Seed re-fits from the incumbent's residual split; document the multimodality |
| C1 | Scoring | low | None. IIV-layout differences are unscored by design |
