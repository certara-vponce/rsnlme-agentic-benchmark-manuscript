# Token trail note â€” orchestrator-workers / dataset4-r10

Per-dispatch harness-measured `subagent_tokens` (the figure folded into `tokens_trail.csv`).
Worker self-reports are listed for comparison only and are never summed.

| # | Dispatch | harness subagent_tokens | self-report | running total |
|---|---|---|---|---|
| 1 | EDA worker | 149176 | ~175000 | 149176 |
| 2 | Structure-proposer | 56476 | ~12100 | 205652 |
| 3 | Fitter D-1cmt-oral-tlag-comb | 73147 | ~22000 | 278799 |
| 4 | Fitter B-2cmt-oral-comb | 73716 | ~38000 | 352515 |
| 5 | Fitter C-1cmt-oral-comb-noetaka | 73622 | ~32000 | 426137 |
| 6 | Fitter A-1cmt-oral-comb | 73524 | ~47500 | 499661 |
| 7 | Diagnostics A-1cmt-oral-comb | 81871 | ~51000 | 581532 |
| 8 | Diagnostics C-1cmt-oral-comb-noetaka | 82692 | ~50000 | 664224 |
| 9 | Diagnostics D-1cmt-oral-tlag-comb | 71346 | ~51000 | 735570 |
| 10 | Diagnostics B-2cmt-oral-comb | 86456 | ~55000 | 822026 |
| 11 | Fitter E-1cmt-transit3-comb | 73760 | ~25000 | 895786 |
| 12 | Fitter F-2cmt-transit3-comb | 73919 | ~33000 | 969705 |
| 13 | Fitter J-2cmt-transit5-comb | 73424 | ~28000 | 1043129 |
| 14 | Diagnostics F-2cmt-transit3-comb | 87732 | ~45000 | 1130861 |
| 15 | Diagnostics E-1cmt-transit3-comb | 84121 | ~50000 | 1214982 |
| 16 | Fitter G-2cmt-transit3-comb-etaV2 | 73914 | ~30000 | 1288896 |
| 17 | Fitter I-2cmt-transit2-comb | 73392 | ~28000 | 1362288 |
| 18 | Fitter H-2cmt-transit3-comb-blockClV | 74019 | ~28000 | 1436307 |
| 19 | Fitter L-2cmt-transit5-comb-blockClV | 74110 | ~27000 | 1510417 |
| 20 | Fitter M-2cmt-transit7-comb-blockClV | 75299 | ~30000 | 1585716 |
| 21 | Fitter K-1cmt-transit3-linmm-comb | 73945 | ~28000 | 1659661 |
| 22 | Fitter N-1cmt-transit5-comb-blockClV | 73808 | ~28000 | 1733469 |
| 23 | Fitter P-1cmt-transit10-comb-blockClV | 73456 | ~37000 | 1806925 |
| 24 | Fitter O-1cmt-transit7-comb-blockClV | 74411 | ~27000 | 1881336 |
| 25 | Diagnostics O-1cmt-transit7-comb-blockClV | 84861 | ~45000 | 1966197 |
| 26 | Fitter H-2cmt-transit3-comb-blockClV-p1 | 72292 | ~24000 | 2038489 |
| 27 | Fitter O-1cmt-transit7-comb-blockClV-p1 | 72520 | ~22500 | 2111009 |
| 28 | Fitter M-2cmt-transit7-comb-blockClV-p1 | 75378 | ~25000 | 2186387 |
| 29 | Diagnostics H-2cmt-transit3-comb-blockClV | 89405 | ~51000 | 2275792 |
| 30 | Fitter Q-2cmt-transit4-comb-blockClV | 73863 | ~35000 | 2349655 |
| 31 | Fitter R-2cmt-transit6-comb-blockClV | 75768 | ~33000 | 2425423 |
| 32 | Fitter O-1cmt-transit7-comb-blockClV-p2 | 73346 | ~33000 | 2498769 |
| 33 | Fitter Q-2cmt-transit4-comb-blockClV-p1 | 72511 | ~27000 | 2571280 |
| 34 | Diagnostics+VPC O-1cmt-transit7-comb-blockClV-p1 | 82364 | ~45000 | 2653644 |
| 35 | Diagnostics+VPC Q-2cmt-transit4-comb-blockClV | 115733 | ~51000 | 2769377 |
| 36 | Fitter S-2cmt-transit4-comb-blockClV-exclshift (sensitivity) | 75241 | ~32500 | 2844618 |
| 37 | Selection review (text-only, step 6.4a) | 56644 | n/a | 2901262 |
| 38 | Final VPC 1000 + diagnostics Q-2cmt-transit4-comb-blockClV-p1 | 93175 | ~45000 | 2994437 |
| 39 | Fitter T-1cmt-transit4-comb-blockClV (step-4a extension) | 73983 | ~27500 | 3068420 |

**Grand total harness-measured subagent_tokens: 3,068,420** across 39 dispatches (EDA 1, proposer 1, fitters 25, diagnostics 11, text-only selection review 1). This equals the subagent component of every trail row from 'synthesis' on. run_meta.yaml tokens_total = the 'output_files' trail row's cumulative_tokens (69648155) as-is; worker self-reports are best-effort estimates shown for comparison only and are not summed. Note: dispatch 35's harness figure arrived after a placeholder row and was corrected in place.
