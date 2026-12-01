# Evaluator critiques — dataset4 evaluator-optimizer (RsNLME, replicate 2)


### Iteration 1 — Evaluator critique (verbatim; persistent Evaluator, spawned this iteration)

#### Verdict
REVISE

#### Ranked deficiencies
1. **Unusable fit — not adoptable.** RsNLME's numerical Hessian of −2LL failed → no standard errors (except tvCMultStdev), no condition number. The likely cause is visible in the absorption block: ω²(Ka) = 2.16 (~280% CV; η range −2.7 to +2.9 with a right-tail cluster near +2 to +3) alongside a fixed-effect Tlag with no IIV — a Ka that large (4.8 /h) traded off against Tlag produces a flat likelihood ridge. EDA trigger T3 fired *even with* the lag in place.
2. **Systematic terminal-phase CWRES trend.** CWRES-vs-TIME loess rises monotonically from ≈ −0.3 (0–1 h) to ≈ +0.45 (8–9 h); CWRES-vs-PRED is positive (≈ +0.6) at PRED < 0.3 (the late, low-concentration range) and drifts to ≈ −0.25 at PRED ≈ 0.8. The model under-predicts the tail and over-predicts near peak — consistent with the EDA's late-slope flattening (0.24 vs 0.30 /h, shallower late in 41/57 subjects). An additive error component is already estimated (CEps 0.013 ng/mL), so this is not primarily a missing-additive-error signature; it points to a second disposition phase.
3. **Peak-range bow in GOF.** DV-vs-PRED: loess falls below identity above PRED ≈ 0.6, and PRED tops out at 0.8 while DVs reach 2.1 — the population peak is too low/flat. DV-vs-IPRED: upward bow above IPRED ≈ 0.8 (loess ≈ 1.9 at IPRED 1.5) — individual peaks still under-predicted. The absorption shape (first-order + fixed lag) is not reproducing the sharp flat-then-rise onset.
4. Minor: CWRES exceedance fine (0% beyond ±4); shrinkage all < 30% (CL 8%, V 23%, Ka 26%, ε 17.6%), so ETA panels are readable — η(V) left tail to −0.68 and η(Ka) tail noted, but not bimodal enough to suggest a missing covariate (none available anyway).

#### Required next probe
Fit a **2-compartment model with first-order absorption + Tlag, linear elimination, combined (proportional + additive) error** (closed form, cheap), keeping IIV on CL, V1, Ka and **adding IIV on V2 (or Q)** so the added compartment carries its own variability. Initials: V1 ≈ 70 L, V2 ≈ 40 L, Q ≈ 10 L/h, others from iteration 1; cap ω²(Ka) start at 0.5 and run a perturbed-initials refit to confirm the SE result is stable. Motivation: the monotone CWRES-vs-TIME rise to +0.45 by 8–9 h, positive CWRES at low PRED, and the EDA late-slope flattening. If ω²(Ka) remains > 1 or the Hessian fails again, iteration 3 must replace Tlag with a **transit-compartment absorption chain** (IIV on MTT) — the mechanism the flat-then-rise onset and the peak bow point to.

#### Adoption rule and fallback
Adopt the 2-cmt candidate only if **all** hold: (a) `usable: yes` with standard errors produced for every fixed and random effect (no Hessian/rounding failure) — a lower −2LL without SEs is **not adoptable** regardless of size; (b) ΔOFV ≤ −7.81 vs iteration 1 (−515.785; 3 df: Q, V2, ω²(V2)) — iteration 1 is unusable, so it serves only as the OFV reference, not an accepted base; (c) CWRES-vs-TIME loess over 7–9 h within ±0.2 and CWRES-vs-PRED loess at PRED < 0.3 within ±0.3; (d) RSE ≤ 50% on Q and V2, ≤ 70% on ω²(V2); (e) ω²(Ka) RSE ≤ 70% (evidence the Hessian problem is resolved). **Guard (hard precondition):** if the V2/Q ETA shrinkage > 50%, ω²(V2) sits near zero, or the covariance step fails, the compartment is not supported — iteration 3 must then fit nonlinear (Michaelis–Menten) elimination as the required probe, even though single-dose-level data identify it weakly. **Fallback:** if (a) fails or (b) passes but (c) fails, iteration 3 = 1-cmt with transit absorption (IIV CL, V, MTT) and combined error; if both fail, the final choice is the best usable candidate by ranking, and iteration 1 cannot be submitted as-is (no SEs) — at minimum it requires a usable refit (e.g., Tlag with IIV or Ka IIV removed).

