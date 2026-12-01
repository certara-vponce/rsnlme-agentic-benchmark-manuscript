# Token accounting — evaluator-optimizer, dataset4-r8

The main-thread figure comes from `tokens_trail.csv` (read from the session transcript by `append_token_row.ps1`). Sub-agent turns are not in the session transcript, so each dispatch's **harness-measured `subagent_tokens`** was recorded from its completion notification as it arrived. No worker self-reports were requested.

| # | Dispatch | Role | subagent_tokens (harness) | Note |
|---|---|---|---|---|
| 1 | iteration 1 | Generator (fresh) | 55,062 | |
| 2 | iteration 2 | Generator (fresh) | 60,913 | |
| 3 | iteration 3 | Generator (fresh) | 55,880 | |
| 4 | iterations 1–3 | Evaluator (persistent; spawned iter 1, resumed by SendMessage iter 2 and 3) | 104,530 | **Final cumulative notification counted once.** Earlier notifications (66,437 after iter 1; 86,373 after iter 2) are running totals of the same agent and are NOT summed. |

Sub-agent total: 55,062 + 60,913 + 55,880 + 104,530 = **276,385**

Main thread (`output_files` row, cumulative_tokens): **42,772,093**

**tokens_total = 42,772,093 + 276,385 = 43,048,478**

tokens_scope: `complete`. Every sub-agent dispatch (3 Generators and 1 persistent Evaluator) has a harness-measured figure. The main-thread `cumulative_tokens` counts cached-context re-reads on every turn, which is why it dwarfs the sub-agent figures.
