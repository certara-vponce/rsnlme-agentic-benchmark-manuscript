# Evaluator critiques - dataset4-r10

# Iteration 1 critique

## Verdict
REVISE

## Ranked deficiencies
1. **The fit cannot be used. It has no standard errors at a reproducible optimum.** RetCode 1, but the sandwich and FOCE Hessians are both non-positive-definite, the gate says `usable: no` and the condition number is NA. The perturbed re-fit came back to the same optimum (-2LL -515.785) with the same failure, so the parameterisation is the cause, not the starting values. The likely cause is tvTlag = 0.210 h sitting just below the first nominal sample (0.25 h). The lag-time likelihood is not differentiable at sample times, which is a classic reason for a non-positive-definite Hessian.
2. **The absorption model is wrong. The misfit has gone into Ï‰Â²Ka instead of the structure.** Ï‰Â²Ka = 2.16 (CV about 275%). The Î· Ka histogram runs from -2.6 to +2.9, with a sparse, detached right tail (+2 to +3). DV-vs-IPRED bows upward above IPRED â‰ˆ 0.9, and the loess reaches about 1.9 at IPRED 1.5, so individual peaks are under-predicted even after the subject's own ETAs. DV-vs-PRED is flat-topped: PRED caps near 0.8 while DV spreads from 0.03 to 2.1 at the top PRED bins, and the loess falls below identity above about 0.6. One population tlag plus first-order input cannot produce both the fast absorbers (Cmax at 0.25 h) and the late-onset subjects (near zero at 1 h, then a steep rise). This is the generator's own stated "biggest risk", and it has happened. ETA shrinkage is 8â€“26%, so these shapes are data-driven and not prior.
3. **CWRES is positive in the terminal phase.** CWRES vs TIME rises steadily from about -0.3 (0â€“1 h) to about +0.45 (8â€“9 h). CWRES vs PRED is about +0.65 at the lowest PRED and slightly negative at high PRED. In other words, late, low concentrations are under-predicted at the population level. This fits a weakly expressed second disposition phase. Because proportional error dominates (add SD 0.013 ng/mL), it is not clearly a missing additive term. But by the evaluator rule this signature cannot be resolved by Î”OFV alone, and part of it may be a knock-on of the absorption misfit (a wrong early fit pulls V and CL). Its size is moderate, and 0.0% of CWRES fall beyond Â±4.
4. **Î· V is left-skewed** (tail to -0.7) with 23% shrinkage. This is minor. It may be absorption mis-specification leaking into V and should be re-read after the probe.

## Required next probe
Replace first-order absorption plus tlag with a **Savic transit-compartment absorption chain**, keeping everything else the same:
- 1-cmt, linear elimination, Ktr = (n+1)/MTT, no separate Ka.
- IIV on CL, V and MTT (diagonal).
- Combined error, natural domain, kept as in iteration 1.
- Profile the integer n_transit over a small grid (for example n = 2, 4, 6), and take the best of the grid on -2LL.

Why this probe: the flat-then-steep-rise onset in several subjects, together with very early peaks in others, is exactly the delayed, smoothly spread input that a transit chain represents with one subject-varying parameter (MTT). It also removes the non-differentiable lag that is the likely cause of the Hessian failure.

Cost: this is an ODE-bound model, roughly 2â€“6 min per fit for 1-cmt, so about 3â€“4 runs and 6â€“24 min for the grid plus a perturbed re-fit. That is affordable at 2 of 30 runs used.

Required companion arm, in the same iteration: once the best transit fit is found, fit the **same transit + combined-error model as 2-cmt**, with Q and V2 added and no extra IIV at first. This responds to deficiency 3. Keep combined error in this arm, so a terminal-phase additive-error explanation is not confounded with the added compartment.

Optional cheap fallback: fit 1-cmt with first-order absorption and no tlag, with IIV on CL, V and Ka and combined error. It is closed-form, about 30 s. Its job is only to give a usable baseline with standard errors if the transit arm also fails the gate.

## Adoption rule and fallback
These rules are fixed before the probe runs:

