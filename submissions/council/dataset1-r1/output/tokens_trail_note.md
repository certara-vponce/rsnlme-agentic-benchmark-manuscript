# Sub-agent token ledger — council / dataset1-r1

Harness-measured `subagent_tokens` per dispatch, recorded as each dispatch completed (not self-reported).
Main-thread usage is in `tokens_trail.csv`.

## Stage 1 — advisors

| Dispatch | subagent_tokens |
|---|---|
| advisor: pragmatist | 48747 |
| advisor: naive-fitter | 50015 |
| advisor: diagnostics-skeptic | 48872 |
| advisor: minimalist | 49017 |
| advisor: mechanistic-advocate | 49356 |
| **Subtotal** | **246007** |

## Stage 1 — reviewers (rationale-only narrowing)

| Dispatch | subagent_tokens |
|---|---|
| reviewer: minimalist (A,B) | 46031 |
| reviewer: diagnostics-skeptic (A,B) | 46244 |
| reviewer: pragmatist (A,B) | 45801 |
| reviewer: naive-fitter (B,C) | 46466 |
| reviewer: mechanistic-advocate (A,C) | 45933 |
| **Subtotal** | **230475** |

## Stage 2 — reviewers (fit-informed vote)

| Dispatch | subagent_tokens |
|---|---|
| voter: pragmatist | 67054 |
| voter: minimalist | 67140 |
| voter: naive-fitter | 67101 |
| voter: diagnostics-skeptic | 67129 |
| voter: mechanistic-advocate | 67407 |
| **Subtotal** | **335831** |

## Chairman

| Dispatch | subagent_tokens |
|---|---|
| chairman (first-round, normal verdict — no contested elimination) | 71046 |
| **Subtotal** | **71046** |

## Grand total (sub-agents)

| Stage | Subtotal |
|---|---|
| Stage 1 advisors | 246007 |
| Stage 1 reviewers | 230475 |
| Stage 2 voters | 335831 |
| Chairman | 71046 |
| **Grand total** | **883359** |

All 16 dispatches recorded from their harness-measured `subagent_tokens`; no dispatch missing.
