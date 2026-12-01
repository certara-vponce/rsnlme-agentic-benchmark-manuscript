# Evaluator critiques — dataset4-r5

## Iteration 1

## Verdict
REVISE

## Ranked deficiencies
1. **Peaks are blunted even at the individual level (absorption shape is wrong).** DV vs IPRED is tight up to about 0.7 ng/mL, then the loess bows clearly above identity. At IPRED of about 1.0 the observed values are about 1.2–1.3, and at IPRED of about 1.45 they are about 1.9–2.1. This happens even though every subject has a free Ka ETA, so it is not an IIV-magnitude problem. A first-order input cannot produce the sharp, high Cmax that these subjects show. On the population side, PRED tops out at about 0.75 while observations reach 2.1. This is the classic signature of a delayed or sigmoidal input (lag or transit) being forced into first-order absorption.
2. **Ka IIV is inflated: 129% CV (OMEGA 1.04, RSE 26.8%).** This fires EDA trigger T3 (above about 100%). The nKa ETA spans -2 to +1.6 with a heavy left tail. The variance is absorbing the onset heterogeneity the EDA described: some subjects are still near zero at 0.75–1 h while others are already high at 0.25 h. The early CWRES-vs-TIME loess sits slightly negative at 0–1 h (about -0.2), which fits the same picture. Shrinkage is 28.6%, just under the 30% flag, so the ETA shape is still readable.
3. **Monotone positive CWRES drift in the terminal phase.** The CWRES-vs-TIME loess goes from about 0 at 5 h to about +0.2 at 6 h and about +0.4 at 8–9 h. CWRES vs PRED is also positive below PRED 0.2. Possible causes:
   - an unexpressed distribution phase (T2; EDA slope 2–4 h 0.278/h vs 6–8 h 0.236/h, p = 0.12);
   - or a residual error that is too small at low concentrations.

   An additive term is already in the model (add SD 0.0136, RSE 20.7%), so the "missing additive component" reading is partly covered. The drift is modest, and part of it may come from V/F being biased by item 1. That is why it ranks behind absorption.
4. **nV ETA is left-skewed, with a tail to -0.7 (shrinkage 26.3%).** This may be a side effect of the absorption misfit, where V absorbs peak-height errors. Re-check it after the absorption change, not as a separate fix.

Numerically the fit is clean, so none of these come from the estimation:
- converged and usable;
- sandwich SEs for all parameters, with every THETA RSE below 21% and every OMEGA RSE below 27%;
- condition number 203, no BOUNDARY;
- 0% of CWRES beyond ±4.

The CWRES-vs-PRED excursion near PRED = 0 comes from the single TIME-0 record and is not a finding.

## Required next probe
Fit a **1-cmt, linear-elimination model with transit-compartment absorption** (RsNLME Savic chain, parameter MeanDelayTime):
- IIV on CL, V and MTT, diagonal;
- combined proportional + additive error, natural domain, as in iteration 1;
- profile n_transit over a small integer grid (for example 1, 2, 3, 5, 8) and report -2LL for each;
- initialize MTT at about 0.5–0.8 h, from observed tmax 1.2 h and the near-zero subjects at 0.75–1 h.

The data feature that motivates this is that individual peaks are under-predicted above 0.7 ng/mL with 129% Ka IIV. First-order absorption cannot express that input shape.

Also fit, as a cheap closed-form comparator, **1-cmt first-order absorption + Tlag** with IIV on CL, V, Ka (no IIV on Tlag unless it estimates cleanly) and the same combined error. Transit is the required probe. The Tlag fit only shows whether a simple delay is enough.

Do **not** add a peripheral compartment in this iteration. If the terminal CWRES drift (item 3) survives the absorption fix, iteration 3 must test 2-cmt with this iteration's winning absorption model, keeping combined error.