- **Precondition for every arm.** An arm is eligible only if the gate says `usable: yes`: all estimates finite and positive, and standard errors present for every parameter. A fit that ends on rounding errors, or a covariance failure, cannot be adopted, whatever its OFV.
- **Transit 1-cmt is adopted as the new reference if all of these hold:**
  - it is usable, with condition number â‰¤ 1000 and every THETA RSE â‰¤ 50%;
  - Ï‰Â²MTT RSE â‰¤ 70% and Î· MTT shrinkage â‰¤ 40%;
  - Î”AIC â‰¤ -2 against iteration 1 (-2LL -515.785, AIC -497.78). The models are not nested, so this uses AIC;
  - DV-vs-IPRED loess stays within 0.15 of identity up to IPRED 1.2, i.e. the peak bow is gone;
  - the early CWRES-vs-TIME loess (0â€“2 h) is within Â±0.3.

  Iteration 1 cannot be "kept" because it is unusable. So if transit fails the gate, the reference becomes whichever is usable out of the no-tlag first-order fallback or a transit grid point. If neither is usable, report that as the iteration-2 finding.
- **The 2-cmt companion is adopted over its 1-cmt transit parent only if all of these hold:**
  - it is usable;
  - Î”OFV â‰¤ -5.99 (nested, 2 df: Q and V2; p = 0.05);
  - Q and V2 RSE â‰¤ 50% each;
  - the late (6â€“9 h) CWRES-vs-TIME loess falls to |â‰¤ 0.2|.

  If any of these fail, keep 1-cmt (EDA trigger T3).
- **Standing caveat for ACCEPT.** If 2-cmt is adopted, its added compartment carries no estimated IIV, so the hard ACCEPT precondition is not met by default. Iteration 3 would then have to test **saturable (Michaelisâ€“Menten) elimination** on the adopted absorption model before an ACCEPT is possible. It is ODE-bound, roughly 2â€“6 min. Its elimination parameters will be poorly identified with only one dose level, so it would be adopted only on usable: yes plus Î”OFV â‰¤ -3.84 per added parameter.

## Rationale
The diagnostics show two problems. The main one is absorption. The IPRED bow above 0.9, the capped PRED with a wide DV spread at the top bins, and the Ï‰Â²Ka of 2.16 with a broad, tailed Î· Ka distribution all show that first-order input with one population tlag cannot describe this population's mix of fast and delayed absorbers. The model has squeezed that structural gap into an implausible absorption-rate variance. The same lag parameter, sitting on the first sampling time, is the most likely reason the Hessian is not positive definite in both SE methods. So one change, a transit chain with IIV on MTT, targets both the structural misfit and the reason the fit is unusable. That is why it is the required probe, rather than adding IIV to tlag, which keeps the non-differentiability.

The second problem is a moderate positive CWRES trend in the terminal phase (about +0.45 by 8â€“9 h, about +0.65 at the lowest PRED). It points to a possible distribution phase that the 9 h window only weakly supports. The rule for this signature is applied: the 2-cmt companion keeps combined error, so Î”OFV is not crediting a compartment for what is really an additive-error deficit. The 2-cmt arm is also fitted on the corrected absorption model, because part of the late trend may disappear once the early phase stops pulling CL and V.

I am not judging this candidate on OFV. An unusable fit's -2LL is not a reference that can be adopted. The order of evidence was: GOF/CWRES/ETA first, then the failed covariance step, then OFV. The adoption thresholds above are fixed now, so a large OFV gain from a fit without standard errors cannot later be argued into the structural claim.



# Iteration 2 critique

## Verdict
REVISE

## Were the iteration-1 demands met?
All three were met.
- **Transit absorption replaced tlag, and the fits are now usable.** Every grid point passed the gate with standard errors. The reference arm (transit n=9) has condition number 297 and max THETA RSE 10.6%. Ï‰Â²MTT is 0.491 (RSE 20.9%, Î·-shrinkage 20.7%), down from Ï‰Â²Ka 2.16. In the Î· MTT panel the iteration-1 tail out to Â±3 is gone; values now span about Â±1.3. Î”AIC is -80 against the unusable iteration-1 fit.
- **The 1-cmt transit arm narrowly misses one adoption criterion.** Its largest DV-vs-IPRED deviation is 0.160 against my 0.15 limit, so it is not adopted on its own.
- **The 2-cmt companion C2 kept combined error and passes my pre-committed rule** on the best-vs-best comparison:
  - Î”OFV -26.99 with 2 df.
  - Q RSE 28.5%, V2 RSE 14.8%.
  - Late CWRES loess (6â€“9 h) is now [-0.07, +0.06]; it was +0.26 to +0.43.
  - DV-vs-IPRED deviation is 0.101.

  I checked the panels myself. C2's CWRES vs TIME is flat. The 1-cmt arm still shows the terminal upward drift and a CWRES-vs-PRED slope of about +0.8 at the lowest PRED down to about -0.5 at the highest. C2 is therefore the adopted reference.
