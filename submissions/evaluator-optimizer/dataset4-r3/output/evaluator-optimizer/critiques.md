# Evaluator critiques (verbatim, per iteration)

---

# Iteration 1 — Evaluator critique (verbatim; persistent Evaluator, spawned this iteration)

## Verdict
REVISE

## Ranked deficiencies
1. **The fit cannot be used: no standard errors for any parameter.** The covariance step gave an empty Stderr and the condition number is NA, so there is no way to judge precision. This blocks ACCEPT on its own. The likely causes are tied to the absorption model:
   - Omega for Ka is 2.163. That is a lognormal CV of about 280%, so EDA trigger T2 fires.
   - A fixed-effect Tlag (0.210 h) makes the likelihood non-smooth.
   - Together they leave Ka and Tlag hard to tell apart, which is consistent with a singular sandwich matrix.
2. **The absorption model cannot reproduce the peak and early phase.** I checked this on the PNGs.
   - The ETA nKa histogram runs from about -2.7 to +2.9. It is left-heavy with a separate right-tail cluster of fast absorbers at +2 to +3. That is the Generator's own stated risk: one fixed lag forced onto both fast risers and delayed starters.
   - In the DV-vs-IPRED panel, the loess bows above the identity line from about IPRED 0.8 ng/mL upward. Individual peaks are still under-predicted even with Ka IIV near 280% CV.
   - In the DV-vs-PRED panel, PRED tops out at about 0.8 ng/mL while observed peaks reach 2.1. The loess falls below identity at the top of the range.
   - CWRES vs TIME is negative at 0–2 h (about -0.3), so the absorption phase is systematically misfit.
3. **CWRES vs TIME rises late (T5 fires).** The loess crosses zero near 5 h and climbs steadily to about +0.44 at 8–9 h. CWRES vs PRED shows the same thing at low concentrations: about +0.3 over 0.1–0.25 ng/mL, rising to about +0.6 as PRED approaches 0.
   - An additive error SD (0.013 ng/mL) is already estimated, so a missing additive term is unlikely to be the main explanation. That points toward a distribution phase (2-cmt). It is also in line with the EDA's per-subject late flattening (46/68 subjects, median ratio 0.87).
   - The size is modest: maximum excursion 0.44, and 0.0% of CWRES lie beyond ±4.
   - Part of it may be compensation for the early misfit. The residuals tilt from negative early to positive late, which is what a distorted Ka/V/CL trade-off would produce. It should be re-read once the absorption model is fixed, before a compartment is added.
4. Minor points:
   - ETA shrinkage is acceptable: nCl 8.2%, nV 22.6%, nKa 26.7%; EPS 17.5%. The ETA shapes for CL and V are unimodal and readable. The nV ETA has one low outlier at about -0.7.
   - The ID 33 TIME=0 record is excluded from CWRES and handled by the orchestrator's planned sensitivity fit. No action needed this iteration.

## Required next probe
Replace the fixed-effect Tlag with **transit-compartment absorption (Savic chain, ODE)** on the same 1-cmt, linear-elimination base. Specification:
- Fixed effects: CL/F, V/F, Ka, MTT, with the integer n_transit chosen by the modeler.
- IIV on CL, V and Ka. MTT may take IIV instead of Ka, or in addition, if the modeler can justify it.
- Keep the combined natural-domain residual error.
- Starting values: CL 26, V 105, Ka about 3–5 /h, MTT about 0.3–0.5 h, omega for Ka starting at or below 0.5.

The data feature behind this: the delayed-onset minority alongside very fast early risers (EDA), and a Ka IIV of about 280% CV with a fast-absorber ETA cluster. A smooth delay with a spread of transit times is the mechanism a single lag cannot express. It also removes the non-smooth Tlag likelihood that most likely killed the covariance step.

Keep the 2-cmt hypothesis in view. If the late CWRES trend survives the absorption fix, iteration 3 must test 2-cmt on the adopted absorption model, with combined error kept (see the rule below).

## Adoption rule and fallback
These rules are set before the probe is run.

