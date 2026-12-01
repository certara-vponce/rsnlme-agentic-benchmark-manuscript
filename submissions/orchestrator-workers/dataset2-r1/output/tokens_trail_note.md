# Token trail note — orchestrator-workers / dataset2 / RsNLME (dataset2-r1)

Run start: 2026-11-06T03:31:12-08:00 · git_commit at scaffold: 37b1748 · engine: rsnlme · methodology v7

Per-dispatch sub-agent tokens. `subagent_tokens` is the **harness-measured** figure reported on each
dispatch's completion (methodology 2026-09-16); the worker's own `## Token usage` self-report is
listed for comparison only and is never summed.

| # | Step | Dispatch | Harness subagent_tokens | Self-report (comparison only) | Running total |
|---|---|---|---|---|---|
| 1 | eda_worker | EDA worker | 149072 | ~145000 | 149072 |
| 2 | structure_proposer | structure-proposer (text-only) | 57191 | ~17000 | 206263 |
| 3 | fit_and_diagnose | fitter C-1cmt-iv-linmm-logadd | 76542 | ~32000 | 282805 |
| 4 | fit_and_diagnose | fitter A-1cmt-iv-lin-logadd | 76215 | ~38000 | 359020 |
| 5 | fit_and_diagnose | fitter B-2cmt-iv-lin-logadd | 76122 | ~32500 | 435142 |
| 6 | fit_and_diagnose | fitter D-1cmt-iv-linmm-prop | 77019 | ~28000 | 512161 |
| 7 | fit_and_diagnose | fitter C-pert (§5a) | 73743 | ~32000 | 585904 |
| 8 | fit_and_diagnose | fitter A-pert (§5a) | 73465 | ~23500 | 659369 |
| 9 | fit_and_diagnose | fitter D-pert (§5a) | 75527 | ~32000 | 734896 |
| 10 | fit_and_diagnose | diagnostics A | 74206 | ~44000 | 809102 |
| 11 | fit_and_diagnose | diagnostics D | 78220 | ~51000 | 887322 |
| 12 | fit_and_diagnose | diagnostics C | 84499 | ~54000 | 971821 |
| 13 | fit_and_diagnose | fitter F (Cl-V block) | 76170 | ~33000 | 1047991 |
| 14 | fit_and_diagnose | fitter D-ntime (§2.6 sensitivity) | 76683 | ~43000 | 1124674 |
| 15 | fit_and_diagnose | fitter E (2cmt+MM) | 77273 | ~33000 | 1201947 |
| 16 | fit_and_diagnose | fitter A-ntime (lin, prop) | 75603 | ~33000 | 1277550 |
| 17 | fit_and_diagnose | fitter D-ntime-pert (§5a) | 74139 | ~27000 | 1351689 |
| 18 | fit_and_diagnose | fitter C-ntime (log domain) | 75675 | ~47000 | 1427364 |
| 19 | fit_and_diagnose | fitter G-ntime (IIV Km) | 76455 | ~32500 | 1503819 |
| 20 | fit_and_diagnose | fitter E-ntime (2cmt+MM) | 80307 | ~49000 | 1584126 |
| 21 | fit_and_diagnose | fitter E-ntime-pert (§5a) | 75064 | ~32500 | 1659190 |
| 22 | fit_and_diagnose | fitter H-ntime (combined error) | 75787 | ~33000 | 1734977 |
| 23 | synthesis | diagnostics+VPC D-ntime (final choice) | 116747 | ~104000 | 1851724 |
| 24 | synthesis | fitter I-ntime (high-Km start probe) | 75839 | ~27500 | 1927563 |
| 25 | synthesis | selection review (step 4a, text-only) | 56095 | n/a | 1983658 |
| 26 | synthesis | fitter H-v2 (died pre-iteration 0; engine CEps floor) | 76756 | ~33000 | 2060414 |
| 27 | synthesis | fitter G-ntime-pert (§5a) | 74524 | ~32000 | 2134938 |
| 28 | synthesis | fitter J-ntime (2cmt+MM, mAb start) | 78408 | ~48000 | 2213346 |

**Grand total of harness-measured sub-agent tokens: 2,213,346** across 28 dispatches (25 workers on
EDA/propose/fit/diagnose plus the step-4a selection reviewer; rows 1–28 above). This reconciles to
the `subagents=` figure the helper folded into every trail row from `synthesis` onward. Self-reports
are listed for comparison only; they are rough estimates and are not summed.

`run_meta.yaml:tokens_total` = the `output_files` row's `cumulative_tokens` **as-is**, 87,978,977
(main thread 85,765,631 + sub-agents 2,213,346). Sub-agent tokens are not added again.
`tokens_scope: complete`, because every dispatch's harness figure was recorded as it completed.
