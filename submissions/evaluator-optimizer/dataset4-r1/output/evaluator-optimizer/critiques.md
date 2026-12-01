# Evaluator critiques — dataset4 (evaluator-optimizer, RsNLME)

---

# Iteration 1 critique

## Verdict
REVISE

## Ranked deficiencies
1. **The fit is unusable: there are no standard errors.** The numerical Hessian of -2LL is not positive definite, so the SE column is empty for every parameter and there is no condition number. On RsNLME this counts as an aborted covariance step, so the fit cannot be submitted whatever its OFV. The most likely cause is absorption that the data cannot identify. The fit has a population TLAG plus a KA with IIV variance 2.19 (about 280% CV on the log-normal scale; trigger T2 fired). tvKa also moved from 2.5 to 4.8 /h. Subjects have a median of 1 sample before Cmax, so KA, TLAG and the KA ETA are trading off against each other.
2. **The KA ETA distribution is not normal, which points to an onset mechanism the model is missing.** The eta_panel (shrinkage 25.7%, below the 30% flag, so the shape can be read) is skewed. Most of the mass sits between -2.5 and +0.5, and a separate right tail of fast absorbers sits at +2 to +3. This matches the EDA: some subjects are flat and then rise steeply, others peak before 0.5 h. A single population lag pushes all the onset variability into KA, and that is what inflates its IIV. This needs a change of mechanism, not variance tuning.
3. **Individual fits under-shoot the peaks.** In DV vs IPRED the loess sits above the identity line from about 0.8 ng/mL to the top observation of about 2 ng/mL (loess 1.93 at IPRED 1.5). DV vs PRED falls below the identity line at the highest PRED (~0.8). This is a bow in the peak concentration range: a first-order input after a lag gives peaks that are too blunt. A transit (gamma-shaped) input gives sharper peaks and is the natural fix.
4. **CWRES rise in the terminal phase.** CWRES vs TIME runs from about -0.25 before 2.5 h to about +0.45 at 8-9 h. CWRES vs PRED is about +0.4 at the lowest PRED (0.1-0.2 ng/mL, the 6-8 h samples). The trend is modest (0% of CWRES beyond ±4) and limited to the terminal phase. ΔOFV cannot tell a missing additive error component from an unmodelled distribution phase. Any next candidate must therefore carry combined additive + proportional error before this signal can be blamed on a missing compartment.
5. **Shrinkage is fine** (CL 7.9%, V 22.7%, KA 25.7%, EPS 17.6%), and the CL and V estimates match NCA (26.5 L/h and 105 L against about 26 and 115). Disposition is not the problem; absorption is.

## Required next probe
Fit a **1-compartment model with transit-compartment absorption in place of the population lag time**:
- Estimate the mean transit time (MTT) and the number of transit compartments, either as a continuous gamma/Savic-type NN or as a small fixed-N scan if NN is not estimable. KA stays as the final absorption rate.
- **Put IIV on MTT.** Keep IIV on KA only if it is estimable; drop it if its variance exceeds 1.0 or its shrinkage exceeds 40% (trigger T4).
- Keep diagonal IIV on CL and V.
- Use **combined additive + proportional residual error**, which is required because of the terminal CWRES signature.

What motivates it: the flat-then-steep onset in some subjects against early peaks in others, the bimodal/skewed KA ETA with variance above 100% CV under a fixed lag, and the DV-IPRED under-shoot at the peaks.

Cost: this needs the ODE solver, at roughly 10-100x the cost of a closed-form fit. That fits comfortably within the 29 remaining estimation runs.

Run a **cheap closed-form control in the same iteration**: the iteration-1 structure (1-cmt, TLAG, CL/V/KA) with combined error, with IIV moved from KA to TLAG. If KA IIV cannot coexist with TLAG IIV, leave KA without IIV. This control shows whether the terminal CWRES trend is a residual-error artefact, and whether a parameterisation alone restores a positive-definite Hessian. Do not add a 2-cmt model this iteration. 2-cmt is tested only if the terminal trend persists under combined error (rule T3).

