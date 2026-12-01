# Sub-agent token tally — orchestrator-workers / dataset1-r1 (RsNLME)

Harness-measured `subagent_tokens` per dispatch (methodology 2026-09-16). Self-reports are shown
for comparison only and are never summed.

| # | dispatch | harness subagent_tokens | self-report | running total |
|---|---|---|---|---|
| 1 | eda_worker | 159740 | ~95000 | 159740 |
| 2 | structure_proposer | 56445 | ~11700 | 216185 |
| 3 | fit A-1cmt-iv-prop | 75744 | ~35000 | 291929 |
| 4 | fit B-2cmt-iv-prop | 76002 | ~25000 | 367931 |
| 5 | fit E-1cmt-iv-comb | 76627 | ~30000 | 444558 |
| 6 | fit D-1cmt-iv-linmm-prop | 76447 | ~35000 | 521005 |
| 7 | fit C-1cmt-iv-logadd | 77603 | ~30000 | 598608 |
| 8 | diagnose A-1cmt-iv-prop | 70025 | ~30000 | 668633 |
| 9 | diagnose E-1cmt-iv-comb | 59548 | n/a (3 tool calls) | 728181 |
| 10 | diagnose B-2cmt-iv-prop | 63618 | n/a (4 tool calls) | 791799 |
| 11 | fit A-1cmt-iv-prop-pert | 74556 | n/a | 866355 |
| 12 | fit C-1cmt-iv-logadd-pert | 75304 | n/a | 941659 |
| 13 | fit F-1cmt-iv-prop-blkClV | 74840 | n/a | 1016499 |
| 14 | fit D-1cmt-iv-linmm-prop-pert | 75566 | ~35-40k | 1092065 |
| 15 | diagnose C-1cmt-iv-logadd | 81955 | ~40000 | 1174020 |
| 16 | diagnose D-1cmt-iv-linmm-prop | 74475 | n/a | 1248495 |
| 17 | vpc200 D-1cmt-iv-linmm-prop | 67951 | n/a | 1316446 |
| 18 | vpc200 A-1cmt-iv-prop | 68417 | n/a | 1384863 |
| 19 | selection review (4a) | 54047 | n/a | 1438910 |
| 20 | fit I-1cmt-iv-comb-add01 | 75711 | n/a | 1514621 |
| 21 | fit J-1cmt-iv-prop-blkClV-pert | 61631 | n/a | 1576252 |
| 22 | fit G-2cmt-iv-prop-fastQ | 76001 | n/a | 1652253 |
| 23 | fit H-1cmt-iv-linmm-logadd | 60730 | n/a | 1712983 |
| 24 | vpc1000 A-1cmt-iv-prop (final) | 69602 | n/a | 1782585 |

**Grand total (harness-measured subagent_tokens, 24 dispatches): 1,782,585**, equal to the `subagents=`
figure folded into the `output_files` trail row. Every dispatch's figure is the harness
`<subagent_tokens>` value from its completion notification. Worker self-reports are shown only for
comparison; they are best-effort estimates, often missing, and never summed.
`run_meta.yaml:tokens_total` (44,435,939) is the `output_files` row's cumulative_tokens as-is, i.e.
main-thread transcript total + the subagent total above. The subagent figure is not added a second
time. tokens_scope: complete (every dispatch has a harness-measured figure).
