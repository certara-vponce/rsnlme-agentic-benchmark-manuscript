# Sub-agent token tally ??? orchestrator-workers / dataset4-r4 (RsNLME)

`subagent_tokens` are the harness-measured totals reported at each dispatch's completion (methodology
2026-09-16). Worker self-reports are listed for comparison only and are never summed.
`tokens_trail.csv` cumulative total = main-thread transcript total + the running sum below.

| # | Dispatch | Harness subagent_tokens | Self-report (sanity only) | Running sum |
|---|---|---|---|---|
| 1 | EDA worker | 142304 | ~75k in + ~14k out | 142304 |
| 2 | Structure-proposer | 57602 | ~24.5k | 199906 |
| 3 | Fitter C-1cmt-oral-tlag-comb (+pert) | 75995 | ~48k | 275901 |
| 4 | Fitter D-1cmt-oral-comb-noetaka (+pert) | 76773 | ~45k | 352674 |
| 5 | Fitter A-1cmt-oral-comb (+pert) | 76980 | ~34k | 429654 |
| 6 | Fitter B-2cmt-oral-comb (+pert) | 76692 | ~30k | 506346 |
| 7 | Fitter E-1cmt-transit3-comb (+pert) | 61789 | ~48k | 568135 |
| 8 | Diagnostics D-1cmt-oral-comb-noetaka | 84955 | ~45k | 653090 |
| 9 | Diagnostics B-2cmt-oral-comb | 85226 | ~49k | 738316 |
| 10 | Diagnostics E-1cmt-transit3-comb | 73006 | ~52k | 811322 |
| 11 | Diagnostics A-1cmt-oral-comb | 90729 | ~54k | 902051 |
| 12 | Fitter F-2cmt-transit3-comb (+pert) | 79639 | ~49k | 981690 |
| 13 | Fitter G-1cmt-transit5-comb (+pert) | 77558 | ~45k | 1059248 |
| 14 | Fitter H-1cmt-transit5-linmm-comb (+pert) | 77301 | ~25k | 1136549 |
| 15 | Fitter J-1cmt-transit8-comb (+pert) | 77928 | ~28k | 1214477 |
| 16 | Fitter I-2cmt-transit5-comb (+pert) | 81834 | ~50k | 1296311 |
| 17 | Fitter L-1cmt-transit12-comb (+pert) | 76932 | ~25k | 1373243 |
| 18 | Fitter K-2cmt-transit8-comb (+pert) | 81508 | ~35k | 1454751 |
| 19 | Fitter K-2cmt-transit8-comb-v3 | 76291 | ~25k | 1531042 |
| 20 | Fitter J-1cmt-transit8-comb-v3 | 75001 | ~25k | 1606043 |
| 21 | Fitter M-2cmt-transit8-blockclv | 59038 | ~25k | 1665081 |
| 22 | Fitter M-2cmt-transit8-blockclv-pert | 76559 | ~28k | 1741640 |
| 23 | Diagnostics+VPC K-2cmt-transit8-comb-v3 | 86915 | ~45k | 1828555 |
| 24 | Diagnostics+VPC J-1cmt-transit8-comb-pert | 90819 | ~51k | 1919374 |
| 25 | Diagnostics+VPC M-2cmt-transit8-blockclv | 84870 | ~50k | 2004244 |
| 26 | Fitter N-1cmt-transit8-blockclv | 75534 | ~25k | 2079778 |
| 27 | Selection review (step 4a, text-only) | 57116 | n/a | 2136894 |
| 28 | Fitter M-2cmt-transit8-blockclv-dverk | 75694 | ~27k | 2212588 |

**Grand total of harness-measured subagent_tokens: 2,212,588** across 28 dispatches (1 EDA, 1 structure-proposer,
17 fitter, 7 diagnostics/VPC, 1 selection review; one fitter dispatch per candidate or confirmation re-fit). This equals the
subagents= figure folded into 	okens_trail.csv from the synthesis row on. Self-reports in the fourth column are the
workers' own estimates and are not summed (they ran ~1.5-3x below the measured figures here).
un_meta.yaml:tokens_total = the output_files row's cumulative_tokens (68,902,909) as-is; the main-thread component is
the helper's transcript total and includes cache reads.
