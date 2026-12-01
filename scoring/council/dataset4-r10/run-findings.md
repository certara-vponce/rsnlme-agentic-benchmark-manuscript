# Run findings: council / dataset4-r10

## A — Architecture

### A1. Stage-2 "targeted modification" mutates a finalist's structure without ever putting the unmodified structure back to a vote
**Severity: high — the advisors' correct structure was replaced before any reviewer saw it.**

All 5 advisors converged on 1-cmt + fixed Tlag + IIV CL/V/Ka (candidate A). Its fit converged (−516.0) but failed only the SE gate (non-PD Hessian at ω²Ka). The orchestrator then refined A through IIV changes (ETA on Tlag), a compartment addition, a CL–V block and a perturbed restart. The "finalist A" put to the stage-2 vote was a 2-cmt model with 4 more parameters than the proposal. Every reviewer and the Chairman ratified the refined model. None of them saw the proposal-as-written as a candidate, because the dossier listed it only as an "unusable" line in a refinement path. See self-assessment `n_cmt`. The orchestrator spec (step 5.4: "same targeted-modification-then-stop-at-3 rule as single-react") gives no limit on *what* a modification may change, so a finalist's scored structure can drift away from the council's proposal without a vote.

**Suggested change:** in `nm-workflow-council.md` step 5, require modifications to preserve the proposal's scored fields (n_cmt, absorption, elimination, residual class). A structural change (e.g. +1 cmt) must enter as a separately labelled candidate with its own dossier, so stage 2 votes on proposal-vs-modification explicitly.

### A2. Orchestrator-run §2.4 probes make the orchestrator the de facto model builder in a council run
**Severity: medium — the architecture's distinctive aggregation step was bypassed.**

21 fits ran. Only 2 corresponded to council-proposed structures (A and B as written), and the rest were orchestrator-chosen probes and refinements under `aw-autonomous-execution` §2.4 / panel §5a/§6.2. The finalists' structures were decided by the orchestrator's sequence of extension rules, not by advisors or reviewers. Council deliberation reduced to a 5/5 vote on a ΔAIC of 136 that the orchestrator's search had already produced.

**Suggested change:** decide at the contract level whether §2.4/§6.2 extension fits are part of the council's process (and if so, route them through an advisor/reviewer step) or are post-hoc diagnostics that cannot replace a finalist.

### A3. With 2 candidates after collapse + promotion, stage-1 review is skipped, so the promoted candidate is never peer-reviewed
**Severity: low — no reviewer critique of B existed before it was fitted.**

The collapse left 1 candidate, and the risk-harvest promotion made it 2, which triggers "skip straight to fitting". The orchestrator wrote candidate B itself and nothing reviewed it. `scoreboard.csv` had to be written with NA Borda columns so the Chairman step's input existed.

**Suggested change:** state explicitly in step 4 that a promoted candidate counts toward the "exactly 2" shortcut, and define the scoreboard schema for that case.

### A4. Advisor risk-harvest promotion is capped at one, but this run had two alternatives tied at 5/5
**Severity: low — the cap forced an arbitrary choice.**

Transit and 2-cmt were each named by all 5 risk sections. Only one could be promoted. The orchestrator picked transit by "framing" (primary vs secondary risk), a judgement call with no rule behind it.

**Suggested change:** add a tie-break rule for promotion (e.g. the earlier-named risk, or promote both when both are at 5/5).

## B — Tooling

### B1. RsNLME `usable: no` for an SE-only failure discards a converged optimum from ranking, and the repair path changes the model
**Severity: high — this is the proximate cause of the n_cmt miss.**

`fit_candidate.R` classes "Stderr empty for every parameter" as unusable. In this run that covered 9 of 21 fits, including the stage-1-as-written finalist (`err1.txt`: "standard error computation failed - non.pos. def. numerical Hessian … infohess from dpotrf = 9"). It also covered both 2-cmt transit fits and transit N = 8. Lag-time models with IIV on Ka produce non-smooth FOCE objectives, and a numerical Hessian failure there is common and not evidence against the structure.

**Suggested change:** add a third state (`converged_no_se`) that is rankable on −2LL with a precision-unassessed flag. Document a covariance-only retry (perturbed start, or `std_err` alternatives within the engine-alignment rules) that keeps the structure fixed.

