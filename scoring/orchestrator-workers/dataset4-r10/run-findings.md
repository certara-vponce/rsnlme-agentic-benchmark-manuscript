# Run findings: orchestrator-workers / dataset4-r10

Recorded, not applied. This session has seen the score. Scored-axis root causes are in `self-assessment.md`.

## A — Architecture

### A1. The usability gate permanently removes a leading candidate whose only defect is a numerical Hessian failure
**Severity: high — this decided the absorption axis and, indirectly, the compartment axis on this run.**

D (1-cmt FO + Tlag) led round 1 on −2LL (−515.8 vs −489.6). The engine marked it unusable because the numerical Hessian of −2LL failed Cholesky at the Tlag minor (`infohess from dpotrf = 4`). The score-based SE step had succeeded (`nlme7engine.log`, lines 118–153).

The diagnostics worker named the remedy (score-based SEs, or a smooth alternative). The coordinator took only the smooth-alternative branch, and no lag model was ever re-attempted.

The same failure (Hessian not PD at V2, score SEs fine) also removed every 2-cmt fit with n_transit ≥ 5 (J, L, M ×2, R), so the n_transit choice was made by the gate too.

Neither `aw-autonomous-execution`, `aw-structural-candidate-panel` §4/§6.1 nor `aw-rsnlme-execution` §4b offers a sanctioned retry for "numerically unusable but leading".

**Suggested change:** in `aw-structural-candidate-panel` §6.1, plus an orchestrator note, add the following. If a candidate fails usability only on missing SEs, leads its comparison by more than the χ² threshold, and the engine reports score-based SEs, allow exactly one sanctioned re-attempt. The options are a different `std_err` method or a reparameterisation that removes the kink (IIV on Tlag, or lag + transit). The re-attempt counts against the budget, and the result must be recorded. Treat it as the usability analogue of §4's K_M-retry exception.

### A2. Nothing in the pipeline challenges the coordinator's synthesis while there is still budget to act; the step-4a review comes too late and caps extensions at one
**Severity: medium — the review correctly named the absorption confound and the degenerate rejection of D, but the protocol allowed only one extension fit.**

The step-4a review ran at fit 24 of 30. It listed 12 assumptions, including "D's rejection is uninformative (degenerate)" and "O's terminal bias may be an absorption tail, not distribution". The rule ("add at most one candidate, re-run step 6 once") let the coordinator fit only T, the nested 1-cmt n=4 partner.

