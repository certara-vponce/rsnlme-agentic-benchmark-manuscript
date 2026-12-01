# Evaluator critiques — dataset4 (dataset4-r8)

## Iteration 1

## Verdict
REVISE

## Ranked deficiencies
1. **The peak is under-predicted at the individual level.** In DV vs IPRED, the loess bends above the identity line from IPRED ≈ 0.6–0.7 and reaches about 1.9 observed at IPRED ≈ 1.45, so the top 20–25% of the concentration range is systematically too low. This shows on IPRED, not only PRED, so the individual ETAs (including Ka with 134% CV) cannot absorb it. A one-slope disposition is too blunt at Cmax.
2. **Late concentrations are under-predicted.** CWRES vs TIME rises steadily from about 0 at 5 h to about +0.4 at 8–9 h. CWRES vs PRED is about +0.3 to +0.55 at the lowest PRED band (0.14–0.2, which is the late samples). Between them, mid-phase CWRES (3–5 h) sits slightly negative (about -0.1). The pattern of peak too low, mid-phase too high and tail too low is the classic sign of a 1-cmt model forcing one slope through a biphasic decline. It matches the EDA finding that the late slope is shallower than the early post-Cmax slope in 47/69 subjects (-0.24 vs -0.35 /h). EDA trigger T2 fires. The error model is already combined (additive SD 0.0136 ng/mL, RSE 18.8%), so the terminal-phase guard is met; the residual trend is not a missing additive term.
3. **Ka IIV is 134% CV (variance 1.04, RSE 26%), so T3 fires.** The nKa ETA distribution is broad but unimodal (range about -2 to +1.6, shrinkage 28.6%), so no clustering or missing covariate is evident. Early CWRES sit only slightly negative (about -0.25 at t≈0, back to 0 by 2 h). This is real but secondary: an inflated Ka IIV is partly what you get when absorption variance absorbs a disposition misfit around the peak.
4. **The nV ETA is left-skewed,** with a lone subject near -0.68 and the bulk at +0.05 to +0.15. Shrinkage is 26.3%, just under the 30% flag. This is minor, and it is consistent with V absorbing the missing peripheral compartment. It needs no variance-tuning fix on its own.

The headline figures are clean, and none of them drives the REVISE: 0.0% of CWRES beyond ±4, condition number 203, all THETA RSEs ≤ 16%, all OMEGA RSEs ≤ 26%, ETA shrinkage ≤ 28.6%, EPS shrinkage 16.6%, no boundary flags.

## Required next probe
Fit a **2-compartment model with first-order absorption and linear elimination**, closed form. Keep **combined (prop + add) error in the natural domain**, and keep diagonal IIV on Cl, V (central) and Ka.

- **IIV on the added compartment:** put IIV on **V2 (peripheral volume)**. If V2's IIV fails to estimate, fall back to IIV on Q; an un-IIV'd compartment does not satisfy the acceptance precondition.
- **Initial estimates:** Cl/F 26 L/h, V/F (central) about 60 L, V2/F about 60 L, Q/F about 15 L/h, Ka 2.5 /h; carry the iteration-1 omegas and sigmas forward.
- **Motivation:** the peak under-prediction on IPRED, the +0.4 late CWRES drift and the biphasic post-Cmax slopes in the EDA.
- **Optional diagnostic co-fit:** to separate a disposition explanation from an absorption one, the Generator may also fit a 1-cmt + Tlag (closed form, about 30 s). The adoption decision below is still made on the 2-cmt.
- **Cost:** about 20–45 s per closed-form fit; fit budget 1/30 used.
- **If the 2-cmt is adopted and Ka IIV is still above 100% CV:** iteration 3 tests Tlag on the 2-cmt (T3).
- **Precondition carried forward:** if the peripheral compartment's IIV has more than 50% shrinkage, sits at a near-zero boundary, or its covariance step fails, the next required probe becomes a nonlinear-elimination (Michaelis-Menten) candidate. The ODE path costs minutes per fit, which is affordable. Linearity cannot be checked from one dose level, but the rule still applies.

