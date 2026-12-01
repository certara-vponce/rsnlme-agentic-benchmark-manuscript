# Run findings: council / dataset1-r3

Scored 7/7 structural and 5/5 parameters. The findings below are about the process, not the score.

## A — Architecture

### A1. The EDA's curvature cue pulled 4/4 EDA-informed advisors to a mechanism the fit did not support
**Severity: high — on a different rung, the same steer could select a wrong mechanism.**

`eda_notes.md` stated that the day-1 log profile "is NOT a sum of exponentials" and called it "the
signature of capacity-limited (Michaelis-Menten) elimination". The basis was per-window median slopes:
0.047/h over 1-6 h against 0.110/h over 6-12 h, with 29/40 subjects concave. The same notes measured
~20% residual noise per sample. All four advisors who received the EDA proposed 1-cmt pure MM. The fit
then showed the shoulder was not supported: Km ran to 51 mg/L, above the observed range, with
corr(Km,Vmax) 0.996. 1-cmt linear fitted equally well, and both models leave the same 4-12 h VPC
median misfit. Stage 2 corrected this, but only because a linear null was in the field (A2).

The slope-window statistic was never calibrated against what a linear model plus 20% noise produces.
The EDA author (this orchestrator) wrote a definitive mechanistic recommendation from an
uncalibrated cue. This is the §3.3c "vocabulary is load-bearing" failure, now with a quantitative cue.

**Suggested change:** in `aw-eda-pmx` §3.3b/§4, require that any curvature-shape cue (concave vs
convex, phase-slope ratios) be compared against a simulated linear null. For example, simulate
1-cmt linear with the NCA CL/V and the observed residual CV on the actual design, and report the
fraction of simulated subjects that show the same "concave" pattern. Wording should stay conditional
("consistent with saturable elimination; not by itself diagnostic") unless the null rejects.

### A2. The winning structure was proposed by no advisor; only the risk-section promotion put it in the field
**Severity: medium — the outcome depended on an orchestrator judgment call that the rule text leaves ambiguous.**