## Adoption rule and fallback
These rules are pre-committed before the fits. The transit model is non-nested with iteration 1, since MTT and n replace Ka. Use a -2LL threshold that stands in for AIC with at least 1–2 extra effective parameters (n profiled).

**Adopt the transit candidate** (best n) if and only if all of the following hold:
- Convergence: it converged with `usable: yes`, sandwich SEs for every parameter, and no BOUNDARY flag.
- -2LL: improves by at least 10 vs iteration 1 (-489.586), so -2LL ≤ -499.6.
- Precision: THETA RSE ≤ 50% and OMEGA/SIGMA RSE ≤ 70%. MTT ETA shrinkage ≤ 40% and condition number ≤ 1000.
- Peak bow resolved: in DV vs IPRED, the loess at IPRED = 1.0 is within ±0.10 of identity. In iteration 1 it is about +0.25.
- No new early misfit: the CWRES-vs-TIME loess over 0–1.5 h stays within ±0.2.
- Ka IIV burden down: either the inter-individual variance of the absorption parameter is now ≤ 100% CV, or the bow is resolved as above.

A probe that lowers -2LL but has no standard errors, terminates on rounding errors, fails the plausibility gate, or puts MTT or n at a grid or parameter boundary **is not adoptable**, however large the OFV gain.

**Fallback 1:** if transit fails the rule but the Tlag comparator meets the same criteria (with Tlag in place of MTT, and Tlag IIV shrinkage ≤ 40% if it has IIV), adopt the Tlag model.

**Fallback 2:** if neither qualifies, keep iteration 1 (1-cmt, first-order, combined error) as the current best. Iteration 3 then tests 2-cmt with combined error against it, under: Δ-2LL ≤ -10, peripheral RSE < 50%, an ETA on Q or V2 with shrinkage ≤ 50% (otherwise justify it separately), and the 6–9 h CWRES loess within ±0.15.

## Rationale
Read diagnostics first. The fit is numerically excellent: precise parameters, low condition number, low shrinkage, no extreme residuals. A modeler could take that as a submittable base, but the panels show a specific, named structural misfit. The DV-vs-IPRED bow above 0.7 ng/mL means that even with full individual freedom, the model cannot reach the observed peaks. The 129% Ka IIV, the slightly negative early CWRES, and the EDA's onset heterogeneity all point the same way: absorption is a delayed or sigmoidal input, and a single first-order rate with a huge variance is a stand-in for it. That is exactly the case where a tidy model fits the visible data with the wrong mechanism. The likely cost is biased Ka, possibly biased V/F (the nV skew), and over-stated absorption variability.

I chose transit over lag as the primary probe because the EDA shows a continuum of onset times. Some subjects are already high at 0.25 h and others are near zero at 1 h. A transit chain with IIV on MTT spans that continuum smoothly, whereas a single lag with a step onset struggles to fit both ends. The Tlag fit is cheap enough to run alongside as a check. Saturable elimination is not identifiable on this single-dose design and is not requested.

The terminal-phase drift is real but smaller (+0.4 at most). The model already has an additive error component, so the "missing additive error" alternative is partly addressed. The drift is ranked behind absorption because a misfit absorption phase can distort V/F and the apparent terminal slope. Fixing the input first is the change most likely to make the true terminal behavior readable. I am holding the modeler to it: if the drift is still there after iteration 2, a 2-cmt test with combined error and a properly identified peripheral IIV is required in iteration 3 before any ACCEPT. This is iteration 1, so there are no earlier demands to check.


## Iteration 2

## Verdict
REVISE

