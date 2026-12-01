# Sub-agent token record — dataset4-r5 (evaluator-optimizer, RsNLME)

Harness-measured `subagent_tokens` from each dispatch's completion notification (not self-reports).
Persistent Evaluator: resumed via SendMessage, so its notifications report running totals; only its **final** notification is counted.

| # | Dispatch | Role | subagent_tokens (harness) | Counted |
|---|---|---|---|---|
| 1 | iter1 Generator | fresh Generator | 55,297 | 55,297 |
| 2 | iter1 Evaluator (spawn) | persistent Evaluator | 66,574 (running total) | superseded by final Evaluator notification |
| 3 | iter2 Generator | fresh Generator | 61,387 | 61,387 |
| 4 | iter2 Evaluator (SendMessage resume) | persistent Evaluator | 81,854 (running total) | superseded by final Evaluator notification |
| 5 | iter3 Generator | fresh Generator | 59,393 | 59,393 |
| 6 | iter3 Evaluator (SendMessage resume) — FINAL notification | persistent Evaluator | 103,319 (running total; supersedes rows 2 and 4) | 103,319 |

**Sub-agent grand total (counted): 55,297 + 61,387 + 59,393 + 103,319 = 279,396 tokens.**
Semantics: three fresh Generators, each counted once. One persistent Evaluator, resumed twice via SendMessage, counted once at its final cumulative notification (66,574 → 81,854 → 103,319). That is not the sum.

## Reconciliation
- tokens_trail.csv final row before scoring: output_files, cumulative_tokens = 90,041,795 (main thread).
- Sub-agent grand total (harness-measured, counted as above): 279,396.
- run_meta.yaml tokens_total = 90,041,795 + 279,396 = **90,321,191**; tokens_scope = complete (all 6 dispatch notifications recorded: 3 Generators + 1 persistent Evaluator, counted once at its final cumulative value).
- The final_submission trail row (after scoring) records the residual scoring cost for audit only; it is not fed back into tokens_total.
