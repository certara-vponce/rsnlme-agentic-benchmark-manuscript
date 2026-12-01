## Chairman verdict — dataset1-r2 (council, RsNLME FOCE-ELS)

I looked at all 7 plots. The escape hatch is **not** invoked:
- (a) Only one advisor proposed A, the 2-compartment model.
- (b) A's distribution-phase hypothesis was in fact tested. It was fitted from two different starts, and the peripheral compartment collapsed both times with no gain in -2LL.
- (c) Every residual-error axis that could plausibly matter was fitted: proportional, combined (B) and log-additive (LTBS). The CL–V block Ω was fitted too. Saturable elimination is the one untested axis, but this single-dose-level design cannot identify it, and no data signal points to it.

### 1. Chosen structure
**Finalist C**: 1-compartment IV bolus, linear elimination, diagonal IIV on CL and V, proportional residual error on the natural scale.
- CL 2.61 L/h (RSE 4.5%), V 30.1 L (RSE 5.0%), proportional SD 0.209.
- -2LL 1232.365, condition number 13.1, ETA shrinkage 2–4%.
- A perturbed-start re-fit reached the same optimum.

The stage-2 vote was unanimous (5/0 for C), and the record gives no reason to depart from it.

### 2. Where the council agreed and where it clashed
- **Stage 1 agreed strongly.** Four of five advisors independently reached the same structure, C. Their evidence came from the EDA:
  - none of 40 subjects showed convex (distribution-phase) curvature;
  - the back-extrapolated V0 (31 L) was about the same as the NCA Vss (28 L);
  - accumulation matched superposition.
- **Stage 1 had two clashes:**
  - **Compartment count.** One advisor, working without the EDA, proposed 2-compartment combined error (A), arguing from design intent and convention. All four reviewers who saw A ranked it last, saying the argument rested on convention rather than observed curvature and that V0 ≥ Vss argues against a peripheral volume. Each of them still asked for A to be fitted as a bracket. The fit settled it: V2 went to 0.02 L from one start, and from the other Q went to 0.003 L/h, disconnecting the peripheral compartment. Neither start improved -2LL.
  - **Error model.** B was promoted from four "biggest risk" sections and won the stage-1 Borda by volume (4 firsts). The one reviewer shown both B and C preferred C, because C's proportional error was backed by evidence while B's additive floor was a concern nobody had observed.
- **Stage 2 had no clash.** The data decided the question:
  - B's additive SD collapsed to its zero boundary (about 0.001 mg/L) from both starts.
  - B's dOFV was +0.02 for one extra parameter, so it was worse, not better.
  - B's covariance step returned no standard errors.
  - The two finalists' plots are identical pixel for pixel. That is visual confirmation that B is just C with an extra error term the data push to zero.

### 3. Blind spots the council caught
- **The error-model risk was tested, not just mentioned.** Four stage-1 "biggest risk" sections flagged that proportional-only error might misfit the low troughs (about 0.03 mg/L). The census promoted this as candidate B, so it was actually fitted. A single proposer would most likely have mentioned the risk in prose and moved on. Because of the fit, "proportional is sufficient" is now a tested result. The LTBS fit (32 points worse on the natural scale) closes the same question from the other side.
- **A was fitted even after it lost the vote.** A came last in stage-1 review on reasoning alone, but the reviewers' shared recommendation to fit it anyway produced a two-start test of the compartment axis. A single-proposer workflow that started from 1-compartment would probably never have run the slow-peripheral perturbed start, and that start is what rules out a hidden deep compartment behind the flat troughs.
- **Visual check of the plots:**
  - CWRES vs TIME shows no funnel. The loess runs slightly negative (about -0.1 to -0.2) but flat.
  - CWRES vs PRED is flat.
  - DV vs IPRED sits on the identity line.
  - DV vs PRED: the loess falls below identity at the highest PRED (about 8 mg/L). This is the usual median-vs-mean effect of log-normal IIV on V at Cmax, not structural misspecification. The VPC confirms it: the observed 95th percentile tracks the simulated one at early TAD.
  - In the VPC, the observed median sits slightly above the simulated median between about 4 and 12 h after dose, but it stays at or near the CI edge.
- **Something no reviewer remarked on:** the ETA_CL histogram has mild right skew, with a small separate cluster of subjects at about +0.6. This is not clear bimodality, and shrinkage is low (2.1%), so the shape reflects the data and not the prior.

### 4. One concrete next step
**Plot the individual ETA_CL estimates against the available covariates** (body weight, and renal function or creatinine clearance if recorded). Start with the right-tail cluster of high-CL subjects at ETA ≈ +0.6. A covariate that explains that tail would also reduce the skew in ETA_CL.

The CL–V block Ω (dOFV -2.95, correlation -0.29) is just below the 1-df cutoff of 3.84. Re-test it once any CL covariate has been added, since the correlation may change.

## Appendix: letter -> persona key
| Letter | Persona(s) | Outcome |
|---|---|---|
| A | naive-fitter (EDA-blind) | eliminated at stage 1 (Borda 1.00, n=4); fitted as the ±1-cmt coverage bracket from two starts — peripheral compartment collapsed both times |
| B | promoted from the Biggest-risk sections of minimalist, mechanistic-advocate, diagnostics-skeptic, pragmatist | finalist (Borda 1.80, n=5); fitted, unusable (additive SD → 0, no SEs); 0/5 stage-2 votes |
| C | minimalist (canonical text); collapse credits mechanistic-advocate, diagnostics-skeptic, pragmatist | finalist (Borda 2.00, n=1); fitted, usable; 5/5 stage-2 votes; **selected** |
