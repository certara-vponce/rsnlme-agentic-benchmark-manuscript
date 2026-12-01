# Run findings: council / dataset4-r9

Run summary:
- 25/30 estimation fits; 2 finalist VPCs plus a promoted 1000-replicate VPC.
- Structural recovery 5/7.
- The stage-1 consensus was right on structure (5/5 proposed 1-cmt first-order; 2 added a lag time). Stage 2 replaced it.
- `self-assessment.md` covers the two scored misses.
- The findings below are about the pipeline that produced them, plus tooling issues seen along the way.

## A — Architecture

### A1. The orchestrator's rule-driven extension chain is an unreviewed stage that can override the council
**Severity: high — it produced this run's two structural misses, and no persona saw it before the vote.**

Between stage 1 and the stage-2 vote, the orchestrator ran 23 additional fits, under rules from `aw-autonomous-execution` §2.4 and `aw-structural-candidate-panel`:
- perturbed starts;
- IIV on V2;
- a CL–V block;
- a lag time;
- a linear+MM candidate;
- a transit chain;
- a transit-count bracket.

It then rebuilt both finalists as "transit n=12 + CL–V block" variants. The five reviewers voted only between these orchestrator-refined models. No advisor proposed transit absorption, and none ever reviewed the decision to move to it.

The council workflow describes stage 2 as "fit the two finalists". In practice the orchestrator re-specified both on the absorption axis, a scored structural field, on its own authority. The council's structure (independent proposals → peer review → vote) is bypassed exactly where the decisive change happened.

**Suggested change:** When an extension rule changes a scored structural field of a finalist (absorption, n_cmt, elimination), the changed model must enter the stage-2 vote as an *additional* dossier beside the finalist as proposed, rather than replacing it. Alternatively, it goes through a short persona review first. Refinements that touch only non-scored axes (IIV layout, error magnitude) can stay orchestrator-driven.

### A2. EDA-authored conditional triggers become binding fit decisions through §2.4 auto-fire, with no check against the EDA skill's own cautions
**Severity: high — trigger T4 sent the run down the transit axis on a threshold that `aw-eda-pmx` §1c-ii explicitly warns against.**

This run's `eda_notes.md` T4 read: "IF ... ETA(Ka) variance > 1.5 THEN test a lag-time or transit absorption candidate". The 1.5 threshold was the EDA author's own; no skill prescribes it.

`aw-eda-pmx` §1c-ii says plainly that "a large OMEGA(KA) does not by itself indicate this defect ... CVs of 100–300% occur in real oral PK". Once written, the trigger was treated as one of the §2.4 extension triggers and fired automatically, twice:
- B with lag + block: ω²Ka 1.60.
- A with lag + block: ω²Ka 1.97.

**Suggested change:** Either pin the trigger vocabulary (EDA triggers may only use thresholds defined in a skill, cited by section), or have the conditional-trigger list reviewed against `aw-eda-pmx`'s own cautions before model building. At minimum, a trigger that adds a candidate on an IIV-magnitude threshold should require a second, shape-based signal: early CWRES, or ETA bimodality.

### A3. The one-promotion cap plus a duplicate-collapse that ignores Tlag hid a real proposed alternative
**Severity: medium — two advisors proposed first-order + lag, and the collapse rule made it invisible as a candidate.**

The collapse check compares scorable fields only. A lag time isn't one, so "1-cmt first-order + Tlag" (2 advisors) collapsed into the same candidate as "1-cmt first-order, no lag" (3 advisors, one arguing against a lag).

The risk-section harvest then had two equally supported alternatives (2-cmt and lag/transit, 5/5 each) and room for only one promotion. The orchestrator broke the tie by judgement (see `analysis/council/round1/collapse_and_promotion.md`).

"1-cmt first-order + lag" was in fact fitted later (A-1cmt-oral-comb-tlag-blk), but only as an orchestrator extension, never as a voted candidate.

**Suggested change:** Make the collapse check sensitive to absorption-delay refinements (Tlag, a lag on a transit count) when two or more advisors attach them. Alternatively, let a refinement named by two or more advisors' own *proposals*, not just their risk sections, enter stage 2 as its own dossier without consuming the single promotion.

### A4. The Chairman diagnosed the right risk, but no path could act on it
**Severity: medium — the verdict named "the peripheral compartment may be compensating for absorption misfit" and recommended exactly the probe that would test it.**