## Adoption rule and fallback
These rules are fixed before the probe is run. The reference OFV is -2LL = -520.30 from iteration 1, which is unusable but has a comparable likelihood.
- **Transit + combined error is adopted only if all of the following hold:**
  1. `usable: yes`, with SEs present for every parameter. A RetCode of 1-3 alone does not count.
  2. Condition number ≤ 1000.
  3. Every THETA has RSE ≤ 50%, and every OMEGA/SIGMA has RSE ≤ 70%. The one exception is an additive-error SIGMA that collapses toward 0: in that case drop the additive term and refit once.
  4. ΔOFV ≤ -5.99 against -520.30. This is the 2-df test for net added parameters; if the net parameter change differs from 2, use the matching chi-square critical value and state the df.
  5. The CWRES-vs-TIME loess satisfies |loess| ≤ 0.30 over 6-9 h.
  6. The DV-vs-IPRED bow above 0.8 ng/mL is visibly reduced.

  A probe that improves OFV but has no SEs, ends on rounding errors, or puts NN or MTT at a bound is **not adoptable**, however large its OFV gain.
- **Fallback 1:** if the transit fit fails the rule but the closed-form control (TLAG with IIV, combined error) is `usable: yes` and meets the RSE and condition-number limits, the control becomes the working model.
- **Fallback 2:** if neither is usable, the working model is the iteration-1 structure with KA IIV removed and combined error. Iteration 3 then tests 2-cmt with combined error only if the terminal CWRES trend (> +0.3 at 8 h) persists.
- **What the evaluator will check next time:**
  - Whether the terminal CWRES trend survives combined error. If it does, iteration 3 must test 2-cmt with IIV on the peripheral parameters, and ACCEPT stays blocked until it does.
  - Whether the KA/MTT ETA distribution is unimodal.

## Rationale
Iteration 1 is a sensible anchor and its disposition is credible: CL/F 26.5 L/h, V/F 105 L and t1/2 2.75 h all match NCA, and ETA shrinkage is low. It cannot be accepted, because the Hessian is not positive definite and there are no SEs. On this engine that is a hard failure. The diagnostics point at where the fit breaks. KA carries IIV with about 280% CV, its ETA distribution is skewed with a separate fast-absorber tail, and individual predictions under-shoot the highest peaks. Together with the EDA's mixture of flat-then-steep onsets and peaks before 0.5 h, this means a single population lag plus first-order absorption cannot express between-subject variability in onset timing. The model compensates through an unidentifiable KA ETA, and that is what breaks the Hessian. Transit absorption with IIV on MTT is the mechanism designed for this pattern, so it is worth its ODE cost.

The terminal CWRES rise (+0.45 at 8-9 h, +0.4 at the lowest PRED) is real but modest, with no points beyond ±4. Per the evaluation rules, a positive trend confined to the terminal phase cannot be blamed on a missing compartment until a combined-error model has been tried. Combined error is therefore mandatory in both iteration-2 fits, and 2-cmt is held back until that test is done. Single-dose linearity is untestable here, so the nonlinear-elimination precondition only applies if a later iteration adds a compartment whose IIV is poorly supported. If that happens, I will deal with it explicitly then rather than require a saturable-elimination fit that the design cannot identify.

This is iteration 1, so there are no earlier demands to check yet. The demands carried forward are:
- (a) a usable fit with SEs;
- (b) absorption-onset variability handled by a mechanism, not by an inflated KA IIV;
- (c) combined error to resolve the terminal CWRES trend;
- (d) a conditional 2-cmt test if (c) does not remove the trend.

---

# Iteration 2 critique

## Verdict
REVISE

## Ranked deficiencies
1. **A terminal-phase misfit persists with a named trend.** In iter2b, CWRES vs TIME runs from about -0.2 over 0-3 h to +0.2 at 6 h, +0.4 at 8 h and +0.5 at 9 h. CWRES vs PRED falls steadily from about +0.45 at PRED 0.12-0.15 (the 8 h samples) to about -0.35 at PRED 0.8. I checked both in the PNG, and the shape is essentially the iteration-1 shape. Combined error was tried and its additive SD collapsed to 0.001 ng/mL, so a missing additive floor does not explain the trend. The model predicts too fast a decline late and too high a level near the peak. That is a structural signature of an unmodelled distribution phase. It matches the EDA's early-vs-late post-peak slope ratio of 1.37, with early decline more than 1.5x steeper in 31/69 subjects. My pre-committed condition (d) has therefore fired.
2. **The DV-vs-IPRED bow above about 0.8 ng/mL is not reduced.** The loess reaches about 1.95 at IPRED 1.55, and it is present in iteration 1, iter2b and the control alike. Changing the absorption model did not fix it, so the cause is not absorption shape alone. A 2-compartment model, with a fast distribution phase giving a higher and sharper individual peak, is the remaining structural explanation. If 2-cmt also fails to move it, I will record it as a known limitation rather than chase it.
3. **Adoption criteria 5 and 6 for the transit probe were not met** (terminal CWRES within ±0.30, and a smaller peak bow). By the letter of my rule, iter2b is not adopted as final. It is the working reference. See the Rationale for why Fallback 1 (switching to the control) does not apply.
4. **The closed-form control is worse on every measure.** Its -2LL is 54.2 points worse with two more parameters (ΔAIC +58.2). Its CWRES-vs-PRED loess reaches an excursion of 1.02, including four samples predicted at zero before the individual lag. TLAG IIV shrinkage is 28.1%, close to the flag. The terminal CWRES trend is also still present: about +0.3 at 8 h and +0.35 at 9 h, even with an additive SD of 0.024 that was estimated rather than collapsing. That rules out the error model as the cause in both structures. The control is retired.

