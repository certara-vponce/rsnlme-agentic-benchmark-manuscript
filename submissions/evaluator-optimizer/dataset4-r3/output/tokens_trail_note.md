# Sub-agent token ledger (harness-measured subagent_tokens, recorded as each dispatch completed)

Semantics: the persistent Evaluator is one agent resumed via SendMessage; its completion notifications are
cumulative, so only its FINAL notification is counted. Generators are fresh agents, each counted once.

| dispatch | agent | subagent_tokens | note |
|---|---|---|---|
| iter1 Generator | fresh general-purpose | 54259 | |
| iter1 Evaluator (spawn) | persistent general-purpose | 69364 | cumulative; superseded by later notifications of the same agent |
| iter2 Generator | fresh general-purpose | 56749 | |
| iter2 Evaluator (SendMessage) | same persistent agent | 84162 | cumulative; supersedes 69364 |
| iter3 Generator | fresh general-purpose | 54755 | |
| iter3 Evaluator (SendMessage, FINAL) | same persistent agent | 99554 | cumulative final — counted once; supersedes 69364 and 84162 |

## Totals
- Generators (fresh, counted once each): 54,259 + 56,749 + 54,755 = 165,763
- Persistent Evaluator (final cumulative notification, counted once): 99,554
- **Sub-agent total: 265,317**
- Main thread, `output_files` trail row cumulative_tokens: 62,493,032
- **tokens_total = 62,493,032 + 265,317 = 62,758,349** (tokens_scope: complete — every dispatch's harness-measured
  subagent_tokens recorded as it completed)
