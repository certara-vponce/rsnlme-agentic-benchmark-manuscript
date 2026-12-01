# Iteration 1 — persistent Evaluator critique (verbatim; harness subagent_tokens 67,521 at first completion)

## Verdict
ACCEPT

## Ranked deficiencies
(none blocking — minor observations recorded under Rationale)

## Required next probe

## Adoption rule and fallback

## Rationale
I looked at all three panels before anything else. In the CWRES panel no point goes beyond ±4. All points sit inside about ±3, and the share beyond ±4 is 0.0% (n=593). The loess of CWRES vs PRED stays flat across the discrete PRED levels (about 1.2 to 8.2 mg/L). It is slightly negative at the trough cluster and at the top PRED level (about −0.15) and slightly positive in the middle (about +0.05). That is not a U-shape and not a trend. CWRES vs TIME has a shallow negative dip of about −0.2 between 20 and 60 h, so troughs are slightly over-predicted on average. It does not fan out into a funnel, it does not grow toward the terminal phase, and there is no positive terminal-phase drift that would call for an additive term. DV vs IPRED sits tightly on the identity line from about 0.05 to 14 mg/L with no bow. The low range, where a proportional-only model would fail first, is the tightest part. In DV vs PRED the loess falls below the identity line only in the top PRED cluster (PRED about 8.2, the 0.083–0.5 h samples). There the observed mean is a little under PRED. That is the wrong direction for a hidden fast distribution phase, which would make early observations exceed the 1-compartment prediction. It matches the Generator's note that the day-1 median rises from 0.083 to 0.5 h, which looks like early-sample noise or a timing artefact. Neither points to a second compartment. Shrinkage is 2.2% on ETA-CL, 3.6% on ETA-V and 6.5% on EPS, so the panels reflect the data rather than the prior. ETA-CL is mildly right-skewed and ETA-V is broad but unimodal. With n=40 neither shows the clustering or bimodality that would point to a missing covariate, and covariates are out of scope.

Minimization and precision are clean. The return code is 1, the plausibility gate is usable: yes, and sandwich standard errors are present for every parameter. The largest RSE is 20.8% (ω² CL), well under the 70% flag. The condition number is 13.1 and there are no boundary estimates. Parameters agree with NCA: CL 2.61 vs about 2.6 L/h, and V 30.1 vs 31.4 L. There is no flag that a feasible change would fix.

Mechanism check. A 2-compartment model is the only obvious alternative, and the data do not support it. Per-subject early-to-late slope ratios centre on 1.09 and split evenly either way. No subject shows curvature. CWRES shows no early-time bias, and the high-PRED residual sits on the opposite side of where a missed distribution phase would put it. Michaelis-Menten elimination is not supported either. There is a single dose level. Observed trough accumulation (1.19) matches linear superposition (1.15), and the dose-free 168 h sample matches the 144 h trough. The small mid-interval trough over-prediction (|CWRES loess| ≤ 0.26) is too weak to justify a 10–100× ODE fit. A combined-error model is not indicated: the low-concentration range shows no residual inflation and no positive terminal-phase CWRES. I am accepting because the evidence is clean, not to end the loop early. The usual final-choice VPC/QPC still applies. If its cov_p50 comes in below 0.80, or pen_drift is the largest penalty, that would reopen the 2-compartment question.

***
# Post-ACCEPT confirmation (same persistent Evaluator, resumed via SendMessage; cumulative harness subagent_tokens 74,274)

Payload: 1000-replicate VPC + QPC of iter1, perturbed-start re-fit, and the rule-fired 2-cmt probe (autonomy §2.4).

## Verdict
ACCEPT (confirmed; the verdict does not change)

## Ranked deficiencies
(none blocking)

## Required next probe

## Adoption rule and fallback

## Rationale
**VPC/QPC.** The VPC/QPC result does not meet either of the conditions I set for reopening the 2-cmt question. cov_p50 is 0.933, well above 0.80. The largest weighted penalty is pen_interval (0.055), not pen_drift. pen_drift's weighted value is only 0.031. Its raw value of 0.314 comes from a small mid-interval drift, which I confirmed on the plot. The observed median sits slightly above the simulated median from about 4 to 12 h after dose, but inside or at the edge of its 95% CI. At the first sample (0.083 h) the observed median is slightly under the simulated median. That is the same early-sample feature I noted before. It points the opposite way to a missed fast-distribution phase, which would put early observations above the 1-cmt prediction. The 5th and 95th observed percentiles stay inside their simulated CIs across all 15 bins (cov_p05 1.00, cov_p95 0.933). The trough cluster at 24 h is well covered, so the error model holds at low concentrations and there is no case for a combined-error term. pen_sharp (0.409 raw) points to slightly wide prediction intervals, which may reflect modestly over-stated IIV. That is variance tuning on a model that is already precise, not a structural signal.

**Perturbed-start re-fit.** It reached the same optimum: -2LL 1232.3646 vs 1232.3645, with identical estimates and condition number 13.1. The accepted fit is a global optimum, not a local one.

**2-cmt probe.** I declined this probe on expected value. The fit confirms that call. Peripheral volume collapsed to 0.05 L. The objective did not move (Δ-2LL = -0.003 for 2 extra parameters, far short of 3.84 on 1 df). AIC worsened by 4.0 and BIC by 12.8. It produced no standard errors, so it fails the plausibility gate and is not adoptable under any rule. The data contain no second disposition phase that this design can resolve. CL and V are unchanged under the 2-cmt structure (2.608 L/h, 30.02 L), which confirms that the 1-cmt parameters are not distorted by a hidden peripheral compartment.

**Michaelis-Menten.** I agree it should be recorded as an untested assumption, because with a single dose level it is not identifiable by design. Two pieces of evidence are consistent with linear elimination, though neither proves it: trough accumulation matches linear superposition (observed R 1.19 vs 1.15 predicted), and the dose-free 168 h sample matches the 144 h trough. The VPC adds no drift signal that would raise this concern. All acceptance conditions remain met: converged, standard errors present, maximum RSE 20.8%, shrinkage ≤ 6.5%, condition number 13.1, no BOUNDARY flag, clean GOF/CWRES, and a passing QPC. The only alternative mechanism this design can identify has now been fitted and rejected. Submit iter1-1cmt-iv-prop.
