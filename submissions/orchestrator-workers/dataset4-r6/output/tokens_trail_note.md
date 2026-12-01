# Token trail note — orchestrator-workers dataset4-r6

Engine: RsNLME. Start: 2026-11-19T12:49:40+01:00. Commit at start: 962ae68d.

Per-dispatch sub-agent tokens are the **harness-measured `subagent_tokens`** figure reported with each
dispatch's completion (methodology 2026-09-16). Worker self-reports are recorded for comparison only and
are never summed. `tokens_trail.csv` cumulative = main-thread transcript total + running sub-agent sum.

| # | Dispatch | Harness subagent_tokens | Self-report (sanity only) | Running sub-agent total |
|---|---|---|---|---|
| 1 | EDA worker | 162,549 | ~130k (105k in + 25k out, estimated) | 162,549 |
| 2 | Structure-proposer (text-only) | 55,905 | ~28.5k (estimated) | 218,454 |
| 3 | Fitter D-1cmt-oral-noetaka-comb | 73,327 | ~25k (estimated) | 291,781 |
| 4 | Fitter C-1cmt-oral-tlag-comb | 75,559 | ~25k (estimated) | 367,340 |
| 5 | Fitter A-1cmt-oral-comb | 74,343 | ~25k (estimated) | 441,683 |
| 6 | Fitter B-2cmt-oral-comb | 74,647 | ~25k (estimated) | 516,330 |
| 7 | Diagnostics A-1cmt-oral-comb | 71,275 | ~29k (estimated) | 587,605 |
| 8 | Diagnostics B-2cmt-oral-comb | 76,269 | ~35k (estimated) | 663,874 |
| 9 | Fitter A2-1cmt-oral-comb-pert (§5a) | 73,183 | ~25k (estimated) | 737,057 |
| 10 | Fitter B2-2cmt-oral-comb-pert (§5a) | 73,428 | ~25k (estimated) | 810,485 |
| 11 | Fitter H-2cmt-oral-comb-blockClV | 73,626 | ~27k (estimated) | 884,111 |
| 12 | Fitter E-2cmt-oral-tlag-comb | 74,580 | ~25k (estimated) | 958,691 |
| 13 | Fitter G-2cmt-oral-comb-etaV2 | 74,374 | ~28k (estimated) | 1,033,065 |
| 14 | Fitter F-2cmt-transit3-comb | 74,088 | ~25k (estimated) | 1,107,153 |
| 15 | Fitter L-1cmt-transit3-comb | 73,313 | ~25k (estimated) | 1,180,466 |
| 16 | Fitter F2-2cmt-transit3-comb-pert (§5a) | 74,448 | ~27k (estimated) | 1,254,914 |
| 17 | Fitter J-2cmt-transit3-comb-blockClV | 74,048 | ~25k (estimated) | 1,328,962 |
| 18 | Fitter K2-1cmt-transit3-linmm-comb | 75,118 | ~27k (estimated) | 1,404,080 |
| 19 | Fitter M-2cmt-transit2-comb-blockClV | 73,902 | ~25k (estimated) | 1,477,982 |
| 20 | Fitter N-2cmt-transit5-comb-blockClV | 73,861 | ~25k (estimated) | 1,551,843 |
| 21 | Fitter J2-2cmt-transit3-comb-blockClV-pert (§5a) | 73,530 | ~25k (estimated) | 1,625,373 |
| 22 | Fitter O-2cmt-transit4-comb-blockClV | 74,003 | ~25k (estimated) | 1,699,376 |
| 23 | Fitter P-2cmt-transit7-comb-blockClV | 74,500 | ~35k (estimated) | 1,773,876 |
| 24 | Fitter N2-2cmt-transit5-comb-blockClV-pert (§5a) | 73,103 | ~27k (estimated) | 1,846,979 |
| 25 | Fitter Q-2cmt-oral-tlagiiv-comb-blockClV | 73,964 | ~25k (estimated) | 1,920,943 |
| 26 | Fitter O2-2cmt-transit4-comb-blockClV-pert (§5a) | 74,010 | ~30k (estimated) | 1,994,953 |
| 27 | Fitter QS-...-ongrid (T5 sensitivity) | 73,291 | ~30k (estimated) | 2,068,244 |
| 28 | Fitter R-1cmt-oral-tlagiiv-comb-blockClV | 73,371 | ~22k (estimated) | 2,141,615 |
| 29 | Fitter Q2-...-pert (§5a) | 74,233 | ~28k (estimated) | 2,215,848 |
| 30 | Fitter Q3-...-pertomega (§5a, 2nd start) | 74,240 | ~38k (estimated) | 2,290,088 |
| 31 | Diagnostics + VPC Q-2cmt-oral-tlagiiv-comb-blockClV | 142,072 | ~75k (estimated) | 2,432,160 |
| 32 | Selection review (step 4a, text-only) | 60,767 | not requested | 2,492,927 |
| 33 | Fitter Q4-...-pertnear (§4a #1) | 73,167 | ~24k (estimated) | 2,566,094 |
| 34 | Fitter S-2cmt-oral-tlag-comb-blockClV (§4a #2) | 73,917 | ~30k (estimated) | 2,640,011 |
| 35 | Fitter R2-...-qstart (§4a #5) | 73,919 | ~25k (estimated) | 2,713,930 |

**Grand total of harness-measured sub-agent tokens: 2,713,930** over 35 dispatches (1 EDA, 1
structure-proposer, 27 fitters, 3 diagnostics, 1 selection review; 2 numbers above are per-dispatch
harness figures and reconcile to the -SubagentTokens value passed on the synthesis and output_files
trail rows). tokens_trail.csv output_files cumulative = 90,657,001 = main-thread 87,943,071 +
sub-agents 2,713,930; that is run_meta.yaml:tokens_total as-is. Self-reports are best-effort worker
estimates, shown for comparison only and never summed. Scope: complete (every dispatch's harness
figure recorded as it completed).
