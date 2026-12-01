# Token trail note - orchestrator-workers / dataset4-r5

Sub-agent tokens are the harness-measured `subagent_tokens` total per dispatch (not split in/out).
Worker self-reports are listed for comparison only and are never summed.

| # | dispatch | harness subagent_tokens | self-report | running total |
|---|---|---|---|---|
| 1 | EDA worker | 119,827 | ~91k (75k in + 16k out) | 119,827 |
| 2 | structure-proposer | 57,173 | ~24.4k | 177,000 |
| 3 | fitter B-2cmt-oral-comb | 74,029 | ~32k | 251,029 |
| 4 | fitter C-1cmt-oral-comb-noetaka | 74,217 | ~48k | 325,246 |
| 5 | fitter D-1cmt-oral-comb-tlag | 73,853 | ~30k | 399,099 |
| 6 | fitter A-1cmt-oral-comb | 74,298 | ~32k | 473,397 |
| 7 | diagnostics C | 73,139 | ~40k | 546,536 |
| 8 | diagnostics B | 78,588 | ~35k | 625,124 |
| 9 | diagnostics A | 84,560 | ~44k | 709,684 |
| 10 | diagnostics D | 102,147 | ~45k | 811,831 |
| 11 | fitter G-1cmt-oral-comb-tlag-noetaka | 74,234 | ~30k | 886,065 |
| 12 | fitter F-2cmt-transit3-comb | 75,467 | ~33k | 961,532 |
| 13 | fitter E-1cmt-transit3-comb | 74,676 | ~32k | 1,036,208 |
| 14 | fitter J-2cmt-transit1-comb | 73,735 | ~30k | 1,109,943 |
| 15 | fitter H-3cmt-transit3-comb | 74,072 | ~32.5k | 1,184,015 |
| 16 | fitter K-2cmt-transit6-comb | 74,828 | ~45k | 1,258,843 |
| 17 | fitter I-2cmt-transit3-comb-etaV2 | 74,409 | ~35k | 1,333,252 |
| 18 | fitter O-1cmt-transit6-linmm-comb | 75,858 | ~25k | 1,409,110 |
| 19 | fitter N-1cmt-transit9-comb | 74,211 | ~25k | 1,483,321 |
| 20 | fitter L-1cmt-transit6-comb | 74,443 | ~32.5k | 1,557,764 |
| 21 | fitter M-2cmt-transit9-comb | 75,081 | ~30k | 1,632,845 |
| 22 | diagnostics + VPC P-2cmt-transit5-comb (final choice) | 112,716 | ~80k | 1,745,561 |
| 23 | step-4a selection review (text-only) | 57,420 | n/a | 1,802,981 |

Grand total (sub-agents, harness-measured, 23 dispatches): 1,802,981 -- reconciles to the trail's subagent component.

tokens_total (run_meta.yaml) = trail 'output_files' cumulative_tokens 57,890,994 = main-thread 56,088,013 + sub-agents 1,802,981, taken as-is (sub-agents already folded in; not re-added).
The main-thread figure is the helper's transcript total (includes cached-context re-reads), not a count of new text.
Self-reports are best-effort estimates and are not summed; the harness figures are measured.
The 'final_submission' row appended after scoring records scoring cost for audit only.