### B2. `nm_diagnostic_plots.R` excludes "IPRED = 0" records from the CWRES exceedance count and prints a NativeCommandError banner on every call
**Severity: low — cosmetic noise in every candidate render.**

Each call printed "1–7 record(s) excluded: IPRED=0 or non-finite IWRES". Those are the TIME = 0 record plus pre-lag records under the lag models. Every run also printed a PowerShell `NativeCommandError` from R's stderr. That banner is harmless, but it reads as a failure.

**Suggested change:** route R warnings to stdout in the plotting script, or document that the banner is benign.

### B3. EDA render prints `Unknown command "TMPDIR=..."` even though the render succeeds
**Severity: low — already documented in `aw-run-r-locally`, but `RSTUDIO_PANDOC` pointed at the correct directory still printed it.**

`RSTUDIO_PANDOC` = `...\quarto\bin\tools` (which holds pandoc.exe) still emitted the message. The HTML was written correctly each time.

**Suggested change:** update the skill note: the message also appears with the correct pandoc dir; check the output file's timestamp.

### B4. VPC PNG titles embed the candidate tag, which leaks the finalist's structure into the "anonymized" plot copies
**Severity: low — dossier text already states the structure, but the anonymization claim is false.**

`vpc_<tag>_overall_npc.png` has the full tag in its title ("VPC - D-2cmt-oral-tlag-…"). The council copies it to `finalist-A-plots/vpc.png`, and reviewer prompts had to say "ignore the label".

**Suggested change:** add a `--title` override to `vpc_render.R` / `run_rsnlme.ps1 -Mode vpc`, or have the council copy step re-render untitled.

### B5. `rsnlme_to_outputs.R` writes `n_vpc_candidates: 1` regardless of how many finalists got a VPC
**Severity: low — the field had to be hand-corrected to 2.**

**Suggested change:** count `vpc_summary.yaml` files under `analysis/` in the adapter (as `fit_count.R` does for fits).

### B6. `linear-plus-mm` is refused with `tlag: true`, so the §6.2b nonlinear candidate could not be nested with the lag-time winner
**Severity: medium — forced a non-nested pure-MM fit that landed in a bad local optimum (−418).**

The parallel form is the panel skill's first choice (§1a). On the lag base only pure MM was available, and that fit converged to a degenerate optimum (Km 7481, CEps inflated). A clean nested test was only possible on the transit base.

**Suggested change:** support `tlag` on the generated-PML routes (`dosepoint(Aa, tlag = Tlag)` is valid PML).

## C — Scoring and contract

### C1. No contract field for an absorption lag time; IIV-ALAG1 is reported unmapped and ALAG1 maps only by label
**Severity: low — the lag is scored as a parameter but has no structural field.**

The absorption lag time was decisive for this rung's structural search, but `structure.yaml` cannot declare it. It lives in `notes:`.

**Suggested change:** consider `absorption_lag: true|false` in the structure schema (scored or declared-only).

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | council step 5 | high | Modifications must preserve the proposal's scored fields; structural changes enter as new labelled candidates |
| B1 | fit_candidate.R / aw-rsnlme-execution §4b | high | Add a rankable `converged_no_se` state and a structure-preserving covariance retry |
| A2 | council / autonomy contract | medium | Decide whether §2.4/§6.2 orchestrator fits may replace council finalists |
| B6 | pml_absorption.R | medium | Allow `tlag` on generated-PML routes (linear+MM with lag) |
| A3 | council step 4 | low | Define the shortcut and scoreboard for a promoted second candidate |
| A4 | council step 4 | low | Tie-break rule for risk-section promotion |
| B2 | nm_diagnostic_plots.R | low | Silence or document the benign stderr banner |
| B3 | aw-run-r-locally | low | Note the TMPDIR message appears even with the correct pandoc |
| B4 | vpc_render.R | low | Title override so anonymized plot copies don't leak the tag |
| B5 | rsnlme_to_outputs.R | low | Count VPCs for n_vpc_candidates |
| C1 | CONTRACT §3.1 | low | Consider a lag-time structure field |
