# Run findings: single-react / dataset4-r4

Recorded, not applied. Scored misses are explained in `self-assessment.md`; items here cross-reference it
where a defect also caused a miss.

## A — Architecture / methodology

### A1. Lag-time candidates are compared under an error model that structurally penalises them
**Severity: high — it decided the absorption axis on this run (see self-assessment).**

Panel stage, build/fit loop.
- `aw-structural-candidate-panel` §1 ("Zero-prediction records") prescribes an additive floor only for TIME = 0 /
  dose-time records.
- A lag model predicts exactly 0 for every observation before tlag and ≈ 0 just after it. Under pure proportional
  error those records get zero or near-zero variance.
- Observed:
  - `1cmt-oral-tlag-prop` could not move off its initial values (tlag₀ = 0.25 h = earliest sample times; 7 records
    with IPRED = 0).
  - `1cmt-oral-tlag-prop-v2` converged but had a non-PD Hessian.
  - Both lag fits then lost to transit by ≈ 50 in −2LL.
- A transit chain is never exactly 0 after the dose, so it escapes the penalty. The −2LL comparison is therefore
  confounded by the error model.

**Suggested change:** in §1, extend the zero-prediction rule to any candidate with a lag (or any input that can
predict 0 inside the observation window). Require an identical additive floor or combined error on every
absorption candidate being compared.

### A2. §6.2b covers compartment ↔ elimination confusion but not compartment ↔ absorption
**Severity: medium — an added compartment won here by absorbing misfit leaking from the absorption model.**

Final-selection stage.
- §6.2b fired (ω²(V2) → 0, 99.7 % shrinkage). Its prescribed experiments — nonlinear elimination and the
  compartment-dropped model — were both run.
- Neither experiment varied absorption. Every 1-cmt vs 2-cmt test was run under a non-lag absorption model.

**Suggested change:** when the absorption axis is still contested, §6.2b (or §1) should require the ±1-cmt test
under each contested absorption model.

### A3. Residual error tested only on the base model and never re-tested on the final structure
**Severity: medium — `residual` missed (self-assessment).**

Build/fit loop.
- I ran `1cmt-oral-comb` on the first-order base. Its additive SD went to the bound, and I closed the axis there.
- The single-react workflow has no step that re-opens it once the structure has moved (here: absorption changed,
  and a compartment was added).

**Suggested change:** add a mandatory "combined-error re-fit on the final structure" step to step 6 of every
orchestrator (one fit).

### A4. Nothing enforces the "degenerate loser caps confidence at medium" rule
**Severity: medium — produced the one confident miss (`absorption: high`).**

`aw-submission-output` §2 says an axis may not be rated `high` when the losing alternative's fit was degenerate.
The lag fits were degenerate or unconfirmed, and I still wrote `high`. Nothing checked it before scoring.

**Suggested change:** add a step-8 validation line: for each axis rated `high`, cite the losing candidate's tag
and confirm it is `usable: yes` and confirmed. `EXPLORE.md` already has the columns needed.

### A5. The "no retry with different initials" rule does not separate a structural failure from a start-value collision
**Severity: low — cost one fit.**

- `aw-structural-candidate-panel` §4 allows a start-value retry only for ODE saturable candidates.
- The tlag start equal to the earliest sampling time is a start-value artefact of the same kind. I retried it as a
  technical retry, arguing outside the letter of the rule.

**Suggested change:** add "an initial estimate that coincides with a data boundary (tlag₀ ≥ earliest observation)"
to §4's allowed retries.

## B — Tooling

### B1. RsNLME `usable: no` discards valid score-based SEs when the Hessian is not PD
**Severity: high — 9 of 26 fits lost their SEs this way, which drove which candidates could be ranked or VPC'd.**

`scripts/rsnlme/fit_candidate.R`, plausibility gate.
- In `1cmt-transit3-prop/nlme7engine.log` the engine reports "Score based std error successful", with RSEs of
  2-28 %, followed by "Hessian based standard error computation failed in Cholesky … Sandwich std error
  computation thus also fails".
- `theta.csv`'s `Stderr` is then blank, the gate flags "no standard errors", and the fit becomes `usable: no`.
- The same happened on transit, tlag, transit-5, 1-cmt-block and full-data fits.
- Effect: the panel is biased toward structures whose numerical Hessian happens to factor. A lag model is
  non-smooth in tlag and is hit hardest.

