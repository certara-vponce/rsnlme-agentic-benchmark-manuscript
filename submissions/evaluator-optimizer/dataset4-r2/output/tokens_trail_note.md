# tokens_trail_note — dataset4 evaluator-optimizer (RsNLME, replicate 2)

Main-thread figure: `tokens_trail.csv` `output_files` row, cumulative_tokens = **42,431,408**
(append_token_row.ps1, session transcript; sub-agent turns are not in it).

Sub-agent usage — harness-measured `subagent_tokens` from each dispatch's completion notification
(no worker self-reports were requested or summed):

| Dispatch | Agent | Harness subagent_tokens | Counted |
|---|---|---|---|
| Iteration 1 Generator (fresh spawn) | Generator 1 | 53,701 | 53,701 |
| Iteration 1 Evaluator (spawn) | persistent Evaluator | 68,838 (cumulative) | — |
| Iteration 2 Generator (fresh spawn) | Generator 2 | 55,577 | 55,577 |
| Iteration 2 Evaluator (SendMessage resume) | persistent Evaluator | 81,618 (cumulative) | — |
| Iteration 3 Generator (fresh spawn) | Generator 3 | 54,683 | 54,683 |
| Iteration 3 Evaluator (SendMessage resume) | persistent Evaluator | **103,804 (cumulative, final)** | 103,804 |

Semantics: the persistent Evaluator is one agent resumed by SendMessage, so its successive
notifications are running totals against the same task id (68,838 -> 81,618 -> 103,804); only its
**final** notification is counted, once.

Sub-agent total: 53,701 + 55,577 + 54,683 + 103,804 = **267,765**

**tokens_total = 42,431,408 + 267,765 = 42,699,173** | tokens_scope: **complete** (every sub-agent
dispatch recorded from harness measurements).
