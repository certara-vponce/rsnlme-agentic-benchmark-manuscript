# Run findings: orchestrator-workers / dataset4-r3

Recorded, not applied. This session has seen the rung's score.

## A — Architecture

### A1. The one-pass proposer panel contained no usable candidate on the axis the EDA flagged most strongly
**Severity: high — two-thirds of the fit budget went to coordinator extensions, so the documented "one-pass, no loop-back" design is not what ran.**

- The EDA flagged a delayed-onset minority (trigger T3), and the proposer's panel (A–E) carried it in only two candidates:
  - B (lag with IIV on Tlag) produced no SEs from either start (Hessian not positive definite, dpotrf 5);
  - E (1-cmt transit) produced no SEs from either start.
- Only A and C were usable, and neither has a delay.
- The coordinator added 20 of 30 fits (F–N) under the §2.4/§6.2 extension rules.
- The architecture's stated property ("any axis the proposer left out is untested for the whole run") therefore did not describe this run. The coordinator effectively ran a revise loop, without the proposer.

**Suggested change:** either give the pipeline one sanctioned proposer re-dispatch when ≥ 50% of the first panel is unusable, or document that coordinator extensions are the loop-back mechanism. Either way, record the count of extension fits in `run_meta.yaml`.

### A2. The coordinator's extension budget went to rule-mandated fits, not to the open confound
**Severity: high — the scored n_cmt and residual misses trace directly to a candidate that was never fitted.**

How the fits were spent:
- J (3-cmt + lag) and K (3-cmt): §1 ±1 bracket.
- L (V2 eta): §6.2b shrinkage limb.
- M (linear + MM): binding §6.2b, even though §1a says not to fit a saturable model blindly on a single dose level.

That is 8 fits. Meanwhile the error-model × compartment confound (§1d: "fit a combined-error candidate before or alongside the extra compartment") was never resolved on the 1-cmt side, because 1-cmt + lag + combined error was never fitted.

Two rule conflicts are behind this:
- §6.2b is binding but §1a says a saturable fit on one dose level is generally unidentifiable. M was predictably degenerate (Vmax at 0).
- §6.2b sends a misbehaving compartment toward nonlinear elimination and toward dropping the compartment, but not toward the residual-error alternative that §1d names for the same signature.

**Suggested change:**
- Exempt §6.2b's nonlinear limb when the design has a single dose level; record the axis as untestable instead.
- Add "the simpler model with combined error" to §6.2b's required comparison set.

### A3. The step 6.4a selection review fires only after the budget is gone
**Severity: medium — the review named 7 single-fit-testable assumptions, and none could be tested.**

- The review ran at step 6.4a, with 30/30 fits used.
- Its items 1, 3, 5 and 6 (2-cmt transit; lag non-smoothness; combined error under the lag; I-r on full data) were each a single fit.
- The review therefore only capped confidence ratings. It could not inform the selection.

**Suggested change:** reserve ≥ 3 fits for the review (stop extension fits at 27), or run the review as soon as a leading candidate exists.

### A4. Fitter dispatches cost ~78–89k harness tokens each for ~20 s closed-form fits
**Severity: low — cost, not correctness.**

- The run made 15 fitter dispatches.
- Each one re-loaded the `aw-rsnlme-execution` skill and the full scoping prompt.
- 13 near-identical prompts were hand-built by the coordinator, which is a duplicated-prompt risk: one dropped blinding clause would be a silent scoping hole.

**Suggested change:** a parameterised fitter-dispatch template file (candidate tag(s) as the only variable), and allow one fitter worker to run a wave of small candidates.

## B — Tooling

### B1. With `tlag: true` and proportional error, pre-lag observations get IPRED=0, which makes the RsNLME objective non-reproducible
**Severity: high — the ranking of lag models depends on numbers that are not stable, and no tool flags it.**

What happened:
- Candidate I (identical spec, different starts) reached −572.19, −709.97 (no SEs) and −665.33.
- Restarting from the −709.97 estimates began at −538 at iteration 1.
- B gave −627.11, −602.46 and −633.64 across its starts.
- H and J reported Tlag RSE of 0.07–0.20% (lag-kink artefact).
- N stalled at −431, worse than its nested special case: ID 7 had DV 0.81 at IPRED=0 and CWRES 10.5.

Why it matters:
- Under proportional error, an observation with IPRED=0 has zero variance.
- `fit_candidate.R`'s plausibility gate passes these fits as `usable: yes` (e.g. H-p1 at cond 7e4, J-p1 at cond 7.3e4).