#### Rationale
The panels confirm the orchestrator's read and add one item: the peak range is misfit as well as the tail. Neither the GOF nor the CWRES panels show gross failure (no extreme residuals, low shrinkage), but they show two distinct structural signatures — a late positive CWRES drift (disposition) and a peak-range bow plus inflated Ka variance (absorption) that likely broke the Hessian. A model without standard errors cannot be submitted, whatever its OFV (−515.785).

I am sequencing the 2-compartment probe first because it is cheap, closed-form, and directly testable against the terminal CWRES trend with a clean numeric rule; the combined-error requirement for a terminal-trend REVISE is already satisfied by the current error model, so an improvement cannot be attributed to error structure alone. I require IIV on the added compartment so that the hard precondition can actually be evaluated rather than satisfied by default. I pre-commit the transit-absorption probe as the iteration-3 path because the absorption-side evidence (T3, ω²(Ka) = 2.16, peak bow) is equally real and should not be confounded with a compartment change in the same fit.

(Iteration 1 — no prior demands to check. Demands to hold forward: usable SEs; terminal CWRES trend resolved; ω²(Ka) brought below 1; IIV on any added compartment with shrinkage checked against 50%.)

### Iteration 2 — Evaluator critique (verbatim; same persistent Evaluator re-addressed via SendMessage)

#### Verdict
REVISE

#### Ranked deficiencies
1. **Still no usable fit — the Ka/Tlag absorption block is the shared culprit.** Both iterations failed the Hessian (iter 2 at the Cholesky step), and the common factor is a fixed-effect Tlag paired with an inflated ω²(Ka): 2.16 → 1.41 (~170% CV) despite the 0.5 start cap. The η(Ka) panel shows a separated right tail to +2–3 apart from the main mass centred ≈ −0.4 — a subset of subjects with delayed/slow onset that a single lag cannot express, pushed into Ka variance. The perturbed refit produced SEs only at a degenerate optimum (prop SD 0.001, Tlag 0.41, −2LL −121), which confirms the likelihood surface is ill-conditioned along this ridge, not merely badly started.
2. **ω²(V2) collapsed (0.007, 96% η-shrinkage).** The η(V2) panel is essentially prior (range ±0.015), so its shape carries no information. A near-zero variance is a second contributor to the near-singular Hessian. My guard fires on it.
3. **Peak/absorption-range misfit persists.** DV-vs-IPRED still bows upward above IPRED ≈ 0.8 (loess ≈ 1.9 at IPRED 1.6); DV-vs-PRED falls below identity above PRED ≈ 0.6; CWRES-vs-PRED dips to ≈ −0.27 at PRED ≈ 0.8 and CWRES-vs-TIME ≈ −0.3 at 0–1 h. Adding a compartment did nothing for the onset/peak shape, as the Generator predicted.
4. (Resolved) Terminal CWRES trend: 7–9 h loess ≈ −0.05 vs +0.45 in iteration 1; low-PRED residuals flat; 0.2% beyond ±4.

#### Required next probe
**Probe A:** 2-compartment model with **transit-compartment absorption** replacing first-order + Tlag (estimate MTT and number of transit compartments, or fix n and estimate MTT with ktr = (n+1)/MTT; Ka retained or tied to ktr as the spec grammar allows), linear elimination, combined error, **IIV on CL, V1, MTT** — drop IIV on Ka and **drop ω²(V2)**.

