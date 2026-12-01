# Sub-agent token usage — council dataset3-r1 (RsNLME)

Harness-measured `subagent_tokens` per dispatch, recorded as each completed (not self-reported).

## Stage 1 — advisors
| persona | subagent_tokens |
|---|---|
| minimalist | 54391 |
| mechanistic-advocate | 54066 |
| diagnostics-skeptic | 56655 |
| naive-fitter | 57393 |
| pragmatist | 54556 |
| **subtotal** | **277061** |

## Stage 1 — reviewers
| reviewer | subagent_tokens |
|---|---|
| R1 (minimalist) | 51310 |
| R2 (pragmatist) | 50988 |
| R3 (diagnostics-skeptic) | 50906 |
| R4 (mechanistic-advocate) | 51355 |
| R5 (naive-fitter) | 51530 |
| **subtotal** | **256089** |

## Stage 2 — reviewers (fit-informed vote)
| reviewer | subagent_tokens |
|---|---|
| minimalist | 78940 |
| mechanistic-advocate | 78162 |
| diagnostics-skeptic | 77961 |
| naive-fitter | 78109 |
| pragmatist | 77932 |
| **subtotal** | **391104** |

## Chairman
| call | subagent_tokens |
|---|---|
| chairman (first round, verdict A) | 86017 |

## Grand total
| component | tokens |
|---|---|
| advisors | 277061 |
| stage-1 reviewers | 256089 |
| stage-2 reviewers | 391104 |
| chairman | 86017 |
| **sub-agent total** | **1010271** |
| main thread (tokens_trail.csv `output_files` cumulative_tokens) | 85931269 |
| **tokens_total** | **86941540** |

Every dispatch (16) was recorded from its harness-measured `subagent_tokens` as it completed -> tokens_scope: complete.
