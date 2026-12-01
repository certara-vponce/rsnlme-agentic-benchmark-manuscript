## Chairman verdict

I'm not using the escape hatch. Every alternative the advisors named was fitted. The 2-compartment disposition is part of Finalist A itself. IIV on Tlag is in A. Transit chains were fitted at N = 2, 3, 5 and 8 on one compartment, and at N = 3 and 5 on two compartments; the two-compartment ones gave no standard errors. A saturable elimination path was fitted three ways and collapsed to linear each time. The misfits that remain are the peak-region drift and the 2–4 h upper tail. Both finalists show them, but no single unfitted structure explains them better than the structure the finalists share. So conditions (a), (b) and (c) are not clearly met.

### 1. Chosen structure
**Finalist A:**
- 2-compartment disposition (central plus peripheral) with first-order absorption, an absorption lag time and linear elimination.
- IIV on CL and V with a CL–V covariance block, plus diagonal IIV on Ka and Tlag.
- Combined additive plus proportional error on the natural scale; closed form.
- −2LL −716.5, condition number 815, all RSE ≤ 21%, shrinkage ≤ 24%.
- The optimum held under a perturbed restart.

The vote was unanimous (A 5/5), so no tie-break was needed.

### 2. Where the council agreed and where it clashed
**Stage 1** agreed on every scored field: 1 compartment, first-order absorption, linear elimination, combined error. The only split was over how to model the delay:
- 4 of 5 advisors put a lag in the base model (3 as a fixed effect, 1 with IIV on Tlag).
- The advisor who saw no EDA left the lag out and named it as the first extension.
- All 5 named a transit chain and a 2-compartment model as risks. The transit chain was promoted (Candidate B); the 2-compartment model was kept as a probe.

**Stage 2 changed the picture.** The 1-compartment structure that all five advisors put forward did not hold up:
- The fit as proposed was unusable (Hessian not positive definite at ω²Ka = 2.16).
- The 2-compartment refinement improved −2LL by about 69 on 2 df.
- The CL–V block added another 31–36 on 1 df.

So the winning model's scored structure (2 compartments) differs from what every stage-1 proposal said. The fit evidence, not the advisors' first view, settled the compartment count.

**Votes:** 5/5 for A, but on different grounds:
- Information criteria: ΔAIC about 136, ΔBIC about 115 (Reviewers 1 and 2).
- Nested tests for each added term (Reviewer 4).
- B's structural fragility (Reviewer 3).
- A works in a standard closed-form template (Reviewer 5).

**Points of disagreement:**
- B's cleaner condition number (229 vs 815) was the one argument for B. Reviewer 3 rejected it: B's fit was still improving with more transit stages, and N = 8 lost its SEs, so N = 5 was a forced stopping point rather than an optimum.
- The QPC scores were tied (0.286 vs 0.282, within seed noise), so they did not separate the finalists.

**What the plots show**, broadly supporting the vote, with one exception:
- **CWRES vs TIME:** A is flat from 3 h onward. B rises steadily to about +0.5 by 9 h, which is under-prediction in the terminal phase.
- **DV vs IPRED:** B bows clearly upward above 0.8 ng/mL; A stays near the identity line except for a few points above 1.3.
- **VPC, terminal phase:** A's simulated 5th percentile follows the observed one from 4 to 8 h. B's falls below it.
- **Exception — first bin (0.5 h):** B is better here. A's simulated median is about 0.28 against an observed 0.58; B's is about 0.44. A's population lag (0.33 h) is too late for the subjects who peak early. This is a real weakness of A, but it is local and does not outweigh B's misfit across the whole terminal phase.
- **Shared by both:** a population-prediction curve that bends below the identity line above 0.6 ng/mL, CWRES-vs-PRED drift down to about −0.5 near the peak, and an observed 95th percentile above the simulated band at 2–4 h.

### 3. Blind spots the council caught
- **Distribution phase hidden in the "near mono-exponential" decline.** The EDA noted a mild bend (late slope about 22% shallower in 44 of 69 subjects). All 5 stage-1 risk sections flagged a possible 2-compartment model, and the stage-2 refinement confirmed it. Reviewer 1 tied B's rising late CWRES to that missing peripheral compartment. A single proposer anchored on the adjusted R² of 0.97 would probably have stopped at 1 compartment.
- **One population lag cannot fit both early and late absorbers.** This was the advisors' stated main risk. It turned out to be right: the proposal as written was unusable, and IIV on Tlag was needed.
- **Unusable fits rejected rather than accepted on −2LL alone:**
  - the proposal as written (−516.0, Hessian not positive definite);
  - the 3-compartment fit (negative Cl3);
  - the model with IIV on V2 (53% shrinkage, condition number 3433);
  - B at N = 8 and B's 2-compartment versions (no standard errors).
- **B's lower condition number as false reassurance.** Reviewer 3 showed it came from a structure that could not be extended further, not from better identification.
- **Saturable elimination ruled out.** A coverage rule forced a Michaelis–Menten fit. Km came out at 7481, far above Cmax, and Vmax went to zero in the parallel form. So the extra curvature is distribution, not saturation.
- **Caveats that remain** (Reviewer 3): IIV on Ka and Tlag is large (ω² 0.90 and 0.75), and A's absorption parameters are less trustworthy than its disposition parameters. In the plots, A's ETA-CL histogram is broad and flat with a shallow dip near −0.25. There are no covariates to check it against, so this is noted, not acted on.

### 4. One concrete next step
**Look at the individual fits of the subjects behind the two shared misfits:**
- those whose observations sit above the simulated 95th band at 2–4 h;
- those with CWRES below −1 at population predictions of 0.7–0.85 ng/mL.

Then check whether they are the "flat-then-steep" late absorbers or the subjects who peak by 0.25 h. If the misfit clusters in one absorption type, the lag-plus-first-order input is too rigid. The candidate repair would be a transit chain on the 2-compartment base, with N fixed so that standard errors can be computed, or a correlated Ka–Tlag block. If the misfit is scattered across subjects, the cause is the residual-error model instead, for example log-scale error.

## Appendix: letter -> persona key
| Letter | Source |
|---|---|
| A | minimalist (canonical), with mechanistic-advocate, diagnostics-skeptic, naive-fitter and pragmatist collapsed in (5/5). Fitted run: `D-2cmt-oral-tlag-comb-etakatlag-blockclv-pert` |
| B | orchestrator, promoted from the risk sections of all 5 advisors (transit chain). Fitted run: `B-1cmt-transit5-comb` |

Stage-2 reviewer key: Reviewer 1 = naive-fitter, Reviewer 2 = mechanistic-advocate, Reviewer 3 = diagnostics-skeptic, Reviewer 4 = minimalist, Reviewer 5 = pragmatist.
