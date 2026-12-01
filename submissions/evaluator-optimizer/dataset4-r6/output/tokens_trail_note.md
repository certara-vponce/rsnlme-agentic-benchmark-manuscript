# Sub-agent token record — evaluator-optimizer dataset4 (RsNLME, r7)

Harness-measured `subagent_tokens` from each dispatch's completion notification (not self-reports).
The persistent Evaluator is one agent resumed via SendMessage; its notifications are cumulative, so
only its FINAL notification is counted.

| Dispatch | Role | subagent_tokens | Counted |
|---|---|---|---|
| iter1 | Generator (fresh) | 57,495 | yes |
| iter1 | Evaluator (spawn) | 68,054 (cumulative) | superseded by its final notification |
| iter2 | Generator (fresh) | 59,638 | yes |
| iter2 | Evaluator (SendMessage resume) | 94,068 (cumulative) | superseded by its final notification |
| iter3 | Generator (fresh) | 58,337 | yes |
| iter3 | Evaluator (SendMessage resume) — FINAL notification | 114,343 (cumulative over iter1–3) | yes |

Semantics: the Evaluator is one agent resumed by SendMessage; its notifications (68,054 → 94,068 →
114,343) are running totals, so only the final 114,343 is counted.

**Sub-agent grand total: 57,495 + 59,638 + 58,337 + 114,343 = 289,813**

## Reconciliation

| Component | Tokens |
|---|---|
| Main thread (tokens_trail.csv `output_files` cumulative_tokens) | 48,451,982 |
| Sub-agents (harness-measured, above) | 289,813 |
| **tokens_total (run_meta.yaml)** | **48,741,795** |

tokens_scope: complete — every sub-agent dispatch (3 Generators + 1 persistent Evaluator) recorded from its harness notification.
