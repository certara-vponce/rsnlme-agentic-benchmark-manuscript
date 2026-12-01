# Sub-agent token ledger — council dataset4-r7

Harness-measured `subagent_tokens` from each dispatch's completion notification (not self-reports).

## Stage 1 advisors
| Sub-agent | subagent_tokens |
|---|---|
| minimalist | 54431 |
| mechanistic-advocate | 54746 |
| diagnostics-skeptic | 54233 |
| naive-fitter | 67166 |
| pragmatist | 54336 |
| **Subtotal** | **284912** |

## Stage 1 reviewers
Not run: collapse + promotion left exactly 2 candidates, so the rationale-only review was skipped.
| **Subtotal** | **0** |

## Stage 2 reviewers
| Sub-agent | subagent_tokens |
|---|---|
| minimalist | 77911 |
| mechanistic-advocate | 77400 |
| diagnostics-skeptic | 77768 |
| naive-fitter | 77455 |
| pragmatist | 77505 |
| **Subtotal** | **388039** |

## Chairman
| Sub-agent | subagent_tokens |
|---|---|
| chairman (first round; escape hatch not invoked) | 82253 |
| **Subtotal** | **82253** |

## Grand total (sub-agents)
284912 + 0 + 388039 + 82253 = **755204**

## Reconciliation
output_files cumulative_tokens 63464191 + sub-agent grand total 755204 = **64219395** = run_meta.yaml tokens_total (tokens_scope: complete; all 11 dispatches recorded from harness-measured subagent_tokens).
