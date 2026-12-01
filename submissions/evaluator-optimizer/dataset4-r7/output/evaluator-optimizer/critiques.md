# Evaluator critiques (verbatim, per iteration)

## Iteration 1

## Verdict
REVISE

## Ranked deficiencies
1. **The fit can't be used.** RetCode 1, but `usable: no`. The sandwich step failed with a "non.pos. def. numerical Hessian", so no parameter has an SE and there is no condition number. This alone rules out ACCEPT. The likely cause is that Ka and Tlag can't be separated: Ka went to 4.8 /h, so absorption after the lag is almost instantaneous, and Tlag (0.21 h) sits right at the 0.25 h first-sample grid. FOCE gets a ridge with no curvature in the lag, plus a non-smooth -2LL around Tlag.
2. **The absorption model is wrong (EDA trigger T2 fired).**
   - OMEGA(Ka) is 2.17, roughly 150% CV or more.
   - The ETA(Ka) panel is broad and irregular: a long left tail to -2.6, a main mode near +0.3, and isolated right outliers at +2 to +3. That shape shows subjects that don't share one absorption process. It isn't Gaussian spread around one rate.
   - One population lag can't fit both the immediate absorbers (near Cmax at 0.25 h) and the delayed starters (near zero at 0.5-1 h, then near peak). The model absorbs that mismatch by inflating ETA(Ka).
3. **Peak heights are under-predicted.**
   - DV vs IPRED is tight up to about 0.8 ng/mL, then the loess bows upward: observations above 1 ng/mL are under-predicted, with the curve reaching about 1.9 at an IPRED of 1.5.
   - DV vs PRED: PRED caps at about 0.8, while DV reaches 2.1, with a large vertical spread at the peak.
   - This means the absorption model can't produce sharp, high peaks even per subject. It's another sign of the input-function problem, not of residual error.
4. **There is a positive CWRES trend in the terminal phase.**
   - CWRES vs TIME: the loess runs from -0.3 at 0-1 h to +0.4 at 8-9 h, so the 6-8 h concentrations are under-predicted.
   - CWRES vs PRED: about +0.6 at PRED near 0, falling to 0 at PRED 0.3.
   - The size is modest. No CWRES points fall beyond ±4 (0.0%), and the maximum loess excursion is 1.11 vs PRED.
   - The model already has combined error, so adding an additive term isn't a separate probe. The additive SD is 0.013, so the floor is nearly inactive.
   - This could be a distribution phase, or a side effect of the bad absorption model pulling ke steeper (an under-fit peak gets traded against the tail). It has to be re-read after the absorption fix before any compartment is added.
5. **Shrinkage is acceptable but not ideal.** ETA(V) is 22.6% and ETA(Ka) 26.7%, both under 30%. The ETA(Ka) shape caveat above still applies.

## Required next probe
Replace first-order absorption with lag by **Savic transit-compartment absorption**: 1-cmt, linear elimination, combined error in the natural domain (keep the additive term).
- **Parameters:** estimate MeanDelayTime (initial about 0.6 h) and the integer number of transit compartments n (try n = 3 first; if the engine needs n fixed, also run n = 6 and keep the better one).
- **IIV:** diagonal on CL, V and MeanDelayTime. Put no separate ETA on Ka.
- **Motivation:** the delayed-onset subset in the EDA, OMEGA(Ka) above 1 (T2), and a lag model whose Hessian can't be estimated. A transit chain gives a smooth delay that differs between subjects, which a single Tlag cannot.

After fitting, re-read the terminal CWRES:
- If the CWRES-vs-TIME loess still exceeds +0.3 at 6-8 h, the same iteration (or the next) must also fit a **2-cmt version of the same transit model with combined error**.
- That 2-cmt fit is judged on EDA trigger T3: -2LL drops by more than 10 for 2 df, with Q and Vp RSE both under 50%.

## Adoption rule and fallback
I set this before the probe is run.

**Adoption rule.** The transit candidate is adopted only if every condition holds:
- (a) `usable: yes`, with SEs for every parameter. A fit with no SEs, or one that ends on rounding or Hessian errors, can't be adopted, whatever its -2LL.
- (b) THETA RSE is 50% or less, and OMEGA/SIGMA RSE is 70% or less.
- (c) OMEGA(MeanDelayTime) is 1.0 or less.
- (d) AIC is -500 or lower, at least 2 units below iteration 1's -498.02. The two models are not nested, so I compare AIC rather than ΔOFV.
- (e) The DV-vs-IPRED upward bow above 1 ng/mL is visibly reduced.

The iteration 1 fit gives the AIC to beat, but since it has no SEs it can't be a fallback submission.

**2-cmt sidecar (if triggered).** It is adopted over the 1-cmt transit model only if:
- -2LL drops by more than 10 (2 df);
- Q and Vp RSE are both under 50%;
- it is `usable: yes`;
- the 6-8 h CWRES loess comes within ±0.2.