## Adoption rule and fallback
Adopt the 2-cmt **only if all** of these hold:
- (a) RsNLME RetCode 1–3, **usable: yes**, and standard errors produced for every fixed effect and for the omegas. A fit with no SEs, or one that terminates on rounding errors, is not adoptable however large its -2LL gain.
- (b) Δ(-2LL) ≤ **-10** vs iteration 1's -489.586. That is 3 added parameters (Q, V2, ω²V2), with a χ² 3 df critical value of 7.81 at p = 0.05, plus a margin.
- (c) RSE of Q and V2 ≤ 50%, and RSE of ω²V2 ≤ 70%.
- (d) Shrinkage on the V2 IIV ≤ 50%, and the estimate is not at a near-zero boundary.
- (e) Diagnostics improve visibly:
  - CWRES-vs-TIME loess within ±0.2 over 6–9 h;
  - the DV-vs-IPRED loess above IPRED 0.7 visibly closer to identity than iteration 1's;
  - no new CWRES-vs-PRED trend, and still under 15% beyond ±4.
- (f) Condition number < 1000.

A lower -2LL that comes with a new named CWRES trend counts as a failure.

**Fallback:**
- If (b) holds but (c) or (d) fails, the compartment is not identifiable. Do not adopt it; iteration 3 must be the nonlinear-elimination probe under the hard precondition.
- If (b) fails, keep iteration 1 and give iteration 3 to 1-cmt + Tlag. Adopt that on Δ(-2LL) ≤ -5 (1 df) and an early CWRES loess within ±0.15, with Ka IIV expected to drop.

## Rationale
The iteration-1 fit is numerically clean: it converged with no quality flags, condition number 203, every parameter estimated precisely, and no extreme CWRES. On minimization and precision alone it could be accepted. The panels say the structure is wrong in a specific, named way. The IPRED scatter bows upward above about 0.7 ng/mL, so the peak is under-predicted even after individual fitting. The CWRES drift from slightly negative at 3–5 h to +0.4 at 8–9 h, with positive residuals at the lowest PRED, means the late tail is under-predicted. Together these are the fingerprint of a biphasic decline squeezed into one exponential. The data showed this before any fit: 47/69 subjects had a shallower late slope.

Error structure is ruled out as the cause. The model already carries an additive term that is estimated and precise, so the terminal-phase positive drift is not a missing additive component. Disposition is the open question. Absorption misfit (T3, Ka 134% CV) is the competing explanation. But a lag or transit fixes the rising limb, and on its own would not produce the late positive drift. So the 2-cmt is the higher-yield first probe, and the Ka IIV is reassessed afterwards: if it collapses under 2-cmt, it was compensating for disposition.

Peripheral IIV is required, not optional: an un-IIV'd peripheral compartment cannot be checked against the shrinkage precondition. The adoption rule is fixed now so that a large -2LL drop with unestimable Q/V2 is not argued into a 2-cmt claim afterwards. Nonlinear elimination is noted as the forced next probe if the added compartment proves unidentifiable.


## Iteration 2

## Verdict
REVISE

## Ranked deficiencies
1. **No fit from iteration 2 can be adopted: none of the three is usable.** The 2-cmt (both IIV variants) and the 1-cmt + Tlag co-fit all report usable: no with blank standard errors, so a condition number cannot be computed for any of them.
2. **The added compartment's IIV is not identifiable, which triggers the hard precondition.**
   - ω²V2 = 3.8e-05, shrinkage 99.7%, sitting at the near-zero boundary. The nV2 ETA panel spans ±9e-05, which is noise.
   - Moving the IIV to Q gives ω²Q = 0.0168 with no likelihood gain (-511.635 vs -511.630).
   - No nonlinear-elimination candidate has been fitted yet, so the rule requires one next.
