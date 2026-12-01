# Sub-agent token ledger — evaluator-optimizer / dataset1-r3

Figures are the harness-measured `subagent_tokens` from each dispatch's completion notification
(not worker self-reports). The persistent Evaluator is one agent resumed by SendMessage, so its
notifications are running totals: only its FINAL notification is counted, once.

| # | Role | Iteration | Dispatch | subagent_tokens (harness) | Counted |
|---|---|---|---|---|---|
| 1 | Generator (fresh) | 1 | Agent spawn | 54,678 | yes |
| 2 | Evaluator (persistent) | 1 | Agent spawn | 76,198 (running total) | no — superseded by its final notification |
| 3 | Generator (fresh) | 2 | Agent spawn | 55,904 | yes |
| 4 | Evaluator (persistent, resumed via SendMessage) | 2 | SendMessage resume — FINAL notification | 98,193 (cumulative over iter 1 + iter 2) | yes |

Semantics applied: the Evaluator's notifications are running totals against one task id (76,198 after
iteration 1 -> 98,193 after iteration 2). Only the final value, 98,193, is counted, once.

| Component | Tokens |
|---|---|
| Generators (iter 1 + iter 2) | 110,582 |
| Evaluator (final cumulative) | 98,193 |
| **Sub-agent total** | **208,775** |
| Main thread — tokens_trail.csv `output_files` cumulative_tokens | 41,033,379 |
| **tokens_total (run_meta.yaml)** | **41,242,154** |

All three sub-agent dispatches were polled from harness notifications as they completed -> tokens_scope: complete.
The trail's `final_submission` row (appended after scoring) is not fed back into tokens_total.
