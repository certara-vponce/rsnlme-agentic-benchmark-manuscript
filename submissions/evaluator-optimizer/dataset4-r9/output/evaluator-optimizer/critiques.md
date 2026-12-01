# Evaluator critiques — dataset4 (all iterations, verbatim)

# Iteration 1 — Evaluator critique (verbatim)

## Verdict
REVISE

## Ranked deficiencies
1. **The fit is unusable: no standard errors.** Return code 2 means it converged, but the gate says `usable: no`. The engine reports a non-positive-definite numerical Hessian, so no SE is available for any parameter and there is no condition number. This is the same as a failed covariance step, which bars ACCEPT whatever the diagnostics show. The likely cause is the absorption parameterization. A single fixed-effect Tlag (0.21 h) makes the likelihood non-smooth for the early draws near the lag. Ka also has a huge variance (ω²(Ka) = 2.156, a log-scale SD of 1.47), so the Ka/Tlag direction is close to flat.
2. **The absorption model is wrong, even with the Tlag in place.** The ω²(Ka) > 1 limb of T3 fires. The ETA(Ka) panel runs from −2.7 to +2.9, with a detached right tail of fast absorbers (ETA about +2 to +3) and a broad left shoulder. One population Tlag cannot fit both groups: the 4 subjects that peak at the 0.25 h draw, and the roughly 6 flat-then-rise subjects. I checked the GOF myself. In DV vs IPRED, several delayed-onset draws sit far below identity (DV about 0.03 at IPRED 0.7–0.8, and about 0.03–0.1 at IPRED 0.4). The IPRED loess also bows upward above IPRED ≈ 0.7: observed peaks of 1.3–2.1 sit against IPRED of 0.9–1.45, so the individual fits clip peak height. The population fit truncates sharply. PRED never goes above about 0.81, while DV reaches 2.1, and the PRED loess bends below identity at the top end. ETA(Ka) shrinkage is 26.1%, which is under the 30% flag, so these shapes are informative.
3. **CWRES drifts upward late (secondary).** The CWRES-vs-TIME loess rises monotonically, from about −0.3 at 0–1 h to about +0.45 at 8–9 h. CWRES vs PRED is about +0.6 at the low-PRED end, falling to about −0.25 at PRED 0.8. Low concentrations, both late and early, are under-predicted and peaks are over-damped. This is the terminal-phase positive-trend signature, which fits a weak second disposition phase (EDA also gives a weak 2-cmt cue). A combined error model is already in place, but the additive SD is very small (0.013 ng/mL), so the additive limb is doing little. CWRES exceedance beyond ±4 is 0.0%, and the drift is mild. It is not decisive this round, but iteration 2 must recheck it.
4. **ETA(V) is left-skewed** (tail to −0.68; shrinkage 23%). This is minor, and probably a side effect of V absorbing the misfit at the peak. Recheck it once absorption is fixed.

## Required next probe
Replace the fixed-effect Tlag with a **transit-compartment absorption chain**, so the delay is smooth and estimable. Use a 1-cmt model, linear elimination, and the combined residual error kept as is. Estimate the mean transit time (MTT) with Ka, and estimate the number of transit compartments, or fix it at a small value such as 3 if estimating it fails.
- **Data feature behind it:** the roughly 6 flat-then-rise subjects with near-zero first draws, plus a single Tlag that leaves ω²(Ka) > 1.
- **IIV:** diagonal on CL, V and Ka, plus IIV on MTT if it is estimable. Add MTT IIV only if ω²(Ka) stays above 1 without it, and report shrinkage on that ETA.
- **Starting values:** take CL/V from iteration 1. Start MTT at about 0.4–0.6 h. Start ω²(Ka) at about 0.5, not at the inflated 2.16.
- **Cost:** this is an ODE-bound candidate (minutes per fit), which is acceptable within the budget.
- **Optional companion fit:** because closed-form fits are cheap, the Generator may also fit "1-cmt, first-order + Tlag **with IIV on Tlag**". That fit is the fallback (see below), not the adoption candidate.
- **Deferred to iteration 3:** whether 2-cmt is needed. If the late CWRES-vs-TIME drift (above +0.3 at 6–9 h) or the IPRED peak bow persists after absorption is fixed, iteration 3 must test 2-cmt on the winning absorption model. The combined error model stays, and the additive SD must be freely estimated, not shrunk toward zero.