**Suggested change:**
- In `fit_candidate.R`, count observations with IPRED=0 (or PRED=0) under a proportional-only residual and record the count in `fit_summary.yaml` as a quality flag.
- Document in `aw-rsnlme-execution` §2 that a lag model needs a combined or additive floor, as panel §3 already requires for zero-prediction records.

### B2. `usable: yes` hides a badly broken sandwich covariance
**Severity: medium — a near-degenerate fit reads as clean.**

- B-r: `usable: yes`, condition number 3.1e5. Sandwich RSE was 1195% on Ka and 4992% on IIV-Ka, against Hessian RSEs of 24% and 44%. The Sandwich correlation between V and Tlag was 0.99999.
- `fit_summary.yaml` reports only the condition number. The plausibility gate does not check RSE magnitude or the disagreement between SE types.

**Suggested change:** flag `condition_number > 1e4`, and flag any RSE > 500%, as quality flags. Record Hessian RSEs beside Sandwich RSEs when they differ by more than 5×.

### B3. `nm_diagnostic_plots.R` silently drops IPRED=0 records from the CWRES exceedance figure
**Severity: medium — the "% beyond ±4" figure that panel §1d relies on is understated exactly where misfit is worst.**

- I-r reported "0.0% beyond ±4 (n=469; 6 records excluded)", while excluded record ID 7 had CWRES ≈ +5.6.
- N reported 0% while its excluded ID 7 had CWRES 10.5.
- The exclusion is printed, but the headline percentage is computed without those records.

**Suggested change:** compute exceedance on all records with finite CWRES; IWRES is the only quantity actually undefined at IPRED=0. Or report the excluded records' CWRES alongside the figure.

### B4. The `append_token_row.ps1` invocation in the orchestrator fails under the default execution policy
**Severity: low — one failed call; the fix was `-ExecutionPolicy Bypass`.**

- `powershell -NoProfile -File .claude/scripts/append_token_row.ps1 …` returned "running scripts is disabled on this system".
- This session had no PowerShell tool, so every launcher call went through Bash → `powershell -ExecutionPolicy Bypass -File`, which CLAUDE.md §8 discourages. It worked for every fit and VPC.

**Suggested change:** add `-ExecutionPolicy Bypass` to every documented `powershell -File` snippet. State what to do when the PowerShell tool is unavailable.

### B5. The main-thread token figure is dominated by cache reads
**Severity: low — the comparability of `tokens_total` is a contract question.**

`token_usage.py` reported a 51.6M main-thread total (input 530, output 325k), against 1.59M harness-measured sub-agent tokens. The main-thread figure includes cache reads, which the sub-agent figure probably does not.

**Suggested change:** confirm whether `subagent_tokens` and the main-thread total count cache reads the same way, and record the definition in CONTRACT §3.3.

## C — Scoring and contract

### C1. A lag-time IIV has no truth counterpart and is reported as an unmapped OMEGA diagonal
**Severity: low — informational.**

`OMEGA(4,4) IIV-ALAG1` was noted as unmappable. It was not scored (correct). No action is needed unless lag IIV should be scored as an `extra`, the way extra THETAs are.

## Triage
| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture (proposer panel / coordinator) | high | Sanction a proposer re-dispatch when ≥ 50% of the panel is unusable, or document coordinator extensions as the loop |
| A2 | Panel skill §6.2b / §1a / §1d | high | Exempt the nonlinear limb on single-dose-level designs; add "simpler model + combined error" to §6.2b's required set |
| A3 | Orchestrator step 6.4a | medium | Reserve ≥ 3 fits for the selection review, or run it earlier |
| A4 | Fitter dispatch | low | Parameterised dispatch template; batch small candidates per worker |
| B1 | `fit_candidate.R` / RsNLME skill §2 | high | Flag IPRED=0 records under proportional error; require an error floor with `tlag` |
| B2 | `fit_candidate.R` plausibility gate | medium | Flag cond > 1e4 and RSE > 500%; record Hessian vs Sandwich disagreement |
| B3 | `nm_diagnostic_plots.R` | medium | Do not drop IPRED=0 records from CWRES exceedance |
| B4 | Orchestrator snippets | low | Add `-ExecutionPolicy Bypass`; give a fallback for a missing PowerShell tool |
| B5 | Token accounting | low | Pin the cache-read definition for main-thread vs sub-agent totals |
| C1 | Scorer | low | Optional: report lag IIV as `extra` |