3. **The peak is still under-predicted on IPRED, unchanged across all three structures fitted so far.** The DV-vs-IPRED loess bends above identity for IPRED above about 0.7 and reaches about 1.9 at IPRED 1.5–1.55. That holds for the 1-cmt, the 2-cmt and the 1-cmt + Tlag alike. A defect that survives both a disposition change and an absorption-delay change is either a peak-shape problem (absorption) or a sparse-tail artefact: fewer than about 15 points sit above IPRED 1.1. It is flagged here, not blocking.
4. **Ka IIV stays very large.** It is about 95% CV on the 2-cmt and about 280% CV on 1-cmt + Tlag, where ω²Ka rose from 1.04 to 2.17. Adding Tlag made the absorption variance worse, not better. The Tlag fit's -2LL gain (-26.4) went with an unchanged late drift: CWRES vs TIME runs from -0.3 to +0.43 and CWRES vs PRED reaches +0.6 at the lowest PRED, the same as iteration 1. That is a better number with the same named misfit. Tlag alone is not the answer to the late-phase signal.
5. **Positive evidence for a second disposition phase, which is the case for keeping the 2-cmt alive:**
   - On the 2-cmt, CWRES vs TIME is flat within ±0.1 from 2 to 9 h, and CWRES vs PRED is within ±0.12.
   - Max |loess| fell to 0.16 / 0.16, from 0.42 / 1.02 in iteration 1, with Δ-2LL = -22.0 for 3 added parameters.
   - The only remaining CWRES bias is a small early negative one (about -0.28 at t≈0, gone by about 1.5 h).
   - The nV ETA keeps a mild left skew (shrinkage 28.6%), which is minor.

## Required next probe
**This is mandated by the hard precondition.** Fit a **1-compartment model with first-order absorption and Michaelis–Menten elimination** (Vmax, Km) on the ODE path:
- Combined natural-domain error.
- Diagonal IIV on Vmax, V and Ka.
- Initial estimates: V 105 L, Ka 2.7 /h, Km 2 ng/mL, Vmax = Km × CL ≈ 52 ng/h per L × V-scaled, i.e. Vmax/Km ≈ 26 L/h, so CL is matched at low concentration. Use the iteration-1 omegas and sigmas.
- Cost: about 2–6 min, which is affordable.

Be honest about what this probe is for. It is required to rank the mechanism, and I do not expect it to win. Saturable elimination makes the decline *steepen* at low concentrations, while these data show the late slope *flattening* (47/69 subjects, and the 2-cmt removed that drift). A single 100 µg dose level also gives little leverage on Km.

Because iteration 3 is the last, the orchestrator should also run these **technical co-fits** so that a usable model exists:
- **(T1)** The iteration-2 2-cmt, first-order absorption, combined error, with **no peripheral IIV**: IIV on Cl, Vc and Ka only, initial estimates from the iteration-2 point estimates (Cl 24.8, Vc 83.7, Q 12.0, V2 29.1, Ka 1.77). Closed form. This removes the boundary variance that most likely voided the SEs.
- **(T2)** T1 with a single **perturbed-initials** re-fit (±30% on Q and V2) **only if** T1 comes back usable: no.

The case for a compartment with no IIV rests on other evidence, as the precondition requires: the late-phase CWRES drift is removed and Δ-2LL is -22 for 2 structural parameters. Do not re-run 2-cmt + Tlag. Tlag produced no SEs on the 1-cmt, and the peak/IPRED bow did not respond to it.

## Adoption rule and fallback
This is the final selection, fixed before the fits. **Eligible** means all of the following:
- usable: yes;
- standard errors on every fixed effect;
- condition number < 1000;
- THETA RSE ≤ 50%;
- no boundary omega.

Any fit with no SEs is excluded regardless of -2LL.

1. **The 2-cmt no-pIIV (T1 or T2) replaces iteration 1 if** it is eligible, Δ-2LL ≤ -10 vs -489.586 (2 df: Q and V2), Q and V2 RSE ≤ 50%, and CWRES-vs-TIME max |loess| ≤ 0.2.
2. **MM elimination replaces the best eligible linear model if all of these hold:**
   - It is eligible.
   - It has the lowest AIC: ΔAIC ≤ -4 vs the best eligible linear model.
   - Km RSE ≤ 50%.
   - Km is within the observed range, about ≤ 5 ng/mL. A larger Km means it is effectively linear, and the linear model is kept.
   - CWRES-vs-TIME max |loess| ≤ 0.2.

   A lower -2LL that comes with a late CWRES drift of 0.3 or more does not qualify.