## Adoption rule and fallback
Fixed before the probe runs. The transit candidate is adopted only if all of these hold:
- (a) The return code is 1–3 **and** the gate says `usable: yes`, with SEs for every estimated parameter. A transit fit with no SEs, or a non-positive-definite Hessian, is **not adoptable**, however much it lowers −2LL.
- (b) No THETA RSE is above 50%, and no OMEGA/SIGMA RSE is above 70%. The condition number is reported and is ≤ 1000. If it is above 1000, adoption requires that the guilty parameter be named and shown not to be structural.
- (c) ω²(Ka) is below 1.0, or ETA(Ka) shrinkage stays ≤ 30% with no detached tail.
- (d) −2LL ≤ −515.785, i.e. no worse than iteration 1. This is not a nested comparison, and iteration 1 has no SEs, so it serves as a reference, not a fit to beat by 3.84. The comparison is also made on AIC: −497.785 + the number of extra parameters × 2 is the most AIC may rise.
- (e) CWRES beyond ±4 stays below 15%. The delayed-onset early draws must move visibly toward identity in DV vs IPRED.

If the transit model fails (a) or (b), fall back to the companion closed-form fit, "1-cmt first-order + Tlag with IIV on Tlag", under the same criteria (a)–(c) and (e). If that also fails, fall back to "1-cmt first-order without Tlag, IIV on CL/V/Ka". Iteration 1 is not a valid fallback in any case, because it has no SEs.

## Rationale
The diagnostics point at absorption, and the gate failure does too. The disposition phase fits well. CL and V IIV are moderate, with low shrinkage (8% and 23%). DV vs IPRED is tight below about 0.7 ng/mL, and CWRES has no points beyond ±4. Misfit gathers at the two ends of the absorption process. Delayed-onset subjects are heavily over-predicted at their first draws (DV about 0.03 vs IPRED about 0.7). The fastest absorbers have their peaks clipped, which is the upward IPRED bow above 0.7 and the ETA(Ka) right tail at +2 to +3. A single population Tlag combined with a log-normal Ka cannot cover both, so ω²(Ka) inflates to 2.16. A lag model is also non-differentiable at t = Tlag for observations near the lag. Together these are the most plausible source of the non-positive-definite Hessian. A transit chain gives a smooth, individually variable delay that can express flat-then-rise onset without making Ka carry all of the delay variance.

The late positive CWRES-vs-TIME drift and the low-PRED CWRES excess are real, but mild (+0.45 at most), and partly entangled with the absorption misfit. A model that clips peaks and pins V lower inflates residuals at both ends of the profile. Under the terminal-phase rule, a 2-cmt probe would need combined error alongside it. Combined error is already present, so that condition is met, but testing 2-cmt now would confound two changes, one of which (absorption) is already known to be broken. Absorption therefore goes first. The 2-cmt test is pre-committed for iteration 3, conditional on the drift persisting. The hard precondition on added compartments does not apply this round, since no compartment was added. Saturable elimination is not identifiable at a single dose level and is not demanded.

OFV is weighed last, as required. The −2LL of −515.8 is the reference for iteration 2, but it belongs to an unusable fit and cannot be accepted as it stands.


---

# Iteration 2 — Evaluator critique (verbatim; persistent Evaluator resumed via SendMessage)

## Verdict
REVISE

## Ranked deficiencies
1. **The same disposition misfit shows in all three fits, so it is not an absorption problem.** I checked all six iteration-2 panels.
   - **Adoption candidate (iter2-1cmt-transit3-comb):** the CWRES-vs-TIME loess sits at about −0.2 at 1–2 h and rises monotonically to about +0.5 at 8–9 h. CWRES vs PRED falls monotonically from +0.7 at PRED ≈ 0 to −0.4 at PRED 0.8. Late, low concentrations are under-predicted and high, near-peak population predictions are over-predicted.
   - **DV vs IPRED:** the upward bow above IPRED ≈ 0.8 is still there. Observed peaks of 1.4–2.1 sit against IPRED of 0.9–1.5.
   - **Companion (iter2b, Tlag with IIV):** the pattern repeats and is somewhat stronger in PRED (+0.8 to −0.55), with the same late drift (+0.55 at 9 h).
   - **Common to all fits:** CL (≈ 26.5) and V (≈ 106) are the same across three different absorption models. The misfit therefore belongs to disposition. Higher observed peaks together with a shallower late phase than one exponential predicts is the 2-cmt signature, and EDA trigger T1 now fires on the late limb.
   - **Error model:** this is the terminal-phase positive-trend case. A combined error model is already in place, but its additive SD is small and must stay free in the 2-cmt probe, so the late trend cannot be blamed on missing additive error.
