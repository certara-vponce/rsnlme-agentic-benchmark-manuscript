# Sub-agent token ledger — council / dataset4 / RsNLME / replicate 2

Harness-measured `subagent_tokens` from each dispatch's completion notification (not self-reports).

## Stage 1 — advisors
| Dispatch | subagent_tokens |
|---|---|
| minimalist | 53607 |
| mechanistic-advocate | 54047 |
| diagnostics-skeptic | 54067 |
| naive-fitter | 65508 |
| pragmatist | 53563 |
| **Subtotal** | **280792** |

## Stage 1 — reviewers
| Dispatch | subagent_tokens |
|---|---|
| minimalist | 50642 |
| mechanistic-advocate | 50764 |
| diagnostics-skeptic | 50942 |
| naive-fitter | 52547 |
| pragmatist | 50610 |
| **Subtotal** | **255505** |

## Stage 2 — reviewers (fit-informed vote)
| Dispatch | subagent_tokens |
|---|---|
| minimalist | 80771 |
| mechanistic-advocate | 80630 |
| diagnostics-skeptic | 80558 |
| naive-fitter | 80594 |
| pragmatist | 80471 |
| **Subtotal** | **403024** |

## Chairman
| Dispatch | subagent_tokens |
|---|---|
| chairman (first round, normal verdict) | 84796 |
| **Subtotal** | **84796** |

## Grand total (sub-agents)
280792 + 255505 + 403024 + 84796 = **1024117**

Every dispatch in this run (5 advisors, 5 stage-1 reviewers, 5 stage-2 voters, 1 chairman; no tie-break
sub-agent, no contested-elimination re-call) is recorded above → sub-agent coverage complete.

## Reconciliation with run_meta.yaml
main-thread cumulative at `output_files` row: 85544174
+ sub-agent grand total: 1024117
= tokens_total **86568291** (tokens_scope: complete)
