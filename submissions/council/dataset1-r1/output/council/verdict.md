## Chairman verdict — dataset1-r1 (council, RsNLME FOCE-ELS)

I reviewed all eight diagnostic plots (gof, cwres, eta, vpc for both finalists) before deciding. I am **not** invoking the escape hatch: Candidate A (2-cmt) had only 1 stage-1 advocate (fails a); its cited signal — a distribution phase in dense early sampling — is contradicted, not left unaddressed, by the flat 0–0.5 h profile, and neither finalist's diagnostics show an early misfit (fails b); the "short infusion coded as bolus" idea is not tied to any signal the fits leave unexplained (a 1-cmt bolus with t½ ≈ 8 h predicts only a ~4% fall over the first 0.5 h, so a flat 0–0.5 h profile is what a 1-cmt model predicts anyway; the observed-median dip at 0.083 h sits well inside the simulated CI in both VPCs) (fails c).

### 1. Chosen structure
**Finalist C — 1-compartment IV bolus, linear clearance, proportional residual error, diagonal IIV on CL and V.** tvCL 2.61 L/h (RSE 4.5%), tvV 30.1 L (RSE 5.0%), t½ 8.0 h; ω²CL 0.079 and ω²V 0.093 with shrinkage <4%; proportional error 0.209; condition number 13.1; perturbed-start re-fit reached the same optimum. The stage-2 vote was 5/5 for C (including B's proposer), so the tally and my decision agree.

### 2. Where the council agreed and where it clashed
- **Agreed (stage 1):** 4 of 5 advisors chose one compartment; three independently proposed exactly C. Every advisor except B's proposer named saturable elimination as their biggest risk — the MM question was shared from the start.
- **Clashed (stage 1):** peer review ranked B first (Borda 8, four firsts) on its concavity argument (26/40 log-concave profiles) and dropped A (four lasts) — reviewers showed A rested on design expectation rather than observed curvature and that a 2-cmt bolus is log-convex by construction, so it cannot produce concavity.
- **Reversal in stage 2:** the fits overturned the stage-1 ranking. B improves −2LL by only 4.38 (ΔAIC 2.38 for B, ΔBIC 2.01 for C) while its distinguishing parameters are unidentified: Km 51 mg/L (RSE 54%, CI crossing zero) well above the highest observed concentration (19 mg/L), corr(Km,Vmax) 0.996, condition number 55; Vmax/Km 2.85 L/h ≈ C's CL 2.61 — B behaves linearly across the observed concentrations.
- **Plots confirm the vote:** both show the same DV-vs-PRED loess sag at PRED ≈ 8, DV-vs-IPRED on identity, the same faint inverted-U in CWRES vs PRED (within ±0.15), and the same VPC observed-median excursion above the simulated median at 4–12 h inside the CI. ETA histograms are nearly identical: mild right skew on the clearance random effect (ηVmax in B, ηCL in C) with a few subjects near +0.6, no bimodality.
- **One small visual difference:** C's CWRES-vs-TIME loess dips slightly at 25–50 h (≈ −0.18); B's is flatter there but drifts to ≈ −0.18 by 168 h. Neither is meaningful, and no visual pattern favours B enough to outweigh its unidentified parameters.

### 3. Blind spots the council caught
- **The log-convexity argument against A (stage-1 review):** a 2-cmt bolus cannot produce the observed concavity. A single proposer working from design priors alone (as A's EDA-blind proposer did) would likely have shipped a model with unestimable Q/V2.
- **The Km→∞ collapse risk in B (stage-1 review):** one dose level gives too little information to locate Km; stage 2 confirmed it (RSE 54%, corr 0.996). A single proposer reading the 26/40 concavity count and the lower AIC might well have adopted MM.
- **IIV on Vmax presupposes the nonlinearity (stage-1 review):** correctly identified as circular.
- **Trough spread and the trough-implied t½ of 5.6 h vs 8 h (critique of C):** raised as possible structural warnings; the fitted models settle them — trough-time CWRES are centred and the trough VPC bin fits.
- **What the vote does not prove (stage-2 votes):** several voters stressed that C does not show saturation is absent — only that the single-dose-level design cannot detect it. That caveat belongs in the submission's confidence statement.

### 4. One concrete next step
Run a likelihood profile on Km in the MM model — fix Km at ≈ 5, 10, 20 and 50 mg/L, re-fit each, and record −2LL. The smallest Km whose −2LL stays within 3.84 of the linear optimum is the lowest saturation constant the data can rule out; that turns "behaves linearly over observed concentrations" into a stated limit on how far the linear model can be trusted for extrapolation (e.g. to higher doses).

## Appendix: letter -> persona key
(appended by the orchestrator after the verdict was final; the Chairman never saw it)

| letter | structure | persona(s) |
|---|---|---|
| A | 2-cmt IV, linear, proportional | naive-fitter (EDA-blind) |
| B | 1-cmt IV, pure Michaelis–Menten, proportional | mechanistic-advocate |
| C | 1-cmt IV, linear, proportional | minimalist (canonical text); also independently diagnostics-skeptic, pragmatist |