2. **The transit shape is rigid.** It uses a fixed N = 3 (4 stages) and only MTT varies; the engine has no separate Ka. The companion beats it by Δ−2LL −46.8 for +2 parameters (ΔAIC −42.8, ΔBIC −34.5), which is a real gap. Its source matters, though:
   - **Ka variance is mostly prior.** ω²(Ka) is 1.67 (> 1) with 37.7% shrinkage, so that ETA is mostly prior.
   - **5 records are excluded with IPRED = 0.** Those subjects' individual lags exceed their first draw. The measurable concentrations there are carried only by the additive term, which inflates the additive SD (0.0248 vs 0.0134). Part of the gain comes from moving misfit into the error model rather than from a better absorption mechanism.
   - **ETA(Tlag) is right-skewed,** with a tail out to +1.5 and shrinkage at 29%, near the 30% flag.
3. **Minor items:**
   - ETA(V) in the transit fit is acceptable now. The left skew seen in iteration 1 is reduced to one outlier at about −0.7, with shrinkage at 15%.
   - A few delayed-onset first draws still sit below identity, at DV about 0.03 vs IPRED 0.35–0.45. This is much better than iteration 1's IPRED 0.7–0.8.

**Iteration-1 demands, item by item:**
- **Transit replaces Tlag: met.**
- **Usable fit (usable: yes) with SEs: met.** Return code 3, condition number 235, every RSE under its threshold.
- **Criterion (c), applied to ω²(MTT): met.** 0.657 with 24.7% shrinkage, and the ETA is unimodal and roughly symmetric from −1.4 to +1.6.
- **Criterion (d): met.** −554.3 vs −515.8.
- **Criterion (e): met.** 0.2% of CWRES beyond ±4, and the delayed-onset draws moved toward identity.
- **Estimate Ka with MTT, and estimate N: not met, and I accept that.** Both are engine limitations, and N was fixed at 3, the fallback value I gave.
- **Companion fit: delivered.** It is usable, but it **fails my criterion (c)**: ω²(Ka) is above 1 and its shrinkage is above 30%.
- **2-cmt: deferred as I sequenced it.** The iteration-3 trigger I set in advance (late drift above +0.3 at 6–9 h after the absorption fix) is met.

**Iteration-2 adopted model under the pre-committed rule: iter2-1cmt-transit3-comb.**

## Required next probe
Fit a **2-compartment, linear-elimination model built on the iteration-2 transit absorption**. Keep everything else the same:
- **Absorption:** transit, N = 3, IIV on MTT.
- **Error model:** combined, natural domain, with the additive SD estimated freely and not fixed small.
- **IIV:** CL, V1 and MTT only. **No IIV on Q or V2.** The data have a median of 3–8 samples per subject and a weak distribution phase, so peripheral IIV would almost certainly shrink beyond 50%. That would trip the hard precondition, which demands a nonlinear-elimination probe that cannot be identified at this single dose level.
- **Starting values:** V1 ≈ 70 L, V2 ≈ 50 L, Q ≈ 10 L/h, with CL and MTT from iteration 2. Then run one perturbed restart (for example V1 50 / V2 80 / Q 5) to rule out a local minimum, since ODE cost is negligible here.
- **Optional companion, for information only:** the same 2-cmt disposition on the Tlag-with-IIV absorption (closed form).

**What the probe tests:** the data feature is the shared late positive CWRES drift, the monotone CWRES-vs-PRED decline and the IPRED peak bow, which persist unchanged across all three absorption models.

## Adoption rule and fallback
Fixed before the probe runs.

The 2-cmt transit model is adopted only if **all** of these hold:
- (a) The return code is 1–3 **and** the gate says `usable: yes`, with SEs for every parameter. No SEs, or a non-positive-definite Hessian, means **not adoptable**, whatever the −2LL.
- (b) No THETA RSE is above 50%, including Q and V2, and no OMEGA/SIGMA RSE is above 70%. The condition number is ≤ 1000.
- (c) Q and V2 are away from the boundary: V2 ≥ 0.1 × V1, and Q is not collapsing toward 0. Neither may be drifting to an implausible extreme such as V2 > 2000 L.
- (d) The probe is nested in the transit model (2 extra parameters). Δ−2LL must be ≤ −6.0 vs −554.348, i.e. −2LL ≤ −560.35. This is the 2-df critical value of 5.99, which is conservative at the Q → 0 boundary.
- (e) A named diagnostic improves. Either the CWRES-vs-TIME loess at 8–9 h falls to ≤ +0.3, **or** the CWRES-vs-PRED loess range (top minus bottom) shrinks by ≥ 0.3 from 1.1. CWRES beyond ±4 must stay below 15%.

