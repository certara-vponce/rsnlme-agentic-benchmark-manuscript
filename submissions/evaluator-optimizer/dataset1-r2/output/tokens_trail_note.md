# Token accounting note — dataset1-r2 (evaluator-optimizer, RsNLME)

Main-thread figure: `tokens_trail.csv` row `output_files`, cumulative_tokens = 27,548,424
(main thread only; Task sub-agents leave no records in the session transcript).

Sub-agent dispatches — harness-measured `subagent_tokens` from each completion notification
(not worker self-reports; none were requested):

| # | Dispatch | Agent | Semantics | subagent_tokens |
|---|---|---|---|---|
| 1 | Generator, iteration 1 (fresh) | Generator-1 | single completion | 53,616 |
| 2 | Evaluator, iteration 1 spawn | Evaluator (persistent) | first completion 67,521 — superseded by its cumulative final figure below, not summed | (67,521) |
| 3 | Evaluator, post-ACCEPT confirmation via SendMessage | Evaluator (persistent, resumed) | **cumulative running total; final notification counted once** | 74,274 |

Sub-agent total = 53,616 + 74,274 = **127,890**

Grand total (`run_meta.yaml:tokens_total`) = 27,548,424 + 127,890 = **27,676,314**
`tokens_scope: complete` — every sub-agent completion was recorded as it arrived.

The `final_submission` trail row (appended after scoring) postdates this total by design.