Otherwise stay 1-cmt.

**Fallback if the transit model fails the rule.** Refit the iteration 1 structure (1-cmt, first-order absorption plus Tlag, combined error) to get a usable fit:
- move the IIV from Ka to Tlag (CL, V, Tlag diagonal);
- restart from perturbed initials (Ka about 2, Tlag about 0.15).

The best `usable: yes` model by AIC is the submission candidate. A model without SEs is never submitted while a usable alternative exists.

## Rationale
The ACCEPT rule isn't met. The fit converged but is unusable: the Hessian isn't positive definite, so there are no SEs and no condition number. I count a covariance failure like that as a hard block. The panels also point to the cause rather than leaving it open. OMEGA(Ka) of 2.17 with an irregular, multi-modal ETA(Ka) histogram means the input function is wrong: the variance term is standing in for a delay mechanism the lag can't express. The upward DV-vs-IPRED bow at the peaks says the same thing. With Ka pushed to 4.8 and Tlag at 0.21 h, the lag model has effectively become a step input, and Ka and Tlag can't be told apart. That explains the Hessian failure.

I'm deliberately putting the terminal CWRES signature second. It's real, but modest: the loess peaks at about +0.4 to +0.6, and no points fall beyond ±4. It's also ambiguous. The EDA found significant late curvature in only 4 of 69 subjects, and 3 of 69 curved the other way. Sampling covers only about 2.8 half-lives. When a mis-specified absorption under-fits the peaks, the estimator often tilts ke to compensate, so the tail can bias as a side effect. The additive error component is already in the model (combined error), so the panel's caveat about a missing additive term is covered, and the 2-cmt probe stays conditional on the trend surviving the absorption fix.

This is iteration 1, so there are no earlier demands to check. In iteration 2 I will hold the modeler to:
- (i) a usable fit with SEs;
- (ii) OMEGA on the delay parameter at 1.0 or less;
- (iii) the peak IPRED bow addressed;
- (iv) the terminal CWRES re-read, and the 2-cmt sidecar fitted if the 6-8 h loess is still above +0.3.

Budget: 1 of 30 estimation runs used, so the ODE-bound transit fits (and the possible 2-cmt sidecar) are affordable.


## Iteration 2

## Verdict
REVISE

## Ranked deficiencies
1. **The terminal CWRES trend is still there in the only usable fit, and the model that fixes it has no SEs.**
   - The usable fit is iter2-1cmt-transit6-comb. In my reading of its CWRES-vs-TIME panel, the loess dips to about -0.25 at 2-3 h and then climbs steadily to +0.4 at 8 h and +0.5 at 9 h. The window means agree: +0.26 at 5.5-7 h and +0.41 at 7.5-9 h.
   - CWRES vs PRED runs from +0.7 at PRED near 0 down to -0.45 at PRED 0.8. This is the same signature as in iteration 1, so the absorption fix did not cause it. It is a disposition feature.
   - The 2-cmt sidecar (iter2-2cmt-transit6-comb) removes it. Its CWRES-vs-TIME loess is flat within ±0.25 everywhere and within ±0.05 from 2.5 to 9 h. Δ-2LL is -38.2 for 2 df, about four times the T3 threshold of 10.
   - The additive term is in both models (add SD 0.018-0.019, RSE 23.7%), so an under-weighted additive error can't explain the trend. A combined-error candidate was in the comparison, as my iteration-1 rule required.
   - But the sidecar failed the sandwich step (non-pos-def numerical Hessian), so Q and Vp RSE can't be assessed. Under the rule I set in advance, it can't be adopted as it stands.
2. **The SE failures look numerical or local, not structural.**
   - Three of four fits fail with the same Hessian message. That includes transit n=3, which has no lag discontinuity and estimates almost identical to the usable n=6 fit.
   - I agree with the orchestrator that the sandwich step in this engine is fragile here. Perturbed restarts are a legitimate way to recover SEs, not a modeling change.
   - The 2-cmt estimates are also unusual: Vp 23.8 L is much smaller than Vc 90.4 L, and Q is 15.6 L/h. A small, quickly equilibrating peripheral compartment can produce a flat Hessian direction, or sit at a local optimum.
3. **The peak IPRED bow was not resolved (iteration-1 demand iii).**
   - Transit n=6, DV vs IPRED: tight to about 0.8 ng/mL, then the loess bows to about 1.93 at IPRED 1.6.
   - 2-cmt sidecar: the bow is smaller (about 1.95 at IPRED 1.75), so the curve sits closer to the line.
   - In both models, CWRES vs PRED drifts to -0.45 or -0.55 at the highest PRED. Some peak misfit remains, but it is modest: 0.2% of CWRES beyond ±4, with a single outlier near +5.
   - n=6 beat n=3 by 23.8 in -2LL, so the delay chain may want to be longer still. That is second-order next to deficiency 1.
