# Accept trace — dataset4 (evaluator-optimizer, RsNLME, dataset4-r1)

## Persistence mechanism
**Primary (SendMessage):** the Evaluator was spawned once on iteration 1 and is re-addressed via
`SendMessage` on later iterations, carrying its own prior critiques in context. If SendMessage proves
unavailable, the fallback (fresh Evaluator with full pasted history) will be recorded here.

## Per-iteration trace
iter 1: REVISE — fit unusable (no SEs, KA IIV ~280% CV); probe: 1-cmt + transit absorption (IIV on MTT) + combined error, plus closed-form control (TLAG with IIV on TLAG, combined error)
iter 2: REVISE — iter2b (1-cmt transit n=3, prop) usable and working reference (-2LL -558.53), but terminal CWRES trend persists after combined error (additive collapsed); probe: 2-cmt + transit3 (IIV on V2), plus 1-cmt transit3 MM companion (nonlinear-elimination precondition), optional n=6. Evaluator declined its own Fallback 1 (control) explicitly. Persistence: SendMessage to the iteration-1 Evaluator succeeded (primary path).
iter 3: ACCEPT — iter3f-1cmt-transit6-prop-pert (1-cmt, Savic transit n=6, linear, IIV CL/V/MTT, proportional; -2LL -574.611, cond 72.4, QPC 0.293 [pen_cov_tail], cov_p50 1.00). Accepted over named caveats: terminal CWRES trend (+0.5 at 9 h), cov_p05 0.50, DV>IPRED peak bow; 2-cmt transit6 (iter3d/e, -2LL -610.23, QPC 0.216) favoured by diagnostics but unusable (no Sandwich SEs; V2 IIV collapsed; Fisher-Score Cl2 RSE 57%) under the Evaluator's pre-committed rule. MM companion collapsed to linear (Km 7,839 ng/mL). Persistence: SendMessage (primary path) for all three iterations; no fallback needed.

## Termination
Loop ended on **ACCEPT at iteration 3 of 3** (not a budget exit). Evaluator ranking: 1 iter3f (accepted), 2 iter2b, 3 iter2c; not adoptable: iter3d=iter3e (second-best on evidence, unusable), iter3g, iter3b (local min), iter3a (MM), iter3c, iter3, iter1, iter2.