A lower OFV that leaves the late drift unchanged fails (e) and is not adopted.

**Hard precondition:** if the added compartment fails (a) or (c), the precondition would demand a nonlinear-elimination probe. No iteration remains, and saturable elimination cannot be identified at one dose level by design. That probe is therefore **waived and recorded as untestable**, not substituted.

**Companion, if fitted:** it can be selected only if it passes (a)–(e) **and** my iteration-1 criterion (c) on Ka (ω²(Ka) < 1 or shrinkage ≤ 30%). It must also have no more than 5 IPRED = 0 exclusions. If both candidates pass, the lower AIC wins.

**Fallback if the probe fails:** the **final selection is iter2-1cmt-transit3-comb** (1-cmt, transit N = 3, combined error). The Tlag-with-IIV companion is **not** the fallback, despite its ΔAIC of −42.8, because it failed criterion (c), which was set in advance. Its gain is partly carried by IPRED = 0 records that only the additive term fits. The report should note the leftover late drift and peak bow as a known limitation of the final model.

## Rationale
The diagnostics settle the absorption question for now and sharpen the disposition question. The transit model meets every iteration-1 demand the engine allows. It is estimable (condition number 235, all RSEs ≤ 25%), and its MTT variability is moderate (ω² 0.66) with a clean, unimodal ETA. That fixes the two pathologies of iteration 1: a non-positive-definite Hessian and ω²(Ka) of 2.16 doing the job of a delay. The companion's large ΔAIC is real and is the one result that would make me reconsider absorption. But it comes with exactly the symptoms I flagged: Ka variance above 1 that is mostly prior (37.7% shrinkage), and individual lags past the first draw, so detectable concentrations are fitted by the additive term. I keep my pre-committed rule rather than argue a large OFV gain into a structural claim after the fact.

What no absorption change has touched is the residual structure on the disposition side. Late positive CWRES rise to +0.5 to +0.55, CWRES vs PRED declines monotonically, and observed peaks sit above IPRED. This holds in three fits whose CL and V agree to three digits. That pattern is what a missing distribution phase produces. A 1-cmt model has to compromise between a peak that is too low and a terminal phase that is too steep. It also matches the weak 2-cmt cue in EDA (some profiles with a steeper early decline). The combined error model is already in place, so the terminal-trend ambiguity is covered as long as the additive SD stays free.

Iteration 3 is the last, so the probe is restricted to the one change the evidence demands. Peripheral IIV is left out so the hard precondition is not tripped by an identifiability artefact. The adoption rule requires a diagnostic improvement as well as a 2-df ΔOFV, so a cosmetic OFV gain from a near-degenerate peripheral compartment cannot be adopted.


---

# Iteration 3 — Evaluator critique (verbatim; persistent Evaluator resumed via SendMessage)

## Verdict
REVISE

The loop is out of iterations, so this is my verdict on the final selection, not a request for another fit. Under my own pre-committed rule the probe is **not adoptable**. The final selection is therefore **iter2-1cmt-transit3-comb**. I do not ACCEPT that model as fully specified. It carries a named structural misfit that the iteration-3 probe removed. A feasible change (2-cmt with an estimable error model) would most likely fix it, but no iteration is left to run it. ACCEPT here would only end the loop early.

## Ranked deficiencies
1. **The final 1-cmt model has a named, real disposition misfit.** It was confirmed by direct comparison with the 2-cmt probe, using the same absorption, data and engine.
   - **CWRES vs TIME:** iter2 drifts to +0.5 at 8–9 h. iter3 is flat at about 0 from 2.5 to 9 h; I verified this on the panel.
   - **CWRES vs PRED:** the loess range is 1.1 in iter2 and 0.6 in iter3.
   - **QPC drift penalty:** 0.52 in iter2, 0.18 in iter3.
   - **Δ−2LL:** −34.1 for 2 df.
   - The data contain a second disposition phase that the selected structure cannot express. This is a known limitation of the final model and must be declared in the report.