- **The standing caveat now applies.** The Generator accepted it in advance. C2's added compartment has no estimated IIV, so the hard ACCEPT precondition is not met. A nonlinear-elimination candidate has not been fitted. I cannot ACCEPT yet.

## Ranked deficiencies
1. **The hard precondition blocks ACCEPT.** C2 adds a peripheral compartment with no IIV on Q or V2, and no saturable-elimination candidate has been fitted. With a single dose level, an extra compartment and nonlinear elimination are the two explanations of a non-mono-exponential decline that cannot be told apart by dose-normalisation. Only one of them has been tested.
2. **The optimizer does not reproduce its own results, which makes the 2-cmt evidence weaker than Î”OFV -27 suggests.**
   - The same model fitted from different starts spans up to about 60 points of -2LL: n=9 gave -594, -583 and -535.
   - The perturbed C2 (-580.5) is 13.6 points worse than the best 1-cmt fit.
   - In C2's favour: Q and V2 were stable across starts (Q 10.8â€“12.7 L/h, V2 20.6â€“21.5 L), and the late CWRES fix is a diagnostic, not an OFV argument.

   Even so, every final comparison must be best-of-several-starts against best-of-several-starts.
3. **C2's CWRES vs PRED is about -0.5 at the highest PRED (0.75â€“0.87).** The population peak is over-predicted. DV-vs-PRED is still flat-topped: PRED caps at about 0.87 while DV ranges from 0.03 to 2.1 in the top bins. This is absorption-phase variability (slow absorbers sampled near the population Tmax). Î· MTT has a mild right shoulder (+0.3 to +1.3) with 19% shrinkage. It is moderate, shows 0.2% of CWRES beyond Â±4, and with the n grid flat between 6 and 9 there is no cheap structural fix left. Note it; it does not block.
4. **Î· V is no longer meaningfully skewed** (C2: roughly symmetric, about -0.9 to +0.85, 11% shrinkage). The iteration-1 concern is resolved.

## Required next probe
Fit **saturable (Michaelisâ€“Menten) elimination, 1-cmt, with transit absorption fixed at n=9**:
- Parameters: Vmax and Km in place of CL; tvV and tvMTT as before.
- IIV on Vmax, V and MTT (diagonal). Combined error, natural domain.
- Starting values: Vmax/Km â‰ˆ 26 L/h, so the low-concentration CL is preserved, with Km in the range 0.5â€“2 ng/mL, around the observed Cmax of about 0.84. Use at least 3 starts, including Km = 0.3, 1 and 5 ng/mL.
- Expected cost: ODE solver, about 1â€“6 min per fit, so about 3â€“5 runs (budget 15 of 30 used; fine).

Do also:
- Re-fit C2 from at least 2 more starts (closed-form plus transit, about 30 s each), so the final comparison uses each model's best-found optimum.
- **Optional, for the hard precondition:** C2 plus IIV on V2. If Î· V2 shrinkage stays at or below 50% and the fit is usable, the precondition is met by the 2-cmt arm itself.

**Expected outcome, stated now:** MM elimination lowers apparent clearance as concentration falls slowly only at high concentration. On a log scale it produces a decline that accelerates (concave-down) as concentrations fall. The EDA found the terminal decline mostly concave-up (49/69), and the 1-cmt residual is late concentrations above prediction. That is the 2-cmt signature, the opposite of MM. I expect MM to fail. It still has to be fitted, because the rule does not let a predicted outcome substitute for a test.

Iteration 3 is the final choice: run the VPC/QPC on the adopted model and report qpc_score, the largest penalty and cov_p50.

## Adoption rule and fallback
Fixed before the probe runs:

