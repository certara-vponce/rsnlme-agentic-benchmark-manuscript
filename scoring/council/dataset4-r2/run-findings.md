# Run findings: council / dataset4-r2

Recorded, not applied. See `self-assessment.md` for the scored-axis view: absorption FAIL (transit vs
first-order + lag) and n_cmt FAIL.

## A — Architecture

### A1. The stage-1 duplicate-collapse rule hides a non-scorable structural split (lag time)
**Severity: high — the hidden split was the true structure, and it never became a candidate of its own.**

Four advisors collapsed into candidate B on the scorable fields. Two of the four included an absorption
lag (ALAG1), one named it as the first escalation, and one argued against it. `tlag` is not a
`structure.yaml` field, so the collapse treated all four as one candidate and the lag never reached
stage-1 review as its own option. The risk-section promotion then picked transit, because all five
risk sections named "lag or transit" and the tie went to transit. In the end the lag was fitted only as
an orchestrator probe (one start, unusable).

**Suggested change (nm-council-advisors step 5):** collapse on the scorable fields **plus** absorption
modifiers (tlag, n_transit) and the residual class. Alternatively, treat a 2–2 split inside a collapsed
group as two candidates.

### A2. The risk-section promotion breaks ties by orchestrator judgement
**Severity: medium — a single unreviewed judgement chose the mechanism that won.**

Both "transit" and "2-cmt" were named by 5/5 risk sections, and "lag" was named alongside transit in
most of them. The rule allows one promotion. The orchestrator chose transit on its own reading of the
EDA (see `round1/collapse.md`). No reviewer saw lag as a separate option.

**Suggested change:** when the rule fires on a "lag or transit" phrase, promote the *closed-form* member
first (lag), or let stage-1 reviewers pick among the tied promotions.

### A3. Stage-2 refinements are orchestrator-driven and unreviewed until after they are fitted
**Severity: medium — the submitted structure (2-cmt n 15) differs on two axes from either fitted finalist as proposed.**

The council voted on "families", but the chain-length profile and the compartment bracket were chosen
and run by the orchestrator under the panel skill's extension rules. Voters and the Chairman endorsed
the refined variant after the fact (5/5). Nothing in the council design reviews the refinement path
itself. In particular, no one asked whether the compartment was compensating for the absorption form.

**Suggested change:** require the refined variant's dossier to list every axis changed since the
proposal. Require the Chairman to state, for each one, whether it was re-tested under the runner-up
form on the other axis.

### A4. Unanimous convergence across reviewers came from one dossier written by the orchestrator
**Severity: low — expected for the design, but worth noting for the groupthink metric.**

All five stage-2 voters and the Chairman independently recommended the same variant, with the same
caveats. All of them read one dossier. The naive fitter (the EDA-blind persona) also proposed 1-cmt
first-order at stage 1. Its plain-default structure was in fact closer to truth on n_cmt than the
council's final answer.

## B — Tooling

### B1. The RsNLME estimation surface was start-sensitive on this rung, and the panel rules assume it is not
**Severity: high — local optima moved the structural ranking.**

Same structure, different starts:
- 2-cmt n 15: −641.3, −625.5, −624.7, −571.7.
- 1-cmt n 20: −607.7 vs −552.3.
- 1-cmt n 25: −538.5 vs −384.6.
- 2-cmt + IIV on V2 (a model that nests the base) reached −573 / −569, **worse** than the base's −625.

Panel §5a asks for one perturbed re-fit, which is not enough on this surface. One unusable start (B +
Tlag, no SEs) was enough to drop the true structure.

**Suggested change:** in `aw-rsnlme-execution` §4 / panel §5a, require ≥ 2 extra starts on RsNLME for any
candidate whose result decides an axis. Also allow one re-start of an *unusable* fit whose point
estimates are plausible.

### B2. The usability gate treats "no standard errors" as a structural verdict
**Severity: medium — an unusable fit with plausible estimates was read as evidence against the structure.**