2. **The 2-cmt probe is not precisely estimable.** It fails criterion (b) on three counts:
   - Q RSE is 63.6% (> 50%).
   - The additive SD RSE is 1644% (> 70%).
   - The condition number is 5681 (> 1000).

   The sandwich covariance is close to singular: every pairwise |r| between θ is 0.94–0.9997, with MTT–add SD at 0.9997 and V2–MTT at −0.998. The perturbed restart reached the same optimum (Δ−2LL 0.29; V2 within 2%, Q within 13%) but returned no SEs. Q is the flat direction. With sampling to 9 h (about 3.3 half-lives), the distribution phase is visible in the residuals but not precisely estimable.
3. **The upper tail at mid-times is under-predicted by both models.** In both VPCs (I viewed both), the observed 95th percentile sits at about 1.1 ng/mL over 2–4.5 h, above the simulated 95th-percentile CI (about 0.75–1.0). The peak bow above IPRED ≈ 0.8 also persists in DV vs IPRED in every fit across all three iterations, only slightly reduced in iter3.
   - This is a variability or tail problem: pen_cov_tail is 0.33 in iter2 and 0.17 in iter3. It is not fixed by either disposition model.
   - Candidate explanations, none of them tested: IIV on V linked to absorption, a more flexible absorption shape, or a skewed IIV distribution.
4. **The absorption form is unresolved.** In iteration 2, the Tlag-with-IIV companion beat the transit model by ΔAIC −42.8. It was rejected on criterion (c) (ω²(Ka) 1.67 with 37.7% shrinkage, and 5 records with IPRED = 0), not on fit. The iteration-3 companion with 2-cmt and Tlag landed at a local optimum (53 points worse than its own nested 1-cmt fit), so it cannot rank anything.

**Pre-committed rule applied to iter3-2cmt-transit3-comb, criterion by criterion:**
- **(a) Usable, with SEs: met on the letter.** Return code 2, the gate says `usable: yes`, and SEs are present. The rule says "no SEs → not adoptable", and SEs exist, so (a) is not the grounds for rejection. But a 1644% RSE, |r| up to 0.9997, and a restart with no SEs show the Hessian is barely positive-definite.
- **(b) RSE and condition number: FAILED.** Q 63.6% > 50%; additive SD 1644% > 70%; condition number 5681 > 1000.
- **(c) Q and V2 away from the boundary: met.** V2/V1 = 0.27 (≥ 0.1); Q = 14.3, not collapsing; nothing at an implausible extreme.
- **(d) −2LL ≤ −560.35: met.** −588.43, i.e. Δ −34.1.
- **(e) A named diagnostic improves: met on both limbs.** The 8–9 h CWRES loess is about +0.05 (≤ +0.3). The CWRES-vs-PRED range shrank from 1.1 to about 0.6 (≥ 0.3). CWRES beyond ±4 is 0.2%.
- **Result: not adoptable (fails (b)).** The pre-committed fallback applies: **iter2-1cmt-transit3-comb**.
- **Hard precondition:** the added compartment carries no IIV, sits away from the boundary, and its main covariance step completed. The precondition is therefore not formally triggered. If it were, the nonlinear-elimination probe it demands would be **waived as untestable**, because there is a single dose level.

**Earlier demands, item by item:**
- The 2-cmt probe was built exactly as specified: on the transit absorption, with no IIV on Q or V2, the additive SD free, and a perturbed restart run. **Met.**
- The optional Tlag companion was delivered, but it is not a valid ranking point (local optimum). **Uninformative.**
- The fallback was re-confirmed as a global optimum by a perturbed re-fit with the same −2LL and condition number 237. **Met.**

**QPC (200 replicates, common seed):**
- qpc_score is 0.262 for iter3 vs 0.275 for iter2, a Δ of 0.013, inside the 0.02 margin. The two are indistinguishable on QPC.
- cov_p50 is 0.83 for iter3 and 1.00 for iter2, both ≥ 0.80, so neither shows a structural failure on coverage.
- The drift component favours iter3 (0.18 vs 0.52). QPC does not overturn the rule, and it confirms deficiency 1.

## Required next probe
No iteration remains, so this is recorded for the report and for any later work.

