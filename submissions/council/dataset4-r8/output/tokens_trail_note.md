# Sub-agent token ledger — council dataset4 (dataset4-r8, RsNLME, replicate 9)

Harness-measured `subagent_tokens` from each dispatch's completion notification (not self-reports).
`tokens_trail.csv` is main-thread only; `tokens_total` = trail's final cumulative_tokens + the grand total below.

## Stage 1 — advisors
| Persona | subagent_tokens |
|---|---|
| minimalist | 54691 |
| mechanistic-advocate | 56984 |
| diagnostics-skeptic | 54741 |
| naive-fitter | 67317 |
| pragmatist | 54671 |
| **Subtotal** | **288404** |

## Stage 1 — reviewers
| Persona | subagent_tokens |
|---|---|
| minimalist | 52852 |
| mechanistic-advocate | 52584 |
| diagnostics-skeptic | 52906 |
| pragmatist | 52707 |
| naive-fitter | 53080 |
| **Subtotal** | **264129** |

## Stage 2 — reviewers (fit-informed vote)
| Persona | subagent_tokens |
|---|---|
| minimalist | 77922 |
| mechanistic-advocate | 77833 |
| diagnostics-skeptic | 78176 |
| pragmatist | 77873 |
| naive-fitter | 78110 |
| **Subtotal** | **389914** |

## Chairman
| Dispatch | subagent_tokens |
|---|---|
| chairman (first round; no contested elimination) | 90335 |
| **Subtotal** | **90335** |

## Grand total (all sub-agents)
288404 + 264129 + 389914 + 90335 = **1032782**

tokens_total = trail 'output_files' cumulative (114193510) + sub-agent grand total (1032782) = 115226292; tokens_scope complete.