## Ranked deficiencies
1. **A distribution phase is now visible (the iteration-1 terminal drift was not an absorption artefact).** The CWRES panel for transit n=8 shows two linked trends:
   - **CWRES vs TIME:** the rendered loess dips to about -0.25 at 1.5–2 h, then rises steadily to about +0.5 at 9 h. The orchestrator loess gives +0.26 at 6 h, +0.42 at 8 h and +0.45 at 9 h.
   - **CWRES vs PRED:** a new monotone downward trend over the whole range, from about +0.8 at PRED 0, through 0 at 0.4, to -0.5 at 0.8. In iteration 1 this was flat between 0.1 and 0.75.

   The model over-predicts around and just after the peak and under-predicts late. DV vs PRED agrees: the loess falls below identity above PRED 0.6. This is the 1-cmt misspecification signature: a fast early decline (distribution) followed by a shallower terminal slope that a single compartment cannot fit. The sharper transit input took away the room iteration 1 had to blur this. The model already has a combined error, with additive SD 0.0205 at RSE 15.6%. So the late positive CWRES cannot be explained by a missing additive term, and the trend runs across the whole PRED range, not only the terminal phase.
2. **The pre-committed early-CWRES criterion failed.** The orchestrator loess (the measure I named in iteration 1) gives a 0–1.5 h max |loess| of 0.26 at 0.25 h. The threshold was ±0.2, and iteration 1 scored 0.09 on the same metric. It is driven by the 9 observations at 0.25 h, plus about -0.2 at 1.5 h on the rendered loess. I will not argue this away after the fact (see Rationale).
3. **The peak bow is reduced but not gone.** DV−IPRED is +0.093 at IPRED 1.0, which only just passes the ±0.10 threshold, and +0.24 at IPRED 1.4. Some of this residual peak under-prediction is consistent with item 1: a 1-cmt V/F set by the terminal phase sits too high for the early post-peak concentrations.
4. **n_transit is only roughly identified.** The -2LL surface depends on the start by about 6–20 points. The perturbed n=8 refit did not reproduce the optimum (5.9 worse, no SEs), and the n=12 restart moved by 20 points. n ≥ 5 is clearly better than n ≤ 3, but the profile does not support single-unit precision. This is not disqualifying, but the next probe must check how much it depends on the start.

These hold up: usable, sandwich SEs for all parameters, condition number 289, all RSEs at or below 19.3%, shrinkage at or below 21.8%. The nV skew from iteration 1 is gone. MTT IIV is 83% CV, below the 100% guard. The Tlag comparator is not adoptable: no SEs and Ka IIV at 277%.

## Required next probe
Fit a **2-cmt, linear-elimination model with transit absorption** (the iteration-2 input), with combined proportional + additive error in the natural domain:
- IIV on CL, V (central), MTT **and on V2 (or Q, whichever estimates)**. Per the hard precondition, an added compartment must carry estimated IIV.
- Fix n_transit at 8. Also fit n=5 as a check.
- Run each from two starts: (a) the n=8 1-cmt estimates with V split about 60/40 into V and V2, and Q about 20–40 L/h; (b) a perturbed start.

The data feature behind this is the CWRES-vs-TIME dip near the peak with a late rise, together with the CWRES-vs-PRED monotone trend. It matches the EDA's steeper 2–4 h slope (0.278/h vs 0.236/h at 6–8 h).

Also fit, as the comparator I pre-committed in iteration 1's Fallback 2, a **2-cmt first-order-absorption model with combined error**, IIV on CL, V, Ka and V2. This keeps the conclusion from depending on the transit fit's start sensitivity.

Saturable elimination stays excluded: it is not identifiable on one dose level.

## Adoption rule and fallback
**Status of iteration 2 under my iteration-1 rule:**
- transit n=8 passes these criteria: usable, SEs, no boundary, n interior after the grid extension, Δ-2LL -101.6 (needed ≤ -10), RSE limits, MTT shrinkage 21.8% (needed ≤ 40%), condition number 289, bow +0.093 (needed ≤ 0.10), IIV 83% CV (needed ≤ 100%).
- It **fails** the early-CWRES ≤ 0.2 criterion: 0.26.
- Fallback 1 (Tlag) is not adoptable: no SEs.
- So, as pre-committed, **the formally accepted model is still iteration 1**. Transit n=8 is carried forward only as the structural base and reference for the next probe, not as an adopted model.