**MM 1-cmt replaces C2 only if all of these hold:**
- (a) The fit is usable: yes (SEs present, finite and positive, condition number â‰¤ 1000) on its best-of-at-least-3-starts optimum. A fit with no SEs or rounding-error termination cannot be adopted.
- (b) Km RSE â‰¤ 50% and Vmax RSE â‰¤ 50%.
- (c) Km is not in a linear regime: Km â‰¤ 5 Ã— the observed max DV (about 10 ng/mL) and not at a bound.
- (d) It beats the 1-cmt linear transit n=9 (best -594.16) by Î”OFV â‰¤ -3.84 (nested, 1 df).
- (e) It beats C2 on AIC (non-nested; C2's best-of-starts AIC, currently -601.15) by Î”AIC â‰¤ -2.
- (f) Late (6â€“9 h) CWRES-vs-TIME loess within Â±0.2.

If (a)â€“(d) pass but (e) or (f) fails, MM is reported as tested and rejected.

**MM plus 2-cmt** may be fitted only if MM passes (a)â€“(d). It is then adopted over C2 only on Î”OFV â‰¤ -3.84 (1 df) with Km RSE â‰¤ 50%.

**Fallback:** keep **C2** (2-cmt, transit n=9, linear elimination, combined error), at its best-of-starts optimum. With MM fitted and rejected, the hard precondition is satisfied and C2 becomes eligible for ACCEPT, subject to the final VPC/QPC.

**If C2's extra-start re-fits all land worse than the 1-cmt transit best by more than 3.84,** the 2-cmt adoption is withdrawn. The 1-cmt transit n=9 becomes the reference, with its 0.160 IPRED deviation accepted as a known limitation.

**QPC check:** cov_p50 < 0.80 on the final model is to be reported as a structural warning, not silently accepted.

## Rationale
Iteration 2 did what iteration 1 demanded. Removing the lag fixed the non-positive-definite Hessian. The transit chain replaced an implausible Ï‰Â²Ka of 2.16 with a well-estimated Ï‰Â²MTT. The 2-cmt companion, with combined error kept, removed the terminal CWRES drift that the 1-cmt arm still shows in its CWRES-vs-TIME and CWRES-vs-PRED panels. The peripheral parameters are precise and stable across starts. On the evidence available, C2 is the best-supported model, and I adopt it as the reference.

I am not accepting, for two reasons. First, the hard precondition: the added compartment has no IIV, and saturable elimination has never been fitted. With one dose level, nonlinear elimination is exactly the alternative that can disguise itself as, or be disguised by, an extra compartment. The rule exists so the loop does not stop on one untested mechanism. Second, the optimizer spread (up to about 60 points of -2LL for the same model) is larger than C2's Î”OFV advantage. So the final ranking must rest on best-of-several-starts optima and on the diagnostics, especially late CWRES, which favour 2-cmt independently of OFV.

I have said in advance that I expect MM to fail on mechanism: concave-up terminal curvature and late concentrations above prediction point to distribution, not saturation. The adoption rule makes that a test, not an opinion. The remaining peak over-prediction at high PRED in C2 reflects absorption variability that the n grid cannot fix. It should be read off the final VPC/QPC (a large pen_cov_tail versus pen_drift) rather than chased with another structural change in the last iteration.



# Iteration 3 critique

## Verdict
ACCEPT

## Were the iteration-2 demands met?
Yes, every one was met, and the rules I committed to in advance decide the outcome without any judgement call.
- **The MM probe was fitted and rejected.** All three starts are unusable. In every one, Km runs off to far above the maximum observed concentration (14.5, 1,666 and 83,036 ng/mL) while Vmax/Km stays at the linear CL of about 26 L/h. Saturable elimination therefore reduces to linear elimination. It fails all six adoption criteria (a)â€“(f):
  - The best -2LL is only 0.55 better than 1-cmt linear, for one extra parameter.
  - The late CWRES drift is still there: I checked the MM panel, and it is +0.25 to +0.46, the same rising loess as 1-cmt linear.

  This is the mechanistic result I predicted. A concave-up terminal phase means distribution, not saturation. MM + 2-cmt (arm D) was correctly not fitted, because it depended on MM passing (a)â€“(d).
- **C2 was re-fitted from multiple starts.** Of five starts, four were usable.
  - The best usable optimum is still -621.15.
  - The best overall optimum (-634.82, b1) has no standard errors, so it cannot be adopted under the rule. Restarting from it gave a usable -618.28 with the same disposition estimates.
  - The disposition estimates reproduce across starts: CL 25.2â€“25.5 L/h, V 93â€“99 L, Q 10.5â€“15.6 L/h, V2 20.6â€“23.0 L.
  - The late CWRES stays flat on every usable optimum.
  - The withdrawal rule (all C2 starts worse than -590.32) did not fire.
- **C2 + IIV on V2 was fitted and rejected.** Î· V2 shrinkage was 99.8â€“99.97% and there were no standard errors. I accept that peripheral IIV is not identifiable with this sampling design.
- **The hard precondition is now met.** A nonlinear-elimination candidate has been fitted and rejected, and the absence of peripheral IIV has been tested rather than assumed. My iteration-2 fallback said C2 becomes eligible for ACCEPT, subject to the final VPC/QPC.
- **The VPC/QPC was run and shows no structural warning:**
  - qpc_score 0.202.
  - cov_p50 = 1.00, well above 0.80.
  - pen_drift 0.333, pen_cov_med 0.
  - The largest penalty is pen_interval (0.837), a variability/interval term, not drift.

## Ranked deficiencies
(none blocking; these are the known limitations to carry into the submission caveats)
1. **The upper tail is under-predicted in the post-peak window.** In the VPC, the observed 95th percentile is about 1.1 across the 2â€“4.2 h bin, above the simulated CI of about 0.75â€“0.98. The largest QPC penalty is pen_interval, and cov_p95 is 0.833. The C2 CWRES-vs-PRED is about -0.5 at the highest PRED. Both point to absorption/disposition variability that the model shares out imperfectly, not to a wrong structure. The eqcut 6-bin choice lumps the 2 h and 4 h samples together, which exaggerates how this looks.
2. **The optimizer does not reproduce its optima.** The same model spans tens of points of -2LL across starts, along an MTT / residual-split ridge. The submitted -2LL (-621.15) is the best usable optimum found, not a guaranteed global one. Disposition parameters are robust to this; tvMTT (0.50â€“0.58 h) and the prop/add split are not.
3. **The peripheral compartment carries no IIV.** This was tested, and the IIV is unidentifiable. The 2-cmt claim rests on population-level Q and V2 only (RSE 28.5% and 14.8% on the adopted fit).

## Required next probe
(none â€” ACCEPT)

## Adoption rule and fallback
(none â€” ACCEPT)

## Rationale
The diagnostics decide this, and every rule I fixed in advance points to C2: 2-cmt, Savic transit with n=9, linear elimination, combined error, IIV on CL, V and MTT.
- Over the loop, the iteration-1 problems were fixed one at a time. Removing the lag fixed the non-positive-definite Hessian, and the transit chain removed the implausible Ï‰Â²Ka. The peripheral compartment removed the terminal CWRES drift, which was the one systematic residual left in the 1-cmt arms (+0.26 to +0.46 at 6â€“9 h, there in both 1-cmt linear and MM).
- On the adopted C2 fit, CWRES vs TIME is flat, 0.2% of CWRES are beyond Â±4, ETA shrinkage is at most 19%, the condition number is 481 and every THETA RSE is at most 28.5%.
- The VPC median follows the observed median in every bin, and cov_p50 is 1.0.

The alternative mechanisms the data could support have been tested and failed on their own terms rather than ruled out by argument:
- Saturable elimination collapses to linear, with Km unbounded.
- Peripheral IIV collapses to the prior.
- The 1-cmt transit model keeps a named late-phase residual trend.

With a single dose level there is no data feature left that the current structure cannot express. The remaining misfit is in the upper variability tail just after the peak (pen_interval, the 2â€“4 h 95th percentile), not in central tendency or drift. That is a variance-allocation limitation a final iteration cannot fix with a structural change, and the QPC rules do not treat it as a reason to revise.

This is an ACCEPT on evidence, not to end the loop early. The submission should report the three limitations above, especially that -621.15 is the best usable optimum found by an optimizer that does not reproduce its own results, and that the 95th-percentile under-coverage is confined to the 2â€“4 h bin.


