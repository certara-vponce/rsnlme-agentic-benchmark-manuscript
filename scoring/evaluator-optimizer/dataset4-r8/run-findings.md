# Run findings: evaluator-optimizer / dataset4-r8

## A — Architecture

### A1. "No SEs = not adoptable" is absolute, and nothing sends a winning-but-unusable fit back for repair
**Severity: high — it decided this run's structural answer.**

- **What was pre-committed.** At iteration 1 the Evaluator's adoption rule stated that "a probe that improves OFV but yields no standard errors … is not adoptable" (this is the `nm-eo-evaluate` prompt's own template wording).
- **What happened in iteration 2.** The 1-cmt + Tlag co-fit had the lowest AIC of any fit in the run (-498.0, against -491.6 for the eventually selected 2-cmt). It was excluded only for blank SEs.
- **What happened next.** The Evaluator then said "it gets no further budget". No SE-recovery retry was asked for: no perturbed start, no smaller Ka-IIV start, no lag-free smooth alternative.
- See `self-assessment.md` for the scored consequence.

The template's rule protects against unestimable OFV gains being argued into a claim. That purpose is right. It has no path for a structure that is plausibly correct but numerically fragile: on RsNLME, a lag time near early samples is a known source of a non-smooth likelihood.

**Suggested change:** in `nm-eo-evaluate`'s adoption-rule guidance, add: "If an excluded no-SE fit beats every eligible fit on AIC by ≥ 4, the next probe (or an orchestrator retry) must attempt to make that structure eligible before another axis is pursued."

### A2. The 3-iteration cap binds while the fit budget sits at 7/30
**Severity: medium — the unused budget was exactly what A1 needed.**

The loop ended at iteration 3 with ACCEPT. The Evaluator explicitly named transit absorption as "the next probe if budget remained" and treated the iteration cap as the budget. The co-fits and retries the orchestrator ran inside iterations 2 and 3 (IIV-on-Q, Tlag, no-pIIV, perturbed start) show how far the "one structure per iteration" framing already stretches. The Generator declined a co-fit on that framing in iteration 2, and the orchestrator ran it anyway under `aw-autonomous-execution` §2.4. The orchestrator text does not say whether such co-fits are sanctioned.

**Suggested change:** state in the EO orchestrator step 3 whether Evaluator-named co-fits and technical retries are in scope (they are cheap and were decisive here), and say how the iteration cap and the 30-fit budget relate. One option: allow a 4th iteration only for a named probe when fewer than 25 % of fits have been used.

### A3. The Evaluator read a terminal CWRES drift as disposition even after the lag model reproduced it
**Severity: medium — a recurring interpretive trap, here in the absorption direction.**

The Tlag co-fit kept the +0.43 late CWRES drift, and the Evaluator took that as evidence that "Tlag alone is not the answer to the late-phase signal", so the 2-cmt was retained. The prompt's ambiguity clause only covers the residual-error alternative ("positive trend confined to the terminal phase is equally a missing additive error component"). It says nothing about an absorption/IIV source of the same trend, or about weighing that trend against an AIC ranking.

**Suggested change:** extend the `nm-eo-evaluate` CWRES guidance and `aw-fit-diagnostics` §11. A late drift that persists across a disposition-neutral absorption change, while that change wins on AIC, should be weighed as possibly non-structural (EBE/IIV distribution, FOCE-ELS approximation under very large Ka IIV) rather than as proof of a missing compartment.

## B — Tooling

### B1. The 1-cmt + Tlag fit failed the plausibility gate only on blank SEs; the cause was not diagnosed
**Severity: medium — it can silently remove lag models from every RsNLME run.**

`iter2-1cmt-oral-tlag-comb` returned RetCode 2 with sensible point estimates (Tlag 0.21 h, CL 26.5, V 105), but `theta.csv` Stderr was empty for every parameter, so the result was `usable: no`. The likely cause is the non-differentiable likelihood in Tlag, with samples at 0.25 h and one at TIME = 0, under the sandwich step. It was not confirmed.

**Suggested change:** in a dev session, test RsNLME lag fits on this design with `std_err: Hessian`, and with Tlag IIV absent or present. Document in `aw-rsnlme-execution` §2 whether lag models routinely lose SEs and what the sanctioned workaround is.

### B2. The adapter's `rsnlme_version` reads "RsNLME 3.2.0" while `fit_summary.yaml` says `engine_version: '3.2'`
**Severity: low — cosmetic.**

No action is needed beyond confirming that the scorer's canonical map accepts both spellings, which it did here.

### B3. EDA knit printed a pandoc "Unknown command TMPDIR=…" error, yet wrote the HTML
**Severity: low — a quiet-looking error on a successful render.**

`rmarkdown::render` (run with `--no-init-file`) used Positron's bundled Quarto pandoc from PATH. That pandoc printed `ERROR: Unknown command "TMPDIR=…"`, but `eda-report.html` (7.4 MB) was produced and is complete. A future run could mistake the message for a failed render, or a real failure for this noise.

**Suggested change:** note in `aw-eda-pmx` §6 / `aw-eda-pmx` which pandoc to pin (`RSTUDIO_PANDOC`) on machines where Positron's Quarto is on PATH.

## C — Scoring and contract

### C1. Lag time is scored as a THETA (MISSING) but is not a structural field
**Severity: low — a contract-design question, not a defect.**

`absorption: first_order` PASSED with or without a lag, while `theta_alag1` counted as MISSING in parameter recovery. A submission that tests and rejects a lag gets no structural credit or penalty for it, only a parameter-level one. The question for a contract-level decision is whether `tlag` should be a declared and scored structural flag, so that the calibration input covers it.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | EO Evaluator adoption rule | high | Require an SE-recovery retry before excluding a no-SE fit that wins on AIC by ≥ 4 |
| A2 | EO orchestrator loop/budget | medium | Clarify co-fit scope and how the iteration cap and fit budget relate when budget is unused |
| A3 | Evaluator CWRES interpretation | medium | Treat a late drift that survives an AIC-winning absorption change as possibly non-structural |
| B1 | RsNLME lag + sandwich SEs | medium | Diagnose blank SEs on lag fits; document a workaround in aw-rsnlme-execution |
| B2 | rsnlme_to_outputs version string | low | Confirm both version spellings map; no change otherwise |
| B3 | EDA render / pandoc | low | Document a pandoc pin when Positron's Quarto is on PATH |
| C1 | Contract: tlag | low | Decide whether tlag becomes a scored structural flag |