## Required next probe
Fit a **2-compartment model with Savic transit absorption (n=3, as in iter2b)**:
- linear elimination;
- proportional error, because combined error has already been shown to collapse;
- IIV on Cl, V, MeanDelayTime, plus **IIV on V2**, the peripheral parameter that carries the structural claim;
- initial estimates: Cl 26, V 60, Cl2 15, V2 60, MTT 0.47; omega V2 0.10.

If peripheral IIV gives a non-positive-definite Hessian, refit once with the V2 IIV removed and record this. The added compartment must then be justified on the CWRES evidence below, not by default.

**Run in the same iteration as a companion: 1-cmt transit3 with Michaelis-Menten elimination** (Vmax and Km, IIV on Cl→Vmax, V and MTT, proportional error). This is required now because iteration 3 is the last, and the evaluation rules require a nonlinear-elimination comparator whenever an added compartment's IIV fails. Elimination linearity cannot be tested on this single-dose design (100 µg only). The data also point the opposite way to saturation: saturable elimination predicts a *steeper* late phase, but the observed late values sit *above* the predictions. I therefore expect Km to drift high or be poorly estimated, and the companion's main job is to document that.

**Optional, if budget allows:** a 1-cmt transit with n=6, to check the n=3 choice against the peak bow. The MTT ETA is unimodal with variance 0.65 (below 1.0), so the generator's own trigger for an n-scan has not fired.

## Adoption rule and fallback
The reference is iter2b: -2LL -558.531, 7 parameters, usable, condition number 104.6.

**2-cmt + transit3 is adopted only if all of the following hold:**
1. `usable: yes`, with SEs for every parameter.
2. Condition number ≤ 1000.
3. THETA RSE ≤ 50% for every THETA, including Cl2 and V2.
4. OMEGA/SIGMA RSE ≤ 70%.
5. V2 ETA shrinkage ≤ 50%, and the V2 variance is not near 0 (> 0.01).
6. ΔOFV ≤ -11.52 against iter2b. The model is nested with 3 added parameters (Cl2, V2, omega V2), and rule T3 asks for 3.84 per added parameter. This is stricter than the chi-square critical value of 7.81 at 3 df, and stricter than the boundary-mixture value. If V2 IIV had to be dropped, the threshold is ≤ -7.68 for 2 added parameters.
7. **The terminal CWRES-vs-TIME |loess| is ≤ 0.30 over 6-9 h.**

Without criterion 7, the OFV gain does not support a structural claim.
- A fit that converges without SEs, puts Cl2 or V2 at a bound, or improves OFV only through an unestimable peripheral term is **not adoptable**.
- A fit that needed V2 IIV dropped must also meet criterion 7, or it is not adopted.

**The MM companion is adopted only if all of the following hold:**
- usable with SEs;
- Km RSE ≤ 50%;
- the Km estimate lies within the observed concentration range (≤ 2 ng/mL);
- ΔOFV ≤ -3.84 at 1 df against iter2b;
- the terminal CWRES |loess| is ≤ 0.30.

If both companions qualify, the lower AIC wins (they are non-nested). Otherwise the one that passes wins.

**Fallback:** if neither passes, **iter2b (1-cmt, transit n=3, proportional error) is the submission**. It must carry these documented caveats:
- the unresolved terminal CWRES trend of +0.4-0.5;
- the peak bow;
- that 2-cmt and MM were tested and could not be estimated or did not improve the fit.

The full-data sensitivity fit (EDA T5) then runs on whichever structure is chosen. Either way the iteration-3 winner gets the VPC/QPC. Because there is no iteration 4, a QPC cov_p50 below 0.80 is recorded as a caveat, not reopened.

