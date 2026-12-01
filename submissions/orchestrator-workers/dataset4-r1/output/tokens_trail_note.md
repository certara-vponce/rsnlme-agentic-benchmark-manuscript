# Token trail note — orchestrator-workers / dataset4-r1 (RsNLME, v7, replicate 2)

Run start: 2026-11-08T13:32:04-08:00 · git commit at scaffold: 31e28f3

Sub-agent tokens are the **harness-measured `subagent_tokens`** reported with each dispatch's
completion (methodology 2026-09-16). Worker self-reports are listed for comparison only and are
never summed. `tokens_trail.csv`'s cumulative total = main-thread transcript total + the running
sum below.

| # | dispatch | harness subagent_tokens | self-report (sanity only) | running total |
|---|---|---|---|---|
| 1 | EDA worker | 149346 | ~113k (95k in + 18k out) | 149346 |
| 2 | Structure-proposer (text-only) | 54675 | ~8.5k | 204021 |
| 3 | Fitter C-1cmt-oral-tlag-comb | 61623 | ~28k | 265644 |
| 4 | Fitter B-2cmt-oral-comb | 76757 | ~32k | 342401 |
| 5 | Fitter E-1cmt-oral-comb-noetaKa | 76614 | ~30k | 419015 |
| 6 | Fitter D-1cmt-transit3-comb | 76547 | ~30k | 495562 |
| 7 | Fitter A-1cmt-oral-comb | 76905 | ~30k | 572467 |
| 8 | Diagnostics B-2cmt-oral-comb | 96742 | ~49k | 669209 |
| 9 | Diagnostics A-1cmt-oral-comb | 95702 | ~49k | 764911 |
| 10 | Diagnostics D-1cmt-transit3-comb | 96694 | ~49k | 861605 |
| 11 | Diagnostics E-1cmt-oral-comb-noetaKa | 97256 | ~49k | 958861 |
| 12 | Fitter A-1cmt-oral-comb-pert | 76110 | ~32k | 1034971 |
| 13 | Fitter F-2cmt-transit3-comb | 76278 | ~30k | 1111249 |
| 14 | Fitter D-1cmt-transit3-comb-pert | 76303 | ~22k | 1187552 |
| 15 | Fitter E-1cmt-oral-comb-noetaKa-pert | 76248 | ~24k | 1263800 |
| 16 | Fitter I-1cmt-transit3-comb-blockClV | 77378 | ~30k | 1341178 |
| 17 | Fitter H-1cmt-transit1-comb | 77194 | ~45k | 1418372 |
| 18 | Fitter B-2cmt-oral-comb-pert | 76692 | ~30k | 1495064 |
| 19 | Fitter G-1cmt-transit5-comb | 77069 | ~33k | 1572133 |
| 20 | Fitter J-1cmt-transit5-comb-blockClV | 77235 | ~30k | 1649368 |
| 21 | Fitter L-2cmt-transit5-comb-blockClV | 76737 | ~25k | 1726105 |
| 22 | Fitter K-1cmt-transit7-comb-blockClV | 77842 | ~45k | 1803947 |
| 23 | Fitter M-1cmt-transit9-comb-blockClV | 76791 | ~30k | 1880738 |
| 24 | Fitter J-1cmt-transit5-comb-blockClV-pert | 76381 | ~30k | 1957119 |
| 25 | Fitter P-2cmt-transit7-comb-blockClV | 77484 | ~45k | 2034603 |
| 26 | Fitter L-2cmt-transit5-comb-blockClV-pert | 76860 | ~30k | 2111463 |
| 27 | Fitter N-2cmt-transit5-comb-blockClV-etaV2 | 77441 | ~30k | 2188904 |
| 28 | Fitter O-2cmt-transit3-comb-blockClV | 77106 | ~30k | 2266010 |
| 29 | Diagnostics J-1cmt-transit5-comb-blockClV | 98062 | ~49k | 2364072 |
| 30 | Fitter Q-3cmt-transit5-comb-blockClV | 76939 | ~30k | 2441011 |
| 31 | Diagnostics L-2cmt-transit5-comb-blockClV | 98445 | ~50k | 2539456 |
| 32 | Fitter R-1cmt-transit5-linmm-comb-blockClV | 76501 | ~30k | 2615957 |
| 33 | Diagnostics+VPC L-2cmt-transit5-comb-blockClV-pert | 102538 | ~51k | 2718495 |
| 34 | Selection review (text-only, step 4a) | 54348 | n/a | 2772843 |
| 35 | Fitter S-2cmt-transit5-linmm-comb-blockClV | 79679 | ~33k | 2852522 |

**Grand total of harness-measured sub-agent tokens: 2,852,522** across 35 dispatches:
- EDA: 1
- structure-proposer: 1
- fitters: 25
- diagnostics: 7, including the finalist's VPC
- selection review: 1

This equals the `subagents=` figure folded into `tokens_trail.csv` from the `synthesis` row onward.
The `output_files` row's cumulative total (62,504,974 = main-thread 59,652,452 + sub-agents
2,852,522) is `run_meta.yaml:tokens_total` as-is. Sub-agents are not re-added. The self-reports in
the table are the workers' own estimates, kept for comparison only, and are not summed. Every
dispatch's harness figure was captured, so `tokens_scope: complete`.
