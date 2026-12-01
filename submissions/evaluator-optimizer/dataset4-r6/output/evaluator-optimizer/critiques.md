# Evaluator critiques — evaluator-optimizer dataset4 (RsNLME, r7)

One persistent Evaluator (spawned iteration 1, resumed by SendMessage on iterations 2 and 3). Each critique verbatim.

---

# Iteration 1

## Verdict
REVISE

## Ranked deficiencies
1. **The fit fails the plausibility gate (`usable: no`).** The numerical Hessian is indefinite (Cholesky `dpotrf info = 3`), so there are no Hessian or sandwich standard errors and no condition number. Both starts give the same result (Î”-2LL 0.23, estimates within 0.5%), so the model is the cause, not the starting values. The most likely culprit is how the likelihood behaves around Tlag: Tlag = 0.21 h sits right next to the 0.25 h nominal samples, and the jittered sample times fall on both sides of it. The score-based RSEs look fine, but they do not replace the gate. This alone rules out ACCEPT.
2. **The panels show a structural signature of a missing slower disposition phase.** I viewed all three PNGs.
   - **CWRES vs TIME:** the loess rises steadily from about -0.3 at t < 1 h to +0.45 at 8â€“9 h. Late concentrations are under-predicted throughout the terminal phase.
   - **CWRES vs PRED:** +0.6 at the lowest PRED (mostly the late samples) falling to -0.25 at PRED â‰ˆ 0.8. This is a trend with PRED, not a funnel, so it points at structure rather than residual variance.
   - **DV vs IPRED:** points sit on the identity line up to about 0.8 ng/mL, then the loess bows clearly upward, reaching DV â‰ˆ 1.9 at IPRED 1.5. Individual peaks are systematically under-predicted.
   - **DV vs PRED:** PRED tops out at about 0.8 ng/mL while observed values reach 2.1.
   - A 1-cmt model that under-predicts both the sharp peaks and the late tail is the classic 2-cmt pattern: a fast distribution fall after Cmax and a slower terminal phase. The distribution phase can hide in the 1â€“2 h window, which the Generator already named as a risk.
   - Under-prediction confined to the terminal phase can also mean a missing additive error term. That reading is already covered here: the model has combined error, with an estimated additive SD of 0.013 ng/mL (RSE 21%). The trend persists anyway, so the structural reading takes priority.
3. **Absorption is poorly described.**
   - Ï‰Â²(Ka) = 2.14 (about 270% CV-equivalent). The ETA(Ka) histogram is wide (-2.7 to +2.9), with a separate right tail of about 3â€“4 subjects at +2 to +3 and a heavy left side.
   - An early CWRES bias of -0.3 at t < 1 h remains even with the lag (EDA trigger T2 is only partly resolved).
   - One population Tlag with no IIV cannot fit both the subjects who peak at the first sample and those with delayed onset. ETA(Ka) is absorbing that heterogeneity. Shrinkage is 26.5%, so the shape can be read.
   - ETA(Cl) (8.3% shrinkage) and ETA(V) (22.3%) look unimodal and roughly symmetric. ETA(V) has one low outlier near -0.68. No covariate signal.
4. **Precision is unknown.** No Hessian means no RSE for any parameter, including tvKa (score-based 28.7%) and Ï‰Â²(V) (score-based 32%). None of these can be checked against the thresholds until a usable fit exists.

## Required next probe
Fit a **2-compartment linear disposition (CL, V1, Q, V2) with combined error**, as a matched set of three fits. A and B test the new mechanism; B and C also remove the Tlag non-smoothness that is blocking the Hessian.

- **(A) 2-cmt, first-order absorption + Tlag (fixed effect).**
  - IIV on CL, V1, Ka and V2 (diagonal); combined error.
  - Nested in iter1 (+Q, +V2, +Ï‰Â²V2 = 3 df), so the structural effect can be read cleanly.
- **(B) 2-cmt, transit absorption (Savic chain, fixed integer n, e.g. 3â€“4), no Tlag.**
  - IIV on CL, V1, MTT/Ktr and V2; combined error.
  - This is the smooth-likelihood version, designed to give usable Hessian SEs and to handle the mix of early and late absorbers.
- **(C) 1-cmt, same transit absorption as B, no Tlag.**
  - This is the matched control. Without it, any gain in B could come from the absorption change rather than the second compartment.
- **Rules that apply to all three:**
  - The peripheral compartment must carry estimated IIV (on V2, or on Q if the V2 term collapses).
  - Run a perturbed restart of whichever fit is adopted.
  - Cost: A is closed-form; B and C are ODE (minutes). Budget goes from 2 to about 6 of 30.

