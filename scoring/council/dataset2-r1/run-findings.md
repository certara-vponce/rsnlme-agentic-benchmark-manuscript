# Run findings: council / dataset2-r1

Structural 7/7; params 4 PASS / 0 WARN / 1 FAIL / 5 MISSING. 13/30 fits; 11 sub-agent dispatches (5 advisors,
5 stage-1 reviewers, 5 stage-2 reviewers, 1 chairman; no tie-break or contested-elimination agents).

## A — Architecture

### A1. The Chairman's "next step" can contradict its own verdict, and the workflow has no re-entry path
**Severity: high — the binding decision rested on a premise the run then falsified, and the protocol forces submission anyway.**

The Chairman picked C (1-cmt) over A (2-cmt) and named a check: "refit A on natural-scale error; if the gap shrinks below ~6 on 2 df C is
confirmed … if the gap persists look harder at an early distribution phase". The orchestrator ran it (2 fits, within budget per
aw-autonomous-execution §2.4). The gap **grew**: ΔOFV −14.9 against −13.3, and A's Q/V2 RSE fell from 41–45% to about 22%. Step 8 says "do not
re-decide independently", the Chairman cannot be re-invoked, and the contested-elimination path is reserved for unfitted candidates.
C was submitted regardless. It happened to score correct on n_cmt, but the mechanism would have locked in the opposite outcome just as rigidly.

**Suggested change:** when the verdict's "next step" is a single named fit with stated pass/fail branches, have the orchestrator run it
*before* the verdict is final. Pass the result back to the Chairman as an addendum and allow one re-statement, with no escape hatch,
mirroring the final-round prompt. Alternatively, require the Chairman to request such probes as a pre-verdict `## Pending probe`.

### A2. Mechanism-class reservation is keyed on a declaration flag, not on the model equations
**Severity: medium — the classification can split identical mechanisms, or merge different ones, depending on how advisors label them.**

A (2-cmt, "tmdd: mm") and C (1-cmt, "tmdd: false") use identical linear+MM elimination. The only difference between them is compartment
count. nm-council-review 3a classed them as different mechanism classes because the tmdd flag differed. The reservation then "worked"
while actually reserving a compartment-count variant. Meanwhile B (full TMDD), the only genuinely different mechanism, shared A's class
(TMDD present) and got no reservation.

**Suggested change:** derive mechanism class from the elimination equation plus tmdd.approximation, so full/qss differ from mm and
mm equals phenomenological linear+MM. Also normalise tmdd.present for linear+MM proposals before classifying.

### A3. A promoted candidate that the engine cannot fit still goes through review
**Severity: medium — a review round (5 dispatches, ~250k tokens) ranked a candidate that could never have been fitted on this engine.**

The risk-section harvest promoted full TMDD (3 advisors), which forced a stage-1 review round. The RsNLME spec has no TMDD route
(linear | michaelis-menten | linear-plus-mm). Had B advanced, the run would have hit an unhandled capability gap mid-stage-2. Truth turned
out to be a target-binding model, so this candidate was the most informative one in the run.

**Suggested change:** check engine expressibility at promotion time. If an alternative is unfittable, either record it as an
engine-limited untested axis without promotion, or add a TMDD/QSS route to `pml_absorption.R` (see B1).

### A4. A linear-elimination reference is not part of the council design when every advisor proposes nonlinear elimination
**Severity: low — the orchestrator added it ad hoc; without it there is no nested LRT for the saturable term (panel §1a/§6.2a).**

All five advisors, including the EDA-blind Naive Fitter, proposed linear+MM, so no finalist tested linear elimination. The orchestrator fit
1-cmt and 2-cmt linear references outside the council (ΔOFV −113 for MM). Nothing in nm-workflow-council asks for this.

**Suggested change:** add to step 5: "if no finalist has linear elimination and the panel skill's §1a requires a comparator, fit the best
linear reference and include it in both dossiers".

### A5. Naive Fitter agreed with the EDA-informed majority on mechanism; EDA groupthink not detected
**Severity: low — informational.**

The EDA-blind proposal (2-cmt linear+MM, TMDD-mm) matched the EDA-informed Mechanistic Advocate exactly and collapsed into candidate A.
A survived to stage 2 and lost 3–2. The only n_cmt split was among EDA-informed advisors (3 chose 1-cmt).

