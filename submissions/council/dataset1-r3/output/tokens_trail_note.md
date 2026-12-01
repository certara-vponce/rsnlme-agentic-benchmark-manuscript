# Sub-agent token ledger — council / dataset1-r3

Harness-measured `subagent_tokens` per dispatch, recorded as each completed (not self-reports).

## Stage 1 — advisors
| Dispatch | subagent_tokens |
|---|---|
| minimalist | 54816 |
| mechanistic-advocate | 54907 |
| diagnostics-skeptic | 55167 |
| naive-fitter | 75697 |
| pragmatist | 55014 |
| **Subtotal** | **295601** |

## Stage 1 — anonymized reviewers
| Dispatch | subagent_tokens |
|---|---|
| minimalist | 51154 |
| mechanistic-advocate | 50737 |
| diagnostics-skeptic | 50949 |
| naive-fitter | 51354 |
| pragmatist | 50912 |
| **Subtotal** | **255106** |

## Stage 2 — fit-informed reviewers
| Dispatch | subagent_tokens |
|---|---|
| minimalist | 77705 |
| mechanistic-advocate | 78152 |
| diagnostics-skeptic | 77713 |
| naive-fitter | 77765 |
| pragmatist | 77949 |
| **Subtotal** | **389284** |

## Chairman
| Dispatch | subagent_tokens |
|---|---|
| chairman (first round, normal verdict) | 84496 |
| **Subtotal** | **84496** |

## Grand total (all sub-agents)
| Stage | subtotal |
|---|---|
| Stage 1 advisors | 295601 |
| Stage 1 reviewers | 255106 |
| Stage 2 reviewers | 389284 |
| Chairman | 84496 |
| **Grand total** | **1024487** |

## Reconciliation
- tokens_trail.csv `output_files` cumulative: 64405141
- + sub-agent grand total: 1024487
- = run_meta.yaml tokens_total: 65429628 (tokens_scope: complete — all 16 dispatches recorded from harness-measured subagent_tokens)
