## Chairman verdict: dataset4-r2 (council, RsNLME FOCE-ELS)

I did not use the escape hatch. Every alternative raised in stage 1 was fit by the council:
- **Lag time + first-order absorption:** fit as the B+Tlag probe. −2LL −515.8, but the covariance step failed, so it is unusable.
- **Peripheral compartment:** fit as 2-cmt with n_transit 3, 6 and 15.
- **Saturable elimination:** fit as parallel linear + Michaelis–Menten. Vmax went to 7e-6, so it collapses to linear.
- **Chain length:** profiled from 1 to 25.
- **Proportional-only error:** rejected on the t = 0 record.

None of the three conditions (a, b or c) leaves a falsifiable signal that the finalists' fits do not test. The one leftover misfit is a slight over-prediction of the peak. That is a refinement within the chosen family, not a missing structure.

### 1. Chosen structure
**Finalist A, refined variant: 2-compartment model with a 15-step Savic transit chain** (Ktr = 16/MTT, no separate Ka).
- Linear elimination.
- Diagonal IIV on CL, V and MTT. No IIV on Vp.
- Combined error on the natural scale.
- Best start: −2LL −641.3, 10 parameters, BIC −579.6, condition number 503.
- Estimates: CL/F 25.4 L/h, V/F 98.5 L, Q/F 11.3 L/h, Vp/F 20.5 L, MTT 0.575 h.

Why I chose this variant over A as proposed (1-cmt, n 3):
- **Chain length:** n 3 → 15 gains 55.6 OFV at the same parameter count.
- **Second compartment:** it gains 31.4 OFV for 2 df against the best 1-cmt model. In the lower −625 basin, reached by two starts, the gain is still 14.8.
- **Terminal residual trend:** the second compartment removes the positive terminal CWRES trend. In my reading of the plots, the trend is about +0.5 at 8–9 h in `cwres_as_proposed.png` and is flat (within ±0.1) in the refined `cwres.png`. B shows the same trend.
- **Peripheral IIV:** I left it out on the evidence. ω²(Vp) was 0.003 with 92–98% shrinkage.

The vote was clear: A won 5/5, and all five voters picked this same variant without being asked.

### 2. Where the council agreed and where it clashed
- **Agreed:**
  - Linear 1-cmt as the starting skeleton: all 5 proposals, from a mono-exponential decline with a half-life of about 3 h.
  - Combined error: 4 of 5 advisors, and all 4 reviewers who saw C rejected proportional-only error.
  - Delayed absorption as the main risk: all 5 named transit-type delay in their "biggest risk" sections.
- **Clashed on how to model the delay:**
  - B's camp, 4 advisors: first-order absorption, with a lag time as the first escalation. Two of them included Tlag up front and one argued against it.
  - A: a gradual, between-subject-variable transit delay.
  - The data favour A. A as proposed beats B by 64.8 OFV at equal parameter count. B+Tlag reached only −515.8 and had no standard errors.
- **Clashed on the peripheral compartment:** B saw a late/early slope ratio IQR straddling 1 and kept 2-cmt as a "bracket only". The fits overturned that. It was earned once absorption was modelled correctly, because a mis-specified absorption phase had been hiding it.
- **Votes:** unanimous on the structure. The voters differed only in which caveat they ranked first: Q RSE, start sensitivity, peak over-prediction, or bimodality in the MTT ETA.

### 3. Blind spots the council caught
- **Fixed n_transit 3 left untested** (stage-1 review of A). This prompted the chain-length profile, which was worth 55.6 OFV and showed the 1-cmt n 3 terminal trend was partly an absorption artefact.
- **Compare against lag + first-order** (stage-1 review of A). Running this probe showed Tlag is not a usable middle ground: it fails the covariance step.
- **B's error model and IIV covering for absorption misfit** (stage-2 votes 1, 4 and 5). ω²(Ka) is 1.04 with 28.7% shrinkage. B's VPC simulated 5th percentile sits well below zero (cov_p05 0.00), and its 95th-percentile band roughly doubles the observed spread. B's own CWRES and OFV would not show this; the VPC exposed it.
- **Start sensitivity of the 2-cmt fit** (4 of 5 voters). The extra start found a third basin at −624.7, which confirms the surface is multimodal (−641 / −625 / −572).
- **A "biggest risk" turned into the winning structure.** In a single-proposer workflow, B's canonical model with a Tlag escalation would probably have been accepted. Pooling all five risk sections promoted the transit candidate the majority had not proposed.

### Residual issues I see in the plots (refined A)
- **Peak over-predicted at the population level.**
  - CWRES-vs-PRED loess falls to about −0.5 at PRED > 0.75.
  - DV-vs-PRED bows below the identity line above PRED of about 0.6.
  - The VPC observed 95th percentile at 2–4 h (about 1.1 ng/mL) sits above the simulated 95% CI (about 0.75–0.9).
  - So the model somewhat under-represents high-exposure variability around Cmax.
- **Earliest VPC bin (0.5 h):** the simulated median is low, about 0.3 against an observed 0.58. This is a lingering over-delay for early absorbers.
- **ETA(MTT) is mildly two-peaked**, with modes near −0.2 and +0.4 and shrinkage 15.1%. This fits the EDA's mixture of early and late absorbers. There are no covariates to explain it.
- **Elsewhere the diagnostics look clean:** ETA(CL) and ETA(V) are roughly symmetric, CWRES-vs-TIME is flat, and no CWRES fall beyond ±4.

### 4. One concrete next step
**Confirm that the −641.3 basin is the global optimum and that Q/Vp are identifiable.** Run at least 5 more dispersed starts, plus a log-likelihood profile on Q, or an SIR/bootstrap on the 2-cmt n 15 fit.
- Why this matters: the second compartment's advantage ranges from ΔOFV −31.4 down to −14.8 depending on the basin, Q's RSE is about 30%, and the condition number is 503. Whether the 2-cmt claim holds rests on this.
- If the −625 basin turns out to be the reproducible optimum, the 2-cmt model is still preferred. In that case, report Q and Vp with wide uncertainty, before acting on the peak over-prediction or the MTT bimodality.

## Appendix: letter -> persona key
(Appended by the orchestrator after the verdict was final; the Chairman never saw it.)

| Letter | Persona(s) |
|---|---|
| A | Promoted from the stage-1 risk sections. All 5 personas (minimalist, mechanistic-advocate, diagnostics-skeptic, naive-fitter, pragmatist) named transit-type delayed absorption. No persona proposed it as their candidate. |
| B | minimalist (canonical text). The same scorable structure was reached independently by mechanistic-advocate (with ALAG1), diagnostics-skeptic (no lag) and pragmatist (with ALAG1). |
| C | naive-fitter (EDA-blind) |
