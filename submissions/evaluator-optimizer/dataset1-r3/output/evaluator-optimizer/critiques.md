# Evaluator critiques — dataset1-r3

# Iteration 1

## Verdict
REVISE

## Ranked deficiencies
1. **The saturable parameters are not identified, so the proposed model only suggests a mechanism and does not establish one.** In iter1-1cmt-iv-mm-prop, tvKm is 47.2 mg/L. That is about 2.5 times the highest observation (18.9 mg/L) and about 6 times the typical C0 (~8 mg/L). corr(tvVmax, tvKm) = 0.995. Vmax/Km = 2.86 L/h, which is essentially the linear CL (2.61 L/h). The individual RSEs (41.8% and 46.8%) are under the 50% flag only on paper: with a correlation of 0.995, only the ratio is estimated. EDA trigger T1 asks for Km inside ~0.1-15 mg/L, and "Km runs high (>>20)" sends the decision to linear. This fit lands on the linear branch of the Generator's own pre-stated rule.
2. **The OFV gain does not support the saturable claim.** ΔOFV (MM − linear) = −4.35 for +1 parameter, and the two models are not nested, so no chi-square applies. AIC favours MM by 2.35 and BIC favours linear by 2.03. The two criteria disagree, and the parameter MM adds (Km) is not well determined. So the more elaborate model does not win.
3. **The decisive nested test has not been run, so "linear" is still an assumption.** The design has a single dose level, and the only within-design cue is day-1 log-concavity (26/40 subjects, Wilcoxon p = 0.004; early t½ ~10 h vs late ~7 h). Pure MM with Km pinned near 47 mg/L can only bend the curve by about 15% between C = 8 and C = 1. That is far short of the ~40% half-life shift the EDA reports. Neither model fitted so far can say whether a lower-Km saturable component exists. The parallel linear + MM model can.
4. **No perturbed-start re-fit exists for either candidate**, so neither can be ranked finally under the candidate-panel rules.
5. **Minor and not decisive: a faint residual arch in the linear model.** CWRES vs PRED for linear bows to ~+0.05 at 4-5 mg/L and ~−0.15 at PRED ~1 and ~8 mg/L (max |loess| 0.14; MM reduces it to 0.10). CWRES vs TIME runs slightly negative for both models (~−0.1 to −0.2), with no funnel and no positive terminal trend. Both have 0% of CWRES beyond ±4, so the 15% rule does not fire. The GOF IPRED panels sit on the identity line for both. The PRED panels under-predict above PRED ~7 equally for both, which is the expected IIV-on-V spread at C0 and not a bow. The ETA panels for nVmax/nCl are mildly right-skewed (mode ~−0.15, tail to +0.6), but they are not bimodal and shrinkage is under 4%. Covariates are out of scope, so this needs no action. No error-model change is indicated: there is no terminal positive CWRES trend, so a combined-error candidate is not required here.

## Required next probe
Fit the **1-cmt IV parallel linear + Michaelis-Menten elimination model** (CL·C + Vmax·C/(Km+C)), proportional error, IIV on CL and V (diagonal).
- **Starting values:** tvCl ~1.5 L/h, tvVmax ~10 mg/h, tvKm ~5 mg/L. Start Km inside the observed range on purpose, so the fit is not seeded at the 47 mg/L ridge.
- **Perturbed-start re-fit:** run one with THETAs ~2x and OMEGAs x3-5.
- **Km likelihood profile:** fix Km at 1, 3, 10, 30 and 100 mg/L, re-estimate the rest, and record −2LL for each (5 cheap fits; budget is 2/30).

The profile is the direct identifiability test for saturable elimination that the single-dose design otherwise cannot settle. The motivating data feature is the concave day-1 log profile.

Also run the perturbed-start confirmation re-fit of iter1-1cmt-iv-lin-prop, since it is the fallback.

A 2-cmt linear bracket (EDA T2) is optional. The concave day-1 shape (late slope steeper than early) and accumulation at or below the 1-cmt prediction point the opposite way from a distribution phase.

## Adoption rule and fallback
Pre-committed before the probe is run.

