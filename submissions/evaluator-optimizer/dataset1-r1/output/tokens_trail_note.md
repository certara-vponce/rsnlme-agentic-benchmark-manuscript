# Token accounting note — evaluator-optimizer, dataset1, RsNLME replicate 2

Main thread: `tokens_trail.csv` `output_files` row, cumulative_tokens = **39,614,624**. The helper reads the session transcript only, so this figure is main-thread only.

Sub-agent dispatches, harness-measured `subagent_tokens` from each completion notification (no worker self-reports were requested):

| dispatch | role | iteration | subagent_tokens | counted |
|---|---|---|---|---|
| Generator (fresh spawn) | Generator | 1 | 53,873 | yes |
| Evaluator (spawn) | Evaluator | 1 | 75,131 | no — superseded by the cumulative figure below |
| Evaluator (same agent, resumed via SendMessage) | Evaluator | 1 addendum | 86,073 | yes — FINAL cumulative notification |

The persistent Evaluator was resumed once, so its notifications are running totals against the same task id. Only its final notification (86,073) is counted; adding 75,131 on top would double-count.

Sub-agent total: 53,873 + 86,073 = **139,946**

**tokens_total = 39,614,624 + 139,946 = 39,754,570** (tokens_scope: complete; every sub-agent dispatch was polled and recorded).
The `final_submission` trail row is appended after scoring and is not fed back into run_meta.
