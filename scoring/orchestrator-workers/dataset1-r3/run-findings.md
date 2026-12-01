# Run findings: orchestrator-workers / dataset1-r3

The run was clean: 7/7 structural, 5/5 parameters PASS. 13 of 30 estimation runs were used, with no
technical retries and no blinding-scope denials from any worker. These findings were recorded and not
applied.

## A — Architecture

### A1. No worker owns the §5a perturbed-start re-fits, so the coordinator ran them itself
**Severity: medium. Fit-executing work moved out of the workers without any rule saying where it
belongs.**

- Step 5 of `nm-workflow-orchestrator-workers.md` gives each candidate "exactly one structural attempt"
  through its fitter worker. `aw-structural-candidate-panel` §5a requires one perturbed re-fit per
  surviving candidate before ranking. Neither the orchestrator nor `nm-ow-fit.md` says who runs it.
- In this run the coordinator launched `run_rsnlme.ps1` directly for 6 confirmation re-fits (A, B, C, D
  and G `-pert`, plus C `-pert2`) and for the final 1000-replicate VPC.
- This was the cheapest correct path, about 20 s each with almost no tokens, but it means about half of
  this run's estimation invocations happened outside any worker's scoped context and blinding guard.
- It also means `n_fit_attempts` and the dispatch log no longer describe the same set of fits.

**Suggested change:** state in step 5 or step 6 whether §5a re-fits go through a fitter dispatch (a
"confirmation mode" in `nm-ow-fit.md`) or are explicitly the coordinator's. Apply the same decision to
the final 1000-replicate VPC in step 2c.

### A3. The `nm-ow-eda.md` template hard-codes the Rscript path to R 4.5.1
**Severity: medium. Followed literally, the EDA worker fails at its first R call.**

The template names `C:\Program Files\R\R-4.5.1\bin\Rscript.exe`. This machine has R-4.6.1, and
CLAUDE.md §3 requires resolving the binary by glob. The coordinator substituted the glob in this run.

**Suggested change:** replace the literal path with the glob one-liner used everywhere else.

### A4. The proposer's 2-cmt candidate varied two axes at once
**Severity: low. Two panel rules collide here, and the coordinator absorbed the conflict.**

Candidate B was both 2-cmt and carried a Cl+V IIV block. That follows the §1b rich-data block rule but
breaks "one variation per candidate". It was harmless here because G (1-cmt + block) isolated the block
axis, and B's −2LL equals G's, which showed the extra compartment was vestigial. Without G, B's ΔOFV vs
A would have mixed two axes.

**Suggested change:** in the propose prompt's guidance, say that the §1b block test is its own
candidate (diagonal 2-cmt plus block 2-cmt), or that it applies only once 2-cmt has won.

### A5. The step-4a selection review produced a confirmation fit that changed the evidence, but the "one candidate" rule doesn't cover re-fits
**Severity: low. It worked, but only through interpretation.**

The reviewer pointed out that C's perturbed restart (Km started at 8) was a failed start and not
evidence against C, and asked for a near-optimum restart. C-pert2 returned to 1225.913 and is usable,
which made the case against C more honest. Step 4a says "add at most one candidate", and is silent on
confirmation re-fits of existing candidates. The coordinator treated those as outside the cap.

**Suggested change:** state explicitly whether review-prompted confirmation re-fits count against the
one-extension cap.

## B — Tooling

### B1. The token-trail snippet in the orchestrator fails under this machine's execution policy
**Severity: medium. The first call errors, and a run that misses it loses the trail start.**

`powershell -NoProfile -File .claude/scripts/append_token_row.ps1 ... -Init` returned "running scripts
is disabled on this system". It worked with `-ExecutionPolicy Bypass`. The same applies to the
`run_rsnlme.ps1` invocations quoted in the skills.

**Suggested change:** add `-ExecutionPolicy Bypass` to every quoted `powershell -File` snippet, or
document the required policy in CLAUDE.md §3.

### B2. The QPC coverage figures and the VPC render's coverage disagree, and nothing explains why
**Severity: low. A worker flagged correct output as "suspect".**

- The 200-replicate npc render gave coverage 1.00 / 0.933 / 1.00 (5th / median / 95th).
- `qpc_stats.csv` on the same `.rds` gave 1.00 / 1.00 / 0.933 for C, and 0.933 / 1.00 / 0.933 for A.
- QPC is prediction-corrected by rule (`qpc.R`) and the render was not, so the two should differ. The
  diagnostics worker nonetheless reported the QPC script's coverage labelling as "suspect".

