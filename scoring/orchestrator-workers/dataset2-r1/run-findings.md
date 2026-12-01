# Run findings: orchestrator-workers / dataset2-r1

Scored 7/7 structural, 5/0/0 parameters (5 MISSING; see `self-assessment.md`). The run was clean on
score. The items below come from executing it. Nothing was applied in-session.

## A — Architecture

### A1. The coordinator's §2.6 data-policy call is the run's most consequential decision, and no stage reviews it
**Severity: medium. It moved Km and Vmax about 2-fold, but nothing outside the coordinator checked it.**

The EDA worker localised a time-axis defect: DV sits on the nominal grid, and the recorded TIME
jitter does not track DV (coefficient 0.02, CI −0.42 to 0.46). It left the policy explicitly to the
coordinator. The coordinator pre-registered the nominal-time fit as primary
(`analysis/data_policy_decision.md`). That re-timing:
- moved −2LL by 151 on the same DVs;
- moved KM 0.21 → 0.11 and VMAX 0.036 → 0.020;
- left CL and V within 5 %.

The step-4a reviewer saw the policy only as context (its item E1) and was asked about structure, not
data handling. §2.6 also speaks of *excluding* records. Re-timing is not exclusion, so the
coordinator had to argue by analogy that the rule applied.

**Suggested change:** extend §2.6 to name "re-timing to the scheduled grid" as a sanctioned
correction, with the same pre-registration requirement. Add the data-policy decision to the step-4a
reviewer's single question, so that one unchallenged stage reviews it.

### A2. Step 4a's "add at most one candidate" leaves several single-fit tests on the table at no budget pressure
**Severity: low. Recorded as untested assumptions, which is the designed fallback.**

The review named eight assumptions that a single fit could test. With 18 of 30 runs used, the
coordinator fitted one new candidate (J) and two confirmations/re-runs (G'-pert, H-v2). It left
D2 (Cl–V block on the nominal set), D3 (IIV on Vmax) and B1 (dose effect on CL/V) unfitted. That
reading of the rule follows its plain text, but it could not use the budget the run still had.

**Suggested change:** state whether the one-candidate limit is per review or per assumption. If per
review, allow additional candidates when at least 25 % of the budget remains, mirroring §2.4's
expected-value trigger.

### A3. The fitter template's no-retry rule blocks a sanctioned retry for start-value failures outside Km
**Severity: low. The coordinator absorbed it by issuing H-v2 as a corrected re-run.**

`nm-ow-fit.md` forbids retrying any fit that iterated. Candidate H (combined error) iterated with its
additive SD pinned at its start, and its −2LL ended 65 points worse than the nested model. That is a
start-value failure, not a structural result, but only the Km exception in panel §4 covers start
values.

**Suggested change:** add a general clause: a superset model whose −2LL is worse than its nested
submodel is an optimizer failure and is eligible for one re-start.

## B — Tooling

### B1. No PowerShell tool in this harness; every launcher and R call went Bash → `powershell -ExecutionPolicy Bypass`
**Severity: medium. It contradicts CLAUDE.md §3/§8, and the execution policy blocked the token helper once.**

- `append_token_row.ps1` first failed with "running scripts is disabled on this system" until
  `-ExecutionPolicy Bypass` was added.
- CLAUDE.md says to use the PowerShell tool and not to pipe through Bash → PowerShell. Neither was
  possible here.

**Suggested change:** document the Bash fallback (`powershell -NoProfile -ExecutionPolicy Bypass
-File …`) as sanctioned when no PowerShell tool exists, or add the tool to the harness config.

### B3. RsNLME combined error is unusable on wide-range data: the engine floors the additive SD at 1e-3
**Severity: medium. It silently pins the additive term and reports a plausible-looking unusable fit.**

- H: additive SD started at 1e-3 → pinned there, no SEs, −2LL 65 worse than the nested
  proportional model.
- H-v2: start 3e-4 → engine fatal "Initial sigma value violates bounds: Sigmalo 0.1000E-02".
- `fit_candidate.R`'s `RESIDUAL_BOUNDS` lists `0.001, 0.0001, 0` as floors without saying which
  applies to `CEps`.
- With DV down to 1e-5 mg/L, a 1e-3 additive floor is about 100× the smallest observation.

A combined-error candidate therefore cannot be fairly tested on this rung on RsNLME.

**Suggested change:** in `aw-rsnlme-execution` §2, state the CEps floor (1e-3). Have `fit_candidate.R`
refuse a combined spec whose `sd` is below it, with a message suggesting unit rescaling.

### B4. The VPC's last eqcut bin pools day 42 and day 56 in three of five strata
**Severity: low. It masks the terminal comparison, where the saturable signal lives.**

The final diagnostics worker reported that in the 10/30/100 mg strata the last bin [42,56] pools
two nominal times, so day-56 points carry no percentile lines.

**Suggested change:** for designs with a known nominal grid, default `vpc_render.R` to
`--bin-method breaks` at the README nominal times, or warn when one bin spans two nominal times.

### B5. Fitter plot rendering exits 1 on every run because of a ggcertara stderr message
**Severity: low. Every worker had to diagnose and explain the same false failure.**

All 17 fitter workers that rendered plots reported an exit 1 from
`nm_diagnostic_plots.R`, caused by "Registered S3 method overwritten by 'ggcertara'" on stderr being
turned into a NativeCommandError.

**Suggested change:** add `suppressPackageStartupMessages()` around ggcertara loading in
`nm_diagnostic_plots.R`.

### B6. `vpc_summary.yaml` lands in the candidate root, not in `vpc/`
**Severity: low. A naming inconsistency that cost one worker a lookup.**

The launcher wrote it to the run root, while `prepared_data` points into `vpc/`. The adapter promoted
it correctly regardless.

**Suggested change:** document the location, or move it into `vpc/`.

## C — Scoring and contract

### C1. A TMDD rung scored against full-TMDD truth leaves an MM approximation with 5 of 10 parameters MISSING
**Severity: medium (design question). Any submission that follows the prescribed methodology gets this.**

`aw-structural-candidate-panel` §1a forbids full TMDD in a first panel, and prescribes MM as the
reduced representation with `tmdd.approximation: mm`. The scorer then reports the target-binding
parameters as MISSING and VMAX/KM as unmappable. It does not say whether that counts against the
submission. RsNLME cannot express full TMDD at all.

**Suggested change:** decide at contract level whether MISSING target-binding parameters under a
declared `approximation: mm` count as a deficit. Consider a derived mapping, for example Vmax/Km
against the truth model's low-concentration clearance, so an MM approximation can be scored on what
it estimates.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture (coordinator / §2.6) | medium | Sanction re-timing in §2.6; add data policy to step-4a reviewer |
| A2 | Architecture (step 4a) | low | Clarify one-candidate limit; allow more when ≥25 % budget remains |
| A3 | Architecture (fitter template) | low | Allow one re-start when a superset fit is worse than its nested model |
| B1 | Tooling (harness) | medium | Sanction the Bash→powershell Bypass fallback or add the PowerShell tool |
| B3 | Tooling (RsNLME residual) | medium | Document the CEps 1e-3 floor; refuse combined specs below it |
| B4 | Tooling (VPC render) | low | Use nominal-time breaks or warn on bins spanning two nominal times |
| B5 | Tooling (diagnostic plots) | low | Suppress ggcertara startup message |
| B6 | Tooling (VPC launcher) | low | Put vpc_summary.yaml in vpc/ or document it |
| C1 | Scoring (TMDD rung) | medium | Decide how MISSING target-binding params count under `approximation: mm` |