4. **The ETA panels are clean.**
   - ETA(MDT) is now unimodal and roughly symmetric, from -1.4 to +1.4. The iteration-1 ETA(Ka) tails out to ±3 are gone.
   - Shrinkage is under 23% everywhere. Condition number for transit6 is 260.
   - Nothing here argues for a covariate or a change in the IIV distribution.

## Required next probe
Iteration 3 is the last, so it must settle the disposition question by getting SEs on the **2-cmt Savic transit model**: n = 6, linear elimination, combined error in the natural domain, IIV diagonal on CL, Vc and MDT, no IIV on Q or Vp. Run these fits:
- **(a) Restart from the sidecar's own estimates, scaled down:** all THETAs × 0.8 and OMEGAs × 0.7.
- **(b) Restart from the sidecar's own estimates, scaled up:** all THETAs × 1.25 and OMEGAs × 1.3.
- **(c) Restart from a different basin:** Vp larger than Vc. Use CL 26, Vc 60, Q 8, Vp 80, MDT 0.55, OMEGAs 0.09/0.09/0.5, with the same error initials as before. This checks whether Vp 23.8 / Q 15.6 is a local solution.
- **(d) Optional:** if any 2-cmt start is usable, refit that start with n = 9, to test whether a longer chain reduces the peak bow. Adopt n = 9 only if it lowers -2LL by at least 5 at equal parameter count and stays usable.

That is 3 to 4 runs, which fits easily in the budget (26 left).

Whichever model is adopted, the final choice gets the 200-replicate VPC and QPC.

## Adoption rule and fallback
I set this before the probe is run.

**Adoption rule for the 2-cmt transit6 model.** It is adopted if at least one start gives a fit that meets every condition:
1. `usable: yes`, with SEs for every parameter. A start that converges but has no SEs can't be adopted, however low its -2LL.
2. Q and Vp RSE are each under 50%. All other THETA RSEs are 50% or less, and OMEGA/SIGMA RSEs are 70% or less.
3. Condition number is 1000 or less.
4. -2LL is -588.05 or lower, at least 10 below the usable 1-cmt transit6 fit (T3, 2 df). Against the unusable sidecar's -616.25, that means landing within 5 units. A clearly worse optimum than the sidecar means that start did not find the same solution.
5. The CWRES-vs-TIME loess over 6-8 h stays within ±0.2.

If more than one start passes, take the lowest -2LL. At the VPC/QPC step, a 2-cmt `cov_p50` below 0.80 is a reason to note the model as structurally suspect in the submission. It does not revert the choice unless the 1-cmt model's QPC is clearly better as well.

**Fallback if no start qualifies.** Submit iter2-1cmt-transit6-comb:
- It is usable, has a condition number of 260, meets my iteration-1 rule (a)-(d) on every count, and has AIC -562.05.
- The submission must record two caveats: a probable unresolved distribution phase (terminal CWRES +0.4 to +0.5 at 8-9 h; Δ-2LL -38.2 for 2 df in a 2-cmt fit that could not be estimated), and the remaining peak IPRED bow.
- No other structure is opened in iteration 3. There is no room to judge a new mechanism after it.

## Rationale
**Iteration-1 demands:**
- **(i) Usable fit with SEs:** met by transit n=6. All RSEs are 23.7% or less and the condition number is 260.
- **(ii) OMEGA on the delay parameter at 1.0 or less:** met. OMEGA(MDT) is 0.55, down from OMEGA(Ka) 2.17, and the ETA distribution is now well behaved.
- **(iii) Peak IPRED bow reduced:** only partly met. The bow is still visible in transit6 and somewhat reduced in the 2-cmt sidecar.
- **(iv) Terminal CWRES re-read, and the sidecar fitted if it persisted:** met, and the sidecar was run correctly.

The absorption switch was clearly right. Transit n=6 beats the lag model by 62 in -2LL, with one fewer parameter.

I'm not accepting transit6 because the GOF/CWRES evidence, which I weigh first, still shows a named, systematic trend. It is positive, confined to the terminal phase, and the same in both iterations. A feasible change already removes it: the sidecar flattens CWRES vs TIME and drops -2LL by 38 for 2 df. The only thing missing is standard errors, and the evidence points to a numerical cause rather than a non-identifiable structure. The no-lag transit3 model fails the same way, and the sidecar's ETA shrinkage is low (6-17%). Accepting now would mean accepting with a better-supported mechanism left unresolved, which the ACCEPT rule forbids.

Iteration 3 is the last, so I've limited the probe to estimating that one mechanism from several starts, plus an optional n = 9 refinement. The fallback is a fully usable model, so the loop ends with something defensible either way. I'm leaving the remaining peak bow as a documented limitation. A single proportional-plus-additive model with log-normal MDT is a reasonable stopping point for 74 subjects with about one pre-Cmax sample each.