**Explicit revision of my pre-committed guard:** the guard required Michaelis–Menten elimination next. I am waiving it, transparently, because (i) **direction of curvature:** saturable elimination makes the log-linear slope *steeper* as concentration falls, whereas the EDA shows the late slope *shallower* (0.24 vs 0.30 /h in 41/57) and iteration 2 resolved exactly that signature with a peripheral compartment; (ii) **design:** a single dose level leaves MM unidentifiable, and a 2-cmt MM fit would cost ~35–40 min with high risk of another unusable fit in the last iteration; (iii) the compartment is justified on fixed-effect evidence rather than its IIV — Q/V2 earned ΔOFV −20.9 with ω²(V2) contributing essentially nothing, ΔAIC −14.9, and the iteration-1 terminal CWRES trend disappeared. The guard's intent (prevent a spurious compartment standing in for nonlinearity) is addressed by the data arguing against nonlinearity; the compartment is retained on fixed-effect evidence with its IIV removed — the "justify on other evidence" branch of the precondition.

**Also fit, in the same iteration, the cheap closed-form comparator B:** iteration-2 model (2-cmt, FO + Tlag) **with ω²(V2) removed** — nested in iteration 2 (1 df, boundary), diagnosing whether removing ω²(V2) alone restores the Hessian, and the first rung of the fallback ladder.

#### Adoption rule and fallback
Iteration 3 must end with a **usable** submission. Fit A and B, then descend the ladder only as far as needed. Every rung requires `usable: yes` (SEs for all fixed and random effects, no Cholesky/rounding failure) — a candidate without SEs is never adoptable, whatever its −2LL.
- **Adopt A** if: usable; AIC(A) ≤ AIC(B) − 2 (or, if B is unusable, −2LL(A) ≤ −530, i.e. iteration-2 AIC-equivalent adjusted for the dropped ω²); CWRES-vs-TIME loess within ±0.2 at 0–1 h and 7–9 h; CWRES-vs-PRED loess within ±0.25 at PRED 0.6–0.85; RSE ≤ 50% on Q, V2, MTT and ≤ 70% on ω²(MTT); ω² on the absorption parameter ≤ 1.0 (no re-inflation).
- **Else adopt B** if: usable; ΔOFV vs iteration 2 ≤ +2.71 (boundary-test threshold for dropping ω²(V2)); RSE ≤ 50% on Q, V2; ω²(Ka) RSE ≤ 70%; 7–9 h CWRES loess within ±0.2.
- **If neither A nor B is usable**, descend this ladder, stopping at the first usable rung: **C** = model B with absorption IIV moved off Ka onto Tlag (ω² on Tlag, Ka fixed-effect only); **D** = model B with ω²(Ka) fixed at 0.5; **E** = 2-cmt + Tlag with IIV on CL and V1 only; **F** = iteration-1 structure (1-cmt + Tlag) with IIV on CL and V only — the floor that guarantees a submittable fit.
- Among multiple usable candidates: lowest AIC among those passing the diagnostic thresholds above; LRT only between truly nested pairs (B vs C/D/E, E vs F). A rung that clears usability but misses an RSE/CWRES threshold may still be submitted as the floor, with the limitation documented. A VPC/QPC on the adopted model is expected (final choice).

#### Rationale
Demands from iteration 1 — **met:** the 2-cmt probe with combined error and IIV on the added compartment was fitted exactly as specified, with the perturbed refit; criterion (b) ΔOFV −20.9 ≤ −7.81 and (c) terminal-trend resolution both pass, and I confirm (c) from the panels. **Not met:** usable SEs (a); (d)/(e) unassessable; ω²(Ka) still > 1; the added compartment's IIV collapsed, firing the guard. The disposition structural question is now reasonably settled in favour of 2-cmt; the residual failure is numerical and absorption-driven — both iterations share an inflated ω²(Ka) next to a fixed Tlag and both fail the Hessian, which points at the absorption block, not the peripheral compartment, as the dominant culprit.

Transit absorption is the mechanism the data point to (EDA flat-then-rise onset in a subset, T3 fired twice, a separated η(Ka) right tail, persistent IPRED peak bow): it replaces a hard lag plus inflated Ka variance with a smooth, delayed input whose single variability term (MTT) is better conditioned — hence it, not MM, is the one probe for iteration 3. Pairing it with B and pre-committing a ladder down to a simple, almost-certainly estimable 1-cmt guarantees the loop cannot end without a submittable fit, and prevents a lower OFV without SEs from being argued into the final answer.

### Iteration 3 — Evaluator critique (verbatim; same persistent Evaluator re-addressed via SendMessage)

