# Token trail note — orchestrator-workers / dataset1-r3 (RsNLME, replicate 3)

Run start (wall clock): 2026-11-10T04:07:15-08:00. git_commit at directory creation: 808dffa.

Per-dispatch sub-agent tokens. `harness_subagent_tokens` is the harness-measured figure that arrived
with each dispatch's completion (the only figure summed into the trail, methodology 2026-09-16).
`self_report` is the worker's own `## Token usage` line, kept as a sanity check only.

| # | dispatch | harness_subagent_tokens | self_report | running_total |
|---|---|---|---|---|
| 1 | EDA worker | 150667 | ~165k (140k in + 25k out, estimate) | 150667 |
| 2 | structure-proposer (text-only; its 1 tool use = the hand-back call) | 55910 | ~16.3k (estimate) | 206577 |
| 3 | fitter A-1cmt-iv-prop | 76510 | ~30k (estimate) | 283087 |
| 4 | fitter D-1cmt-iv-logadd | 76557 | ~25k (estimate) | 359644 |
| 5 | fitter B-2cmt-iv-prop-blk | 77846 | ~25k (estimate) | 437490 |
| 6 | fitter C-1cmt-iv-lmm-prop | 77367 | ~25k (estimate) | 514857 |
| 7 | diagnostics A-1cmt-iv-prop | 70622 | ~30k (estimate) | 585479 |
| 8 | diagnostics C-1cmt-iv-lmm-prop | 79978 | ~40k (estimate) | 665457 |
| 9 | diagnostics B-2cmt-iv-prop-blk | 72283 | ~38k (estimate) | 737740 |
| 10 | diagnostics D-1cmt-iv-logadd | 74668 | ~30k (estimate) | 812408 |
| 11 | fitter E-1cmt-iv-comb | 77238 | ~25k (estimate) | 889646 |
| 12 | fitter F-1cmt-iv-lmm-comb | 79565 | ~25k (estimate) | 969211 |
| 13 | fitter G-1cmt-iv-prop-blk | 78155 | ~30k (estimate) | 1047366 |
| 14 | diagnostics VPC/QPC finalist C (200 rep) | 69446 | ~35k (estimate) | 1116812 |
| 15 | diagnostics VPC/QPC finalist A (200 rep) | 95883 | ~45k (estimate) | 1212695 |
| 16 | selection review (step 4a, text-only; 1 tool use = hand-back) | 55241 | n/a | 1267936 |

**Grand total of harness-measured sub-agent tokens: 1,267,936** across 16 dispatches (EDA 1, proposer 1,
fitters 7, diagnostics 4, finalist VPC diagnostics 2, step-4a review 1). This equals the `subagents=`
component the trail helper folded into every row from `synthesis` onward. Self-reports are best-effort
estimates, listed for comparison only; they sum to roughly 0.6 M and understate the measured figure about
2-fold. `run_meta.yaml:tokens_total` is the `output_files` row's `cumulative_tokens` taken as is
(main-thread transcript + sub-agents). Nothing else is added to it. tokens_scope: complete. Every dispatch's
harness figure was recorded when it completed.