## Adoption rule and fallback
**General gate (every candidate):** a fit is adoptable only with RetCode 1â€“3 **and** `usable: yes` (Hessian or sandwich SEs present). A -2LL gain with empty SEs is not adoptable, whatever its size.

**Adopt the 2-cmt structure if all of the following hold:**
- It passes the gate (A or B).
- Î”-2LL â‰¤ -10 against its matched 1-cmt: A vs iter1 (3 df; Ï‡Â² 7.81 at p = 0.05, rounded up for margin) or B vs C (same df).
- The Q and V2 THETA RSEs are â‰¤ 50%.
- The Ï‰Â² of the peripheral parameter has RSE â‰¤ 70%, shrinkage â‰¤ 50%, and is not at a near-zero boundary.
- The late-phase CWRES vs TIME loess (6â€“9 h) is within Â±0.2.
- The CWRES vs PRED loess at the lowest PRED bin is â‰¤ +0.3.
- The DV vs IPRED loess above IPRED 0.8 is visibly closer to identity.

**Choosing the absorption model:** within the adopted disposition, prefer transit over Tlag if it is usable and its AIC is no more than 2 units worse (non-nested comparison). Prefer it automatically if the Tlag variant is unusable again.

**Fallbacks:**
- If the 2-cmt meets the gain criteria but its peripheral IIV has > 50% shrinkage, sits at a near-zero boundary, or its covariance step fails: do not adopt it. The next iteration must fit a 1-cmt with Michaelisâ€“Menten elimination (nonlinear-elimination probe, per the hard precondition), even though Km is weakly identified with a single dose level.
- If no 2-cmt variant is adoptable: carry forward the 1-cmt transit model (C), provided it is usable.
- If C is also unusable: the next iteration tries 1-cmt with IIV on Tlag, or first-order absorption with no lag.
- iter1 stays the best unusable reference and is not submittable.

## Rationale
The diagnostic panels carry most of the evidence. The CWRES and GOF plots show no gross failure: 0% of points beyond Â±4, and a tight IPRED fit up to 0.8 ng/mL. But they show one consistent misfit, tied to specific concentration ranges and time windows. Peaks are under-predicted at high IPRED, and late concentrations are under-predicted at low PRED and from 6 to 9 h. A missing second disposition phase predicts exactly this combination. The additive-error explanation is already accounted for, because a combined error model is fitted and the trend remains. Visually the post-peak decline looks log-linear, but over a 0â€“9 h window a distribution phase could hide within the 1â€“2 h absorption region. The current structure cannot express that, so a 2-cmt mechanism has to be tested before anything is accepted.

Separately from structure, the fit cannot be accepted as it stands. The gate is failed and the failure repeats from two starts, so the Hessian problem belongs to the model. A Tlag of 0.21 h right next to jittered 0.25 h samples is a plausible cause. The same absorption weakness shows up as the inflated, wide Ï‰Â²(Ka) with a right-tail cluster and the residual -0.3 early CWRES bias.

A transit chain addresses both problems: it makes the likelihood smooth for the Hessian and represents delayed onset more naturally. That is why the probe pairs the disposition change with a transit variant, and why the matched 1-cmt transit control (C) is mandatory. Without C, an improvement from the absorption change could be wrongly credited to the second compartment.

-2LL is -516.0, a reasonable baseline, but it carries little weight here: it belongs to an unusable fit, and its comparisons are only meaningful against the matched controls defined above. Promises to hold the next modeler to:
- IIV on the peripheral parameter;
- the matched control fit (C);
- usable SEs before any OFV gain is claimed;
- and, if the added compartment's IIV collapses, the nonlinear-elimination probe next.

---

# Iteration 2

## Verdict
REVISE

## Ranked deficiencies
1. **The hard precondition is triggered.** Both 2-cmt candidates added a compartment whose own IIV cannot be estimated, and no nonlinear-elimination candidate has been fitted yet.
   - Ï‰Â²(V2) collapsed to 2.9e-05 in B and 5.9e-05 in A, with 99.6% shrinkage in both. I checked the ETA4 panels: the spread is about 1e-04, so the term is effectively zero.
   - Moving the IIV to Q (A-q) did not help: Ï‰Â²(Q) 0.013, shrinkage 93.5%, -2LL unchanged.
   - The modeler honoured my iteration-1 demand to put IIV on the peripheral compartment, and it is not identifiable on either V2 or Q.
   - The rule therefore requires a nonlinear-elimination probe before any 2-cmt ACCEPT.