## B — Tooling

### B1. The RsNLME spec cannot express full or QSS TMDD
**Severity: medium — on target-mediated rungs, the parameter family truth uses is structurally unscoreable (5 MISSING here).**

`fit_candidate.R`/`pml_absorption.R` offer only linear | michaelis-menten | linear-plus-mm. A QSS or full-binding route (with optional
FIXed kdeg/koff) would have allowed the exploratory fit one stage-1 reviewer recommended.

**Suggested change:** add `elimination: tmdd-qss` and `tmdd-full` generated-PML routes, with initial-estimate names and the
`fit_summary.yaml` contract spellings (`tmdd.approximation: qss|full`).

### B2. `append_token_row.ps1` fails under the default execution policy
**Severity: low — first call failed with "running scripts is disabled"; fixed by adding `-ExecutionPolicy Bypass`.**

The orchestrator's documented snippet (`powershell -NoProfile -File …`) does not work on this machine.

**Suggested change:** add `-ExecutionPolicy Bypass` to every documented invocation (nm-workflow-* commands, aw-submission-output).

### B3. `rmarkdown::pandoc_available()` returns TRUE from an old Strawberry Perl pandoc on PATH, then render fails on version
**Severity: low — the EDA knit failed until RSTUDIO_PANDOC was set.**

`<strawberry-perl>/bin/pandoc` comes first on PATH and is below 2.8. The EDA skill gives no RSTUDIO_PANDOC recipe (the
submission-output skill does).

**Suggested change:** move the RSTUDIO_PANDOC resolution into a shared helper, or state it in aw-eda-pmx §6.

### B4. The first-start A fit landed in a local optimum with no SEs from the proposal's own initials
**Severity: low — expected behaviour, caught by the §5a perturbed re-fit, but worth noting for 2-cmt+MM on this engine.**

Proposal initials (V2 1.0, Cl2 0.5) gave −2LL 326.59 and no SEs. Two perturbed starts both gave 317.50 with SEs. Without §5a the
finalist would have entered the vote as "unusable".

## C — Scoring and contract

### C1. LRT and truth disagree on n_cmt where the MM reduction misfits a target-binding truth
**Severity: medium — a design question about what "correct structure" means when the declared approximation differs from truth's mechanism.**

The 2-cmt model beat 1-cmt by ΔOFV 13–15 (2 df) in both domains, but truth n_cmt is 1. The small peripheral (V ≈ 0.15 L) plausibly
absorbs the MM-vs-binding mismatch. On this rung the identifiability heuristics, not the LRT, recovered the truth. Worth checking across
replicates and architectures whether 2-cmt+MM wins systematically on this rung, because that would make n_cmt partly an artifact of
which TMDD approximation an engine can express.

### C2. VMAX/KM rows are "unmapped" against a target-binding truth
**Severity: low — correct behaviour per the scorer's refusal to alias different quantities. Recorded for the contract discussion of
whether an MM submission on a full-TMDD rung should have any parameter target (e.g. a derived capacity or Kss).**

## Triage
| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture (Chairman) | high | Run the Chairman's named probe before the verdict is final; allow one re-statement |
| A2 | Architecture (stage-1 classes) | medium | Classify mechanism by equation + approximation, not the tmdd flag |
| A3 | Architecture (promotion) | medium | Check engine expressibility before promoting a risk-section alternative |
| B1 | Tooling (RsNLME spec) | medium | Add QSS/full TMDD generated-PML routes |
| C1 | Scoring/contract | medium | Check whether 2-cmt+MM systematically wins on this rung (approximation artifact) |
| A4 | Architecture (step 5) | low | Require a linear reference when no finalist is linear |
| A5 | Architecture (naive fitter) | low | Informational: no EDA groupthink detected |
| B2 | Tooling (token helper) | low | Add -ExecutionPolicy Bypass to documented calls |
| B3 | Tooling (pandoc) | low | Document RSTUDIO_PANDOC in the EDA skill |
| B4 | Tooling/method | low | Informational: §5a caught a 2-cmt+MM local optimum |
| C2 | Scoring/contract | low | Decide whether MM on a full-TMDD rung gets a derived parameter target |