**Suggested change:** add one line to `aw-vpc` §5a, and to the `write_qpc.R` banner, saying that QPC
coverage is pc-based and will not match an npc render.

### B3. `vpc_summary.yaml` is written to the candidate directory, not to `vpc/`
**Severity: low. Documentation ambiguity that cost two workers a search.**

Both finalist workers looked for `vpc/vpc_summary.yaml`; the file lands at `<run-dir>/vpc_summary.yaml`.
`aw-rsnlme-execution` §7 does not say where it goes. (The coordinator's own brief also said `vpc/`.)

**Suggested change:** state the location in §7.

### B4. `rsnlme_to_outputs.R` seeds `n_vpc_candidates: 1` even when finalist VPCs exist for other candidates
**Severity: low. The contract field is wrong unless someone corrects it by hand.**

A and C both received 200-replicate VPCs (`analysis/C-1cmt-iv-lmm-prop/vpc_summary.yaml` exists), but
the adapter wrote 1. It was corrected by hand to 2.

**Suggested change:** count the `vpc_summary.yaml` files under `analysis/`, as `fit_count.R` does for
fits.

### B5. The combined-error additive SD has a fixed lower bound of 1e-3, which turns "no additive component" into an unusable fit
**Severity: low. Correct as a gate, but it costs the comparison.**

E and F hit CEps at about 0.001–0.0016 mg/L. This voided the SE step, so `usable: no`. The useful result
(−2LL equal to the proportional twin, so the additive SD is about 0) is still readable, but the fit
cannot be ranked formally.

**Suggested change:** in `aw-rsnlme-execution` §2, note that a combined fit whose additive SD sits at
the bound is the expected "proportional suffices" outcome and should be reported as such, not as a
failure.

### B6. The main-thread component of `tokens_total` is 27× the sub-agent component, and it is unclear what it counts
**Severity: low, framed as a question. It affects cross-architecture token comparisons.**

The trail's `main` component reached about 35 M tokens for a roughly 30-minute coordinator session,
while the 16 harness-measured dispatches total 1.27 M. If `main` includes cache-read tokens and
`subagent_tokens` does not, the two halves of `tokens_total` measure different things.

**Suggested change:** confirm what `token_usage.py` sums for the main thread, and whether it is
comparable with the harness's `subagent_tokens`.

## C — Scoring and contract

### C1. The "degenerate alternative → not high" rule caps confidence on axes the data decided one-sidedly
**Severity: low. A contract-level question, not a defect.**

`n_cmt`, `residual` and `absorption` were all declared `medium`, all passed, and the evidence was one-
sided on each:
- n_cmt: the 2-cmt fit collapsed from two starts, and the EDA showed no distribution phase.
- residual: the additive SD went to 0.
- absorption: IV bolus is stated in the README.

The degenerate-alternative rule (aw-submission-output §2) and the "never fitted → low" rule push these
to `medium` or below, even though the collapse is itself the evidence. Across replicates this will read
as systematic under-confidence.

**Suggested change:** decide whether "the alternative collapsed onto the declared model from multiple
starts" and "fixed by design per README" should be allowed to support `high`.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture | medium | Assign §5a re-fits and the final 1000-replicate VPC to a worker, or explicitly to the coordinator |
| A3 | Architecture | medium | Replace the hard-coded R-4.5.1 path in nm-ow-eda.md with the glob |
| A4 | Architecture | low | Separate the §1b block test from the ±1-cmt candidate in the proposer guidance |
| A5 | Architecture | low | Say whether review-prompted confirmation re-fits count against the step-4a cap |
| B1 | Tooling | medium | Add `-ExecutionPolicy Bypass` to the quoted `powershell -File` snippets |
| B2 | Tooling | low | Document that QPC coverage is pc-based and differs from an npc render |
| B3 | Tooling | low | Document where vpc_summary.yaml is written |
| B4 | Tooling | low | Have rsnlme_to_outputs.R count VPC'd candidates |
| B5 | Tooling | low | Document an additive SD at its bound as "proportional suffices" |
| B6 | Tooling | low | Check that main-thread and sub-agent token figures are comparable |
| C1 | Contract | low | Decide whether collapsed alternatives or design facts can support `high` |