2. **The best-fitting model (B: 2-cmt + transit, -2LL -588.55, AIC -566.55) fails the gate.**
   - Its Hessian Cholesky factorisation failed (dpotrf info = 4), so there are no Hessian or sandwich SEs.
   - The near-zero Ï‰Â²(V2) is almost certainly the cause. That makes this a fixable over-parameterisation of the variance model, not a flaw in the structure.
   - As it stands, B cannot be selected. Without action, the iteration-3 selection would fall to A (AIC -512.7) or C (-538.3), and both are worse.
3. **C (1-cmt transit), the only usable transit model, keeps the structural signature I flagged in iteration 1, even with absorption fixed.** I viewed its panels.
   - CWRES vs TIME loess rises from -0.2 (1â€“3 h) to +0.5 (8â€“9 h).
   - CWRES vs PRED loess falls from +0.75 at PRED â‰ˆ 0 to -0.4 at 0.8 (max |loess| 1.19).
   - Both 2-cmt fits flatten these trends (vs TIME max 0.11 in B and 0.09 in A; vs PRED max about 0.4). C is a worse fit, not a simpler equivalent, and should be ranked below any usable 2-cmt.
4. **Smaller misfits remain in every model** (C, A and B).
   - DV vs IPRED bows upward above IPRED â‰ˆ 0.8: individual peaks are still under-predicted, slightly less in B.
   - CWRES vs PRED dips to about -0.3 to -0.5 at the highest PRED bin.
   - B has a small early negative CWRES bias (-0.35 near t = 0, gone by 2.5 h).
   - None of these is above threshold; CWRES beyond Â±4 is 0.2% in every fit. Report them but do not chase them in the last iteration.
5. **The ETA panels show no covariate signal.**
   - Cl, V and MDT are unimodal and roughly symmetric (shrinkage 6â€“25%).
   - ETA(Ka) in A is still right-skewed with a tail at +2 to +3, which confirms that transit absorption handles the early/late absorber mix better than first-order + Tlag.
   - B has single ETA(V) outliers at about Â±0.9. They are individual subjects, not a cluster.

## Required next probe
This is the last iteration. Fit all of the following so a selectable, usable model exists whatever happens.

1. **Required â€” nonlinear-elimination probe (D): 1-cmt, transit n = 3, Michaelisâ€“Menten elimination.**
   - Parameters: Vmax, Km, V and MDT, with IIV on Vmax, V and MDT (diagonal), combined error.
   - Initial estimates: Km â‰ˆ 2 ng/mL (around observed Cmax), Vmax = CL Ã— Km â‰ˆ 26 Ã— 2 = 52 ng/h per (ng/mLÂ·L) in consistent units. Run a perturbed restart with Km â‰ˆ 0.5.
   - Expected outcome, stated up front: MM speeds up the relative decline at low concentration, but the data show the opposite (late concentrations above the 1-cmt prediction). I therefore expect Km to run high and collapse toward linear behaviour, so D will not beat B'. It must still be fitted and ranked to satisfy the precondition.