3. **Fallback:** if neither the 2-cmt variant nor MM is eligible, submit **iteration-1 1-cmt** (the only eligible fit to date). Caveats: a +0.4 late CWRES drift, unexplained peak under-prediction on IPRED, and Ka IIV of 134% CV.
4. Run a VPC on the chosen model. If cov_p50 < 0.80, record it as an explicit structural caveat; there is no iteration budget left to act on it.

## Rationale
**Were my iteration-1 demands met?** Partly.
- The Generator fitted the 2-cmt with combined error and peripheral IIV as required. Its departure from my initial estimates was well argued: my Vc 60 / V2 60 / Q 15 implied a Vss above the observed Vz/F and a half-life too long. I accept the correction.
- The orchestrator ran the V2→Q fallback and the optional Tlag co-fit, as specified.
- Against the pre-committed rule:
  - (b) Δ-2LL -22.0: pass.
  - (e) late CWRES within ±0.2: pass.
  - (a) standard errors: fail.
  - (d) peripheral IIV shrinkage ≤ 50% and off the boundary: fail.
  - (e) the DV-vs-IPRED peak bow: not improved.
  - (c) and (f): not assessable.

The rule therefore says the 2-cmt is not adoptable as fitted. The iteration-1 fallback I wrote for exactly this case, (b) passing with (d) failing, sends iteration 3 to nonlinear elimination, and the hard precondition independently requires the same.

**What the diagnostics now say.** The disposition signal is real: the 2-cmt's CWRES panels are the cleanest of anything fitted. The failure is one of identifiability, not of mechanism. A peripheral compartment carrying no estimable between-subject variance is common with 3–8 samples per subject. Dropping that IIV (co-fit T1) is the feasible change most likely to give a usable 2-cmt.

The Tlag co-fit is a lower OFV wearing an unchanged late CWRES trend, plus an unidentifiable 280%-CV Ka IIV. Under the instructions it ranks below the 2-cmt despite its -2LL, and it gets no further budget.

MM elimination is tested because the rules require it before any compartment claim stands. Its curvature runs the wrong way for these data, and the adoption rule will drop it unless it actually wins on AIC with an identifiable Km.

The persistent peak under-prediction on IPRED is the one open problem none of the closed-form structures touched. A transit chain would be the next probe if budget remained. Since iteration 3 is the last, it goes into the submission as a named caveat, not an untested claim.


## Iteration 3

## Verdict
ACCEPT. The pre-committed rule selects **iter3-2cmt-oral-comb-nopiiv**: 2-cmt, first-order absorption, linear elimination, IIV on Cl, Vc and Ka, combined natural-domain error.

## Ranked deficiencies
None of these blocks acceptance; each should be carried into the submission as a named caveat.
1. **The peak is under-predicted on IPRED, unresolved by every structure fitted.** The DV-vs-IPRED loess bends above identity from IPRED ≈ 0.7 up to about 1.9 at IPRED ≈ 1.55. It looks the same on the 1-cmt, the 2-cmt (with and without peripheral IIV), 1-cmt + Tlag and 1-cmt MM. Neither a disposition change nor an absorption delay moved it. It is either a peak-shape limit of first-order input (a transit chain was untested for lack of iterations) or a sparse-tail loess artefact (fewer than 15 points above IPRED 1.1).
2. **The low-concentration spread is over-stated and the high tail is under-covered in the VPC.**
   - The observed 5th percentile sits above the simulated 5th-percentile CI in 5/6 bins.
   - The observed 95th percentile is above its CI at 1.58–2.08 h, and far above it in the 2.08–4.25 h bin. That bin pools the 2–2.5 h draws with the 4 h draws, so it is partly an artefact.
   - The largest QPC penalty is pen_interval (0.817); cov_p05 is 0.50.
   - The likely cause is residual and Ka variability being shared out imperfectly: Ka IIV is about 96% CV and the additive SD is 0.0128 ng/mL.
