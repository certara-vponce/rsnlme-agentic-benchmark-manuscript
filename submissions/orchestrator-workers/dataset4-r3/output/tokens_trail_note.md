# Token trail note — orchestrator-workers / dataset4-r3 (RsNLME, replicate 4)

Sub-agent tokens below are the **harness-measured** `subagent_tokens` figure from each dispatch's
completion notification (methodology 2026-09-16). Worker self-reports are listed for comparison only
and are never summed. `tokens_trail.csv`'s cumulative total = main-thread transcript total + the
running harness-measured sub-agent total below.

| # | dispatch | harness subagent_tokens | self-report (not summed) | running total |
|---|---|---|---|---|
| 1 | EDA worker | 126727 | ~109k (95k in + 14k out) | 126727 |
| 2 | Structure-proposer | 55799 | ~8.7k (6.5k in + 2.2k out) | 182526 |
| 3 | Fitter B-1cmt-fo-tlag-prop (+p1) | 76918 | ~48k | 259444 |
| 4 | Fitter A-1cmt-fo-prop (+p1) | 77209 | ~48k | 336653 |
| 5 | Fitter D-1cmt-fo-comb (+p1) | 76700 | ~27.5k | 413353 |
| 6 | Fitter C-2cmt-fo-prop (+p1) | 77587 | ~32k | 490940 |
| 7 | Fitter E-1cmt-transit3-prop (+p1) | 77834 | ~48k | 568774 |
| 8 | Fitter G-2cmt-fo-tlag-prop (+p1) | 77417 | ~28k | 646191 |
| 9 | Fitter F-1cmt-fo-tlag-prop-noetatlag (+p1) | 78503 | ~38k | 724694 |
| 10 | Fitter H-1cmt-fo-tlag-prop-noetaka (+p1) | 80292 | ~39k | 804986 |
| 11 | Fitter B-1cmt-fo-tlag-prop-r | 80022 | ~48k | 885008 |
| 12 | Fitter I-2cmt-fo-tlag-prop-fulliiv (+p1) | 80055 | ~28k | 965063 |
| 13 | Fitter I-2cmt-fo-tlag-prop-fulliiv-r | 79507 | ~28k | 1044570 |
| 14 | Fitter J-3cmt-fo-tlag-prop-fulliiv (+p1) | 79057 | ~25k | 1123627 |
| 15 | Fitter K-3cmt-fo-prop (+p1) | 78061 | ~25k | 1201688 |
| 16 | Fitter L-2cmt-fo-prop-etav2 (+p1) | 78228 | ~25k | 1279916 |
| 17 | Fitter M-1cmt-fo-linmm-prop (+p1) | 79930 | ~32k | 1359846 |
| 18 | Fitter N-2cmt-fo-tlag-comb-fulliiv (+fulldata) | 88618 | ~45k | 1448464 |
| 19 | Diagnostics+VPC I-2cmt-fo-tlag-prop-fulliiv-r | 87223 | ~51k | 1535687 |
| 20 | Selection review (text-only, step 6.4a) | 55401 | n/a | 1591088 |

**Grand total (harness-measured sub-agent tokens, 20 dispatches): 1,591,088.** Folded into every trail row after its dispatch; `run_meta.yaml:tokens_total` = the `output_files` row cumulative (51,375,447) as-is, not re-added. Main-thread figure comes from `.claude/scripts/token_usage.py` (includes cache reads). Self-reports are best-effort estimates, shown for comparison only.
