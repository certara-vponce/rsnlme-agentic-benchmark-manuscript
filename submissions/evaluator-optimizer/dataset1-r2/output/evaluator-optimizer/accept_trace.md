# Accept trace — dataset1 (evaluator-optimizer, RsNLME, replicate 4)

- Persistence mechanism: **SendMessage (primary path)**. One Evaluator spawned at iteration 1; re-addressed once via SendMessage (post-ACCEPT VPC/QPC + probe confirmation). Its context carried its own iteration-1 critique; no pasted-history fallback was needed. Generators: one fresh Generator (iteration 1 only).
- Termination: **ACCEPT at iteration 1 of 3** (confirmed after the final-choice VPC/QPC and the rule-fired 2-cmt probe). Iterations run: 1.

## Per-iteration trace
- iter 1: ACCEPT — (no probe) 1-cmt IV linear, IIV CL+V diagonal, proportional error; -2LL 1232.365; VPC/QPC 0.185 (pen_interval), cov_p50 0.933.
- iter 1 (post-ACCEPT confirmation, SendMessage): ACCEPT confirmed — perturbed re-fit reproduced -2LL 1232.3646; 2-cmt probe degenerate (V2 0.05 L, no SEs, Δ-2LL -0.003) and unusable.

## Fits outside the loop's own proposals (autonomy rules)
- iter1-1cmt-iv-prop-perturb — panel §5a perturbed-start confirmation of the accepted optimum.
- probe-2cmt-iv-prop — autonomy §2.4: a named, already-specified single-fit probe (Generator's 2-cmt, Q~5, V2~15) declined by the Evaluator on expected value, with >=25% budget remaining.