Re-fit **2-cmt, linear elimination, transit N = 3 with IIV on CL, V1 and MTT**, with the **additive residual SD fixed at 0.013 ng/mL**. That is the value all three transit fits agree on, and it keeps the additive component that T5 requires. Drop the near-redundant MTT–additive-SD direction that drives the 0.9997 correlation and the condition number of 5681. Run one perturbed restart.

Adopt it if it passes criteria (a)–(e) unchanged. Q's RSE must come under 50% with that one parameter fixed. If it does not, the distribution phase cannot be precisely estimated at this sampling, and 1-cmt stands with the limitation declared.

## Adoption rule and fallback
For the run that just ended, the pre-committed rule has already been applied: the probe fails (b), and the **final selection is iter2-1cmt-transit3-comb**. This is not re-argued.

**Ranking for the orchestrator's budget-exit selection:**
1. **iter2-1cmt-transit3-comb: SELECTED.** Usable, condition number 235, all RSEs ≤ 25%, shrinkage ≤ 25%, a global optimum, cov_p50 1.00. Declared limitation: late positive CWRES drift and pen_drift 0.52, consistent with an unmodelled distribution phase, and an under-predicted upper tail at 2–4.5 h.
2. **iter3-2cmt-transit3-comb.** Best diagnostics and OFV, but failed (b): it cannot be precisely estimated.
3. **iter2b-1cmt-oral-tlagiiv-comb.** Usable, ΔAIC −42.8 vs rank 1, but failed criterion (c) (Ka variance mostly prior; 5 records with IPRED = 0).
4. **iter3b.** Local optimum, invalid.
5. **iter1.** Unusable (no SEs).

For any later probe, the rule is the one stated under Required next probe: (a)–(e) unchanged, with fallback to rank 1.

## Rationale
This is the case the pre-commitment was written for. The 2-cmt probe gives a large, nested ΔOFV (−34 for 2 df) and clean residual diagnostics, so the distribution phase is real in the data. But its parameters are not precisely estimable: the additive SD is essentially unestimated, Q is outside the RSE limit, the condition number is 5.7× the limit, and the θ correlation matrix is near-singular. A restart from different values returns the same point estimates but no SEs. Arguing that fit into a confirmed structure after the fact is exactly what the rule forbids. So the selection goes to the precisely estimated 1-cmt transit model, and the evidence for a second compartment is stated openly instead of being hidden or over-claimed. The QPC tie (Δ 0.013) means there is no predictive-performance argument that overrides the rule. The VPCs are nearly identical, and they share the same mid-time upper-tail miss.

The verdict is REVISE, not ACCEPT, because the ACCEPT test is not met. The selected model carries a named CWRES trend that a better-supported mechanism removed, and a feasible change (fixing the redundant additive SD in the 2-cmt) has a real chance of making that mechanism estimable. No iteration remains, so the practical outcome is the fallback with a declared limitation.

**Confidence per structural axis, for the final declaration:**
- **Compartment count: 1-cmt declared, confidence LOW to MODERATE.** A 2-cmt model was fit-tested on the same absorption. It removed the late drift (8–9 h loess +0.5 → about 0) and improved −2LL by 34 for 2 df, but it was not precisely estimable at 0–9 h sampling. There is a real chance the true disposition is 2-cmt with a small, fast peripheral compartment (V2/V1 about 0.27).
- **Absorption: delayed first-order input, transit N = 3, confidence MODERATE.**
  - The presence of an absorption delay is well supported: MTT 0.47 h (RSE 7.7%), the flat-then-rise subjects are fit, and replacing a fixed lag cured the unusable Hessian of iteration 1.
  - The *form* of the delay is not resolved. Tlag with IIV fit better by ΔAIC 43 but failed the Ka-variance criterion. N = 3 was fixed by an engine limitation; N was not estimated and other values were not fitted.
- **Elimination: linear, confidence MODERATE by default, untested.** There is a single 100 µg dose level, so saturable elimination is not identifiable by design. No nonlinear candidate was fitted, and no evidence argues against linearity (single-dose disposition is well described, and CL is stable at about 26 L/h across all fits).
- **Error model: combined (proportional + additive), confidence MODERATE to HIGH for the proportional part, LOW for the size of the additive part.**
  - The proportional SD is stable at 0.19–0.21 across the transit fits.
  - The additive SD (about 0.013 ng/mL) is kept by design: there is a TIME = 0 observation, and EDA trigger T5 requires it.
  - Its RSE is 25% in 1-cmt but 1644% in 2-cmt, so its magnitude is poorly identified and trades off against absorption timing.
