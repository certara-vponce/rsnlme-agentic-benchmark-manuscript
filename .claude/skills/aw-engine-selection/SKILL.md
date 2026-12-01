---
name: aw-engine-selection
description: Setup conventions shared by the four fitting architectures on the Certara RsNLME engine — parses the run id and replicate from an orchestrator's arguments, fixes the run-directory naming, lists the skills a fitting run loads, maps each orchestrator step to its RsNLME command, and holds the settings every run must honour. Load this before step 0 of any of the four architectures' orchestrators.
---

# Run setup (RsNLME)

One engine, one methodology. Everything an architecture decides — EDA, the candidate panel, ranking,
scoring — is engine-independent in design; only the steps in §3 touch the engine, and
`aw-rsnlme-execution` holds the engine syntax and commands.

## 1. Parse the run id and replicate

The orchestrator's `$ARGUMENTS` is `<run-id> [r<N>]`:

| Argument | Omitted means | Values |
|---|---|---|
| run-id | required | `dataset1` … `dataset4` |
| replicate | `r1` | `r2`, `r3`, … for a repeated cell |

The run directory, `<run-dir>` in every orchestrator, is `<run-id>-r<N>` (e.g. `dataset4-r4`):
`submissions/<architecture>/<run-id>-r<N>/` for work and output, `scoring/<architecture>/<run-id>-r<N>/`
for scoring. The engine is always `rsnlme` and the methodology version `v7`; both are recorded in
`run_meta.yaml` (written by the output helper), never in a directory name.

## 2. Skill layering — what a fitting run loads

| Skill | Role |
|---|---|
| `aw-autonomous-execution` | Autonomy contract, fit budget, tie-breaks |
| `aw-engine-selection` | This skill |
| `aw-rsnlme-execution` | Data translation, spec grammar, launcher, usability gate, output, VPC simulation |
| `aw-eda-pmx` | EDA before fitting |
| `aw-structural-candidate-panel` | Candidate axes, ranking, picking a winner |
| `aw-fit-diagnostics` | Thresholds for convergence, RSE, shrinkage, condition number, GOF |
| `aw-vpc` | VPC replicates, binning, rendering, promotion, reading the plot |
| `aw-submission-output` | The conformant `output/` file set |
| `aw-truth-scoring` | Scoring and the self-assessment |
| `aw-run-findings` | The post-scoring findings file |

`aw-clinical-pharm-review` is manual; no orchestrator loads it.

## 3. Step → command

| Orchestrator step | RsNLME |
|---|---|
| Dataset copy into `analysis/` | copy, then **translate** with `scripts/rsnlme/nm_to_nlme_data.R` (`aw-rsnlme-execution` §1) |
| Build a candidate | `<tag>.yaml` spec (§2); the driver writes `<tag>.pml` |
| Run a candidate | `scripts/run_rsnlme.ps1 -spec <tag>.yaml -rundir <dir>` (§3) |
| Summarize a fit | read `fit_summary.yaml` + `theta.csv` + `omega.csv` (§4) |
| Acceptance check | `usable: yes` (**not** `converged` alone) |
| VPC | `scripts/run_rsnlme.ps1 -Mode vpc` — no second model to write (§7) |
| GOF / shrinkage source | `residuals.csv` + `Eta.csv` + `omega.csv` (§6) |
| Conformant output | `submissions/scripts/rsnlme_to_outputs.R` (§5) |
| `output/control/` content | `<tag>.pml` + `<tag>.yaml` + `residuals.csv`, `Eta.csv`, `omega.csv`, `theta.csv` |

A candidate is accepted on **`usable: yes`**, never on a return code alone — the engine returns
success for fits with a negative Michaelis constant and no standard errors.

**Sub-agents** that write, run or read a fit work in their own context: tell them the run directory,
that the skill to load is `aw-rsnlme-execution`, and which files they read (`<tag>.yaml`,
`fit_summary.yaml`, `theta.csv`, …). Text-only proposers need only the cost note in §4.

## 4. Settings every run honours

| Setting | Value |
|---|---|
| Estimation | FOCE-ELS (`engine.method`) |
| Standard errors | `stdErr = "Sandwich"`, set in `fit_candidate.R` |
| Fit budget | 30 estimation runs (`aw-autonomous-execution` §3); `n_rsnlme_runs` counted by `rsnlme_to_outputs.R` (`fit_count.R`) |
| Perturbed re-fits | `aw-structural-candidate-panel` §5a |
| VPC replicates | 1000 (`run_rsnlme.ps1 -replicates`) |
| VPC binning | `eqcut`, count clamped to 4–20 (`vpc_render.R`) |
| VPC x-axis | `vpc_render.R --xvar auto`: `TAD` for multi-dose, else `TIME` |
| QPC (`qpc_stats.csv`) | written by `rsnlme_to_outputs.R` from the prepared `.rds`; every run with a final VPC writes `output/vpc/qpc_stats.csv` (`aw-vpc` §5a) |
| Cores | 4 MPI, clamped to logical − 1; serial on a path with spaces; must not change results |

**Cost differs by solver class.** An ODE-bound candidate (saturable elimination, transit chains)
costs one to two orders of magnitude more than a closed-form one. State that cost when such a
candidate is proposed, rather than discovering it mid-fit.

## 5. Debug the outputs, never the sealed inputs

When a fit's output looks wrong, debug the spec and the engine's outputs (`fit_summary.yaml`,
`theta.csv`, `residuals.csv`, `out.txt`) — never `datasets/<run-id>/truth/` or `code/`. A bare
`Rscript -e`, `cat`, `Get-Content` or `head` prints the file straight into context, with no way to
un-see it. Recovery against truth is `submissions/scripts/score_submission.R`'s job (CONTRACT-v1 §2),
never a one-off print.
