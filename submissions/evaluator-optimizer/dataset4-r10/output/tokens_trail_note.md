# Sub-agent token log — evaluator-optimizer dataset4-r10

`tokens_trail.csv` is main-thread only (Task sub-agents leave no records in the session transcript).
Each row below is the harness-measured `subagent_tokens` from the dispatch's completion notification,
recorded as the loop ran. The persistent Evaluator is one agent resumed by SendMessage, so its
notifications are running totals: only its **final** notification is counted.

| Dispatch | Agent | subagent_tokens (harness) | Counted |
|---|---|---|---|
| iter1 Generator | fresh spawn | 55,231 | yes |
| iter1 Evaluator | persistent (spawn) | 67,451 (running total) | superseded by later Evaluator total |
| iter2 Generator | fresh spawn | 62,888 | yes |
| iter2 Evaluator | persistent (SendMessage resume) | 88,034 (running total) | superseded by later Evaluator total |
| iter3 Generator | fresh spawn | 58,182 | yes |
| iter3 Evaluator | persistent (SendMessage resume; final notification) | 103,075 (running total) | **yes — counted once as the Evaluator total** |

Semantics applied: the persistent Evaluator's notifications (67,451 → 88,034 → 103,075) are running
totals against one task id; only the final 103,075 is counted. Generators are fresh spawns, each counted.

| Component | Tokens |
|---|---|
| Generators (55,231 + 62,888 + 58,182) | 176,301 |
| Evaluator (final cumulative notification) | 103,075 |
| **Sub-agent grand total** | **279,376** |
| Main thread, `tokens_trail.csv` `output_files` row `cumulative_tokens` | 53,933,272 |
| **`run_meta.yaml: tokens_total`** | **54,212,648** |

Every sub-agent dispatch (3 Generators, 1 persistent Evaluator) was recorded as it completed, so
`tokens_scope: complete`. The validation/scoring cost after the `output_files` row goes in the
`final_submission` trail row only and is not fed back into `tokens_total`.