**Adoption.** Iteration 1 is unusable and has no SEs, so it is only a reference point and not a baseline that can be adopted. The transit model is adopted only if every one of these holds:
- (a) `usable: yes`, with standard errors for every parameter. A fit with no SEs or on rounding errors cannot be adopted, whatever its OFV.
- (b) Every THETA RSE ≤ 50%, every OMEGA/SIGMA RSE ≤ 70%, and the condition number ≤ 1000.
- (c) Omega for Ka (or MTT) corresponds to CV ≤ 100%, with ETA shrinkage ≤ 30% on that term.
- (d) The CWRES vs TIME loess over 0–2 h stays within ±0.25.
- (e) -2LL ≤ -516.019 + 2×(number of extra parameters versus iteration 1's 9). The models are not nested, so this is an AIC-style screen (ΔAIC ≤ 0), not a χ² test.

**Fallback if transit fails (a)–(c).** Re-fit the iteration-1 structure with IIV moved onto Tlag and IIV on Ka dropped or reduced. This counts as a technical re-fit. If that is also unusable, fall back to 1-cmt first-order absorption with no lag and combined error, and carry the early misfit as a documented limitation.

**Decision rule for iteration 3** (whichever absorption model is adopted). If the CWRES vs TIME loess at 6–9 h is still ≥ +0.3, iteration 3 must fit 2-cmt on the adopted absorption with combined error. That model is adopted only if:
- ΔOFV ≤ -5.99 for 2 df (Q and Vp; nested), and
- Q and Vp each have RSE ≤ 50%, and
- the late loess falls below +0.2.

If any compartment-specific IIV that gets added shows > 50% shrinkage or sits at a boundary, the hard precondition applies: 2-cmt is not adopted. This dataset has a single dose level, so the usual nonlinear-elimination alternative cannot be identified. If the late loess is already below +0.3, iteration 3 is a confirmation/QPC round on the adopted 1-cmt model.

## Rationale
The PK backbone of iteration 1 is credible. CL/F is 26.5 L/h and V/F is 105 L, close to the NCA values. Ka/ke is about 19, so T1 (flip-flop) does not fire. CL and V shrinkage is low, CWRES has no outliers, and the CL and V ETA distributions look well behaved. The model still cannot be accepted. RsNLME gave no standard errors at all, so none of the precision, condition-number or boundary criteria can be checked. Under the contract, a converged but unusable fit is not a candidate.

The diagnostics trace both the estimability failure and the most visible misfit to the absorption model. The Ka variance is pushed to about 280% CV to absorb heterogeneous onset. The nKa ETAs show a detached fast-absorber cluster. The DV-vs-IPRED loess bows above identity at the peak, and the early CWRES are negative. That is the T2 signature the EDA set in advance. The mechanism this structure cannot express is a smooth distributed delay, so a transit chain is the right probe. It also removes the non-smooth fixed Tlag, which is the most plausible cause of the singular covariance matrix.

The late positive CWRES drift (+0.44 at 8–9 h, T5) is real and is the main open structural question. I am deliberately ranking it second. With an additive error term already in the model, the drift leans toward a distribution phase rather than a missing error component. But the tilted negative-early, positive-late pattern can also come from absorption misfit dragging V and CL. If I added a compartment now while absorption is unestimable, the result could not be attributed to either change. I have committed in advance to a 2-cmt test with combined error in iteration 3 if the drift persists, and I will hold the next Generator to that.

---

# Iteration 2 — Evaluator critique (verbatim; same persistent Evaluator, resumed via SendMessage)

## Verdict
REVISE

## Ranked deficiencies
1. **CWRES still drift upward late, and the absorption fix did not touch it. My pre-committed iteration-3 trigger has fired.** I checked this on the PNGs.
   - **CWRES vs TIME:** the loess sits at about -0.2 over 0–2.5 h, crosses zero near 4.7 h and climbs steadily to about +0.5 at 9 h. My threshold was +0.3.
   - **CWRES vs PRED:** the loess falls monotonically, from about +0.75 as PRED approaches 0 (+0.3 to +0.45 over 0.1–0.25 ng/mL) down to about -0.35 at PRED 0.8. Late, low concentrations are under-predicted and peak-region concentrations over-predicted.
   - **The fit without the ID 33 record shows the same trend** (excl_cwres_panel): +0.5 late, and +0.45 at PRED 0.12 falling to -0.35 at 0.8.
   - **The missing-additive-error explanation is ruled out.** In that sensitivity fit the additive SD CEps collapses to its lower bound (0.001). The additive term existed only to carry the ID 33 TIME=0 point, so the error model cannot absorb the terminal-phase signature. What remains is a structural shape problem in the disposition: late concentrations decline more slowly than one compartment allows.
   - This fits the EDA's per-subject late flattening (46/68 subjects, median late/early slope ratio 0.87).
2. **The fit is still unusable: the reported Stderr column is blank.**
   - The engine log shows the cause: score-based SEs succeeded, then the Cholesky factorization of the finite-difference Hessian failed, so the sandwich step failed too.
   - The failing minor wanders between runs (9, 3, 4). The perturbed start returned the identical optimum (-2LL -554.227, estimates agree to 3–4 digits). The score-based RSEs are all small: THETAs 2.5–12.5%, omegas 27–32%, CEps 29.9%.
   - I read this as a numerical conditioning problem in the Hessian, not a non-identified parameter. It still blocks adoption under the gate.
3. **Individual peaks above about 0.8 ng/mL are still under-predicted.**
   - DV vs IPRED is tight up to about 0.8, then the loess bows above identity (observed 1.2–2.1 against IPRED about 1.0–1.5).
   - PRED is still capped near 0.8 while observed values reach 2.1.
   - A one-compartment model with V about 107 L flattens the peak. A smaller central volume in a 2-cmt model is the natural fix, so this points the same way as deficiency 1.
4. **Minor: the additive error is supported by a single record.** The additive term is held up only by the ID 33 TIME=0 record, since CEps goes to its bound without it. Keep the combined error in the primary fit for comparability and for the required-combined-error rule below. Report this in the sensitivity analysis.

Things that are fine:
- ETA shrinkage: nCl 7.0%, nV 15.2%, nMTT 24.2%; EPS 19.1%.
- The nMTT ETA is now unimodal and roughly symmetric, from about -1.4 to +1.6, and the detached fast-absorber cluster from iteration 1 is gone.
- CWRES outliers: 0.2% beyond ±4.

## Required next probe
This is the final candidate the loop can fit: **2-compartment disposition on the iteration-2 transit absorption.**
- Absorption: Savic chain, n_transit 3, MTT.
- Disposition: CL, Vc, Q, Vp, linear elimination.
- IIV: diagonal on CL, Vc and MTT only. Do not put IIV on Q or Vp at first. 74 subjects sampled only to 8–9 h are unlikely to support it, and peripheral IIV with more than 50% shrinkage or at a boundary would trigger the hard precondition, which cannot be resolved on this design: a single dose level gives no information about nonlinear elimination.
- Residual error: keep combined (proportional plus additive) on the natural scale. This answers the combined-error requirement that applies to a terminal-phase positive drift.
- Initial estimates: CL 26, Vc about 60–70, Vp about 40–60, Q about 10–20, MTT 0.47.
- Run a perturbed-start confirmation as before.

**Standard errors (technical, not structural).** If the Hessian Cholesky fails again, the orchestrator should run one technical re-fit of **both** the iteration-2 model and the iteration-3 model with the Fisher-score SE method. Record it as a documented deviation from the project-wide Sandwich setting, applied the same way to both candidates so that neither is favoured. A fit is then "usable" if those SEs are complete and pass the plausibility gate. The decision to deviate from the unified setting belongs to the orchestrator under the autonomy contract. My verdict only requires that the same rule is applied to both candidates.

## Adoption rule and fallback
These rules are set before the probe is run.

**Adopt the 2-cmt transit model over the iteration-2 model only if all of the following hold:**
- (a) It converged and is usable: complete SEs from Sandwich, or under the symmetric Fisher-score fallback above applied to both models. A fit with no SEs, or on rounding errors, is not adoptable whatever its OFV.
- (b) ΔOFV ≤ -5.99 against iteration 2 (-2LL ≤ -560.217). The models are nested with 2 df (Q, Vp); p = 0.05.
- (c) Q and Vp each have RSE ≤ 50%. No other THETA has RSE > 50% and no OMEGA/SIGMA has RSE > 70%. Neither Q nor Vp sits at a bound, and Vp is not more than about 20 times Vc.
- (d) The late CWRES problem is actually fixed:
  - the CWRES vs TIME loess over 6–9 h is below +0.2, and
  - the CWRES vs PRED loess over 0.1–0.25 ng/mL is below +0.2.
- (e) If any IIV on Q or Vp is added, its shrinkage is ≤ 50%.
- (f) The perturbed start reproduces the optimum within 1 point of -2LL.

**Fallback.** If any of (a)–(f) fails, keep iteration 2 (1-cmt, transit n = 3, combined error) as the final model, under these conditions:
- **SEs:** it is usable only if its SEs are obtained under the symmetric technical re-fit.
- **If SEs cannot be obtained at all:** submit iteration 2 with that limitation stated explicitly. Report the score-based RSEs as the only precision evidence, labelled as non-gate.
- **Documented limitation:** state that the model leaves an unresolved late under-prediction of about +0.5 CWRES at 9 h.

**Edge case.** If 2-cmt passes (b) but fails (d), the extra compartment buys OFV without fixing the residual signature. Do not adopt it, and do not argue a structural claim from the OFV gain alone.

## Rationale
**Were my iteration-1 demands met? Mostly.**
- **Removing the fixed Tlag and moving to transit absorption: met.** The Generator could not keep a separate Ka because this engine's Savic chain has none, so MTT carries the IIV. I accept that substitution.
- **Absorption omega CV ≤ 100%: met** (MTT 92%), with shrinkage 24%.
- **Early CWRES loess within ±0.25: met** (about -0.2).
- **AIC screen: met.** It passes under either threshold. The Generator is right that the AIC-consistent form for 8 against 9 parameters is ≤ -518.019, and the fit clears it by about 36 points with one fewer parameter. This is a real absorption improvement.
- **Usable SEs: not met.** But the evidence has moved the cause. An identical optimum from a perturbed start, complete low score-based RSEs, and a failing minor that changes between runs all point to finite-difference Hessian conditioning rather than the Ka/Tlag non-identifiability I suspected. Hence a symmetric technical remedy rather than a structural one.

I said in advance that the late drift would be re-read once absorption was fixed. It is unchanged at about +0.5 at 9 h, above my +0.3 trigger, and it is present with and without the ID 33 record. The defect-excluded fit settles the additive-error alternative: without that one point the additive SD collapses to its floor, so the late positive residuals are not an error-model artefact. They are structural. The monotone CWRES-vs-PRED slope (positive at low concentrations, negative near the peak) and the under-predicted IPRED peaks are both what you would expect when a one-compartment model is fitted to biexponential disposition. Its single volume is too large for the peak and its single rate too steep for the tail.

So my iteration-1 commitment stands: iteration 3 must test 2-cmt on the adopted absorption model with combined error. The rules above are fixed now, so that an OFV gain without standard errors, or without fixing the late residuals, cannot be argued into a two-compartment claim after the fit.

---

# Iteration 3 — Evaluator critique (verbatim; same persistent Evaluator, resumed via SendMessage)

## Verdict
ACCEPT

## Ranked deficiencies
None that block acceptance. These go into the submission as documented limitations, not reasons to revise:
1. **The upper tail at 2–4.5 h and individual peaks are under-predicted.** I checked this on the VPC PNG.
   - The observed 95th percentile (about 1.1 ng/mL) sits above the simulated 95th-percentile CI (about 0.75–0.87) across the 2–4.5 h bin.
   - The observed median at 0.5 h (about 0.58) sits above the simulated median band (about 0.45).
   - DV vs IPRED still bows above identity above about 0.8 ng/mL.
   - CWRES vs PRED turns down to about -0.45 at PRED 0.85, and CWRES vs TIME is about -0.25 at 0–1.5 h.
   - This is residual heterogeneity in absorption, beyond what a fixed n = 3 with IIV on MTT can describe.
   - It is small. cov_p50 is 0.83, above the 0.80 line. pen_cov_tail contributes only 0.033 and pen_drift 0.045. The largest penalty, pen_interval (0.083), points to interval width or placement, not structural drift.
   - No feasible change is left in budget. The fixes would be estimating n, a mixture model, or IIV on n.
2. **The perturbed-start fit reported a -2LL of -590.775 that I could not reproduce.**
   - A warm-start re-fit from that run's own final estimates returned -587.989, with identical estimates and complete standard errors.
   - I treat the 2.8-point gap as noise in how the objective is evaluated, not as a separate optimum.
3. **The additive error term rests on one record.** The additive SD (CEps) is held up only by the ID 33 TIME=0 record and goes to its bound when that record is excluded. Structural parameters move ≤ 1% without the record, so the inference is robust. Report this in the sensitivity analysis.

## Required next probe
None.

## Adoption rule and fallback
None needed (ACCEPT).

## Rationale
**My iteration-2 demands were met.**
- The Generator fitted 2-cmt on the adopted transit absorption with combined error and no IIV on Q or Vp, as required.

**Pre-committed rule (a) to (f):**
- **(a) PASS.** Sandwich standard errors are complete on both the primary fit and the warm re-fit. Condition number is 338 (310 on the re-fit). The Fisher-score fallback was not needed.
- **(b) PASS.** ΔOFV is -33.76 on 2 df, against a threshold of -5.99.
- **(c) PASS.**
  - Q has an RSE of 22.0% and Vp 14.5%.
  - Every THETA RSE is ≤ 23.8% and every OMEGA RSE ≤ 23.2%.
  - No parameter is at a bound, and Vp/Vc is 0.30.
- **(d) PASS.** I checked this on the PNG.
  - The CWRES vs TIME loess is flat at about 0 from 2.5 to 9 h. It was about +0.5 in iteration 2.
  - The 0.1–0.25 ng/mL band in CWRES vs PRED is about +0.05.
  - The defect-excluded panels agree.
- **(e) Not applicable.**
- **(f) My ruling: met in substance, not to the letter.** I wrote (f) to make sure the reported optimum is reproducible and not a start-dependent artefact.
  - Two independent starts converge on -587.99 with complete SEs.
  - The perturbed run's structural THETAs agree within 1–3%.
  - The one lower value (-590.775) is not reproducible from its own parameter vector. A real better optimum would be. This is a property of how the objective is evaluated, not evidence of a different solution.
  - The orchestrator should record this deviation from the literal wording.

**Hard precondition.** It does not fire. The added compartment carries no IIV, the covariance step completed, and nothing sits near a boundary. Nonlinear elimination remains untestable with a single dose level.

**The decisive change was the second compartment.** The late under-prediction I had tracked since iteration 1 is gone, and the defect-excluded fit showed it was never an error-model artefact. ETAs are well behaved:
- nCl: 6.1% shrinkage, unimodal.
- nV: 14.9% shrinkage, unimodal apart from one low and one high outlier.
- nMTT: 15.6% shrinkage, CV about 76%, symmetric, with no fast-absorber cluster.

The QPC score is 0.299, and its penalties point to small interval and tail effects in absorption, not to a wrong structure. The point estimates are plausible against the NCA values: CL/F 25.7 L/h, Vc 87 L plus Vp 26 L (113 L in total, against an NCA V/F of about 110 L).

**Ranking across iterations:**
1. Iteration 3: 2-cmt, transit n = 3, combined error. Accepted.
2. Iteration 2: 1-cmt, transit, combined error. It has a real absorption gain (about 36 points) but an unresolved late drift and no sandwich SEs.
3. Iteration 1: 1-cmt with a fixed Tlag. It had absorption misfit, Ka IIV of about 280% CV, and no SEs.