The contested-elimination hatch requires a stage-1 candidate or a named unfitted alternative tied to an unaddressed signal. The Chairman judged the shared peak misfit as not separating the finalists and declined the hatch.

The §2.4 "expected-value-declined probe" rule then needed at least 25% of the budget left. Only 17% (5/30) remained, because 9 fits had gone into the transit-count bracket and its confirmations.

**Suggested change:**
- Allow the Chairman's "One concrete next step" to be fitted when it is a single, already-specified probe that tests whether the *winner's* distinguishing feature is an artefact, regardless of the §2.4 budget threshold. A one-fit probe of the verdict is worth more than a confirmation fit.
- Separately, cap the budget a transit-count bracket may consume (e.g. 4 fits), since the count was weakly identified anyway.

### A5. Stage-1 rationale review is skipped whenever collapse + promotion leaves exactly 2, so the promoted candidate is never reviewed
**Severity: low — no harm this run, since B's rationale came from five risk sections, but no reviewer ever critiqued it before fitting.**

The skip rule fires on the count alone. A promoted candidate, which no advisor proposed as their own, goes straight to fitting with no rationale-level critique.

**Suggested change:** When one finalist is a risk-section promotion, run a short 5-reviewer critique of it (no ranking needed), so a blind spot in the promotion is visible before stage-2 fits are spent.

## B — Tooling

### B1. RsNLME transit-chain fits fail the covariance step at most chain lengths, and the usability gate then picks n by which fits happened to produce SEs
**Severity: high — n_transit = 12 was chosen because n = 5, 6, 8 and 10 had no standard errors, not because it fit best (n = 10: −659.7 vs n = 12: −646.5).**

On the generated-PML transit route (`scripts/rsnlme/pml_absorption.R`, 2-cmt, CL–V block), n = 2, 3, 4 and 12 returned SEs, while n = 5, 6, 8 and 10 converged (return codes 2–3) with `Stderr` empty for every parameter. That makes them `usable: no`.

Perturbed starts at n = 8 and n = 12 landed on different optima (n = 8: −652.5 vs −648.1; n = 12: −646.5 vs −627.3). The sandwich covariance step on this route looks numerically fragile, possibly from the ODE sensitivity of a long chain under MatrixExponent.

When it fails, the run's choice of a scored structural parameter (n_transit) is decided by a numerical side effect.

**Suggested change:**
- Investigate the covariance failure on long transit chains in `fit_candidate.R` / `pml_absorption.R`: try `std_err: Hessian` as a fallback, a tighter ODE tolerance, or a finite-difference step.
- Record in `aw-rsnlme-execution` §2 that transit fits for n ≥ 5 may lose SEs.
- Consider letting the panel rank such fits on −2LL, with an `se_unavailable` flag in place of exclusion.

### B2. `run_meta.yaml:condition_number` disagrees with the fit's own `fit_summary.yaml`
**Severity: medium — a plausible wrong number that survives review; this scored fit reads 410.9 in run_meta and 441.4 in fit_summary.**

For D-2cmt-transit12-comb-blk:
- `fit_summary.yaml: condition_number: 441.41` (the value carried into EXPLORE.md and the dossiers).
- `rsnlme_to_outputs.R` wrote `condition_number: 410.88989` to `output/run_meta.yaml`.

One of the two readers computes it differently: eigenvalue ratio vs its square root, or a different matrix such as correlation vs covariance.

**Suggested change:** Make `rsnlme_to_outputs.R` copy `fit_summary.yaml`'s value, or document which definition each uses. Add a test that the two agree for the same fit.

### B3. `rsnlme_to_outputs.R` sets `n_vpc_candidates: 1` and does not populate `output/control/`
**Severity: medium — contract fields are left wrong or missing unless the orchestrator remembers to patch them.**

- The adapter wrote `n_vpc_candidates: 1` although both finalists had 200-replicate VPCs (corrected by hand to 2).
- It did not copy `<tag>.pml`, `<tag>.yaml`, `residuals.csv`, `Eta.csv`, `omega.csv` or `theta.csv` into `output/control/`. `aw-rsnlme-execution` §5 says these belong there; they were copied by hand.

The fit report's diagnostics read those CSVs, so a run that trusts the adapter ships a report with no diagnostics.

**Suggested change:**
- Copy the control artifacts in the adapter.
- Count `vpc_summary.yaml` files under `analysis/*/` for `n_vpc_candidates`, the same way `fit_count.R` counts fits.

