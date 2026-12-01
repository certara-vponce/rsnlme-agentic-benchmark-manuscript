# Sub-agent token ledger (harness-measured `subagent_tokens`)

## Stage 1 — advisors
| Sub-agent | subagent_tokens |
|---|---|
| naive-fitter | 67013 |
| minimalist | 54472 |
| pragmatist | 54709 |
| mechanistic-advocate | 54806 |
| diagnostics-skeptic | 54801 |
| **Subtotal** | **285801** |

## Stage 1 — reviewers
Not run: the collapse left 2 distinct candidates, so the review was skipped (workflow step 4). Subtotal 0.

## Stage 2 — reviewers
| Sub-agent | subagent_tokens |
|---|---|
| naive-fitter | 67479 |
| mechanistic-advocate | 75481 |
| minimalist | 75531 |
| pragmatist | 75446 |
| diagnostics-skeptic | 75623 |
| **Subtotal** | **369560** |

## Chairman
| Sub-agent | subagent_tokens |
|---|---|
| chairman (first round, normal verdict; no contested elimination) | 80298 |
| **Subtotal** | **80298** |

## Grand total (sub-agents)
285801 + 0 + 369560 + 80298 = **735659**

## Reconciliation
- Trail `output_files` cumulative_tokens (main thread): 65428371
- Sub-agent grand total: 735659
- run_meta.yaml tokens_total = 65428371 + 735659 = 66164030 (tokens_scope: complete; all 11 sub-agent dispatches recorded from harness-measured subagent_tokens)
