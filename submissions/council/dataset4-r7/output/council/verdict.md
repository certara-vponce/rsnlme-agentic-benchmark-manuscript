Escape hatch NOT invoked. Viewed all 8 plots.

## Chairman verdict

**1. Chosen structure — Finalist B:** 2-compartment, first-order absorption with lag, linear elimination; IIV on CL, V (CL–V block, corr 0.81) and Ka; no peripheral IIV; combined additive+proportional residual error. -2LL -574.07, 12 params, usable, condition number 372; Q/F 8.51 L/h (RSE 15.2%), V2/F 23.3 L (RSE 10.5%). The stage-2 vote was 5–0 for B, and the plots back it up. A's CWRES-vs-TIME loess climbs to about +0.35 at 8–9 h and its CWRES-vs-PRED is +0.6 at low PRED, then about -0.3 at 0.3–0.5: a missed distribution phase. B's loess stays within about ±0.3 throughout. The GOF, ETA and VPC panels look almost the same for both models.

**2. Agreement / clash:** Stage 1 was unanimous on every scorable field: 1-cmt, first-order absorption, linear elimination, combined error, IIV on CL, V and Ka. The clashes were small and not scorable:
- CL–V block (1 advisor): later strongly backed, ΔOFV about 34–35.
- Lag (2 proposed it, 3 held it as an option): later backed.
- Transit absorption rejected 4/5; saturable elimination rejected 5/5.

The real tension was 1-cmt versus 2-cmt: all 5 proposed 1-cmt, but all 5 named 2-cmt as their biggest risk. Stage 2 settled it 5–0 for B:
- ΔOFV 18.38 for 2 df, with a gain from the extra compartment that holds steady across the ladder (22.0 / 15.7 / 18.4).
- BIC also favours B (-500.09 vs -494.03).
- A has terminal CWRES drift.
- QPC gap only 0.026 (0.193 vs 0.219); reviewers rightly treated it as supporting evidence, not the deciding factor.

**3. Blind spots caught:**
- Harvesting the risk sections created the winner. No proposal put forward 2-cmt; a single-proposer workflow would likely have shipped A, which converges and looks reasonable but has a visible terminal misfit.
- The boundary on IIV(V2) (ω² about 3e-11, 100% shrinkage) triggered the parallel linear+MM test (C). Vmax collapsed to its boundary, ruling out nonlinear elimination as the source of the curvature.
- Fits that converged without standard errors (A+lag, B+IIV V2, B+lag perturbed start) were not used as evidence.
- Reviewers flagged two weaknesses both models share and correctly did not let them decide the vote: the VPC 95th percentile above its band at 2–5 h, and the right tail on ETA(Ka) reaching 2–3.

**4. Next step:** Test the upper-tail misfit both finalists share. Refit B with an alternative residual-error class (log-additive or power) and/or a heavier-tailed Ka distribution (Box-Cox on ETA(Ka)). Compare the VPC 95th percentile in the 2–5 h bin and the DV-vs-IPRED bow above 1.0 ng/mL, which both GOF plots show. The structural choice is well supported; the high-concentration variance model is the weakest remaining part.

Why the escape hatch was not used: (a) no candidate other than A and B had 2 or more supporters. (b) the early-curvature signal was tested directly by fitting B. (c) the only candidate signal, the 2–5 h 95th-percentile overshoot, is in a sparse bin, appears the same in both finalists, and comes with no CWRES funnel, so it is not clearly met.

## Appendix: letter -> persona key

| Letter | Source |
|---|---|
| A | Collapsed: diagnostics-skeptic (canonical text), minimalist, mechanistic-advocate, naive-fitter, pragmatist |
| B | Promoted from the "Biggest risk" sections of all 5 advisors (2-cmt linear) |
| C | Not a stage-1 candidate: nonlinear-elimination coverage fit (1-cmt parallel linear+MM) required by the methodology after B's peripheral IIV hit a boundary |
