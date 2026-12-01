# Accept trace — dataset4 evaluator-optimizer, RsNLME, replicate 3 (dataset4-r3)

Persistence mechanism: **primary (SendMessage)** — one Evaluator agent spawned on iteration 1; iterations 2+ re-address
that same agent via SendMessage with only the new iteration's proposal + diagnostics + PNG paths. (Switch to the
pasted-history fallback will be recorded here if SendMessage proves unavailable.)

Engine: RsNLME 3.2 (FOCE-ELS, sandwich SE). Acceptance on `usable: yes`.

## Per-iteration trace
- iter 1: REVISE — replace fixed Tlag with Savic transit absorption (1-cmt, linear, combined error); iter1 fit (1-cmt + Tlag) converged but unusable (no SEs), Ka IIV ~280% CV, late CWRES +0.44; 2-cmt pre-committed for iter3 if late loess >= +0.3.
- iter 2: REVISE — fit 2-cmt (CL, Vc, Q, Vp) on transit n=3 absorption, combined error, IIV CL/Vc/MTT; symmetric Fisher-score SE re-fit of iter2 and iter3 if Hessian fails again; iter2 transit fit improved absorption (-2LL -554.23 vs -516.02, early loess met) but late CWRES +0.5 unchanged; SendMessage persistence worked.
- iter 3: ACCEPT — 2-cmt + Savic transit n=3, linear, combined error, IIV CL/Vc/MTT (-2LL -587.99, dOFV -33.76 vs iter2, sandwich SEs, cond 338, QPC 0.299 pen_interval, cov_p50 0.83). Criterion (f) met in substance not letter (perturbed -590.775 not reproducible from its own estimates; warm re-fit -587.989).

## Termination
Loop terminated on **ACCEPT at iteration 3 of 3** (not a budget exit). Persistence: primary path (SendMessage to the
iteration-1 Evaluator) used on iterations 2 and 3; no fallback needed.

## Post-ACCEPT (orchestrator, aw-autonomous-execution §2.6)
Submitted fit = accepted structure re-fitted on the defect-excluded record set (ID 33 TIME=0 observation removed;
475 obs). The combined error's additive SD went to its 0.001 bound on that set, so the submitted fit uses
proportional error (iter3-2cmt-transit3-prop-excl, -2LL -592.517, cond 141, 1000-rep QPC 0.256 pen_interval,
cov_p50 1.00). Full-data accepted fit retained as sensitivity (structural params within 1.7%).
Disclosed caveats (Evaluator): VPC upper tail at 2-4.5 h above the simulated 95th CI and peaks > 0.8 ng/mL
under-predicted; criterion (f) met in substance not letter (perturbed -2LL not reproducible from its own estimates).
