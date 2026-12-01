# Sub-agent token accounting — evaluator-optimizer dataset2 (RsNLME)

Figures are the harness-measured `subagent_tokens` from each dispatch's completion notification (not
worker self-reports). The persistent Evaluator is one agent resumed via SendMessage, so its
notifications are **cumulative**; only its final notification is counted (semantics: count-final-once).

| Dispatch | Agent | subagent_tokens (harness) | Counted |
|---|---|---|---|
| iter1 Generator | fresh | 54,596 | 54,596 |
| iter1 Evaluator (spawn) | persistent | 70,542 (cumulative) | superseded by final |
| iter2 Generator | fresh | 55,879 | 55,879 |
| iter2 Evaluator (SendMessage resume) | persistent | 86,488 (cumulative, FINAL) | 86,488 |

**Sub-agent total:** 54,596 + 55,879 + 86,488 = **196,963**
**Main thread (tokens_trail.csv `output_files` cumulative):** 45,657,733
**Grand total (run_meta.yaml tokens_total):** 45,657,733 + 196,963 = **45,854,696**
**tokens_scope:** complete — all three sub-agent dispatches' harness-measured figures recorded as each completed.