**Adopt the 2-cmt transit candidate (iteration 3)** if and only if all of the following hold:
- Convergence: converged with `usable: yes`, sandwich SEs for every parameter, no BOUNDARY, condition number ≤ 1000. The better of the two starts must itself have SEs. A start that gives a lower -2LL without SEs, or with RetCode 3 that is never confirmed, is not adoptable, whatever the OFV gain.
- -2LL: improves by at least 10 vs transit n=8 (≤ -601.2; 3 added parameters, Q, V2 and ω²V2, so χ² 3 df at p = 0.05 is 7.81) **and** by at least 10 vs iteration 1.
- Precision: THETA RSE ≤ 50%, including Q and V2, and OMEGA/SIGMA RSE ≤ 70%. Peripheral IIV (V2 or Q) shrinkage ≤ 50% and not at a near-zero boundary.
- Diagnostics, all on the same orchestrator loess (span 0.75):
  - CWRES vs TIME, 6–9 h: max loess ≤ +0.15;
  - CWRES vs PRED, PRED 0.1–0.8: within ±0.30;
  - early CWRES, 0–1.5 h: max |loess| ≤ 0.20, the same threshold, not relaxed;
  - bow at IPRED 1.0: ≤ +0.10.

**Fallback A:** if 2-cmt transit fails, adopt the 2-cmt first-order comparator if it meets the same criteria, with -2LL ≤ -499.6 (Δ ≤ -10 vs iteration 1) and peripheral IIV shrinkage ≤ 50%.

**Fallback B:** if neither 2-cmt candidate qualifies, the pre-committed result stands and iteration 1 remains the accepted model. If the orchestrator then picks between iteration 1 and transit n=8 for submission, it must do so on QPC, from VPCs of both. It must state in the submission that transit n=8 failed the pre-committed early-CWRES criterion, and that iteration 1 carries the known peak bow (+0.186) and terminal drift.

If a 2-cmt candidate otherwise qualifies but its peripheral IIV shrinkage is above 50%, the hard precondition would demand a nonlinear-elimination probe next. That is neither identifiable on this design nor possible within budget, since iteration 3 is the last. Such a candidate is therefore not adoptable, and the decision drops to Fallback A or B.

## Rationale
**Were my iteration-1 demands met?**
- The required transit probe, the n-profile and the Tlag comparator were all run.
- Combined error was kept, and no compartment was added early, as I directed.
- The orchestrator correctly extended the profile when n=8 hit the grid edge, and disclosed both the start sensitivity and the corrected iteration-1 metrics. That is the right conduct.
- The transit model largely fixed the iteration-1 deficiency I ranked first. -2LL fell by 101.6, the bow at IPRED 1.0 halved, MTT IIV is 83% where Ka IIV was 135%, and the nV skew is gone.
- It still did not pass my pre-committed rule: early CWRES is 0.26 against a ±0.2 limit. The point of pre-committing is that a large OFV gain cannot buy its way past a stated diagnostic threshold. So I am recording the failure and not reinterpreting the threshold (for example, discounting the 9 observations at 0.25 h), even though the miss is small and probably driven by few points.

**Why 2-cmt now.** The same evidence that makes the transit input more credible also unmasks the next problem. With a sharper input, the 1-cmt model can no longer bend the absorption phase to hide distribution. The result is a near-peak negative and late positive CWRES-vs-TIME pattern, plus a monotone CWRES-vs-PRED trend. That is a worse structural signature than iteration 1's flat CWRES vs PRED, attached to a much better OFV. This is the "better number, named trend" case, and it is exactly the commitment I made in iteration 1: if the terminal drift survived the absorption fix, iteration 3 must test 2-cmt with combined error and a properly identified peripheral IIV.

