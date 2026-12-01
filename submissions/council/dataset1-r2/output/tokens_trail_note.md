# Sub-agent token ledger — council / dataset1-r2

Harness-measured `subagent_tokens` from each dispatch's completion notification (not self-reports).
Recorded as the run proceeded.

## Stage 1 — advisors
| Persona | subagent_tokens |
|---|---|
| minimalist | 53473 |
| mechanistic-advocate | 53403 |
| diagnostics-skeptic | 53651 |
| pragmatist | 53588 |
| naive-fitter | 75979 |
| **Subtotal** | **290094** |

## Stage 1 — reviewers
| Persona | subagent_tokens |
|---|---|
| minimalist | 50838 |
| mechanistic-advocate | 50980 |
| diagnostics-skeptic | 51475 |
| pragmatist | 51518 |
| naive-fitter | 50629 |
| **Subtotal** | **255440** |

## Stage 2 — reviewers (fit-informed vote)
| Persona | subagent_tokens |
|---|---|
| minimalist | 73843 |
| mechanistic-advocate | 73667 |
| naive-fitter | 73695 |
| diagnostics-skeptic | 73867 |
| pragmatist | 73814 |
| **Subtotal** | **368886** |

## Chairman
| Dispatch | subagent_tokens |
|---|---|
| chairman (first round; no contested elimination) | 80773 |
| **Subtotal** | **80773** |

## Grand total (sub-agents)
290094 + 255440 + 368886 + 80773 = **995193**

## Reconciliation
Main-thread cumulative at `output_files`: 58748695
Sub-agent grand total: 995193
`run_meta.yaml:tokens_total` = 58748695 + 995193 = **59743888** (tokens_scope: complete -- all 16 dispatches recorded: 5 advisors, 5 stage-1 reviewers, 5 stage-2 reviewers, 1 chairman).