## Rationale
The iteration-1 demands, in turn:
- **(a) A usable fit with SEs: met.** iter2b has SEs, a condition number of 104.6, a largest THETA RSE of 9.3% and a largest OMEGA RSE of 22.3%.
- **(b) Onset variability handled by a mechanism rather than an inflated KA IIV: met.** The MTT ETA is unimodal with about 92% CV, RSE 21.3% and shrinkage 24.5%, against iteration 1's KA ETA at about 280% CV with a separate fast-absorber tail. I accept the generator's declared deviations as engine constraints: fixed n because continuous NN is refused, and no separate KA in the Savic chain. Its non-nested argument is moot, because the gain of -38.2 in -2LL with one fewer parameter (ΔAIC -40.2) clears any threshold.
- **(c) Combined error to resolve the terminal trend: met as a test, negative as a result.** The additive term collapsed, and I pre-committed the proportional-only refit for exactly that case. The trend is not an error-model artefact.
- **(d) A conditional 2-cmt test: triggered now.** The trend exceeds +0.3 at 8 h after combined error, so 2-cmt is the required probe.

On Fallback 1: I wrote that the control becomes the working model "if the transit fit fails the rule". By the letter of the rule, the transit fit missed criteria 5 and 6. I am not applying that fallback. The control misses the same terminal-trend criterion, with a trend of about +0.3-0.35 late, and it is worse on OFV (+54 points), on CWRES-vs-PRED (|loess| 1.02 against 0.57) and on parameter count. The fallback was meant to protect against an absorption mechanism that could not be estimated, and iter2b is fully estimable. I am stating this deviation openly rather than arguing it away. iter2b is the working reference, not the accepted final model.

The remaining misfit is the same in both structures: positive CWRES in the terminal phase, negative near the peak, and a monotone slope across PRED. It does not respond to the error model or to the absorption model. That leaves disposition, and 2-cmt is the hypothesis the data support. The MM companion is fitted alongside only so the nonlinear-elimination precondition is discharged before the loop ends. Saturable elimination is unlikely here, because the misfit runs the wrong way for saturation. Both companions are ODE fits taking about 20 s each, with 26 estimation runs left, so cost is not a constraint.

---

# Iteration 3 critique

## Verdict
ACCEPT — **iter3f-1cmt-transit6-prop-pert**

I am accepting it despite two named numbers, given below: a terminal CWRES trend, and a QPC whose largest penalty is the tail coverage (pen_cov_tail).

## Ranked deficiencies
These are the caveats the submission must carry. They do not block acceptance.

1. **The terminal-phase misfit is still there in the accepted model.** In iter3f, CWRES vs TIME runs from about -0.2 at 1.5 h to about +0.5 at 9 h, and CWRES vs PRED falls steadily from +0.6 at PRED 0.05 to -0.45 at PRED 0.8 (max loess 0.79). I checked both in the PNG; the shape is the same as in iter1 and iter2b. Neither combined error (iter2c, iter2) nor MM elimination (iter3a) removes it. A distribution phase does remove it: iter3d CWRES vs TIME is flat at about 0 from 2.5 to 9 h. So the data carry a real second disposition phase that this model does not express.
2. **QPC (200 replicates):** score 0.293, largest weighted penalty pen_cov_tail (raw 0.417), cov_p05/p50/p95 = 0.50 / 1.00 / 0.67, pen_drift 0.562. cov_p50 is 1.00, so the median trend is captured and the structure is not grossly wrong. The weaknesses are in the tails (p05 coverage 0.50). On the VPC, the observed 95th percentile at about 4 h (~1.1) sits above the simulated band (~0.8-0.9). That miss also appears in the 2-cmt VPC, so it is not caused by the compartment choice.
3. **The DV-vs-IPRED bow above about 0.8 ng/mL persists in every fit, the 2-cmt included** (loess ~1.95 at IPRED ~1.7). No structure tried here explains the highest peaks. Record it as a limitation.
4. **The 2-cmt structure the data favour cannot be estimated on this design.**
   - iter3d/iter3e reach the same optimum from two starts (-2LL -610.23).
   - Against the matched 1-cmt n=6 fit, -2LL is 35.6 points lower with 2 extra parameters. QPC is 0.216 against 0.293. Vss is 115 L, matching NCA.
   - The Sandwich SE step fails (non-positive-definite Hessian) in all four 2-cmt fits.
   - Peripheral IIV collapsed (omega V2 0.003, shrinkage 95.5%).
   - The Fisher-Score fit (iter3g) stalled 7 points above the optimum, with Cl2 RSE 57.2% and a V–Cl2 correlation of 0.76.
   - The distribution half-life (~0.6 h) overlaps the absorption MTT (~0.55 h), and subjects have a median of 1 sample before Cmax. Peripheral parameters and absorption therefore trade off; this is genuine weak identifiability, not a numerical accident.

