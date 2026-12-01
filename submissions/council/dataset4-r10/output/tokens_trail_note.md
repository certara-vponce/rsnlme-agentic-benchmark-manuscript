# Sub-agent token ledger — council, dataset4-r10

Harness-measured `subagent_tokens` from each dispatch's completion notification. These are not self-reports.

## Stage 1 — advisors
| Persona | subagent_tokens |
|---|---|
| minimalist | 57023 |
| mechanistic-advocate | 57267 |
| diagnostics-skeptic | 57025 |
| naive-fitter | 67030 |
| pragmatist | 56872 |
| **subtotal** | **295217** |

## Stage 1 — reviewers
Not run. The collapse plus promotion left exactly 2 candidates, so rationale-only review was skipped.
| **subtotal** | **0** |

## Stage 2 — reviewers (fit-informed vote)
| Persona | subagent_tokens |
|---|---|
| minimalist | 78221 |
| mechanistic-advocate | 78172 |
| diagnostics-skeptic | 78397 |
| naive-fitter | 78119 |
| pragmatist | 78120 |
| **subtotal** | **391029** |

## Chairman
| Dispatch | subagent_tokens |
|---|---|
| chairman (first round; no contested elimination) | 82522 |
| **subtotal** | **82522** |

## Grand total (sub-agents)
295217 + 0 + 391029 + 82522 = **768768**

Every sub-agent dispatched in this run (11) is accounted for: 5 advisors, 5 stage-2 reviewers, 1 chairman.

## Reconciliation
Trail final row (output_files) cumulative_tokens 72182401 + sub-agent grand total 768768 = **72951169** = run_meta.yaml tokens_total (tokens_scope: complete).
