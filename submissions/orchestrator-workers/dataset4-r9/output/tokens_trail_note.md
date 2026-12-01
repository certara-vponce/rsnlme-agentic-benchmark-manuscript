# Sub-agent token tally — orchestrator-workers / dataset4-r9

`subagent_tokens` is the harness-measured figure from each dispatch's completion notification
(total only; not split input/output). Self-reports are recorded for comparison only and are never
summed. `tokens_trail.csv` folds the running harness total into its `total` column.

| # | dispatch | harness subagent_tokens | self-report | running total |
|---|---|---|---|---|
| 1 | EDA worker | 161634 | ~95k in + ~20k out | 161634 |
| 2 | Structure-proposer (text-only) | 57343 | ~11.8k | 218977 |
| 3 | Fitter C-1cmt-oral-tlag-comb | 73455 | ~25k in + 2k out | 292432 |
| 4 | Fitter B-2cmt-oral-comb | 72807 | ~30k in + 2k out | 365239 |
| 5 | Fitter A-1cmt-oral-comb | 73119 | ~30k in + 2k out | 438358 |
| 6 | Fitter D-1cmt-transit-comb | 73038 | ~30k in + 2k out | 511396 |
| 7 | Diagnostics C-1cmt-oral-tlag-comb | 69818 | ~30k in + 2.5k out | 581214 |
| 8 | Diagnostics A-1cmt-oral-comb | 79928 | ~40k in + 5k out | 661142 |
| 9 | Diagnostics B-2cmt-oral-comb | 81696 | ~45k in + 5k out | 742838 |
| 10 | Diagnostics D-1cmt-transit-comb | 77734 | ~45k in + 5k out | 820572 |
| 11 | Fitter E-2cmt-transit-comb (extension) | 73405 | ~30k in + 2k out | 893977 |
| 12 | Fitter F-1cmt-transit5-comb (extension) | 73036 | ~30k in + 2k out | 967013 |
| 13 | Diagnostics E-2cmt-transit-comb | 72511 | ~34k in + 5k out | 1039524 |
| 14 | Fitter G-2cmt-transit5-comb (extension) | 73814 | ~30k in + 2k out | 1113338 |
| 15 | Diagnostics F-1cmt-transit5-comb | 84516 | ~38k in + 4k out | 1197854 |
| 16 | Fitter H-2cmt-transit8-comb (extension) | 73378 | ~30k in + 2k out | 1271232 |
| 17 | Fitter J-2cmt-oral-tlag-comb (extension) | 73439 | ~35k in + 2k out | 1344671 |
| 18 | Diagnostics H-2cmt-transit8-comb | 82575 | ~45k in + 6k out | 1427246 |
| 19 | Fitter I-2cmt-transit12-comb (extension) | 72895 | ~30k in + 2k out | 1500141 |
| 20 | Fitter N-2cmt-sequential-comb (extension) | 73342 | ~30k in + 2k out | 1573483 |
| 21 | Fitter K-1cmt-transit8-comb (extension) | 73331 | ~25k in + 2k out | 1646814 |
| 22 | Fitter M-2cmt-transit8-blockClV-comb (extension) | 73721 | ~25k in + 2k out | 1720535 |
| 23 | Fitter L-2cmt-transit8-iivV2-comb (extension) | 73770 | ~25k in + 2k out | 1794305 |
| 24 | Fitter H-2cmt-transit8-comb-pert (§5a) | 72898 | ~25k in + 2k out | 1867203 |
| 25 | Fitter O-1cmt-transit8-linmm-comb (§6.2b) | 74024 | ~25k in + 2k out | 1941227 |
| 26 | Fitter M-2cmt-transit8-blockClV-comb-pert (§5a) | 73938 | ~25k in + 2k out | 2015165 |
| 27 | Fitter P-2cmt-transit6-blockClV-comb (extension) | 73710 | ~25k | 2088875 |
| 28 | Fitter M-2cmt-transit8-blockClV-comb-pert2 (§5a, 3rd start) | 74452 | ~27k | 2163327 |
| 29 | Fitter Q-2cmt-transit10-blockClV-comb (extension) | 73818 | ~27k | 2237145 |
| 30 | Diagnostics M-2cmt-transit8-blockClV-comb | 93645 | ~45k in + 6k out | 2330790 |
| 31 | VPC/QPC M-2cmt-transit8-blockClV-comb (1000 reps) | 94618 | n/a | 2425408 |
| 32 | Step 4a selection reviewer (text-only) | 54430 | ~9k | 2479838 |
| 33 | Fitter R-1cmt-transit8-mm-blockVmaxV-comb (step 4a probe) | 74614 | ~38k | 2554452 |

**Grand total, sub-agents (harness-measured): 2,554,452.** This equals the `subagents=` figure
folded into the `synthesis` and `output_files` rows of `tokens_trail.csv`. `tokens_total`
(55,741,575) is the `output_files` row's `cumulative_tokens` taken as-is, with no re-addition.
Self-reports are best-effort estimates and are shown for comparison only.