## Iteration 3

## Verdict
ACCEPT

## Ranked deficiencies

## Required next probe

## Adoption rule and fallback

## Rationale
**Iteration-2 demands and the rule I set in advance:**
- **Run the 2-cmt Savic transit model (n = 6, combined error) from several starts:** met. Starts (a), (b) and (c), including the Vp > Vc basin, all reached the same solution: CL about 25.4, Vc about 91, Q about 15, Vp about 24, MDT about 0.55. The Vp > Vc basin also collapsed back to it, so this is the data's solution and not a local artifact of the start.
- **Optional n = 9 refinement:** done. n = 9 was 1.06 worse in -2LL at equal parameter count, so it is correctly not adopted.
- **One small deviation:** the residual SD initials were not perturbed. It doesn't matter, because all starts converged to the same point.
- **Adoption rule:** iter3-2cmt-transit6-comb-b passes all five conditions:
  - (1) `usable: yes`, with SEs for every parameter.
  - (2) Q RSE 20.9% and Vp RSE 13.4%; every other THETA RSE is 9.2% or less, and OMEGA/SIGMA RSEs are 22.1% or less.
  - (3) Condition number 488.
  - (4) -2LL -611.36, which is 33.3 below the usable 1-cmt fit for 2 df, and within 4.86 of the sidecar optimum.
  - (5) In my reading of its panel, the CWRES-vs-TIME loess sits within ±0.05 from 2.5 to 9 h.

**Panels.** GOF/CWRES/IIV, which I weigh first, now has no named trend in the terminal phase. The +0.4 to +0.5 terminal rise that showed up in both earlier iterations is gone. What remains:
- an early dip of about -0.2 at 0-1.5 h;
- a slight negative drift in CWRES vs PRED at the highest PRED, down to about -0.55 at 0.85;
- a modest upward bow in DV vs IPRED above about 1 ng/mL.

All three were already present, or larger, in every earlier candidate, and n = 9 did not reduce them. They look like the limit of what one log-normal MDT can express with about one pre-Cmax sample per subject, not a fixable structural error. Only 0.2% of CWRES fall beyond ±4. The ETA panels are unimodal and roughly symmetric, with shrinkage at 14.8% or less, so nothing points to a missing covariate or a wrong distributional assumption.

**VPC/QPC.**
- QPC: 0.291 for the 2-cmt model vs 0.276 for the 1-cmt. That 0.015 gap is inside the 0.02 tie band, so the tie-break defers to OFV/BIC, which clearly favour the 2-cmt model: Δ-2LL is -33.3 for 2 df, and BIC is -549.7 vs -528.7.
- Within the QPC, the 2-cmt model has lower drift (0.43 vs 0.52) and lower tail-coverage penalties (0.17 vs 0.33). Its coverage is uniform at 0.833 across p05/p50/p95, against the 1-cmt model's 0.667/1.000/0.667. cov_p50 0.833 is above the 0.80 bar.
- The two VPC misses (observed median above the simulated CI at 0-1 h; observed 95th percentile above at 2-4 h) also appear in the 1-cmt VPC. They don't separate the models, and they match the known limit on early absorption heterogeneity.

**Why ACCEPT.** The model converged with SEs, and no RSE, shrinkage, condition-number or BOUNDARY flag is left that a feasible change would fix. The data-supported alternatives have been tested: lag vs transit absorption, n = 3/6/9, and 1- vs 2-cmt.

**Caveats for the submission:**
1. **Not at the lowest -2LL found.** Start (b) stopped 4.86 units above the -616.22 optimum that (a), (c) and the sidecar reached, at essentially identical estimates. The SEs therefore come from a point near the optimum but not at it, and the optimum itself is where the sandwich step fails.
2. **The peripheral compartment may be absorbing absorption shape.** It is small and fast-equilibrating (Vp about 24 L vs Vc about 91 L, Q about 15 L/h), against sampling that covers only about 2.8 half-lives. It may be partly picking up absorption-shape curvature rather than pure tissue distribution, which is the Generator's own stated risk. So Q and Vp should be reported with a lower structural confidence than CL and Vc.
3. **Early-absorption residual misfit remains:** the 0-1 h VPC median miss, the 2-4 h 95th-percentile miss, and the upward IPRED bow above 1 ng/mL.

**Ranking if the orchestrator needs one:**
1. iter3-2cmt-transit6-comb-b (accepted).
2. iter2-1cmt-transit6-comb (usable, but with an unresolved terminal trend).
3. iter3-2cmt-transit6-comb-d, n = 9 (usable; 1.06 worse than (b) in -2LL at equal parameter count, so not adopted under the ≥5 rule).

All other fits are unusable.