**Suggested change:** have the gate read the score-based SEs from `nlme7engine.log` when Sandwich fails. Record
`std_err_source: score` and a distinct flag (`sandwich_failed`) rather than "no standard errors".

### B2. RsNLME −2LL is not reproducible across starts at identical THETAs, by 3-6 units
**Severity: high — the spread equals the decision margins it is used to resolve (transit n = 5 vs 6).**

| Candidate | −2LL from three starts | THETAs |
|---|---|---|
| `2cmt-transit5-prop` | −599.56, −605.11, −603.57 | match to ≤ 3 % |
| `2cmt-transit6-blockClV` | −630.47, −634.01, −636.29 | match to ≤ 2 % |

Only `2cmt-transit5-blockClV` reproduced exactly (−631.891 twice). The likely cause is the inner ETA optimisation
(`fast_optimization: InnerAD`) or the transit ODE path (MatrixExponent on a 6-stage chain). This was not
investigated in-session.

**Suggested change:** in a dev session, re-evaluate one fitted vector at fixed parameters with
`num_iterations: 0` across solver/inner-optimizer settings. Until it is resolved, the panel skill should treat
within-engine ΔOFV below ~6 on ODE transit models as unseparated.

### B3. The VPC driver refuses unusable fits, so §1c's "VPC each finalist" cannot run when a finalist is unusable
**Severity: low — correct behaviour, undocumented consequence.**

`run_rsnlme.ps1 -Mode vpc` on `2cmt-transit6-blockClV-pert` (RetCode 3, the only flag) exited 1 with "reports
usable: no". The QPC tie-break between n = 5 and n = 6 was therefore unavailable.

**Suggested change:** in `aw-vpc` / panel §1c, state that only usable finalists get a QPC; or allow
`--allow-unusable-fit` when the sole flag is RetCode 3.

### B4. `rmarkdown::render` prints a quarto "Unknown command TMPDIR=…" error even with `RSTUDIO_PANDOC` set to the directory holding `pandoc.exe`
**Severity: low — render succeeded; the message misleads.**

`RSTUDIO_PANDOC` was set to `C:\Program Files\RStudio\resources\app\bin\quarto\bin\tools` (where `pandoc.exe`
lives). The EDA knit still printed the error, while the HTML and every PNG were written. `aw-run-r-locally`
presents setting the variable as the fix.

**Suggested change:** note in `aw-run-r-locally` that the message can persist after the fix; verify by checking
the output file.

### B5. No contract field for the §2.6 record exclusion
**Severity: low — I added an ad hoc block.**

`aw-autonomous-execution` §2.6 requires `run_meta.yaml` to state the exclusion clause and observation count, but
`CONTRACT-v1.md` §3.3 has no field for it. I wrote a free-form `data_exclusion:` map, which the scorer ignores.

**Suggested change:** add an optional `data_exclusion:` schema to §3.3.

## C — Scoring / contract

### C1. `structure.yaml` cannot express a lag time, and truth's lag is scored only as a missing parameter
**Severity: medium — contract-design question.**

- `absorption` has no lag variant and the schema has no `tlag` flag.
- A submission that correctly fits first-order + lag scores the same structural PASS as one with no lag at all.
- A transit submission fails the axis while approximating the same delay (MTT 0.50 h here; the transit fit's
  "lag-like" onset).

**Question for a contract decision:** add `tlag: bool` to the structural schema, so lag recognition is scored
directly rather than only through `theta_alag1` MISSING.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Panel §1 | high | Require an additive floor or combined error on every lag/absorption candidate compared |
| A2 | Panel §6.2b | medium | Repeat the ±1-cmt test under each contested absorption model |
| A3 | Orchestrators step 6 | medium | Mandatory combined-error re-fit on the final structure |
| A4 | Submission-output §8 | medium | Validate `high` ratings against the losing candidate's usability |
| A5 | Panel §4 | low | Allow a retry when an initial value collides with a data boundary |
| B1 | `fit_candidate.R` gate | high | Use score-based SEs when Sandwich fails; distinct flag |
| B2 | RsNLME engine | high | Investigate −2LL non-reproducibility at fixed THETAs (InnerAD / ODE) |
| B3 | `aw-vpc` / panel §1c | low | Document or allow VPC on RetCode-3-only finalists |
| B4 | `aw-run-r-locally` | low | Note that the TMPDIR message can persist after the fix |
| B5 | CONTRACT §3.3 | low | Add an optional `data_exclusion:` schema |
| C1 | CONTRACT §3.1 | medium | Consider a `tlag` structural flag |