1-cmt linear was named in all five risk sections: four explicitly ("fallback is 1-cmt linear",
"degenerates to 1-cmt linear"), and one implicitly ("collapse toward one compartment ... the simpler
model would have been correct"). 2-cmt+MM (3 advisors) and 1-cmt linear+MM (2 advisors) also
qualified for promotion under the ">= 2 advisors" rule. The cap of one promotion forced a choice. I
promoted the most-named alternative. Promoting 2-cmt+MM instead would have produced a C-vs-A
stage 2, and the Chairman's own verdict says C "would have won by default despite being degenerate".

**Suggested change:** in `nm-workflow-council.md` step 4, specify a deterministic tie-break for
which risk-named alternative to promote when several qualify. "Most advisors naming it, then the
nesting null of the surviving candidates" is the rule applied here. Also decide whether an implicit
mention counts.

### A3. Stage-1 Borda with own-candidate withholding left the 4-advisor candidate ranked by one reviewer
**Severity: medium — the stage-1 score for the most-supported candidate carried almost no information.**

C was proposed by 4 of 5 personas, so 4 reviewers were withheld from it. Its mean Borda of 2.0 came
from n_reviewers = 1, and it advanced on that single vote. The four reviewers who saw only A and B
(k = 2) each wrote that the panel's critical gap was the missing MM candidate. They were reviewing a
field from which the obvious candidate had been removed. The mean-per-reviewer rule fixes the cap
problem, but the stage still discarded most of its signal.

**Suggested change:** when collapse leaves one candidate credited to >= 3 personas, either let those
personas rank it (the anonymity is already broken by the collapse count), or record in the scoreboard
that the stage-1 score for that letter is uninformative.

### A5. Mixed-solver ranking without a fixed-parameter reconciliation
**Severity: low — the ΔOFV did not decide the choice here.**

B and A are closed form, C and D are ODE (DVERK). Panel §5 asks for a fixed-parameter
reconciliation before ranking across solvers. RsNLME has no `MAXEVAL=0` path in the spec
(`fit_candidate.R`), so I recorded the comparison as solver-confounded in `EXPLORE.md`.

**Suggested change:** add an evaluation-only mode (`num_iterations: 0`, or a `-Mode evaluate`) to
`run_rsnlme.ps1`/`fit_candidate.R`, so the panel's reconciliation rule is executable on this engine.

## B — Tooling

### B1. `append_token_row.ps1` will not run under the machine's execution policy as documented
**Severity: medium — the documented command fails, which would stall or drop the token trail.**

`powershell -NoProfile -File .claude/scripts/append_token_row.ps1 ...`, exactly as written in the
orchestrator, failed with "running scripts is disabled on this system". It worked only with
`-ExecutionPolicy Bypass`. The `run_rsnlme.ps1` invocations needed the same flag.

**Suggested change:** add `-ExecutionPolicy Bypass` to every documented `powershell -File` invocation
(orchestrators, `aw-rsnlme-execution` §3/§7, `aw-engine-selection`), or have the launchers detect the
condition and print the fix.

### B2. `rsnlme_to_outputs.R` writes `n_vpc_candidates: 1` when two finalists were VPC'd
**Severity: medium — a quiet wrong value in a contract field.**

Both finalists had 200-replicate VPCs (`analysis/B-.../vpc200/`, `analysis/C-.../vpc/`), and the
adapter wrote `n_vpc_candidates: 1`. I corrected it by hand to 2. It appears to count only the
promoted VPC.

**Suggested change:** count `vpc_summary.yaml` files under `analysis/*/` (and `*/vpc200/`), as
`fit_count.R` does for fits.

### B3. The final 1000-replicate VPC overwrites the finalist's 200-replicate artifacts in place
**Severity: low — the selection-time QPC evidence would silently be lost if not copied first.**

`run_rsnlme.ps1 -Mode vpc` writes to `<run>/vpc/` and `<run>/vpc_summary.yaml`, the same paths as
the 200-replicate finalist screen, including the hand-written `vpc/qpc_stats.csv`. I copied the
200-replicate outputs to `vpc200/` by hand before the 1000-replicate run.

**Suggested change:** suffix VPC outputs with the replicate count, or refuse to overwrite an existing
`vpc_summary.yaml` without `-Force`.

### B4. `rmarkdown::pandoc_available()` was TRUE, but render failed on a too-old pandoc on PATH
**Severity: low — the cause was obvious once seen, and it is documented in `aw-run-r-locally`.**

`which pandoc` resolves to `<strawberry-perl>/bin/pandoc`, which is older than 2.8. The
EDA knit failed until `RSTUDIO_PANDOC` pointed at RStudio's bundled pandoc. A bare availability
check therefore passes on this machine while rendering still fails.

**Suggested change:** in `aw-eda-pmx` §6 and `aw-submission-output` §4, set `RSTUDIO_PANDOC`
unconditionally before every render (the fit-report snippet already does this; the EDA step does not).

### B5. `rsnlme_to_outputs.R` leaves `output/control/` empty
**Severity: low — the skill says to copy the files by hand, but nothing checks that it happened.**

The adapter promoted the VPC but copied none of the `.pml`, spec or diagnostic CSVs. The copy
step depends on the orchestrator remembering it.

**Suggested change:** have the adapter copy `<tag>.pml`, `<tag>.yaml`, `residuals.csv`, `Eta.csv`,
`omega.csv` and `theta.csv` itself, since it already knows the run directory.

## C — Scoring and contract

### C1. Confidence rules force "low" on axes the run in fact got right for sound reasons
**Severity: low — a calibration-design observation, not a defect.**

`residual` is capped at low because no alternative was fitted, although CWRES were clean.
`n_cmt` is capped at medium because the losing 2-cmt fit was degenerate, and the degeneracy itself
was evidence for 1-cmt. Both caps are correct under CONTRACT §3.1a. They will register as
"correct but hedged" on every clean rung.

**Suggested change:** none required. When calibration is analysed, note that the rules make
under-confidence the expected direction.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | EDA / advisors | high | Calibrate curvature-shape cues against a simulated linear null before the EDA names a mechanism |
| A2 | Council step 4 | medium | Deterministic tie-break for which risk-named alternative is promoted |
| A3 | Stage-1 review | medium | Don't let collapse-withholding reduce the top candidate's score to n = 1 silently |
| A5 | RsNLME panel | low | Add an evaluation-only mode for fixed-parameter solver reconciliation |
| B1 | PowerShell helpers | medium | Add `-ExecutionPolicy Bypass` to documented invocations |
| B2 | `rsnlme_to_outputs.R` | medium | Count all finalist VPCs for `n_vpc_candidates` |
| B3 | `run_rsnlme.ps1 -Mode vpc` | low | Don't overwrite a previous VPC's artifacts in place |
| B4 | EDA render | low | Always set `RSTUDIO_PANDOC` before rendering |
| B5 | `rsnlme_to_outputs.R` | low | Copy the winner's PML/spec/diagnostic CSVs into `output/control/` |
| C1 | Contract | low | Note under-confidence as the expected direction in calibration analysis |