**Adopt parallel linear + MM only if ALL of these hold:**
- (a) It is usable: RetCode 1-3, finite positive estimates, SEs present for every THETA, condition number < 1000. A fit without SEs, or with any THETA on a boundary, is not adoptable, whatever its OFV.
- (b) −2LL ≤ 1226.375, i.e. ΔOFV ≤ −5.99 vs linear (1232.365); nested, 2 df, boundary null.
- (c) Km is inside 0.1-20 mg/L with RSE < 50%, Vmax RSE < 50%, and |corr(Vmax, Km)| < 0.95.
- (d) CL_lin is either clearly positive (RSE < 50%) or collapses towards 0. If it collapses, re-state the model as pure MM with Km inside the range, and require the same Km and Vmax precision.
- (e) The Km profile has a real interior minimum: −2LL at Km = 100 is at least 3.84 above the profile minimum.
- (f) The perturbed-start re-fit reproduces −2LL within 0.5 and the THETAs within 10%.
- (g) CWRES vs PRED max |loess| ≤ 0.14, with no new named trend.

**If (b) passes but (c), (e) or (f) fails:** report saturable elimination as "suggested but not established". Do not present Vmax or Km as determined, and submit the linear model with that caveat stated.

**Fallback:** iter1-1cmt-iv-lin-prop (1-cmt IV linear, proportional error), on condition that its perturbed-start re-fit reproduces it. Declare it as "linear; saturable axis tested and not identifiable on a single dose level". It should not be declared as "linear by default". The pure-MM fit from iteration 1 is not adoptable in any branch, because its Km sits outside the observed range and corr(Vmax, Km) = 0.995.

## Rationale
The diagnostics come first, and they do not separate the two iteration-1 fits. Both have clean CWRES vs TIME and vs PRED (0% beyond ±4, no funnel, no terminal positive trend) and tight IPRED fits, and shrinkage is under 7% throughout. The only visible difference is a faint arch in linear CWRES vs PRED (0.14) that MM flattens slightly (0.10). That is a small structural cue in the direction of saturation, too weak to justify a REVISE on its own. Both fits converged and are usable. Linear is better conditioned (13 vs 44) and every parameter is precise. The proposed MM fit is formally usable, but it sits on the Vmax-Km ridge: Km is far above any observed concentration, the correlation is 0.995, and Vmax/Km reproduces linear CL. By the panel rule and the Generator's own T1 trigger, it is a linear model in disguise and its parameters cannot be reported as determined. The −4.35 OFV advantage, against non-nested models where AIC and BIC split, is a better number attached to an unidentified mechanism.

I am not accepting linear yet, because the mechanism question is real and cheap to settle. The EDA has a statistically supported concave day-1 log profile, and there is no other within-design evidence on linearity. Pure MM with an out-of-range Km cannot express a curvature of that size. That means the iteration-1 comparison failed to test the hypothesis the data actually raise, so it is uninformative rather than negative. The parallel linear + MM model is nested with linear, so a pre-registered 2-df test is available. The Km profile shows directly whether the likelihood holds Km in range or drifts to infinity, which matters on a single-dose design where saturable models are usually only weakly identifiable.

If the probe passes every condition, saturable elimination is established. If it fails, the linear 1-cmt model is submitted with an explicit "tested, not identifiable" statement instead of an untested default, and the iteration-1 MM fit is retired. In iteration 2 I will hold the modeler to all three deliverables: the parallel fit, the Km profile, and the perturbed-start re-fits of both the new candidate and the linear fallback.

# Iteration 2

## Verdict
ACCEPT. The submission is the 1-cmt IV linear-elimination model with proportional error, **iter1-1cmt-iv-lin-prop**. Elimination is declared linear, with the caveat that saturable elimination was tested and could not be identified on this single-dose-level design.

## Ranked deficiencies
None that block acceptance. Caveats the submission must carry:
1. **The day-1 concavity is still there.** In the VPC, the observed median runs at or slightly above the top of the simulated-median 95% CI from about 4 to 12 h TAD:
   - Observed ~5.8 vs simulated ~5.2 at 4 h, and ~3.6 vs ~3.1 at 12 h.
   - The early bins run below the band (0.083-0.5 h: observed ~7.6-7.8 vs simulated ~8.0).

   This is the EDA's concave day-1 shape, and **the lin+MM model's VPC is visually identical**, so the saturable term does not remove it. Every percentile stays inside or at the edge of its CI. cov_p50 is 1.00 for both models, and the largest penalty (pen_interval 0.53) is the same for both. Report this as a known misfit of the median in the distribution window, not as evidence for a mechanism.