**What the final iteration must do.** The probe pairs the supported input (transit) with the unresolved disposition. I am also requiring the first-order 2-cmt comparator and a two-start check, because these ODE fits move by 6–20 points with the start. An unconfirmed optimum must not decide the structure claim. The fit budget (11 of 30 used) easily covers about 4–6 more ODE fits plus the VPCs for the final choice.


## Iteration 3

## Verdict
REVISE (the loop now exits on budget). Ranked for submission: **1. iter3-2cmt-transit8-iivq-comb**, 2. iter2-1cmt-transit8-comb, 3. iter1-1cmt-oral-comb. The pre-committed rule, read literally, picks rank 2 instead; the reason I rank the 2-cmt model first is set out in the next section and must be disclosed.

## Ranked deficiencies
1. **Peripheral IIV cannot be estimated (iter3-2cmt-transit8-iivq-comb).** ω²Q = 3.4e-5, which is 0.6% CV with RSE 419% and 99.8% shrinkage, at a near-zero boundary. Putting the IIV on V2 failed the same way: 99.2–99.8% shrinkage across every start, and the first-order fits failed too. The data hold no information on between-subject variability in distribution. This parameter fails three iteration-3 criteria: no BOUNDARY, OMEGA RSE ≤ 70%, and peripheral shrinkage ≤ 50% and not at the boundary. The feasible fix is to fix ω²Q at 0. The no-peripheral-IIV variant does that: -2LL -617.4, SEs present, Q RSE 33.7%, V2 RSE 14.9%, condition number 532. It is RetCode 3 and was never confirmed, so it is not adoptable as it stands.
2. **The population model over-predicts at the peak.** CWRES vs PRED is flat from 0 to 0.6 and then falls to about -0.5 at PRED 0.87. DV vs PRED bends below identity above 0.65. The pre-committed range test still passes, at [-0.27, +0.24] against ±0.30. The VPC shows the matching tail problem: the observed 95th percentile at 2–4.2 h is about 1.1, above the simulated CI (upper edge about 0.86). The largest QPC penalty is pen_interval (0.872 × 0.10). This looks like under-stated variability around and after the peak, such as V/CL correlation or a heavier-tailed absorption distribution. It does not look like a structural trend: cov_p50 = 1.0, pen_drift is the lowest of the three models at 0.33, and the median sits inside its CI in every bin.
3. **The fit depends on the start.** The 2-cmt basin runs from -607 to -629 across starts. Start A landed in a local minimum at -578.6, worse than its nested 1-cmt model. The adopted optimum came from the start-B estimates; the perturbed IIV-on-Q refit reached -607.4 with RetCode 3. Q (11–16 L/h) and V2 (20–24 L) are stable across starts, and that stability is what matters for the structure claim.
4. A minor point: the CWRES 4.7 outlier near 1.5 h appears in every iteration and is a single record.

## Required next probe
None can be run, because iteration 3 was the last. If budget allowed, I would fix ω²Q = 0 in 2-cmt transit8 and re-confirm from two starts until RetCode is 1 or 2. I would then add an nCl–nV covariance (or nV–nMTT) to address the under-covered upper tail at 2–4 h.

## Adoption rule and fallback
**Iteration-2 demands were met in full.** All of the following were run:
- 2-cmt transit with n=8 and an n=5 check;
- two starts per configuration;
- the 2-cmt first-order comparator;
- the pre-authorized swap of the peripheral IIV from V2 to Q.

The orchestrator also ran the nonlinear-elimination coverage fit that I had judged infeasible. Its -2LL improved by only 0.4 for 2 added parameters, Km (3.91 ng/mL) sits above every observed concentration, and it produced no SEs. Saturable elimination is rejected.

**My iteration-3 rule applied literally to iter3-2cmt-transit8-iivq-comb**

