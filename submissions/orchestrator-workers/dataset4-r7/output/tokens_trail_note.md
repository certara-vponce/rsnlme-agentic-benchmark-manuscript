# Token trail note — orchestrator-workers / dataset4-r7

Sub-agent tokens are the **harness-measured `subagent_tokens`** reported with each dispatch's
completion (methodology 2026-09-16). Worker self-reports are listed for comparison only and are not
summed. `tokens_trail.csv` cumulative = main-thread transcript total + running sum below.

| # | dispatch | harness subagent_tokens | self-report | running sum |
|---|---|---|---|---|
| 1 | EDA worker | 141,802 | ~170,000 (150k in + 20k out) | 141,802 |
| 2 | Structure-proposer (text-only) | 57,095 | ~27,000 | 198,897 |
| 3 | Fitter A-1cmt-oral-comb | 73,070 | ~30,000 | 271,967 |
| 4 | Fitter C-2cmt-oral-comb | 73,997 | ~32,500 | 345,964 |
| 5 | Fitter B-1cmt-oral-lag-comb | 73,831 | ~30,000 | 419,795 |
| 6 | Fitter D-1cmt-transit3-comb | 73,950 | ~30,000 | 493,745 |
| 7 | Diagnostics A-1cmt-oral-comb | 71,092 | ~34,000 | 564,837 |
| 8 | Diagnostics C-2cmt-oral-comb | 75,016 | ~38,000 | 639,853 |
| 9 | Diagnostics B-1cmt-oral-lag-comb | 73,513 | ~30,000 | 713,366 |
| 10 | Diagnostics D-1cmt-transit3-comb | 72,555 | ~38,000 | 785,921 |
| 11 | Fitter E-2cmt-oral-lag-comb | 74,793 | ~27,000 | 860,714 |
| 12 | Fitter F-2cmt-transit3-comb | 73,570 | ~30,000 | 934,284 |
| 13 | Confirmation fitter (A/B/C/D-pert) | 78,388 | ~33,000 | 1,012,672 |
| 14 | Confirmation fitter E-pert | 71,366 | ~23,500 | 1,084,038 |
| 15 | Fitter H-2cmt-oral-lag-comb-blkClV | 73,973 | ~25,000 | 1,158,011 |
| 16 | Fitter G-2cmt-oral-lag-comb-ivV2 | 74,552 | ~25,000 | 1,232,563 |
| 17 | Diagnostics E-2cmt-oral-lag-comb | 82,070 | ~51,000 | 1,314,633 |
| 18 | Diagnostics F-2cmt-transit3-comb | 80,923 | ~36,000 | 1,395,556 |
| 19 | Confirmation fitter H-pert | 71,759 | ~27,000 | 1,467,315 |
| 20 | Fitter K-1cmt-oral-lag-comb-blkClV | 73,406 | ~30,000 | 1,540,721 |
| 21 | Fitter J-2cmt-oral-lag-comb-blkClV-ivV2 | 74,236 | ~22,000 | 1,614,957 |
| 22 | Fitter L-1cmt-transit6-comb-blkClV | 74,652 | ~25,000 | 1,689,609 |
| 23 | Fitter I-1cmt-oral-lag-mm-comb | 74,837 | ~28,000 | 1,764,446 |
| 24 | Confirmation fitter H-pert2 | 72,136 | ~27,000 | 1,836,582 |
| 25 | Diagnostics + VPC H-2cmt-oral-lag-comb-blkClV | 113,164 | ~65,000 | 1,949,746 |
| 26 | Selection review (text-only, step 4a) | 58,253 | ~14,000 | 2,008,000 |
| 27 | Fitter M-1cmt-seq-comb-blkClV (step-4a extension) | 74,513 | ~30,000 | 2,082,513 |

**Grand total, harness-measured sub-agent tokens: 2,082,513 across 27 dispatches.** This equals the
`subagents` component of the `output_files` row of `tokens_trail.csv`.

- `run_meta.yaml:tokens_total` = 67,561,606. That is the `output_files` row's cumulative_tokens,
  used as-is (main thread 65,479,093 + sub-agents 2,082,513). The sub-agent total is not added a
  second time.
- `tokens_scope: complete`. Every dispatch's harness figure was recorded as it completed.
- The self-reports in column 4 are best-effort worker estimates, kept for comparison only. They
  under-report the harness figure by roughly 2–3× on tool-using workers.
- The first EDA completion arrived as a hand-back message without a usage block. Its harness
  figure (141,802) came from the subsequent task notification.
