# Run findings: single-react / dataset4-r2

Recorded, not applied (fitting session; this rung's score has been seen). Cross-reference:
`self-assessment.md` covers the scored misses; items below are the architecture/tooling lessons.

## A — Architecture

### A1. Candidates failing only the SE step are rescued or abandoned inconsistently
**Severity: high — decided the absorption axis on this run.**
Panel stage (build/fit loop). B (1-cmt + tlag) and D (1-cmt transit, DVERK) both converged and both
failed only the Hessian (no SEs; gate `usable: no`). D got a solver-switch retry (MatrixExponent) that
produced SEs; B got nothing and dropped out of contention. Nothing in `aw-structural-candidate-panel`
§4 or `aw-rsnlme-execution` §4 says what a single-context run does with an "estimates fine, SE step
failed" candidate, so the treatment was ad hoc. A single continuous context has no inter-agent
handoff to blame, which suggests this gap is shared methodology, not architecture-specific.
**Suggested change:** a rule in panel §4: a converged fit whose only gate flag is "no standard errors"
gets one rescue attempt (solver switch where applicable, else a perturbed restart). It is then ranked
on -2LL as "precision unassessable", applied equally to every axis.

### A2. The confidence step did not surface the degenerate-competitor rule
**Severity: medium — produced the run's one confident miss.**
Final-selection stage. `aw-submission-output` §2 forbids `high` when the losing alternative was
degenerate; the rating was justified against the clean comparator (first-order) while the decisive
competitor (tlag, degenerate) went uncounted.
**Suggested change:** require `confidence.basis` to name, per axis, the strongest alternative fitted
and its fit status (usable / no SEs / boundary).

### A3. §6.2b's converse comparator is fitted only on the leader's neighbouring axes
**Severity: medium — the compartment-dropped model was tested only in the transit absorption family.**
The binding coverage rule was satisfied to the letter (J, D-me, R fitted), but all on transit
absorption. When an adjacent axis (absorption here) is still contested, the compartment that absorbs
curvature may be compensating for that axis instead.
**Suggested change:** panel §6.2b — fit the compartment-dropped model also on the runner-up of any
unsettled axis.

## B — Tooling

### B1. RsNLME Hessian failures are pervasive and gated as "unusable"
**Severity: high — 12 of 26 fits had no SEs, including perturbed re-fits landing on the same optimum.**
`fit_candidate.R`'s gate turns an all-blank Stderr into `usable: no`, the same verdict as a negative
Km. Engine log: "Score based std error successful … non.pos. def. numerical Hessian … Sandwich std
error computation thus also fails" (`D-1cmt-transit3-prop/nlme7engine.log`). A fit with good estimates
and a Hessian problem is not the same thing as a fit with nonsense estimates. The current flag pushes
workflows to discard structurally correct candidates (A1).
**Suggested change:** split the flag. `estimates_unusable` blocks the fit. `precision_unassessable`
lets it rank, flagged. Also consider an automatic retry of the SE step with `stdErr = "Fisher-Score"`
or `"Hessian"` when Sandwich fails.

### B2. Transit-chain -2LL is unstable at n >= 8 on MatrixExponent
**Severity: high — reproducible values that cannot both be optima.**
On the 2-cmt diagonal model, the stage profile is non-monotone (n=6 -608.5, n=8 -578.9, n=10 -611.8,
n=14 -574.7, n=20 -579.9). The n=10 Cl–V block model converged twice, from different starts, to
-584.63, which is **27 units worse than its own nested diagonal fit** (N, -611.76). Either the
matrix-exponential evaluation degrades with 9–23 states, or the surfaces are multimodal in a way the
optimizer cannot escape.
**Suggested change:** a maintainer check at fixed parameters. Evaluate N's estimates under DVERK and
MatrixExponent (one evaluation, no estimation) and compare -2LL. Also add a note to
`aw-rsnlme-execution` §2 on stage-count limits.

### B3. Linear transit chains default to DVERK; MatrixExponent is what produced SEs
**Severity: medium — one wasted fit and a near-discarded candidate.**
The skill names DVERK for "stiff nonlinear" ODEs. A transit chain with linear elimination is a linear
system, and `ode: MatrixExponent` fitted the same optimum (-558.29) with a positive-definite Hessian.
**Suggested change:** `aw-rsnlme-execution` §2 — recommend MatrixExponent for transit/zero-order routes
with linear elimination. Or have the driver choose it automatically when `elimination: linear`.

### B4. `append_token_row.ps1` fails under the documented invocation
**Severity: low — one failed call per run.**
`powershell -NoProfile -File .claude/scripts/append_token_row.ps1 …` fails with "running scripts is
disabled on this system". It needs `-ExecutionPolicy Bypass`, which the orchestrator snippet omits.
**Suggested change:** add `-ExecutionPolicy Bypass` to the snippet in every orchestrator.

### B5. EDA §3.3a's within-subject loess detector is uninformative at 6–8 points per subject
**Severity: low — the detector reported 0 flags at residual SD 1e-16, i.e. it interpolates.**
With 6–8 points per subject, a degree-2 loess at span 0.5 has nothing to smooth. The skill's
"retune until ≤3%" gate cannot fire in the right direction, because the rate is 0, not high.
**Suggested change:** in `aw-eda-pmx` §3.3a, require ≥ ~10 points per subject for the within-subject
fit, and otherwise fall back to a per-subject post-tmax log-linear residual (what this run used).

### B6. A zero-prediction record under proportional error does not fail the RsNLME fit
**Severity: medium — silently degrades precision instead of erroring.**
Full-data sensitivity fit U (ID 33, TIME 0, DV 0.032, prediction 0): the fit converged and passed the
gate with point estimates within 5.3%, but the sandwich RSEs inflated (Q 116%, condition number 2825
vs 278). RsNLME passes it through, and a run that did not exclude the
record would submit inflated SEs with no warning.
**Suggested change:** have `nm_to_nlme_data.R` or `fit_candidate.R` warn on observation rows at or
before the first dose when the residual model is proportional.

### B7. Fit-report template has a "Convergence notes" placeholder the skill does not mention
**Severity: low.** `aw-submission-output` §4 mentions only the provenance header. A second `FILL IN`
(line ~405, Convergence notes) survives into the render unless found by grep.
**Suggested change:** list both placeholders in §4, or add a render-time check for "FILL IN".

## C — Scoring and contract

### C1. A lag time has no structural field, so a delay mechanism is scored only via `absorption`
**Severity: low — a contract question, not a defect.**
The truth's lag parameter appears only as a MISSING parameter. `structure.yaml` has no `tlag` field, so
"first-order + lag" and "first-order" are the same structural answer. A transit chain, the other way
to encode a delay, is a structural miss. Whether lag presence should be a scored or declared field is
for a contract decision.

## Triage
| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Panel / build-fit loop | high | Equal rescue attempt for "only SEs failed" candidates; rank them as precision-unassessable |
| B1 | fit_candidate.R gate | high | Split `usable` into estimates-unusable vs precision-unassessable; retry SE method |
| B2 | RsNLME transit, n >= 8 | high | Fixed-parameter DVERK vs MatrixExponent check; document stage limits |
| A2 | Confidence step | medium | Require basis to name the strongest alternative + its fit status per axis |
| A3 | Panel §6.2b | medium | Fit the compartment-dropped comparator on the runner-up of unsettled axes too |
| B3 | aw-rsnlme-execution §2 | medium | MatrixExponent for linear transit chains |
| B6 | Data translation / driver | medium | Warn on obs at/before dose under proportional error |
| B4 | Orchestrator snippet | low | Add `-ExecutionPolicy Bypass` |
| B5 | aw-eda-pmx §3.3a | low | Minimum points for within-subject loess |
| B7 | Fit-report template | low | Document/check second FILL IN |
| C1 | Contract | low | Decide whether lag presence is a structural field |