B + Tlag: RetCode 2, Tlag 0.21 h, Ka 4.7 /h, all estimates plausible, Stderr empty → `usable: no`. The
Chairman then wrote "Tlag is not a usable middle ground", which is a mechanism conclusion drawn from a
covariance-step failure.

**Suggested change:** have `fit_candidate.R` distinguish `usable: no (estimates implausible)` from
`usable: no (precision unassessable)`. The skill text should say that the second is a reason to re-start,
not to discard.

### B3. `estimate_n_transit` is refused, so the chain length is profiled by hand
**Severity: medium — 9 of 25 fits went on an integer profile that a continuous NTR would have done in one.**

The n = 1–25 profile was non-monotone, because of local optima (B1). A continuous NTR estimate is not
available on this route.

**Suggested change:** support an estimated NTR via the gamma/Erlang closed form, or document the profile
as the sanctioned method with a fixed n grid and ≥ 2 starts per point.

### B4. `rsnlme_to_outputs.R` writes `n_vpc_candidates: 1` when 4 candidates had VPCs
**Severity: low — a contract field was silently wrong until hand-corrected.**

The 200-replicate VPCs on B, A n 3, A 1-cmt n 15 and A 2-cmt n 15 were not counted. I corrected the value
to 4 by hand.

**Suggested change:** count `vpc_summary.yaml` files under `analysis/`, the same way `fit_count.R` counts
fits.

### B5. Shell friction: PowerShell execution policy and Windows path assembly from bash
**Severity: low — a one-off cost.**

`append_token_row.ps1` needs `-ExecutionPolicy Bypass` on this machine. One batch of launcher calls
silently built an empty `-rundir` (a `sed`-in-subshell quoting failure), and a heredoc with apostrophes
failed to parse. None of these was mis-fitted, because each failed loudly.

**Suggested change:** document `-ExecutionPolicy Bypass` in the token-trail snippet.

### B6. The EDA render needs `RSTUDIO_PANDOC`, and the eda-pmx skill does not say so
**Severity: low.** The first render failed with "pandoc version 2.8 or higher is required". The fix
exists in `aw-submission-output` §4 and `aw-run-r-locally`, but not in `aw-eda-pmx` §6.

## C — Scoring and contract

### C1. The lag time is scored as a parameter but has no structural field
**Severity: medium — question for a contract-level decision.**

Truth carries an absorption lag, which shows up here as the MISSING `theta_alag1`. `structure.yaml` has
no `tlag` field, so `absorption: first_order` is all that can be declared or scored. The same gap is what
let the collapse rule hide the lag (A1). Should `absorption` gain a `tlag: bool` declaration, even if it
is not scored?

### C2. A Savic transit MTT has no mapping to a truth lag/Ka
**Severity: low — question.** MTT / IIV-MTT are reported as unmapped. That is defensible, since they are
different quantities, but it means a delay-type misspecification shows up only as MISSING, never as a
biased estimate.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | council advisors (collapse) | high | Collapse on tlag/n_transit too, or split a 2–2 group |
| B1 | rsnlme execution / panel §5a | high | ≥ 2 extra starts on RsNLME for axis-deciding fits; allow re-start of unusable fits |
| A2 | council promotion rule | medium | Promote the closed-form member of a "lag or transit" tie, or let reviewers pick |
| A3 | council stage 2 / chairman | medium | Dossier lists axes changed since proposal; re-test each under the runner-up form |
| B2 | fit_candidate.R usability gate | medium | Split "implausible" from "precision unassessable"; the latter → re-start |
| B3 | transit route | medium | Estimated NTR, or a documented n-grid profile with multi-start |
| C1 | contract | medium | Consider a declared `tlag` field |
| B4 | rsnlme_to_outputs.R | low | Count VPC candidates from `vpc_summary.yaml` files |
| A4 | council design | low | Note: unanimity built on one dossier |
| B5 | token-trail snippet | low | Add `-ExecutionPolicy Bypass` |
| B6 | aw-eda-pmx §6 | low | Mention `RSTUDIO_PANDOC` |
| C2 | scorer mapping | low | Question: MTT vs lag/Ka mapping |