3. **There is a small early negative CWRES bias,** about -0.28 at t≈0 and gone by about 1.5 h. It is minor, with few points.
4. **Ka IIV is large** (CV ~96%, RSE 28%), and nV ETA keeps a mild left skew (shrinkage 28.7%, under the 30% flag). Both are noted, not flagged.

## Required next probe
None (ACCEPT).

## Adoption rule and fallback
None (ACCEPT). For the record, the pre-committed final rule is met:
- **Eligibility:** iteration 1 is eligible. T1 is eligible: usable, standard errors on every parameter, condition number 358, max THETA RSE 22.1%, no boundary omega. MM is **not** eligible: condition number 2.3e6.
- **Rule 1 (T1 replaces iteration 1):** Δ-2LL = -22.04 ≤ -10 with 2 df (χ² critical value 5.99). Q RSE 22.1% and V2 RSE 14.9% are both ≤ 50%. CWRES-vs-TIME max |loess| is 0.16 ≤ 0.2. **Met.**
- **Rule 2 (MM):** fails on every count. It is not eligible, ΔAIC vs T1 is +20.0, Km is 10,529 ng/mL (far above the 5 ng/mL ceiling, effectively linear), and its CWRES max |loess| is 0.42.
- **Rule 4:** cov_p50 is 0.833 ≥ 0.80, so no structural caveat is needed on that count. The interval and tail caveats under deficiency 2 still apply.

## Rationale
**Were my iteration-2 demands met?** Yes, all of them.
- The mandated nonlinear-elimination probe was fitted as specified: 1-cmt, first-order absorption, MM elimination, combined error, IIV on Vmax, V and Ka, with my initial estimates. It collapsed onto the linear model. Vmax/Km = 26.06 L/h, exactly iteration 1's CL. Km is about 5,000 times the highest observed concentration, -2LL is unchanged (Δ +0.002), the condition number is 2.3e6, and the iteration-1 late CWRES drift (+0.4) is fully preserved. That settles the precondition: saturable elimination has been tested and ranked, and the data give no support for it. This is consistent with the observed late-slope *flattening*, which MM cannot produce.
- Technical co-fit T1 (the 2-cmt with no peripheral IIV) did what I predicted. Its -2LL of -511.630 equals the iteration-2 fit carrying peripheral IIV, which confirms that IIV was dead weight and was what voided the SEs. It now converges cleanly: RetCode 1, all standard errors, condition number 358, |correlations| ≤ 0.69. T2 was not needed.

**The selected model is justified on its own diagnostics.** It removes the named iteration-1 defect: CWRES vs TIME goes from +0.4 at 8–9 h to flat within ±0.1 over 2–9 h, and max |loess| falls to 0.16 / 0.16 from 0.42 / 1.02. That comes with ΔAIC -18.0, ΔBIC -9.7 and precise parameters. The disposition values are physiologically coherent: Vss 113 L against an NCA Vz/F of 114 L, and a t½β of about 3.2 h against an NCA t½ of 2.88 h. The peripheral compartment carries no estimated IIV. The precondition asks for other evidence in that case, and it is here: the late-phase residual trend resolved and the -2LL gain held with SEs, while the IIV that would have sat on that compartment was shown to be unidentifiable (99.7% shrinkage). So the compartment claim rests on fixed effects that are precisely estimated, not on a boundary variance.

**What the VPC shows, and why I accept over it.** The median is captured in 5/6 bins; the one miss is marginal (0.448 against a CI of 0.356–0.443). The tail misfits point at the variability model, not the structure: pen_interval is the largest penalty, pen_drift (0.429) is secondary, and cov_p50 (0.833) is above threshold. No feasible structural change left in this loop targets them. The IPRED peak bow survived every candidate, and the only untested lever is a transit chain, which I cannot demand now that the iteration budget is spent.

I accept with three named caveats for the submission:
- the peak under-prediction on IPRED;
- over-stated low-concentration and under-stated high-concentration spread (cov_p05 0.50, pen_interval 0.817);
- large Ka IIV (about 96% CV) with first-order absorption, where transit absorption remains untested.