## Required next probe
(none — ACCEPT; no iteration remains)

Post-acceptance, already pre-committed and not a loop probe: run the EDA T5 full-data sensitivity fit (restoring the TIME-0 record) on iter3f, and report it as material if any parameter moves more than 10%.

## Adoption rule and fallback
(none — ACCEPT)

**Ranking for the record:**

*Adoptable* (usable: yes, meets every pre-committed RSE, condition-number and optimum check):
1. **iter3f-1cmt-transit6-prop-pert**: -2LL -574.611, 7 params, AIC -560.61, cond 72.4, max THETA RSE 11.5%, max OMEGA RSE 21.6%, shrinkage ≤ 22.6%, QPC 0.293. **Accepted.**
2. iter2b-1cmt-transit3-prop: -558.531, 7 params, cond 104.6. Same structure with n=3; 16.1 points worse at equal parameter count.
3. iter2c-1cmt-oral-tlag-comb: -504.350, 9 params, cond 258. Retired control.

*Not adoptable:*
- iter3d = iter3e (2-cmt n=6, no V2 IIV): best diagnostics, OFV and QPC, but usable: no (no Sandwich SEs). It fails pre-committed criterion 1 and is selectable only if explicitly declared unusable. Second-best overall on the evidence.
- iter3g: Fisher-Score SE deviation. It sits off the optimum (+7.0) and Cl2 RSE 57.2% fails criterion 3.
- iter3b: a local minimum, superseded by iter3f.
- iter3a (MM): Km 7,839 ng/mL, cond 243,115, no gain in -2LL; it collapsed to linear elimination.
- iter3c and iter3 (2-cmt n=3): usable: no.
- iter1: usable: no.

## Rationale
**Iteration-2 demands:**
- The 2-cmt + transit n=3 probe was fitted exactly as specified, followed by the pre-committed refit without V2 IIV. It **met** criteria 6 (ΔOFV -34.7 at 2 df) and 7 (terminal CWRES ≤ 0.2). It **failed** criteria 1 (no SEs), 5 (V2 shrinkage 95.5%), and 3 (under the Fisher-Score deviation, Cl2 RSE 57%).
- The MM companion was fitted, and saturation was rejected on every gate. This discharges the hard precondition that a nonlinear-elimination comparator be fitted whenever an added compartment's IIV fails. That linearity cannot be tested on this single-dose design is documented through the collapse itself: Vmax/Km equals the linear CL of 26.4 L/h.
- The optional n=6 probe was run and improved -2LL by 16.1 (1-cmt) and 17.0 (2-cmt) at equal parameter counts. The orchestrator's extra fits (iter3d, the perturbed restarts iter3e and iter3f, the SE-method sensitivity iter3g) were disclosed and are reasonable responses to the loop's own results.

**Why I did not pick the 2-cmt model.** iter3d has the best diagnostics, and the case for a second disposition phase is real. In iteration 2, though, I fixed the rule in advance: a probe that improves OFV but yields no standard errors is not adoptable. That rule existed for exactly this situation, a large and diagnostically attractive gain that the design cannot estimate.

The Fisher-Score attempt does not rescue it, because it did not return to the optimum and its Cl2 RSE is above 50%. Accepting iter3d would also mean declaring a usable: no fit as the submission. Its peripheral compartment carries no IIV, and its peripheral parameters are confounded with absorption. Changing the rule after seeing the result is what pre-commitment is meant to prevent.

The pre-registered fallback was the 1-cmt transit linear model. iter3f is that same structure with the better-supported whole-n choice (n=6), and it improves on iter2b by 16.1 points at equal parameter count. It is the faithful application of the fallback, not a new claim.

**What the submission should state.** The structural fixed effects of iter3f are well determined: CL/F 26.45 L/h (RSE 3.8%), V/F 108.9 L, MTT 0.506 h, and IIV of about 30% CV on CL, 29% on V and 82% on MTT. The ETA distributions are unimodal and shrinkage is low. The fit report must state plainly that:
- the data show a short distribution phase, which the 2-cmt fits estimate at about 0.6 h half-life with Vss ≈ 115 L, that cannot be estimated with SEs on this sampling design;
- the 1-cmt model consequently leaves a terminal CWRES trend of +0.5 at 9 h and under-covers the lower 5th-percentile tail (cov_p05 0.50);
- iter3d is the documented structural alternative.

This ACCEPT reflects the pre-committed rule and the evidence. Remaining budget was not a factor: every better-supported mechanism has been tested, and none that is estimable remains.
