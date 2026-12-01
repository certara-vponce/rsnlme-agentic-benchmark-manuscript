# accept_trace — dataset4 evaluator-optimizer (RsNLME, replicate 2)

Persistence mechanism: **primary** — one Evaluator spawned at iteration 1 and re-addressed via
SendMessage on iterations >= 2 (falls back to a fresh spawn with full pasted history only if
SendMessage fails; any fallback is recorded below).

## Per-iteration trace
- iter 1: REVISE — fit 2-cmt (first-order + Tlag, combined error, IIV on CL, V1, Ka + V2/Q); iter1 unusable (no SEs, omega2 Ka 2.16)
- iter 2: REVISE — probe A = 2-cmt transit absorption (IIV CL, V1, MTT; no omega V2) + comparator B = iter2 minus omega2 V2; pre-committed usable-fit ladder C-F. Evaluator explicitly waived its own MM guard (curvature direction + single dose level). Persistence: SendMessage to same Evaluator (primary path) — succeeded.
- iter 3: ACCEPT — submit iter3D-2cmt-transit4-comb (2-cmt, Savic transit n=4, linear, combined; IIV CL, V1, MTT). Persistence: SendMessage to same Evaluator (primary path) — succeeded. Caveats named by the Evaluator: CWRES-vs-PRED dip -0.34 at PRED 0.75-0.88 (exceeds its own ±0.25 window, shared by all transit fits); VPC observed 95th pct above simulated CI at ~2-4 h; n unresolved (n>=5 lower -2LL but no SEs); no IIV on peripheral compartment.

## Termination
Loop terminated on **ACCEPT at iteration 3 of 3**. Persistence mechanism used throughout: **SendMessage** (primary path; no fallback needed).
Fits: 12 estimation runs of 30 (iter1; iter2; iter2-pert; iter3 B, A, A-pert, C n=3, D n=4, E 1-cmt n=2, F n=5, n=6, n=8). Three launch attempts failed on shell path quoting before R started (no estimation, not counted).