The two items that bore on the eventual misses (#3 absorption confound; D as a degenerate rejection) were left untested, even though 5 fits remained.

**Suggested change:** run a lightweight version of the 4a review after the first diagnostics round as well (where D's exclusion and the B "peripheral phase overlaps absorption" signal were already on the table). Or raise the post-review allowance to "up to the remaining budget, one fit per named single-fit assumption, ranked by review order".

### A3. Diagnostics workers repeatedly flagged "peripheral phase overlaps absorption", but no rule turns that into an obligation
**Severity: medium — the signature appeared on B, F, H and Q, and was named by four separate diagnostics workers.**

- B: "the peripheral compartment acts mainly over 0.5–4 h, overlapping absorption."
- F: "sits right next to the peak."
- H: "acts entirely within 0.5–2.5 h … plausibly compensates for a too-blunt n=3 absorption."
- Q: "t½α 0.79 h inside the absorption window."

§6.2b fires only on shrinkage, boundary or covariance limbs, all of which Q passed (G's collapsed V2 IIV was on a sibling). This "wrong-axis via absorption" signature has no binding consequence.

**Suggested change:** add a fourth §6.2b limb, "added compartment's distribution half-life < observed tmax", whose required experiment is the best *usable* alternative absorption model at the fewer-compartment count. Pair it with the self-assessment fix.

### A4. Structure-proposer's batch did not include transit absorption; the final model came entirely from coordinator extensions
**Severity: low — the panel recovered by extension, but the one-pass framing the architecture describes no longer matches behaviour.**

The proposer panel was A–D. Of the 25 fits, 21 were coordinator extensions (E–T plus perturbations). The orchestrator text describes a "fixed one-pass pipeline … 3–5 candidate batch and no loop-back", and the `confidence:` guidance ("any axis the structure-proposer left out is untested for the whole run") assumes that.

In practice the §2.4/§6.2 triggers made it an iterative search led by the coordinator, without a proposer or critic in the loop.

**Suggested change:** either document the extension loop as part of the architecture (and cap it), or re-dispatch the structure-proposer after round 1 with the diagnostics summaries, so the extensions stay decomposed rather than coordinator-only.

## B — Tooling

### B1. `fit_summary.yaml` reports `omega_block: no` for a subset block, which misled a worker
**Severity: low — the skill documents it, but a diagnostics worker still reported it as a bug.**

Q-p1's `fit_summary.yaml` reads `omega_block: no` together with `omega_block_params: [Cl, V]` and `iiv_structure: mixed`. The final-model diagnostics worker flagged `omega_block: no` as wrong.

**Suggested change:** rename the field to `omega_block_full` or drop it, so one field states the IIV structure.

### B2. The dry-run leaves a stale `.rsnlme.pid` in the candidate directory
**Severity: low — harmless today because the PID is dead, but it trips the "is a run in progress?" check workers are told to make.**

The M-p1 fitter found a leftover `.rsnlme.pid` (PID 3264) from the coordinator's `-DryRun`. Later dry-runs had the coordinator delete it by hand.

**Suggested change:** `run_rsnlme.ps1 -DryRun` should not write `.rsnlme.pid`, or should delete it on exit.

### B3. Hessian failures are reported only through `nlme7engine.log`; `fit_summary.yaml` does not record whether score-based SEs exist
**Severity: medium — the fact that would justify a re-attempt (A1) is invisible to the gate and to the output adapter.**

Every unusable fit on this run (D, J, L, M ×2, R, S) printed "Score based std error successful" and then the Hessian failure. `fit_summary.yaml` carries only the generic quality flag "no standard errors: Stderr is empty for every parameter". Workers had to grep the engine log to tell the two cases apart.

**Suggested change:** have `fit_candidate.R` record `se_score: ok|failed`, `se_hessian: ok|failed (minor k = <param>)` and the score-based SEs (e.g. `theta_score_se.csv`).

### B4. The CWRES loess "max excursion vs PRED" is dominated by the single TIME=0 record
**Severity: low — fitters reported loess excursions of 1.06–1.32 as notable trends; the E diagnostics worker showed this is an end-point artefact.**

`nm_diagnostic_plots.R` prints `max |loess| … vs PRED`, including the PRED=0 record at ID 33's TIME=0. Several fitters escalated it ("a notable trend"). The E diagnostics worker found that the loess has no support below PRED 0.15 apart from that one point.

**Suggested change:** compute the printed excursion over the interior 2.5–97.5% of PRED, or exclude PRED == 0 records, and print n excluded.

### B5. Harness `subagent_tokens` for one dispatch arrived after the coordinator had moved on, so the token note was patched in place
**Severity: low — corrected within the session, but shows the note is order-sensitive.**

Dispatch 35's (Q diagnostics + VPC) task notification arrived after its hand-back message. A placeholder row was written and then rewritten. A worker's hand-back and its harness usage figure arrive as separate events.

**Suggested change:** in the orchestrator text, say to log a dispatch only on its `<task-notification>` (which carries `subagent_tokens`), never on the hand-back message.

### B6. PowerShell 5.1 `Get-Content` / `Set-Content` round-trip corrupts UTF-8 in the fit-report template
**Severity: low — caught and redone with the Edit tool before rendering.**

Editing `fit-report.Rmd` via `Get-Content` (ANSI default) and `WriteAllLines(UTF8)` turned em dashes into `â€”`. `aw-submission-output` §4 warns about BOMs but not about this read-side mis-decode.

**Suggested change:** add one line to §4: "edit the template with the Edit tool, or read with `-Encoding UTF8`."

## C — Scoring and contract

### C1. A transit-absorption submission cannot map to a lag-time truth, so the absorption miss also removes three parameters from scoring
**Severity: low — correct by design, stated so that sweeps read MISSING counts correctly.**

`theta_ka`, `theta_alag1` and `omega_etalka` are MISSING (no counterpart), not FAIL. MTT and IIV-MTT are reported as unmapped. That is the right behaviour for a structural miss.

Note for leaderboard readers: on lag-time rungs, an `n_missing` of 3 comes almost entirely from the absorption field and should not be read as a separate parameter-recovery deficit.

**Suggested change:** none to the scorer. Possibly add a line in the score report's Caveats linking MISSING parameters to the failed structural field that causes them.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture / panel skill | high | Sanctioned re-attempt for a leading candidate that is unusable only on Hessian SEs |
| A2 | Architecture (step 4a) | medium | Run the selection review earlier and/or allow more than one extension fit |
| A3 | Panel skill §6.2b | medium | Add the "distribution half-life inside absorption window" wrong-axis limb |
| B3 | `fit_candidate.R` | medium | Record score- vs Hessian-SE status and score SEs in fit outputs |
| A4 | Architecture doc | low | Document or decompose the coordinator-led extension loop |
| B1 | `fit_summary.yaml` | low | Rename/drop `omega_block` for subset blocks |
| B2 | `run_rsnlme.ps1` | low | Dry-run must not leave `.rsnlme.pid` |
| B4 | `nm_diagnostic_plots.R` | low | Exclude PRED=0 end point from the printed loess excursion |
| B5 | Orchestrator text | low | Log tokens on task-notification only |
| B6 | `aw-submission-output` §4 | low | Note the PS 5.1 read-side UTF-8 mis-decode |
| C1 | Score report | low | Link MISSING params to the structural field that causes them |
