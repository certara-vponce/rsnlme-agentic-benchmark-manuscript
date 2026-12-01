# Token trail note — orchestrator-workers / dataset3-r1 (RsNLME, v7)

One row per worker dispatch. `subagent_tokens` is the harness-measured figure reported with each
dispatch's completion (authoritative, methodology 2026-09-16); the worker self-report is a sanity
check only and is never summed.

| # | dispatch | subagent_tokens (harness) | self-report | running total |
|---|---|---|---|---|
| 1 | EDA worker | 196216 | ~150000 | 196216 |
| 2 | structure-proposer (text-only) | 56827 | ~11000 | 253043 |
| 3 | fitter C-1cmt-transit-lin-ltbs | 79806 | ~25000 | 332849 |
| 4 | fitter E-2cmt-lag-lin-ltbs | 77639 | ~25000 | 410488 |
| 5 | fitter A-1cmt-lag-lin-ltbs | 78048 | ~25000 | 488536 |
| 6 | fitter B-1cmt-lag-mm-ltbs | 85064 | ~35000 | 573600 |
| 7 | diagnostics E-2cmt-lag-lin-ltbs | 71792 | ~28000 | 645392 |
| 8 | diagnostics C-1cmt-transit-lin-ltbs | 74417 | ~30000 | 719809 |
| 9 | diagnostics B-1cmt-lag-mm-ltbs | 88614 | ~45000 | 808423 |
| 10 | diagnostics A-1cmt-lag-lin-ltbs | 83969 | ~51000 | 892392 |
| 11 | fitter H-1cmt-transit-lin-ltbs-noetaV | 78529 | ~28000 | 970921 |
| 12 | fitter F-1cmt-transit-mm-ltbs-noetaV | 82751 | ~45000 | 1053672 |
| 13 | fitter H2-...-pert (confirmation) | 76895 | ~38000 | 1130567 |
| 14 | fitter D-1cmt-transit-linmm-ltbs | 91180 | ~45000 | 1221747 |
| 15 | diagnostics F-1cmt-transit-mm-ltbs-noetaV | 81294 | ~52000 | 1303041 |
| 16 | diagnostics D-1cmt-transit-linmm-ltbs | 89978 | ~51000 | 1393019 |
| 17 | fitter G-1cmt-transit-linmm-ltbs-noetaV | 82295 | ~49000 | 1475314 |
| 18 | fitter F2-...-pert (confirmation) | 82018 | ~49000 | 1557332 |
| 19 | diagnostics+VPC200 G (finalist) | 105047 | ~68000 | 1662379 |
| 20 | diagnostics+VPC200 F (finalist) | 92076 | ~51000 | 1754455 |
| 21 | fitter G2-...-pert (confirmation) | 86262 | ~51000 | 1840717 |
| 22 | selection review (text-only, step 4a) | 53473 | n/a | 1894190 |
| 23 | fitter S fulldata (sensitivity) | 79448 | ~39000 | 1973638 |
| 24 | fitter J-1cmt-fo-linmm-ltbs-noetaV | 81205 | ~39000 | 2054843 |
| 25 | fitter I-1cmt-transit-linmm-ltbs-etaVmax | 84891 | ~49000 | 2139734 |
| 26 | diagnostics I-1cmt-transit-linmm-ltbs-etaVmax | 87060 | ~60000 | 2226794 |
| 27 | fitter I2-...-etaVmax-pert (confirmation) | 81737 | n/a | 2308531 |
| 28 | fitter K-2cmt-transit-linmm-ltbs-noetaV | **not captured** (worker stopped by coordinator while the engine was in its SE step; no harness figure returned) | n/a | 2308531 |

**Grand total of harness-measured worker tokens: 2,308,531** (27 of 28 dispatches), equal to the
`subagents` component the token-trail helper folded into the `synthesis` and `output_files` rows.
These are harness measurements, not self-reports; the self-report column is a sanity check only.
Because dispatch 28 is unmeasured, `run_meta.yaml:tokens_scope` is `partial`.