2. **Required â€” usable 2-cmt (B'): B with the peripheral IIV removed.**
   - Same as B (2-cmt, transit n = 3, combined error) with IIV on Cl, V and MDT only. V2 and Q are fixed effects.
   - Start from B's estimates. Run a perturbed restart.
   - Justification for a compartment without IIV: peripheral IIV was tried on V2 and on Q and is not identifiable from these data. The compartment itself rests on other evidence: Î”-2LL -34.2 over its matched 1-cmt (B vs C), Q and V2 RSEs of about 10% in A, and removal of the late CWRES trend.
3. **Required fallback (A'): A with Ï‰Â²(V2) removed.** Closed-form, about 30 s. If B' fails the gate, this gives a usable 2-cmt that is clean of the collapsed variance term.
4. **Optional, only if budget and time allow:** 2-cmt + transit + linear-and-MM elimination is not needed. Do not spend 10â€“40 minutes on it unless D unexpectedly wins.
5. **VPC:** run one on the model selected below, so the final choice carries its QPC.

## Adoption rule and fallback
**General gate:** every candidate must have RetCode 1â€“3 and `usable: yes`. A -2LL gain with empty SEs or a failed Cholesky step is not adoptable, whatever its size.

**Step 1 â€” is MM (D) adopted?** Only if all of the following hold:
- It passes the gate.
- Î”-2LL â‰¤ -10 vs C (1 extra fixed effect; well past the 3.84 threshold).
- Km RSE â‰¤ 50%, and Km â‰¤ 5 Ã— the observed maximum DV (â‰ˆ 10 ng/mL). A larger Km means the elimination is linear across the data.
- The late CWRES vs TIME loess (6â€“9 h) is within Â±0.2.
- Its AIC is at least 2 units below the usable 2-cmt's (B', or A' if B' fails).

Otherwise D is recorded as ranked and rejected, and the precondition counts as discharged.

**Step 2 â€” is the 2-cmt (B') adopted?** If D is not adopted, B' becomes the final model when all of the following hold:
- It passes the gate.
- Condition number < 1000.
- Q and V2 RSE â‰¤ 50%, and every Ï‰ RSE â‰¤ 70%.
- Î”-2LL â‰¤ -10 vs C (2 df: Q and V2).
- The CWRES vs TIME loess stays within Â±0.2 from 2.5 to 9 h.
- -2LL is within 5 units of B's -588.55; a larger loss means removing the peripheral IIV changed the fit, not just its estimability.
- A perturbed restart reproduces it within 1 unit of -2LL.

**Fallback chain:**
1. If B' fails, adopt A' under the same criteria, with Î”-2LL compared to iter1.
2. If A' fails, adopt A as fitted. It is usable and its Ï‰Â²(V2) collapse becomes a reported caveat, not a blocker.
3. If A also fails, adopt C. C is last because it carries the named late-phase CWRES trend.

Do not select any model that failed the gate.

**If B' or A' is adopted and its VPC is clean:** I expect to ACCEPT the 2-cmt with fixed-effect peripheral parameters. Clean means `cov_p50` â‰¥ 0.80 and the largest penalty is not `pen_drift`. The remaining DV vs IPRED peak bow will be named in that verdict as an accepted residual misfit.

## Rationale
The diagnostics settle the main structural question. C fixed absorption (transit beats Tlag by about 38 AIC units) and was usable, yet the late-phase CWRES trend from iteration 1 stayed intact: +0.5 at 8â€“9 h and a +0.75 to -0.4 slope against PRED. Adding a peripheral compartment flattened that trend in both A and B, and B improves on its matched 1-cmt by 34 units of -2LL. The iteration-1 signature therefore belonged to disposition, not absorption. Error was already combined in every fit, so the additive-error explanation is ruled out.

The compartment's *variability*, however, cannot be identified from 3â€“8 samples per subject over 0â€“9 h. It collapsed on V2 and again on Q. That trips the hard precondition, and it is also the likely reason B's Hessian failed. Both problems lead to the same last-iteration plan: drop the unidentifiable variance term to recover a usable 2-cmt (B', with A' as backup), and run the required nonlinear-elimination probe (D).

My expectation that D fails is written into the rule in advance, so an MM result cannot be argued up or down after the fact. MM elimination produces the opposite curvature to the observed late-phase residuals. With a single dose level, Km is likely to run off to a high, uninformative value; the 5 Ã— max-DV ceiling catches that case.

The remaining peak under-prediction in DV vs IPRED, and the CWRES dip at the highest PRED, are modest, show up in every candidate, and are not fixable within one remaining iteration without ruining the matched comparison. If the 2-cmt is finally adopted, they will be reported as accepted caveats.

Promises from iteration 1 and whether they were kept:
- Peripheral IIV: tested on V2 and on Q.
- Matched control (C): fitted.
- Usable SEs required before an OFV claim: enforced. B is excluded despite the best -2LL.
- Nonlinear-elimination probe: still outstanding, and required now.

---

# Iteration 3

## Verdict
ACCEPT

The accepted model is **Bâ€² (iter3Bp-2cmt-transit3-comb-noetaP)**: 2-cmt linear disposition, transit absorption (n = 3), IIV on Cl, V1 and MDT (diagonal), Q and V2 as fixed effects, combined error.

## Ranked deficiencies
(empty â€” ACCEPT. The residual misfits I am accepting over are named in the Rationale.)

## Required next probe
(empty)

## Adoption rule and fallback
(empty â€” the rule I committed to in iteration 2 was applied as written:)
- **Step 1, D rejected.** It failed the gate from both starts (dpotrf 2 / 8). Km ran to 17,512 and 22.6 ng/mL, both above the 10 ng/mL ceiling, and Vmax/Km of 26.4â€“27.1 L/h is just the linear CL. Î”-2LL vs C was +0.13 and +1.55. The nonlinear-elimination precondition is discharged.
- **Step 2, Bâ€² adopted.** Every criterion passed:
  - gate passed (`usable: yes`, RetCode 3);
  - condition number 352;
  - Q RSE 23.8%, V2 RSE 15.1%, Ï‰ RSEs 15â€“24%;
  - Î”-2LL vs C -33.6 on 2 df;
  - late CWRES vs TIME max |loess| 0.08;
  - -2LL within 0.56 of B;
  - perturbed restart reproduced -2LL within 0.0001.

**Final ranking for the record:**
1. Bâ€² (AIC -567.99, usable)
2. Aâ€² (-514.72, usable)
3. A (-512.72, usable; collapsed Ï‰Â²V2)
4. C (-538.35, usable, but carries the late-phase CWRES trend, so it ranks below the 2-cmt models despite its AIC)
5. B (not usable)
6. D / D-r (not usable)
7. iter1 (not usable)

## Rationale
**GOF and CWRES, read first.** I viewed all of Bâ€²'s panels.
- **CWRES vs TIME:** flat from 2.5 to 9 h (max |loess| 0.08). The +0.45 to +0.5 late-phase trend seen in iter1, C and D is gone. D's CWRES panel matches C's line for line, which is consistent with D collapsing to linear elimination.
- **Points beyond Â±4:** 0.2%.
- **Early bias:** a small negative CWRES bias (about -0.25) remains below 1.5 h.
- **CWRES vs PRED:** flat up to PRED â‰ˆ 0.6, then dips to about -0.5 in the highest-PRED bin.
- **ETAs:** all three are unimodal and roughly symmetric, with shrinkage of 6â€“16%. There is no clustering that would point to a missing covariate.

**Mechanism.**
- **Second compartment:** it is supported by Î”OFV of about -34 in two matched comparisons (B vs C, Bâ€² vs C) and by A vs iter1 (-20.7). It is also the only change that removed the late-phase CWRES signature. That signature cannot be explained by a missing additive error term, because a combined error model was in place in every fit.
- **Peripheral IIV:** it was tested on V2 and on Q and collapsed both times (99.6% and 93.5% shrinkage). The compartment therefore carries no IIV, and is justified on the structural evidence instead, as the precondition allows.
- **Nonlinear elimination:** fitted, ranked and rejected (above).
- **Absorption:** transit beat Tlag by large AIC margins under both dispositions, and it removed the numerical-Hessian failure caused by the lag.
- **Estimability:** a 2-cmt peripheral phase can hide in a 0â€“9 h single-dose design, and this one is estimable here: Q RSE 24%, V2 RSE 15%, condition number 352, and two starts land on the same minimum.
- **What is left untested:** given the engine's options and this single-dose design, no better-supported mechanism remains.

**What I am accepting over:**
1. **Upper-tail coverage, cov_p95 = 0.83.** The largest QPC penalty is pen_interval (0.830), and pen_drift is moderate (0.429).
   - In the VPC PNG, the observed medians track the simulated median in every bin (cov_p50 1.00). The observed 5th percentile stays inside its CI.
   - The observed 95th percentile sits above the simulated 95th CI in the 2â€“4.2 h bin: about 1.1 observed against about 0.75â€“0.88 simulated near 4 h. It is at the upper edge near 2 h.
   - This matches the DV vs IPRED upward bend above about 0.8 ng/mL and the CWRES dip at the highest PRED. In short, the model under-states high-concentration variability around and just after the peak.
   - Part of it is binning: that bin pools the 2 h and 4 h nominal draws, a span over which concentrations fall steeply.
   - The fix that would most likely address it, peripheral or distribution-phase IIV, was tried twice and is not identifiable. Nothing else feasible was identified, and there is no iteration left to test one.
   - A cov_p50 of 1.00 means the structure is right. The miss is in the variability tail and does not undermine the structural claim.
2. **The early CWRES bias of about -0.25 below 1.5 h.** It is modest and well within tolerance. The transit chain is fixed at n = 3, and testing other values of n would cost the matched comparison for a minor gain.

Neither item is a threshold breach that a feasible change would fix. The model converged with usable SEs, every RSE and shrinkage value is within limits, the minimum is reproducible, and the nonlinear alternative has been fitted and rejected. That meets the ACCEPT criteria.

**Promise ledger across the three iterations:**
- Peripheral IIV tested: kept (on V2 and on Q).
- Matched control fit run: kept (C).
- Usable SEs required before any OFV claim: kept (B excluded despite the best -2LL).
- Nonlinear-elimination probe: kept (D).
- Adoption rules stated in advance and applied as written: kept.
