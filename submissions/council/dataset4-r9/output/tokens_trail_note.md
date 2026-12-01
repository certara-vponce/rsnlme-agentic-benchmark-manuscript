# Sub-agent token usage — council dataset4-r9

Harness-measured `subagent_tokens` from each dispatch's completion notification (not self-reports).

## Stage 1 — advisors
| Sub-agent | subagent_tokens |
|---|---|
| minimalist | 54809 |
| mechanistic-advocate | 55303 |
| diagnostics-skeptic | 55185 |
| naive-fitter | 67179 |
| pragmatist | 55079 |
| **Subtotal** | **287555** |

## Stage 1 — reviewers
Not run (collapse + promotion left exactly 2 candidates; rationale-only review skipped). Subtotal 0.

## Stage 2 — reviewers
| Sub-agent | subagent_tokens |
|---|---|
| minimalist | 67031 |
| mechanistic-advocate | 67123 |
| diagnostics-skeptic | 67119 |
| naive-fitter | 67039 |
| pragmatist | 67151 |
| **Subtotal** | **335463** |
## Chairman
| Sub-agent | subagent_tokens |
|---|---|
| chairman (first round; no contested elimination) | 70583 |
| **Subtotal** | **70583** |

## Grand total (sub-agents)
287555 + 0 + 335463 + 70583 = **693601**
## run_meta.yaml:tokens_total
output_files cumulative_tokens 63557683 + sub-agent grand total 693601 = **64251284** (tokens_scope: complete)
