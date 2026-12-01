# Sub-agent token record — evaluator-optimizer, dataset4-r9

Harness-measured `subagent_tokens` from each dispatch's completion notification (not self-reports; none were requested).
The persistent Evaluator is one agent resumed via SendMessage; its notifications are cumulative running totals against the same task id, so only its FINAL notification is counted (semantics: count-final-once, never summed).

| Dispatch | Agent | subagent_tokens (harness) | Counted |
|---|---|---|---|
| iter1 Generator | fresh spawn | 55,428 | yes |
| iter1 Evaluator | persistent (spawn) | 66,793 | no — running total, superseded |
| iter2 Generator | fresh spawn | 63,129 | yes |
| iter2 Evaluator | persistent (SendMessage resume) | 87,294 | no — running total, superseded |
| iter3 Generator | fresh spawn | 57,873 | yes |
| iter3 Evaluator | persistent (SendMessage resume) — FINAL | 113,983 | yes |

**Sub-agent grand total:** 55,428 + 63,129 + 57,873 + 113,983 = **290,413**

**Main thread** (`tokens_trail.csv`, `output_files` row cumulative_tokens): 47,083,230

**tokens_total = 47,083,230 + 290,413 = 47,373,643** — `tokens_scope: complete` (every sub-agent dispatch was recorded from its harness notification).

Note: the main-thread figure is the trail helper's cumulative count (it includes cache-read tokens re-counted per turn), which is why it dwarfs the sub-agent figures.