| Criterion | Result | Verdict |
|---|---|---|
| usable, all SEs present | yes | pass |
| condition number | 389 | pass |
| -2LL ≤ -601.2 | -615.4 | pass |
| Δ ≤ -10 vs iteration 1 | -125.8 | pass |
| THETA RSE, Q and V2 | 16.3% and 12.2% | pass |
| CWRES 6–9 h loess | max +0.06 (limit ≤ 0.15) | pass |
| CWRES vs PRED range | [-0.27, +0.24] (limit ±0.30) | pass |
| early CWRES 0–1.5 h | 0.12 (limit ≤ 0.20) | pass |
| bow at IPRED 1.0 | +0.052 (limit ≤ 0.10) | pass |
| no BOUNDARY | ωQ at 3.4e-5 | **fail** |
| OMEGA RSE ≤ 70% | ωQ 419% | **fail** |
| peripheral shrinkage ≤ 50% | 99.8% | **fail** |

All three failures are the same fact: ωQ is not identifiable. The other 2-cmt transit fits have no SEs, or are RetCode 3, or sit in a local minimum. None qualifies.

**Fallback A fails.** The 2-cmt first-order model has peripheral IIV shrinkage of 89% (ωQ) or 99.8% (ωV2, RSE 1944%), and its bow is +0.13, above the 0.10 limit.

**Fallback B, applied literally.** Iteration 1 remains the formally accepted model. Choosing between iteration 1 and transit n=8 on QPC gives **iter2-1cmt-transit8-comb**: 0.277 against 0.486.

**Why I rank the 2-cmt model first anyway (disclose as a deviation).** In iteration 2 I gave one specific reason why a 2-cmt candidate with collapsed peripheral IIV would not be adoptable. The hard precondition would then demand a nonlinear-elimination probe, which I believed could not be run. That probe has now been fitted and rejected, so the precondition is discharged ("unless one was already fitted"). The remaining failures concern a nuisance variance term. The structure claim rests on the fixed effects Q and V2, and those are precisely estimated. It does not rest on an OFV gain that has no SEs behind it, which is the case pre-commitment exists to block.

Independent of OFV, the 2-cmt model also removes both named trends that the 1-cmt transit model carries:
- the terminal CWRES drift, from +0.45 down to +0.06;
- the CWRES-vs-PRED trend from +0.8 to -0.5, now flat up to 0.6.

It also has the best QPC: 0.226 against 0.277 and 0.486, with tail coverage 0.83 / 0.83 against 0.67 / 0.67, and pen_drift 0.33 against 0.56.

Submitting transit n=8 would mean knowingly submitting a model with a named structural CWRES trend, because a variance parameter the data cannot inform failed a test. If the orchestrator's policy is to apply rules strictly as written, the literal outcome is iter2-1cmt-transit8-comb. Either way, the submission must state:
- ω²Q is non-identifiable, sits at the boundary, and is effectively 0;
- the 2-cmt model failed the pre-committed peripheral-IIV criteria;
- the 95th-percentile tail at 2–4 h is under-covered.

## Rationale
Across three iterations the evidence built in one direction. Iteration 1's first-order absorption blunted the peaks and needed 135% Ka IIV to cope. The transit chain fixed that: Δ-2LL -101.6, the bow halved, and MTT IIV is 83%. The sharper input then exposed a distribution phase: a dip near the peak, a late positive drift, and a monotone CWRES-vs-PRED trend. The 2-cmt transit model removes that signature, while Q and V2 stay stable and precise across starts. Vss is 116.8 L against NCA V/F of about 110 L, and the median VPC is covered in every bin. Saturable elimination was tested and rejected. No better-supported mechanism is left untested.

I am not giving ACCEPT for two reasons. The primary candidate carries an unresolved BOUNDARY/RSE flag that a feasible change (fixing ω²Q = 0 and confirming it) would remove. And the pre-committed rule, read literally, is not satisfied. The verdict therefore stays REVISE, and the loop exits on budget.

Both my iteration-1 and iteration-2 demands were met. The ranking above is my best judgement of which fitted model is most defensible to submit, with the deviation from the literal rule stated and its reason given.


