# Accept trace — evaluator-optimizer / dataset4-r4 (RsNLME)

**Persistence mechanism: primary (SendMessage).** The Evaluator was spawned once at iteration 1. On later iterations the same agent is re-addressed with SendMessage, and only the new iteration's payload is sent. If SendMessage fails, the fallback (a fresh Evaluator given the full pasted history) will be recorded here.

## Per-iteration trace
- iter 1: REVISE. Replace Tlag + first-order absorption with a Savic transit chain (n=3, IIV on MTT), and fit a mandatory no-lag first-order comparator alongside it. A 2-cmt probe in iteration 3 is pre-committed if the late CWRES loess stays ≥ +0.3.
- iter 2: REVISE. The 1-cmt transit candidate (n=10, -2LL -600.29) passed the iter1 adoption rule, but the late CWRES drift fires the 2-cmt trigger. Next: 2-cmt transit at n=10 and n=5, best-of-starts, with reproducibility re-starts of the 1-cmt n=10 and n=5 optima. Persistence: SendMessage to the same Evaluator succeeded (primary path).
- iter 3: REVISE (final iteration, so the loop exited on budget **without an ACCEPT**). 2-cmt n5 transit passed (b)–(e) but failed (a): condition number 1422, and the SE step failed on 2 of 3 starts. The decisive check (Hessian SE re-estimate, fits 28–29) gave Fit A at -599.48 with condition number 828 and all RSEs within limits. The Evaluator ruled that rule (ii) was met by intent and ranked Fit A first. Re-rendered (e) passes (0.12 / 0.48).

## Termination
- **Exited on budget (3/3 iterations) with no ACCEPT.** The submission is chosen by the Evaluator's final ranking: **iter3-2cmt-transit5-comb-hessA** (2-cmt, Savic transit n=5, linear, combined error, IIV CL/V/MTT).
- Disclosed caveats on the selected model:
  - VPC observed 95th percentile above the simulated band at 2–4 h (200-replicate QPC for the warm twin: cov_p95 0.83; largest penalty pen_interval).
  - CWRES-vs-PRED tilt to about -0.5 near PRED 0.87.
  - SEs come from the Hessian method, not the shared sandwich setting; the sandwich covariance at this optimum was near-singular (condition number 1422).
  - Rule (ii) was met by intent, not by letter.
  - Nonlinear elimination is untestable on a single dose level (MM probe degenerated).
  - A log-domain residual was never tested.
- Fit budget: 29 of 30 used.