# Sub-agent token ledger — council / dataset4-r1 (RsNLME)

Harness-measured `subagent_tokens` from each dispatch's completion notification (not self-reports).

## Stage 1 — advisors
| sub-agent | subagent_tokens |
|---|---|
| minimalist | 52,887 |
| mechanistic-advocate | 53,243 |
| diagnostics-skeptic | 53,189 |
| naive-fitter | 65,414 |
| pragmatist | 52,868 |
| **subtotal** | **277,601** |

## Stage 1 — reviewers
Not run (collapse + promotion left exactly 2 candidates; orchestrator step 4 skips rationale-only review).
| **subtotal** | **0** |

## Stage 2 — reviewers
| sub-agent | subagent_tokens |
|---|---|
| minimalist | 77,470 |
| mechanistic-advocate | 77,404 |
| diagnostics-skeptic | 77,332 |
| naive-fitter | 77,822 |
| pragmatist | 77,195 |
| **subtotal** | **387,223** |

## Chairman
| sub-agent | subagent_tokens |
|---|---|
| chairman (first-round, no escape hatch) | 83,045 |
| **subtotal** | **83,045** |

## Tie-breaker / contested refit
None.

## Grand total (sub-agents)
277,601 + 0 + 387,223 + 83,045 = **747,869**

## Reconciliation
main-thread cumulative at `output_files` row: 81301395
sub-agent grand total: 747,869
run_meta.yaml tokens_total = 82049264 (tokens_scope: complete)
