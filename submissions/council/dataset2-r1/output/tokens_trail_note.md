# Sub-agent token accounting (council, dataset2, RsNLME, r2)

Harness-measured `subagent_tokens` per dispatch, recorded as each completed (not self-reported).

## Stage 1 — advisors
| Persona | subagent_tokens |
|---|---|
| minimalist | 53879 |
| mechanistic-advocate | 53916 |
| diagnostics-skeptic | 53829 |
| naive-fitter | 72591 |
| pragmatist | 53701 |
| **Subtotal** | **287916** |

## Stage 1 — reviewers (rationale-only narrowing)
| Persona | subagent_tokens |
|---|---|
| minimalist | 49474 |
| diagnostics-skeptic | 49599 |
| pragmatist | 49663 |
| mechanistic-advocate | 50804 |
| naive-fitter | 50191 |
| **Subtotal** | **249731** |

## Stage 2 — reviewers (fit-informed vote)
| Persona | subagent_tokens |
|---|---|
| minimalist | 77528 |
| diagnostics-skeptic | 77395 |
| pragmatist | 77489 |
| mechanistic-advocate | 77978 |
| naive-fitter | 77777 |
| **Subtotal** | **388167** |

## Chairman
| Dispatch | subagent_tokens |
|---|---|
| chairman (first and only round; no contested elimination) | 85058 |
| **Subtotal** | **85058** |

## Grand total (sub-agents)
287916 + 249731 + 388167 + 85058 = **1010872**
- output_files cumulative_tokens 74275762 + sub-agent grand total 1010872 = run_meta tokens_total 75286634
