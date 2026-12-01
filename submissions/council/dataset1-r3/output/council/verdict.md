## Chairman verdict: dataset1-r3 (council, RsNLME)

I viewed all eight finalist plots (gof, cwres, eta, vpc for B and C). I am not using the escape hatch.

- **Condition (a) is not met.** 2-cmt + Michaelis-Menten was named in three advisors' risk sections, but nobody proposed or ranked it.
- **Condition (b) is not met.** The main open signal is the concave day-1 shoulder and the 4-12 h VPC median misfit. The council did test it on every single axis that could explain it: saturation (C), a distribution phase (2-cmt linear, which collapsed with Vp 0.04 L and Q RSE 171%), and mixed elimination (parallel linear + MM, which fell short of its 2-df cutoff, 3.97 < 5.99, and had no standard errors). It was not tested with saturation and distribution combined (2-cmt + MM), which I judge not identifiable on this design.
- **Condition (c) is not met.** No residual-error signal exists: CWRES show no funnel, no PRED trend, and 0% beyond ±4.

### 1. Chosen structure
**Finalist B: one-compartment IV bolus, linear (first-order) elimination, IIV on CL and V (diagonal), proportional residual error.**
- CL 2.61 L/h (RSE 4.5%) and V 30.1 L (5.0%).
- Condition number 13.1, and ETA shrinkage is 3.6% or less.
- The perturbed-start re-fit reached the same optimum (-2LL 1232.365).
- The stage-2 vote was unanimous (5–0 for B), and I agree with it.

### 2. Where the council agreed and where it clashed
**Stage 1** split sharply on mechanism:
- Four of five advisors independently proposed 1-cmt pure MM (C), based on the EDA's concave day-1 log profile (slope 0.047/h over 1-6 h vs 0.110/h over 6-12 h, concave in 29/40 subjects).
- The one advisor given no EDA proposed 2-cmt linear (A).
- Nobody proposed B. It entered only because all five risk sections named it as the model the others could collapse to.
- All four reviewers who saw A ranked it last, on the grounds that a linear 2-cmt model can only make a convex log curve.

**Stage 2** reversed the stage-1 majority in favour of B. C's fit tripped its own pre-registered degeneration trigger:
- Km was 51 mg/L, above the observed range (maximum 18.9 mg/L).
- corr(Km, Vmax) was 0.996, with RSEs of 54% and 48%.
- Vmax/Km was 2.85 L/h, which is essentially B's CL (2.61).

The AIC/BIC split (2.38 for C, 2.01 for B) and the QPC gap (0.019) are both inside noise.

The remaining clash is about interpretation:
- Reviewer 4 warned that weak identification of Km at a single dose level is not evidence against saturation.
- Reviewer 5 flagged the 4-12 h median misfit as unexplained by both models.

I agree with both points. Neither changes the choice, because C does not fix that misfit.

**What the plots show.** The two finalists are visually indistinguishable, so no visual pattern favours C.
- **DV vs PRED:** the loess bends below identity at the highest PRED (about 7-8 mg/L, the earliest samples) in both. DV vs IPRED sits on identity.
- **CWRES:** the loess stays near −0.1 to −0.2 against TIME and is flat against PRED, with no funnel.
- **ETAs:** all are unimodal, with a slight right tail (a few at about +0.6) and no clustering. Shrinkage is low, so these shapes are readable.
- **VPC:** in both, the observed median sits slightly below simulation at the first bins and above the simulated 95% band at about 4-12 h. The tails and the 24 h troughs are covered.

### 3. Blind spots the council caught
- **The convexity argument (stage-1 review, all four reviewers who saw A).** They caught that A's distribution phase has the wrong curvature sign. The fitted 2-cmt then collapsed exactly as predicted, at the same -2LL as B. A single proposer working without EDA, as A's advisor was, would likely have shipped an over-parameterized 2-cmt.
- **The promoted null (all five advisors' risk sections).** Without that promotion, the stage-2 field would have been C against A, and C would have won by default despite being degenerate.
- **The pre-registered collapse trigger (C's own proposal).** Setting "Km > ~50 or |corr| > 0.95 with RSE > 50%" before fitting turned the stage-2 decision into a check against a threshold set in advance, not a post-hoc judgment.
- **Reviewers 4 and 5 (stage 2)** kept the record honest. B was chosen for robustness and identifiability, not because saturation was disproven, and the shared 4-12 h misfit is logged as an open question.

### 4. One concrete next step
Before any further structural search, a modeler should **look at the individual day-1 log-concentration profiles with B's IPRED overlaid, and audit the dose administration and sampling-time records.**

Two features point at the way the dose went in, not at the elimination model:
- The observed median rises from 0.083 to 0.5 h, which an instantaneous bolus cannot produce.
- The shoulder appears in both a linear and a saturable model.

A short infusion recorded as a bolus, or offsets in the dose times, could do this. If the records confirm a true bolus, record the 4-12 h median misfit as a known limitation of B. Saturation can only be settled with a multiple-dose-level study, not with this design.

## Appendix: letter -> persona key
| Letter | Structure | Persona(s) |
|---|---|---|
| A | 2-cmt IV linear, proportional | naive-fitter (EDA-blind) |
| B | 1-cmt IV linear, proportional | none — promoted from risk sections (all 5 advisors named it) |
| C | 1-cmt IV Michaelis-Menten, proportional | pragmatist (canonical) + minimalist + mechanistic-advocate (+Km IIV) + diagnostics-skeptic |
