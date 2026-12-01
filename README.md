# Does Agentic Architecture Matter? A benchmark of LLM Workflows for Population-PK Model Building with RsNLME

This repository holds the code and results of the manuscript above. It uses the **Certara RsNLME**
engine: 4 agentic architectures (single-react, council, orchestrator-workers, evaluator-optimizer)
fitting 4 datasets, 60 analysis runs in total, each scored against its dataset's truth.

- Engine: Certara RsNLME 3.2.0
- Agent model: `claude-opus-5-5`
- License: MIT (`LICENSE`)

## Layout

| Path | Content |
|---|---|
| `datasets/<run-id>/input/` | The 4 datasets as given to the agents (CSV, README, data description) |
| `datasets/<run-id>/truth/truth.yaml` | The simulating or reference truth, used for scoring |
| `submissions/<architecture>/<run-id>-r<n>/output/` | Each analysis run's submitted model, parameters, structure, run metadata and diagnostics (HTML reports and PNGs left out) |
| `submissions/<architecture>/<run-id>-r<n>/analysis/` | Candidate models tried (specs, final estimates, fit summaries) |
| `scoring/<architecture>/<run-id>-r<n>/` | Score report, self-assessment and run findings |
| `leaderboard/leaderboard.csv` | One row per analysis run |
| `scripts/run_rsnlme.ps1`, `scripts/rsnlme/` | RsNLME launcher and fitting, data translation, absorption and VPC scripts |
| `submissions/scripts/` | Conversion of RsNLME fits to the submission format and `score_submission.R` |
| `.claude/` | Agent workflows (slash commands) and skills used to produce the runs |
| `Claude_project_documentation/` | Artifact contract (`CONTRACT-v1.md`) |

Datasets are `dataset1` to `dataset4` and run directories are `dataset<k>-r<n>`, with the same dataset and
analysis-run numbering as the manuscript (`replicate` in `leaderboard.csv`).

## Notes

- The files are a slimmed copy of the working repository: only the files needed to read and score each run
  are kept. The manuscript's figure and table scripts are not included.
- `datasets/*/truth/` is published for reproducibility. Using these datasets as a blinded benchmark again
  would need new datasets.
- `rsnlme_version` is the RsNLME version and `n_rsnlme_runs` the number of model fits that counted against
  the fit budget.