### B4. Re-running a VPC at 1000 replicates silently invalidates the run-dir `qpc_stats.csv` computed from the 200-replicate cache
**Severity: low — avoided here by renaming, but a stale QPC can be read next to a newer `.rds`.**

`run_rsnlme.ps1 -Mode vpc -replicates 1000` overwrote `vpc/<tag>_vpc_data.rds`. The `qpc_stats.csv` written from the 200-replicate cache stayed beside it with nothing marking it stale. I renamed it to `qpc_stats_200rep.csv`.

**Suggested change:** Have `write_qpc.R` include `n_replicates` in the output filename by default, or have the VPC driver remove or rename an existing `qpc_stats.csv` when it rewrites the `.rds`.

### B5. `append_token_row.ps1` always prints `subagents=0`
**Severity: low — known design limit (Task sub-agents leave no transcript records), but the printed field suggests it is measured.**

Every trail row printed `subagents=0` while 11 sub-agents (694k tokens) ran. The real figures live only in `tokens_trail_note.md`.

**Suggested change:** Drop the `subagents=` field from the printout, or print `subagents=n/a (see tokens_trail_note.md)`.

### B6. No safe helper for writing the naive-fitter payload; a PowerShell backtick escape corrupted the code fence
**Severity: low — caught and fixed in-session (the file had "```n" where a fence plus newline was meant); the sub-agent prompt was built from clean text.**

The orchestrator command describes `naive_fitter_context.md` but provides no snippet. Building it with a double-quoted PowerShell string turned a backtick-escaped fence into a literal `` ```n ``.

**Suggested change:** Add a two-line R or Python snippet to the council orchestrator's step 2 that writes README + CSV with explicit fences.

## C — Scoring and contract

### C1. The `high` confidence criterion ignores whether the winner's own defining parameter is identified
**Severity: medium — produced this run's confident miss on absorption; cross-referenced in `self-assessment.md`.**

`aw-submission-output` §2 rates an axis `high` when an alternative was fitted and rejected on a clear margin with sound diagnostics. That was true here (transit beat lag by about 73 −2LL points). Meanwhile:
- the winner's own structural parameter (n_transit) had a flat, multimodal likelihood;
- 4 of 8 chain lengths had no SEs.

**Suggested change (contract-level question):** Should `high` additionally require the winning structure's defining parameter (n_transit, Km, peripheral Q/V) to be identified, e.g. a usable fit with a unimodal profile? If yes, add it to §3.1a and to the submission skill.

### C2. A transit-chain submission against a lag-time truth loses three parameter rows to MISSING by construction
**Severity: low — expected consequence of the structural miss; noted so the leaderboard's MISSING counts are read correctly.**

MTT and IIV-MTT were reported as unmappable, and ka, alag1 and etalka as MISSING. No mapping exists between a transit MTT and Ka + ALAG, and none should. It is worth knowing that an absorption-class miss costs about three parameter rows on top of the structural field.

**Suggested change:** None to the scorer. Possibly add a note in the score report's Caveats that MISSING rows trace back to the absorption-class mismatch.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture | high | A scored-field change by an extension rule enters the stage-2 vote as an extra dossier, not as a replacement |
| A2 | Architecture | high | EDA trigger thresholds must cite a skill; IIV-magnitude triggers need a second, shape-based signal |
| A3 | Architecture | medium | Collapse check must not merge a 2-advisor Tlag refinement into the no-lag candidate |
| A4 | Architecture | medium | Let the Chairman's one-fit probe of the winner run regardless of the §2.4 budget threshold; cap transit brackets |
| A5 | Architecture | low | Run a brief critique of a risk-section-promoted finalist when stage-1 review is skipped |
| B1 | Tooling | high | Fix or flag covariance failures on long RsNLME transit chains; don't let SE availability choose n |
| B2 | Tooling | medium | Reconcile `condition_number` between `fit_summary.yaml` and `run_meta.yaml` |
| B3 | Tooling | medium | `rsnlme_to_outputs.R`: copy control artifacts; count finalist VPCs |
| B4 | Tooling | low | Make the QPC file replicate-specific, or invalidate it when the VPC cache is rewritten |
| B5 | Tooling | low | Stop printing `subagents=0` in the token-trail helper |
| B6 | Tooling | low | Provide a snippet for writing `naive_fitter_context.md` |
| C1 | Contract | medium | Decide whether `high` confidence requires the winner's defining parameter to be identified |
| C2 | Contract | low | Note in Caveats when MISSING rows follow from an absorption-class mismatch |
