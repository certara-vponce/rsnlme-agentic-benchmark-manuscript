## Chairman verdict, round 2 (final and binding)

I viewed all nine plots: gof, cwres and eta for finalists A, B and D.

### 1. Chosen structure: **B**
**B** is a 2-compartment model with first-order absorption, no lag, linear elimination, combined additive + proportional error, and diagonal IIV on CL/F, V/F and Ka (RsNLME FOCE-ELS, -2LL -511.63).

**The contested candidate B won.** Adding it to the field changed the decision. In round 1 the choice was between two 1-cmt models, and neither could address the terminal-phase signal.

What the plots show:
- **B is the only finalist with flat CWRES on both axes.** The loess curve stays within ±0.1 against TIME after about 1 h and against PRED. The terminal tilt is gone.
  - D still rises to about +0.4 at 8–9 h and about +0.55 at PRED < 0.2.
  - A shows the clearest structural misfit: -0.3 to +0.6 against TIME and +0.8 to -0.55 against PRED.
- **B's ETA panels are the best behaved.**
  - Ka is roughly symmetric, with shrinkage 24.6%.
  - CL looks fine, with shrinkage 7.4%.
  - V has a left skew. That skew is present in all three models, so it does not discriminate between them.
  - A's Tlag ETA is right-skewed with a shoulder near +1, and its Ka ETA has heavy tails with shrinkage 35.6%. Both point to an overparameterized absorption block that is splitting the subjects into groups.
- **B is the best of the three on numerical and predictive checks.**
  - The fit is reproducible: two starts both reached -511.630.
  - Condition number is 263–329, and every RSE is 21% or less.
  - Sandwich SEs were obtained. A had to fall back to Fisher-score SEs.
  - B has the lowest QPC: 0.471, against D 0.486 and A 0.576.
- **B against D:** ΔOFV is -22.0 for 2 df, against a χ² cutoff of 5.99.

**The case for A, stated honestly.** A with Tlag IIV has AIC -594.71 against B's -491.63, about 103 points better. Even A as proposed, without Tlag IIV, edges B by about 6 AIC (-497.79).

I rejected A anyway, for four reasons:
- Its gain comes from an objective function with several minima: three starts landed at -594.5, -606.4 and -614.7, a spread of 20 points.
- Its condition number is 1009 (1168 for the as-proposed version), and the sandwich SE step fails.
- It has the worst structural residual trend of the three models.
- It has the worst VPC: the median is missed at 0.5–1 h and QPC is 0.576.

On this data a likelihood gain that does not hold up in predictive checks or across starts is not evidence for the structure.

The two lag + peripheral variants did not rescue the lag hypothesis either:
- With IIV on CL/V/Ka only, V2 and Q were not identifiable (RSE 54% and 64%, condition number 3619).
- With Tlag IIV added, the -680 fit came from 1 of 4 starts, and CWRES-vs-PRED loess was worse at 0.60.

**The stage-2 vote does not favor B.** That vote was D 3, A 2, and B was not on the ballot. B is nevertheless what the D majority asked for. Their stated next fit was "2-cmt on D's no-lag base", and "the final structure probably needs a peripheral compartment... rather than A's lag". The A minority asked for "A's lag base plus a peripheral compartment". That was fitted and was not identifiable or reproducible.

### 2. Where the council agreed and where it clashed
**Agreed:**
- All mechanisms are linear.
- Error must be combined, because of the TIME=0 observation whose prediction is exactly 0.
- A 1-cmt FO model describes about 90% of the profiles to first order.
- All 5 advisors named a distribution phase as a risk in their risk sections, which is what auto-promoted B.

**Clashed:**
- **Stage 1:** the absorption axis (lag, A) against parsimony (D). A got 4 first-place ranks but only 1 advocate; D got 3 advocates. B was ranked low (Borda 1.80) because the evidence for it was thin.
- **Stage 2:** whether A's large OFV gain (-26.2 for 1 df, -125.1 for 2 df) outweighs its condition number, shrinkage, multiple minima and VPC median miss. Both camps agreed the terminal phase needed a peripheral compartment. They disagreed on whether to add it to the lag base or the no-lag base. The fits answered that: the no-lag base.

### 3. Blind spots the council caught
- **Stage-1 critiques of C (4 of 4):** the TIME=0 record has zero variance under proportional-only error. This was correctly caught, and combined error was used in every model.
- **Stage-1 critique of B, "Q/Vp may soak up delayed-absorption misfit / confounded with A's axis":** partly vindicated. Going from D to B, Ka fell from 2.66 to 1.77 and V/F from 103 to 84 L. The peripheral compartment changes the absorption phase as well as the tail, so B's Ka should not be read as a pure absorption estimate.
- **Stage-2 D-voter critiques of A:** multimodal starts, condition number 1009, Ka shrinkage 35.6%, VPC miss at 0.5–1 h. All of these were confirmed by A's ETA and CWRES panels.
- **Round-1 Chairman contested elimination:** the terminal under-prediction shared by A and D. Confirmed: B removes it.
- **Not caught by anyone:** the DV-vs-IPRED bow above identity at IPRED > 0.7 is still present in B, as it is in A and D. Neither the peripheral compartment nor the lag fixes the individual peak region.

### 4. One concrete next step
Find out why B under-predicts individual peaks (the DV-vs-IPRED bow above IPRED ≈ 0.7). The first test is B plus a transit-compartment (Erlang) absorption model in place of Tlag. It adds a smooth delayed onset for one extra parameter, which may capture the 4–15%-of-Cmax delayed-onset subset without Tlag's discontinuity. Run at least 4 starts. Accept it only if:
- the minimum is reproducible;
- the condition number stays below about 1000;
- it flattens the high-IPRED bow without bringing back a CWRES trend against TIME or PRED.

If it fails any of these, B stands.


## Appendix: letter -> persona key
| Letter | Structure | Persona credit |
|---|---|---|
| A | 1-cmt FO + absorption lag, linear, combined | mechanistic-advocate |
| B | 2-cmt FO, linear, combined | promoted from risk sections (all 5 advisors) |
| C | 1-cmt FO, linear, proportional | naive-fitter |
| D | 1-cmt FO, linear, combined | minimalist (canonical text); also diagnostics-skeptic, pragmatist |