#### Verdict
ACCEPT — submit **D: iter3D-2cmt-transit4-comb** (2-cmt, Savic transit absorption n=4 fixed, linear elimination, combined error, IIV CL/V1/MTT).

#### Ranked deficiencies
(None blocking. Caveats to carry into the submission:)
1. Residual peak-range over-prediction at the population level: CWRES-vs-PRED dips to −0.34 at PRED 0.75–0.88 in D (windowed loess), exceeding the ±0.25 threshold I set for A — but A's panel smoother shows the same ≈ −0.4 dip, so it is a structure-wide feature of every transit candidate (C −0.32, A −0.22 windowed / ≈ −0.4 panel), not a D-specific defect. DV-vs-PRED in D still bends below identity above ~0.6, and both VPCs show the observed 95th percentile above its simulated CI at ~2–4 h (residual upper-tail variability misfit around the peak).
2. Transit count n is not resolved at the optimum: −2LL continues to fall with n (n=5/6/8: −607/−616/−629) but those fits are unusable (no SEs); the true input is likely even more delayed/peaked than n=4 expresses. n=4 is the largest count that yields usable SEs and a condition number < 1000 (826).
3. No IIV on the peripheral compartment — justified on fixed-effect evidence (recorded in Rationale).

#### Required next probe
(none — ACCEPT)

#### Adoption rule and fallback
(none — ACCEPT). Ranking of usable candidates for the record: **1. D (n=4)** — best usable AIC (−577.76; ΔAIC −21.5 vs A), best QPC (0.199 vs 0.246; pen_drift 0.16 vs 0.54), cov_p50 1.00, all RSE ≤ 22.8% (MTT 2.2%, Q 15.5%, V2 14.0%), cond 826, shrinkage ≤ 19.3%; **2. C (n=3)** — AIC −567.99, cond 248, diagnostics similar to D but no VPC; **3. A (n=2)** — AIC −556.30, passes my pre-committed rule but worse VPC drift (use the primary fit, not the perturbed refit, cond 7507); **4. E (1-cmt transit n=2)** — AIC −526.85, terminal CWRES trend returns (+0.29 to +0.49 at 7–9 h); **5. B (2-cmt FO+Tlag)** — AIC −514.72, ω²(Ka) 1.40 still inflated.

#### Rationale
Iteration-2 demands — **all met.** Probe A was fitted exactly as specified and is usable, passing every pre-committed criterion (usable, ΔAIC −42.4 vs B, CWRES windows, RSEs, ω²(MTT) 0.47 with 22.6% RSE). Comparator B confirmed the diagnosis (dropping ω²(V2) alone restored the Hessian, ΔOFV −0.04). Transit absorption then eliminated the inflated Ka variance entirely: the η(MTT) panel in D is unimodal and symmetric without the separated right tail that η(Ka) showed, the IPRED peak bow is reduced compared with iterations 1–2, and early CWRES-vs-TIME (0–1 h) is within ±0.12. The guard is resolved as stated in iteration 2: the nonlinear-elimination demand was waived because MM would steepen, not flatten, the terminal slope seen in this single-dose design.

The added compartment stands without its own IIV under the precondition's "other evidence" branch: under identical transit absorption, 1-cmt → 2-cmt is worth ΔOFV −33.45 for 2 df, the terminal CWRES trend reappears without it (E), Q and V2 are estimated with ~15% RSE and are stable across n = 2–8 (Q 14–19 L/h, V2 23–29 L), and its previously estimated ω² collapsed to zero (96% shrinkage), so no feasible IIV term exists. D is chosen over A despite D failing my CWRES-vs-PRED window because that rule was written to adjudicate A against B, not to arbitrate between transit counts; D dominates A on AIC (−21.5 for the same parameter count), VPC drift (≈3-fold lower), QPC, and MTT precision, while the peak-range CWRES dip is visible at similar magnitude on A's own panel (≈ −0.4) — a shared limitation of this structure that is reported as a caveat rather than treated as disqualifying. No better-supported, feasible mechanism remains untested (larger n is not estimable with SEs, and the loop has no iterations left).

Self-assessment notes: treat absorption delay/shape as approximate (input sharpens further at n ≥ 5, unestimable usably); peak upper-tail slightly under-predicted (VPC 95th percentile at 2–4 h); peripheral compartment carries no IIV.
