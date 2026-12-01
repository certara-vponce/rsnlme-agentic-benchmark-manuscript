# Run findings: single-react / dataset4-r10

Recorded, not applied: this session has seen the rung's score. Cross-reference: `self-assessment.md` covers the
scored misses (absorption, n_cmt, residual).

## A — Architecture

### A1. The SE-only "unusable" verdict kills a candidate permanently, but only for some candidate families
**Severity: high — it decided the scored absorption axis.**

`1cmt-oral-prop-tlag` (fit 3) returned RetCode 1 with finite, plausible estimates (tlag 0.214 h, Ka 4.8,
−2LL −520.3, 27 points better than first-order on 1 df). Its sandwich SE step failed, so the plausibility gate set
`usable: no`. The candidate-panel §4 rule ("if a candidate fails, do not retry in this stage") then left it dead.
Later in the build/fit loop, the DVERK transit fits failed in exactly the same way (Hessian Cholesky
failure, `nlme7engine.log`: "Hessian based standard error computation failed in Cholesky factorization step"). They
got a solver-switch retry (`-me`) because the failure looked technical. Nothing in the skills distinguishes "the
structure is over-parameterised" from "the numerical Hessian failed at a good optimum". The run spent 12 fits
profiling n_transit and none on the lag model's SE failure.

**Suggested change:** in aw-structural-candidate-panel §4 and aw-rsnlme-execution §4b, separate a gate failure that
is *only* `no standard errors` (estimates finite, in-range, RetCode 1–3) from the other quality flags. Owe it one
technical retry (perturbed start, or an alternative SE route), counted against the budget. That retry should rank
above a new candidate when the failed fit is the best OFV in its structural class.

### A2. Single-react has no forcing step that re-tests earlier axes after a later axis changes
**Severity: medium — compartment count and residual error were only ever compared on the absorption model current at the time.**

The 1-vs-2-cmt and prop-vs-combined comparisons were made on first-order absorption (fits 1–4), and later on
transit absorption (fits 7, 16, 24, 26, 28, 29). They were never made on the lag model, the absorption family
abandoned in A1. The continuous context makes it easy to treat "2-cmt beat 1-cmt" as settled once and carry it
forward. Diagnostics hinted otherwise: peripheral IIV collapsed to 0, V2/Cl2 drifted with n_transit, and
CWRES-vs-PRED bowed at the peak.

**Suggested change:** in the single-react orchestrator step 4/6, before finalising, require that the
compartment-count and residual comparisons be repeated on the best model of each absorption family that reached a
finite OFV.

### A3. n_transit profiling consumed 40% of the fit budget, and the result is still not located
**Severity: medium — budget displacement.**

12 of 30 fits went to n ∈ {1..10, 12, 15}, plus retries. The profile was non-monotone on single starts: default
starts at n ≥ 10 landed 20–62 points above perturbed starts (transit10 −609.5 vs −631.4; transit15 −575.7 vs
−637.6). The profile was therefore only interpretable on perturbed starts. Nothing in aw-structural-candidate-panel
bounds how much budget a stage-count profile may take.

**Suggested change:** cap a transit stage-count profile at about 3 values (e.g. 2, 5, 10) with a perturbed start
each, and state that `n_transit` is a nuisance choice unless it is the axis being scored.

## B — Tooling

### B1. DVERK is a silent default trap for linear transit models
**Severity: medium — every DVERK transit fit at n ≥ 2 lost its SEs.**

The spec template in aw-rsnlme-execution §2 shows `ode: MatrixExponent` "ignored when closed_form: true; DVERK for
stiff nonlinear". I wrote `ode: DVERK` for transit because the skill says transit "forces the ODE solver". On a
linear transit chain the numerical Hessian then failed (fits 6, 8, 9, 11), while MatrixExponent fits at n = 4–15
mostly returned SEs. `fit_candidate.R` already defaults to MatrixExponent for linear elimination when `ode` is
unset, so the failure only appears when the author sets `ode` explicitly.

