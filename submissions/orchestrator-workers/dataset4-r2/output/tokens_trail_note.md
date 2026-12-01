# Token trail note — orchestrator-workers / dataset4-r2

Harness-measured `subagent_tokens` per worker dispatch (total-only); self-reports listed for comparison only.

| # | dispatch | harness subagent_tokens | self-report | running total |
|---|---|---|---|---|
| 1 | EDA worker | 130198 | ~90-105k (est.) | 130198 |
| 2 | Structure-proposer (text-only) | 55151 | ~16.3k (est.) | 185349 |
| 3 | Fitter C-1cmt-oral-tlag-comb (+pert) | 79582 | ~30k (est.) | 264931 |
| 4 | Fitter D-1cmt-oral-comb-noetaka (+pert) | 78638 | ~45k (est.) | 343569 |
| 5 | Fitter A-1cmt-oral-comb (+pert) | 79193 | ~35k (est.) | 422762 |
| 6 | Fitter B-2cmt-oral-comb (+pert) | 78848 | ~40k (est.) | 501610 |
| 7 | Diagnostics A-1cmt-oral-comb | 78351 | ~50k (est.) | 579961 |
| 8 | Diagnostics B-2cmt-oral-comb | 81820 | ~44k (est.) | 661781 |
| 9 | Diagnostics D-1cmt-oral-comb-noetaka | 81039 | ~39k (est.) | 742820 |
| 10 | Fitter E-2cmt-oral-tlag-comb (+pert) | 79536 | ~35k (est.) | 822356 |
| 11 | Fitter G-2cmt-oral-comb-blockClV (+pert) | 80171 | ~30k (est.) | 902527 |
| 12 | Fitter F-2cmt-oral-comb-etaV2 (+pert) | 79844 | ~28k (est.) | 982371 |
| 13 | Fitter H-2cmt-transit3-comb (+pert) | 79750 | ~28k (est.) | 1062121 |
| 14 | Diagnostics F-2cmt-oral-comb-etaV2 | 85267 | ~49k (est.) | 1147388 |
| 15 | Diagnostics G-2cmt-oral-comb-blockClV | 82213 | ~45k (est.) | 1229601 |
| 16 | Diagnostics H-2cmt-transit3-comb | 104160 | ~49k (est.) | 1333761 |
| 17 | Diagnostics E-2cmt-oral-tlag-comb | 77849 | ~45k (est.) | 1411610 |
| 18 | Fitter I-2cmt-transit3-comb-blockClV (+pert) | 78818 | ~25k (est.) | 1490428 |
| 19 | Fitter J-1cmt-transit3-comb-blockClV (+pert) | 81814 | ~30k (est.) | 1572242 |
| 20 | Fitter K-1cmt-transit3-linmm-comb-blockClV (+pert) | 81519 | ~40k (est.) | 1653761 |
| 21 | Fitter L-2cmt-transit5-comb-blockClV (+pert) | 80774 | ~49k (est.) | 1734535 |
| 22 | Fitter N-2cmt-transit5-comb (single fit) | 77695 | ~28k (est.) | 1812230 |
| 23 | Fitter M-2cmt-transit4-comb-blockClV (single fit) | 62554 | ~25k (est.) | 1874784 |
| 24 | Fitter M-pert (perturbed confirmation) | 75382 | ~22k (est.) | 1950166 |
| 25 | Diagnostics+VPC M-2cmt-transit4-comb-blockClV | 90146 | ~51k (est.) | 2040312 |
| 26 | Diagnostics+VPC I-2cmt-transit3-comb-blockClV | 93314 | ~51k (est.) | 2133626 |
| 27 | Selection review (text-only, step 4a) | 56085 | n/a | 2189711 |
| 28 | Fitter O-1cmt-transit4-comb-blockClV (+pert) | 78848 | ~35k (est.) | 2268559 |

**Grand total (harness-measured subagent_tokens, 28 dispatches): 2,268,559** — reconciles to the `-SubagentTokens` value passed on the `synthesis` / `output_files` trail rows.

Notes:
- Self-reports are worker estimates only (never summed). Here they understate the harness figure by roughly 2x on every dispatch (skill text and re-sent context are not counted by the workers).
- No worker was dispatched after the selection review except fitter O. The 1000-replicate VPC on M and all output-writing steps ran on the main thread and are in the trail's main-thread component.
- `tokens_trail.csv` cumulative = main-thread transcript total (token_usage.py, includes cache reads) + this grand total.
