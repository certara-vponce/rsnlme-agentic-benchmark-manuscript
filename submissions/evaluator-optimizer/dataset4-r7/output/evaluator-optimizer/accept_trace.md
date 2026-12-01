# Accept trace — evaluator-optimizer dataset4-r7 (RsNLME)

Persistence mechanism: **primary — one Evaluator spawned at iteration 1, re-addressed via SendMessage on later iterations** (fallback = fresh Evaluator with pasted history; used only if SendMessage fails — any switch is recorded below).

## Per-iteration trace
iter 1: REVISE — replace tlag with Savic transit absorption (n=3, then n=6), IIV on CL/V/MTT, combined error; 2-cmt transit sidecar if 6-8 h CWRES loess > +0.3
iter 2: REVISE — obtain SEs on the 2-cmt transit6 model via perturbed restarts (x0.8, x1.25, Vp>Vc basin; optional n=9); fallback = iter2-1cmt-transit6-comb with caveats  [Evaluator re-addressed via SendMessage — primary path held]
iter 3: ACCEPT — iter3-2cmt-transit6-comb-b (2-cmt, Savic transit n=6, linear, combined error) passes all five pre-committed adoption conditions  [SendMessage — primary path held]

## Termination
Loop terminated on **ACCEPT at iteration 3 of 3** (not a budget exit). Persistence: the same Evaluator agent was spawned once and re-addressed via SendMessage at iterations 2 and 3. The fallback was never used, and the Evaluator explicitly cited its own earlier demands each time.
Selected model: iter3-2cmt-transit6-comb-b. Accepted with caveats from the Evaluator:
(1) start b stopped 4.86 -2LL above the -616.22 optimum reached by starts a/c (same estimates; the optimum itself fails the sandwich step);
(2) the small, fast peripheral (Vp ~24 L, Q ~15 L/h) may partly absorb absorption-shape curvature, so Q/Vp carry lower structural confidence;
(3) residual early-absorption misfit: 0-1 h VPC median miss, 2-4 h 95th-percentile miss, IPRED bow above 1 ng/mL.