**Suggested change:** in aw-rsnlme-execution §2's transit notes, say that transit with linear elimination should
leave `ode` unset (MatrixExponent). Consider having `fit_candidate.R` warn when DVERK is requested on a linear system.

### B2. The plausibility gate does not distinguish SE failure from implausible estimates
**Severity: medium — feeds A1.**

`quality_flags` carries one string for both cases. `usable: no` is the only machine-readable field, and
`rsnlme_to_outputs.R` and the panel rules key off it. The engine log has a score-based SE that *did* compute ("Score
based std error successful", e.g. Cl2 RSE 55% for transit3). It is discarded.

**Suggested change:** add `se_status: {sandwich | score_only | none}` to `fit_summary.yaml`, and record the
score-based SEs when the sandwich fails, so the panel can treat a fit with valid estimates and only score-based
SEs as usable-with-caveat.

### B3. EDA knit prints a spurious "Unknown command TMPDIR=..." error yet succeeds
**Severity: low — confusing; the HTML was written.**

`rmarkdown::render` via Rscript printed `ERROR: Unknown command "TMPDIR=...". Did you mean command "serve"?`. That
is the Positron-bundled quarto picked up as pandoc tooling. The report and PNGs were produced. Running under
`cmd /c ... > nul 2>&1` avoided the noise. aw-submission-output §4's RSTUDIO_PANDOC snippet assumes RStudio is
installed, but this machine has Positron.

**Suggested change:** in aw-eda-pmx §6 / aw-submission-output §4, note the Positron pandoc path and that the
quarto message is benign.

### B4. PowerShell case-insensitive variables wrote nothing silently in one batch
**Severity: low — one wasted turn, no fit consumed.**

`$A` (spec text) overwrote `$a` (directory) in a spec-generation snippet. A note in aw-rsnlme-execution's examples
to avoid single-letter variable names differing only in case would prevent it.

## C — Scoring and contract

### C1. §2.6's defect exclusion can remove the record that identifies the residual-error class
**Severity: medium — contract-level question.**

The only record that is non-zero at an oral dose time (ID 33, TIME 0) was excluded as a localised defect, per
aw-autonomous-execution §2.6. That record is precisely what an additive error component explains, and the rung's
residual class was scored as a miss. §2.6 was written for timestamp defects in multiple-dose fixtures. It does not
say whether a pre-absorption non-zero observation is a defect or a legitimate additive-error/assay signal.

**Suggested change:** decide at contract level whether §2.6 applies to non-zero dose-time observations on oral
single-dose data, or whether those should instead trigger a combined-error candidate on the full record set.

### C2. The §2.6 sensitivity fit and the 30-fit cap can collide
**Severity: low — happened here.**

The full-data sensitivity fit was not run because the budget was exhausted. §2.6 calls it mandatory, while §3
exempts only MAXEVAL=0 checks from the cap. RsNLME has no MAXEVAL=0 equivalent wired into the launcher.

**Suggested change:** reserve one budget slot for the §2.6 sensitivity fit once a defect is localised, or exempt it
from the cap explicitly.

## Triage
| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Panel / RsNLME gate | high | Owe one technical retry to an SE-only-unusable fit that is best in its class |
| A2 | Single-react orchestrator | medium | Re-test n_cmt and residual on each absorption family's best model before finalising |
| A3 | Candidate panel | medium | Cap the transit stage-count profile at about 3 values with perturbed starts |
| B1 | aw-rsnlme-execution §2 | medium | Tell authors to leave `ode` unset on linear transit; warn on DVERK for linear systems |
| B2 | fit_candidate.R | medium | Record `se_status` and score-based SEs when the sandwich fails |
| B3 | EDA / report render | low | Document the Positron pandoc path; the quarto message is benign |
| B4 | Skill examples | low | Warn about case-insensitive PowerShell variables |
| C1 | Contract §2.6 | medium | Decide whether dose-time non-zero obs are a defect or an additive-error signal |
| C2 | Contract §2.6 / §3 | low | Reserve or exempt a slot for the mandatory sensitivity fit |
