# Evaluator critiques — dataset2 (RsNLME)

## Iteration 1 — iter1-1cmt-iv-lmm-logadd
### Verdict
REVISE

### Ranked deficiencies
1. **Untested mechanism the data point to — a second disposition compartment on the nonlinear base.** The EDA shows a faster early decline at the lowest dose (1 mg: k 0–7 d = 0.136/d vs 0.107/d over 7–21 d) and an apparent V0 that shrinks with dose (3.5 L at 1 mg → 2.4 L at 100 mg). A 1-cmt model with MM elimination has one dose-independent V and cannot express either. The EDA's own T3 trigger names this axis, and mAb disposition is classically biphasic. The iteration-1 CWRES-vs-TIME loess sits slightly below zero over ~0–10 d and slightly above over ~15–35 d — small (max |loess| 0.20) but the pattern a missing peripheral compartment would leave. Cost-motivated deferral is not a reason to leave the mechanism unfitted.
2. **MM parameters weakly separated and possibly absorbing a distribution phase.** Vmax–Km correlation 0.93, RSEs 38% / 42%, and Km = 0.22 mg/L is low for a mAb. In a 1-cmt model a fast early low-concentration decline can only be absorbed as saturable clearance at low C, so the magnitude of the nonlinearity (Vmax/Km = 0.18 L/d; total CL 0.39 vs 0.21 L/d) is not settled until a 2-cmt+MM fit exists. (The nonlinearity itself is decisively supported: ΔOFV −107.8 / 2 df vs linear 1-cmt, and the linear reference's CWRES-vs-TIME loess falls to ~−1.2 at 60 d with CWRES-vs-PRED rising −1.3 → +0.2 — both trends removed by linear+MM.)
3. **Residual SD 0.26 on log scale (~26% CV) vs ~17% EDA within-subject noise.** Weak evidence (the loess over-fits), but part of the excess may be unexplained structure that a real 2-cmt model should reduce.
4. **Minor:** CWRES drift ≈ −0.4 at the lowest PRED (log PRED < −6, the low-dose terminal tail, few points) — negative, so not the terminal-phase additive-error signature; no combined-error demand. GOF scatter has no bow across 12 log units; ETAs unimodal with shrinkage < 5% (nCl mild right tail, nV slightly left-skewed). Convergence clean: RetCode 1, usable, cond 36.5, perturbed restart reproduced the optimum, no boundaries.

### Required next probe
Fit a **2-cmt IV-bolus model with parallel linear CL + Michaelis–Menten (Vmax, Km) elimination from the central compartment**, keeping everything else from iteration 1: IIV exp on CL and V1 (diagonal; do **not** add IIV on Q/V2 in this probe), log-additive residual. Suggested starts: CL 0.20, V1 2.6 L, Q 0.4 L/d, V2 1.5 L, Vmax 0.04 mg/d, Km 0.22 mg/L. Expected cost ~35–40 min (ODE-bound); affordable at 3/30 runs used.
In the same iteration also fit the **closed-form 2-cmt linear model** (~30 s), same IIV/error, to test whether MM is still needed once the distribution phase is modelled.

### Adoption rule and fallback
Pre-committed. The 2-cmt+MM model replaces the iteration-1 model only if **all** hold:
- Converged (RetCode 1–3), `usable: yes`, and the sandwich covariance completed with SEs for every parameter (a fit with no SEs, or a rounding-error termination, is not adoptable whatever its OFV).
- ΔOFV vs iteration 1 (−2LL 336.225) ≤ **−10** for 2 df (Q, V2) (stricter than the nominal 5.99 to guard against a small, mostly cosmetic gain).
- RSE(Q) and RSE(V2) ≤ 50%, V2 ≥ 0.10 × V1, no boundary hits, condition number < 1000 (the T3 guard).
- MM still identifiable on the 2-cmt base: RSE(Vmax) and RSE(Km) each ≤ 100%, Vmax not → 0, Km not at a bound (T2); **and** the 2-cmt+MM fit beats the 2-cmt linear reference by ΔOFV ≤ −5.99 for 2 df.
- Diagnostics do not degrade: max |CWRES loess| vs TIME and vs PRED ≤ 0.35; CWRES beyond ±4 ≤ 1%.

**Fallback:** if the second compartment fails the precision/size guards (Q or V2 RSE > 50%, or V2 < 10% of V1) or the ΔOFV gate → **keep iteration 1 (1-cmt linear+MM)** and declare the distribution phase negligible. If the 2-cmt fit passes but MM collapses (fails T2, or 2-cmt linear within 5.99 of 2-cmt+MM) → the nonlinearity was a misattributed distribution phase; adopt neither outright and bring both back for adjudication against the dose-proportionality EDA (AUC/dose ×1.92, exponent 1.113).

### Rationale
The iteration-1 candidate is a sound fit: clean convergence with a confirmed optimum from a perturbed restart, acceptable precision (no THETA RSE > 50%; Vmax/Km 38%/42% though correlated 0.93), negligible shrinkage, low condition number, and GOF/CWRES panels with no named systematic trend (loess within ±0.2 vs TIME and ±0.35 vs PRED; 0.2% beyond ±4). The elimination-nonlinearity axis is decisively supported — the linear reference shows a clear downward CWRES-vs-TIME trend late in the profile and a rising CWRES-vs-PRED trend, both removed by linear+MM with a 108-point OFV improvement. This is not a better number hiding a worse fit.

It is not yet acceptable because the second EDA-recommended axis — compartment count on the nonlinear base — has never been fitted, and the data carry its signatures (dose-dependent V0, a faster 0–7 d decline at 1 mg, the faint early-negative/mid-positive CWRES-vs-TIME pattern). The two mechanisms are mutually confounding: a low-dose/low-concentration distribution phase is exactly what a low-Km MM term in a 1-cmt model can mimic, and the 0.93 Vmax–Km correlation is consistent with that. Only a 2-cmt+MM fit (with a 2-cmt linear reference) shows whether the nonlinearity is real and how large it is — which the dose-proportionality conclusion depends on.

The cost is one ~40-min ODE fit plus one ~30-s fit, well within budget. The pre-committed adoption rule keeps a modest OFV drop from unestimable extra parameters from being argued into a 2-cmt claim afterwards; if the peripheral compartment is not identifiable, the iteration-1 model is a defensible fallback.

## Iteration 2 — iter2-2cmt-iv-lmm-logadd
### Verdict
ACCEPT — the accepted model is the **iteration-1 fit** (iter1-1cmt-iv-lmm-logadd: 1-cmt IV bolus, parallel linear CL + Michaelis–Menten elimination, exp IIV on CL and V, log-additive residual; −2LL 336.225).

### Ranked deficiencies
(none blocking — residual caveats listed in the rationale)

### Required next probe
(empty — ACCEPT)

### Adoption rule and fallback
(empty — ACCEPT. The iteration-1 pre-committed rule governs: the 2-cmt+MM probe failed two of its guards, so the named fallback, iteration 1, applies.)

### Rationale
**My iteration-1 demand was met in full.** The Generator fitted exactly the 2-cmt+MM probe with my suggested starts, the 2-cmt linear reference was run, and a perturbed restart confirmed the optimum (322.03). The answer is clear: the peripheral compartment is not identifiable from these data — Q and V2 RSEs 65.5% / 56.4% (> 50%), Q–V2 correlation 0.993, V2 = 3.8% of V1 (< 10%), k12 = 0.011/d, a tiny shallow compartment adding ~4% to Vss. The 2-cmt linear reference collapsed (V2 → 0.001 L, no SEs, −2LL identical to 1-cmt linear). The residual SD barely moved (0.256 vs 0.260), which the Generator itself pre-registered as counting against the compartment, and the faint −0.1 CWRES-vs-TIME dip over 0–10 d is the same size as in iteration 1 (both panels re-read) — the early-phase signal that motivated the probe is not explained by a second compartment. The ΔOFV of −14.2 (2 df) cleared the −10 gate but, as pre-committed, cannot override failed precision/size guards; ΔBIC is only −1.7, and the QPC favours iteration 1 (0.196 vs 0.231; gap 0.035 > 0.02 margin), with iteration 2 picking up a pen_cov_med penalty (0.077) and a larger pen_drift (0.370 vs 0.300) and cov_p50 falling to 0.92. A lower OFV bought by an unidentifiable compartment is not a better model.

**The probe also strengthened the nonlinear mechanism.** If MM had been absorbing a missed distribution phase, adding the compartment should have raised Km and loosened the Vmax–Km coupling; instead Vmax was unchanged, Km dropped slightly (0.22 → 0.16), the correlation barely moved (0.93 → 0.91), and on the 2-cmt base MM beats linear by 122 OFV points. Both remaining axes are now tested — elimination linearity (linear+MM decisively, ΔOFV −108 / 2 df) and compartment count on the nonlinear base (1 cmt). Iteration 1 is clean: RetCode 1, cond 36.5, all THETA RSEs ≤ 42%, shrinkage < 5%, no boundaries, confirmed optimum, 0.2% CWRES beyond ±4, CWRES-vs-TIME loess within ±0.2; VPC cov_p50 = 1.00 with dose-stratified 5/50/95 coverage 0.97/0.95/0.95. Full TMDD could in principle explain the shrinking V0, but the early low-dose CWRES and the 1 mg VPC over the first days show no misfit, and with free drug only in 40 subjects full TMDD would almost certainly be unidentifiable. No well-supported mechanism remains for a third iteration.

**Figures I am accepting over:** (1) The largest weighted QPC penalty is pen_interval (raw 0.80) — model-scaled and nearly identical in iteration 2 (0.82), so a property of the model family rather than a structural error. (2) pen_drift 0.30: in the dose-stratified VPC the 30 mg cohort's observed 5th percentile falls well below the simulated 5th-percentile band from ~20–55 d and its observed median dips below the simulated median after ~35 d; at 1 mg the observed 95th runs slightly high around 35–40 d. The pattern is the same in both models, so no tested structural change fixes it; it sits in one cohort of 8, and the nCl right tail suggests a few fast-clearing subjects — a CL covariate (out of scope) or time-varying clearance (ADA, unmeasurable here). Flag it in the submission's confidence caveats; it does not justify a structural revision. (3) Vmax–Km correlation 0.93 with ~40% RSEs: the ratio Vmax/Km (0.18 L/d) and total CL are better determined than Vmax and Km individually; report that, and that Km is informed by the low-concentration tail.

For dose proportionality: clearance is supra-proportional at low concentrations (~0.39 L/d at C ≪ Km), falling toward 0.21 L/d at saturation, consistent with the EDA's 1.92-fold AUC/dose rise (exponent 1.11).