2. **Saturable elimination is suggested but not established.** It gains 6.45 in −2LL over linear (2 df), but its parameters are undefined (see Rationale). Do not report Vmax or Km, and do not describe the drug as nonlinear.
3. **A tooling gap blocked the fixed-Km profile.** The RsNLME spec has no way to fix a THETA. The orchestrator has recorded this as a run finding, and it should stay there.

## Required next probe
None.

## Adoption rule and fallback
Not needed: the verdict is ACCEPT. The iteration-1 rule was applied as committed:
- The parallel lin+MM model passed (a), (b), (d) and (g).
- It failed (c): Km RSE was 279% (75% from the Km-1 start), Vmax RSE 163% (63%), and corr(Vmax, Km) 0.983.
- It failed (f): the perturbed re-fit landed in a different basin, 2.21 higher in −2LL, with THETAs that differ by much more than 10%.
- (e) could not be run as written. Its proxy also fails: the high-Km basin is only 2.2 above the minimum.

The pre-committed branch for "(b) passes but (c), (e) or (f) fails" is to report "suggested but not established" and submit linear. That is what this verdict does.

## Rationale
**Were my iteration-1 demands met?**
- **Parallel linear + MM fit: met.** It started in the observed range, as asked.
- **Perturbed re-fit of the linear fallback: met.** It reproduced −2LL to 0.0000 and the parameters to within 0.1%. The fallback is confirmed.
- **Perturbed re-fit of the parallel model: met.** It failed, and that failure is informative.
- **Fixed-Km profile: not met as specified.** The free-Km multi-start substitute is weaker: no −2LL was ever evaluated at a fixed Km = 100. It does not change the outcome, because (c) and (f) fail on their own and either is enough to trigger the fallback.
- **2-cmt bracket:** I made it optional, so declining it was acceptable. The Generator's reason holds: the CWRES-vs-TIME panels show no positive trend in the terminal phase, and the shape is concave, not biexponential.

**Why the parallel model fails.** The diagnostics do not separate the two models:
- All three models' CWRES panels are flat: 0% of points beyond ±4, no funnel, no named trend.
- The lin+MM model reduces the CWRES-vs-PRED arch from 0.14 to 0.08, but the GOF and IPRED panels look the same.
- The ETA distributions have mild right skew, shrinkage of 4% or less, and no bimodality.
- The QPCs are indistinguishable (0.169 vs 0.152, inside the 0.02 margin; cov_p50 1.00 for both).

The OFV gain belongs to no identifiable parameterisation. There are two basins:
- A low-Km basin (Km ~0.37 mg/L, Vmax ~0.6 mg/h): a small clearance increment that only acts below about 1 mg/L.
- A high-Km ridge (Km 13-21 mg/L): the same mild curvature expressed the opposite way. It sits only 2.2 points higher.

The data say "a little curvature" but cannot say where it comes from. In the low-Km basin, the same optimum gave Km RSE 75% on one run and 279% on another, so the likelihood surface is flat there. Under the panel rule, the more elaborate model wins only if the parameters it adds are well determined, and these are not.

**Why linear is the answer.** It is precise (every RSE 5% or below), well conditioned (condition number 13), reproduced from a perturbed start, and BIC-preferred over both saturable variants (1264.3 vs 1266.3 for pure MM and 1270.6 for lin+MM). Its VPC is as good as the saturable model's.

A third iteration has nothing structural left to test. A 2-cmt model is contraindicated by the concave shape. Any further saturable variant would be fitting the same weakly identified curvature that one dose level cannot resolve. That curvature is a candidate for a future dose-ranging design, not for more estimation on this one.

**What the submission must say.** Linear 1-cmt, CL 2.61 L/h and V 30.1 L, IIV about 28-30% CV on each, proportional error about 21%. Saturable elimination was tested twice: pure MM in iteration 1 and parallel lin+MM with multi-start in iteration 2. It improved −2LL by 4-6 points, but Vmax and Km were not identifiable. The VPC shows a modest median misfit at 4-12 h TAD, shared with every saturable variant.
