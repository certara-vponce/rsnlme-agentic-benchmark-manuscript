# Sub-agent token ledger — council dataset4-r5

Harness-measured `subagent_tokens` from each dispatch's completion notification (not self-reported).

## Stage 1 — advisors
| Persona | subagent_tokens |
|---|---|
| minimalist | 53989 |
| mechanistic-advocate | 54668 |
| diagnostics-skeptic | 54074 |
| naive-fitter | 67221 |
| pragmatist | 54119 |
| **Subtotal** | **284071** |

## Stage 1 — reviewers
| Reviewer | subagent_tokens |
|---|---|
| minimalist | 53149 |
| diagnostics-skeptic | 52720 |
| pragmatist | 52982 |
| naive-fitter | 53246 |
| mechanistic-advocate | 52934 |
| **Subtotal** | **265031** |

## Stage 2 — reviewers (fit-informed vote)
| Reviewer | subagent_tokens |
|---|---|
| minimalist | 76501 |
| mechanistic-advocate | 76559 |
| diagnostics-skeptic | 76314 |
| naive-fitter | 76181 |
| pragmatist | 75764 |
| **Subtotal** | **381319** |

## Chairman
| Call | subagent_tokens |
|---|---|
| first round (contested elimination: B) | 70932 |
| final round (binding verdict: B) | 76120 |
| **Subtotal** | **147052** |

## Grand total (sub-agents)
284071 + 265031 + 381319 + 147052 = **1077473**

Main-thread cumulative at `output_files`: 99756644.
`run_meta.yaml:tokens_total` = 99756644 + 1077473 = **100834117** (tokens_scope: complete — every dispatch's harness-measured figure recorded).
