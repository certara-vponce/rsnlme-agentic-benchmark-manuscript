# Sub-agent token ledger — orchestrator-workers / dataset4-r8

Figures are the harness-measured `subagent_tokens` reported with each dispatch's completion
(total only; not split in/out). Worker self-reports are listed for comparison only and are
never summed. `tokens_trail.csv` cumulative = main-thread transcript total + running sum below.

| # | Dispatch | harness subagent_tokens | self-report (comparison) | running sum |
|---|---|---|---|---|
| 1 | EDA worker | 140,739 | ~95k in + ~17k out (estimate) | 140,739 |
| 2 | Structure-proposer (text-only) | 56,641 | ~5.5k in + ~2.3k out | 197,380 |
| 3 | Fitter A-1cmt-oral-tlag-comb | 73,618 | ~25k | 270,998 |
| 4 | Fitter C-2cmt-oral-tlag-comb | 72,935 | ~25k | 343,933 |
| 5 | Fitter E-1cmt-oral-tlag-comb-etatlag | 73,665 | ~25k | 417,598 |
| 6 | Fitter D-1cmt-transit3-comb | 73,004 | ~30k | 490,602 |
| 7 | Fitter B-1cmt-oral-comb | 73,216 | ~27k | 563,818 |
| 8 | Diagnostics C-2cmt-oral-tlag-comb | 84,772 | ~45k in + ~6k out | 648,590 |
| 9 | Diagnostics D-1cmt-transit3-comb | 80,476 | ~40k in + ~4k out | 729,066 |
| 10 | Diagnostics B-1cmt-oral-comb | 79,866 | ~35k | 808,932 |
| 11 | Diagnostics E-1cmt-oral-tlag-comb-etatlag | 87,444 | ~30k in + ~6k out | 896,376 |
| 12 | Fitter F-2cmt-oral-tlag-comb-etatlag | 73,896 | ~25k | 970,272 |
| 13 | Fitter G-2cmt-transit3-comb | 75,079 | ~28k | 1,045,351 |
| 14 | Fitter F2-2cmt-oral-tlag-comb-etatlag-pert | 71,793 | ~25k | 1,117,144 |
| 15 | Fitter I-2cmt-oral-tlag-comb-etatlag-blockclv | 74,241 | ~28k | 1,191,385 |
| 16 | Fitter H-2cmt-oral-tlag-comb-etatlag-etav2 | 74,506 | ~23k | 1,265,891 |
| 17 | Diagnostics F-2cmt-oral-tlag-comb-etatlag | 86,507 | ~28k in + ~7k out | 1,352,398 |
| 18 | Confirmation re-fit batch (B2,C2,D2,E2,F3,H2,I2) | 89,517 | ~30k | 1,441,915 |
| 19 | Fitter batch (I3, J x2, K) | 84,514 | ~30k | 1,526,429 |
| 20 | Fitter batch (K2, K3) | 81,214 | ~25k | 1,607,643 |
| 21 | Selection review (step 4a, text-only) | 58,478 | n/a | 1,666,121 |
| 22 | Diagnostics + 1000-rep VPC/QPC K2 | 108,235 | not stated | 1,774,356 |
| 23 | Fitter L-1cmt-seq-comb-etaka-etadur (step-4a extension) | 73,231 | ~27k | 1,847,587 |

**Grand total (harness-measured subagent_tokens, 23 dispatches): 1,847,587.** Self-reports above are
best-effort estimates by the workers and are listed for comparison only; they are not summed.
`tokens_trail.csv` folds this running sum into every row's cumulative total
(main-thread transcript total + harness subagent total), so `run_meta.yaml:tokens_total` is the
trail's final `cumulative_tokens` as-is.
