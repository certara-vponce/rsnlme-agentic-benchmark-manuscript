# Sub-agent token record — evaluator-optimizer dataset4-r7

Harness-measured `subagent_tokens` from each dispatch's completion notification (not worker self-reports).
The persistent Evaluator is one agent resumed via SendMessage; its notifications are cumulative, so only its
**final** notification is counted.

| dispatch | role | subagent_tokens | semantics |
|---|---|---|---|
| iter1 generator | Generator (fresh) | 57,304 | single dispatch |
| iter1 evaluator | Evaluator (persistent) | 66,375 | cumulative — superseded by later notifications |
| iter2 generator | Generator (fresh) | 59,573 | single dispatch |
| iter2 evaluator | Evaluator (persistent) | 85,986 | cumulative — superseded by later notifications |
| iter3 generator | Generator (fresh) | 56,315 | single dispatch |
| iter3 evaluator | Evaluator (persistent) | 106,909 | **final cumulative notification — counted once** |

## Grand total of sub-agent tokens
Generators 57,304 + 59,573 + 56,315 = 173,192; Evaluator (final cumulative) 106,909.
**Sub-agent total = 280,101.**

## Reconciliation
Trail `output_files` cumulative_tokens (main thread) 51,114,375 + sub-agent total 280,101 = **51,394,476** = `run_meta.yaml:tokens_total`.
tokens_scope: complete. Every sub-agent dispatch (3 Generators and 1 persistent Evaluator) was recorded from the harness `subagent_tokens`. The iter1/iter2 Evaluator rows (66,375; 85,986) are running totals of the same agent and are not added.
