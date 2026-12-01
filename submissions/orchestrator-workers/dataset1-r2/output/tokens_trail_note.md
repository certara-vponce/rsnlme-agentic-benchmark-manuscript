# Token trail note — orchestrator-workers / dataset1-r2 (RsNLME, replicate 2)

Run start (UTC): 2026-11-10T00:23:03Z. Commit at directory creation: 93aeb68.

`tokens_trail.csv` cumulative = main-thread transcript total + harness-measured `subagent_tokens`
(methodology 2026-09-16). Worker self-reports are listed for comparison only and are NOT summed.

| # | Dispatch | harness subagent_tokens | worker self-report | running total |
|---|---|---|---|---|
| 1 | EDA worker | 167,790 | ~167k | 167,790 |
| 2 | Structure-proposer (text-only) | 55,594 | ~11.8k | 223,384 |
| 3 | Fitter B-2cmt-iv-prop | 76,198 | ~42k | 299,582 |
| 4 | Fitter A-1cmt-iv-prop | 78,959 | ~33k | 378,541 |
| 5 | Fitter C-1cmt-iv-linmm-prop | 79,584 | ~48k | 458,125 |
| 6 | Fitter D-1cmt-iv-ltbs | 81,257 | ~49k | 539,382 |
| 7 | Fitter E-1cmt-iv-prop-blk | 64,371 | ~48k | 603,753 |
| 8 | Diagnostics A-1cmt-iv-prop | 71,436 | ~30k | 675,189 |
| 9 | Diagnostics C-1cmt-iv-linmm-prop | 79,137 | ~51k | 754,326 |
| 10 | Diagnostics D-1cmt-iv-ltbs | 71,421 | ~34k | 825,747 |
| 11 | Diagnostics E-1cmt-iv-prop-blk | 80,978 | ~34k | 906,725 |
| 12 | VPC200+QPC C-1cmt-iv-linmm-prop | 68,569 | ~35k | 975,294 |
| 13 | VPC200+QPC A-1cmt-iv-prop | 71,770 | ~45k | 1,047,064 |
| 14 | Fitter F-2cmt-iv-prop-dist (+p1) | 64,455 | ~25k | 1,111,519 |
| 15 | Selection review (text-only, step 4a) | 55,678 | n/a | 1,167,197 |
| 16 | Fitter G-1cmt-iv-comb | 76,742 | ~28k | 1,243,939 |
| 17 | VPC1000 A-1cmt-iv-prop (final) | 81,152 | ~34k | 1,325,091 |

**Grand total, harness-measured sub-agent tokens: 1,325,091 across 17 dispatches.** That equals the
`-SubagentTokens` value passed with the `output_files` trail row. `run_meta.yaml:tokens_total` is
40,198,127, the `output_files` row's cumulative (main thread 38,873,036 + sub-agents 1,325,091), taken
as-is. Worker self-reports are best-effort estimates, shown for comparison only and never summed.
Dispatches 3–7 were fired as one parallel batch (fitters A–E). Diagnostics workers were not dispatched
for B and G, which were unusable, or for F, whose degenerate fit reproduced A; their fitter reports
carried the figures.
