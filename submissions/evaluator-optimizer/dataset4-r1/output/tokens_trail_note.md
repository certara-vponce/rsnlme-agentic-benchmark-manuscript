# Token accounting note — dataset4 evaluator-optimizer (RsNLME, dataset4-r1)

`tokens_trail.csv` is MAIN-THREAD ONLY (Task-tool sub-agents leave no records in the session transcript).
Sub-agent usage below is the **harness-measured `subagent_tokens`** reported on each dispatch's completion
notification (not worker self-reports), recorded as each dispatch completed.

| Dispatch | Role | Iteration(s) | subagent_tokens | Semantics |
|---|---|---|---|---|
| Generator 1 | fresh Generator | 1 | 54,648 | single agent |
| Generator 2 | fresh Generator | 2 | 57,997 | single agent |
| Generator 3 | fresh Generator | 3 | 56,993 | single agent |
| Evaluator | persistent Evaluator (spawned iter 1, resumed by SendMessage iters 2-3) | 1-3 | **117,514** | **cumulative**: notifications read 69,895 -> 90,778 -> 117,514 against one task id; the FINAL value is counted once (not summed) |
| **Sub-agent total** | | | **287,152** | |

Main thread at the `output_files` trail row: 57,449,688 (cumulative, the helper's figure).

**tokens_total = 57,449,688 + 287,152 = 57,736,840**; tokens_scope = complete (every sub-agent dispatch's
harness figure was recorded). The `final_submission` row appended after scoring records the residual
scoring cost for audit; it is not fed back into `run_meta.yaml`.
