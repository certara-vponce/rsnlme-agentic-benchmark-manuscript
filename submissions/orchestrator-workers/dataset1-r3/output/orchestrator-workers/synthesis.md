# Coordinator synthesis — dataset1-r3 (orchestrator-workers, RsNLME)

## Dispatch record
EDA worker → structure-proposer (text-only, 4 candidates A–D) → 4 fitter workers in parallel → 4 diagnostics
workers in parallel → coordinator §5a perturbed re-fits (A–D) → extension fitters E, F (§6.2a / §2.4) →
extension fitter G (§6.2a) → 2 finalist VPC/QPC diagnostics workers (A, C; 200 replicates) → step-4a
text-only selection review → coordinator confirmation re-fits (C-pert2, G-pert) → 1000-replicate VPC on A
(coordinator) → output.

Deviation: the §5a perturbed-start re-fits, the two review-prompted confirmation re-fits and the final
1000-replicate VPC were launched by the coordinator directly rather than through a fitter/diagnostics
worker. All are confirmation/simulation steps on already-dispatched candidates, not new structural
attempts; none changed a candidate's structure.

## Selection rationale (step 6)
Step 1: no candidate failed to converge. E and F converged, but `usable: no`: in both, the additive
residual SD collapsed to its lower bound and voided the standard-error step. They are recorded as
excluded. Their −2LL values equal their proportional-only twins, so the data carry no additive error
component.

Step 2a: GOF, CWRES and ETA plots are clean for every usable candidate. CWRES beyond ±4 is 0% (0.2% for
D), and CWRES does not trend against PRED. A shared weak signal is over-prediction at the lowest
concentrations: mean CWRES −0.4 to −0.6 for DV < 0.3 mg/L, n=42. Combined error (E, F) did not remove
it.

Step 2b-cov: §6.2b does not bind, because the leader (A) adds no compartment. B (2-cmt) shows the
wrong-axis signature on limb (ii): V2 0.015 L, Q RSE 737%, condition number 7970. Limb (i) is
unevaluated because B carried no peripheral IIV. A nonlinear candidate (C) was already in the panel by
design, and the compartment-dropped model is A, so all three comparators are present.

Step 3: three pairs.
- **C vs A (nested, 2 df).** ΔOFV is 6.45 against a 5.99 threshold under an approximate null. The
  identifiability rule prefers the simpler model because all three of its conditions hold:
  - the gain per added parameter is about 3.2;
  - A is better conditioned (13.1 vs 18.3);
  - C's Vmax and Km are ill-determined (RSE 60% and 70%, correlation 0.87, Km 0.37 mg/L at the 8th
    percentile of DV).
- **G vs A.** ΔOFV is 2.95 on 1 df, below the 3.84 threshold, so the diagonal IIV is kept.
- **B vs A.** ΔOFV is 2.95 on 3 df with a degenerate peripheral compartment.
- **D vs A.** D is the same error class; after the Jacobian correction it is 32.3 points worse, so the
  natural-scale domain is kept.

Step 4: QPC from the 200-replicate VPCs is A 0.170 and C 0.152 (largest penalty pen_interval for both).
The difference of 0.018 is within the 0.02 margin, so QPC cannot separate them. Both VPCs show the same
under-prediction of the median from 4 to 12 h TAD, outside the band in the 8–12 h bin, so the MM term
does not repair the one localized misfit. BIC favors A by 6.3; AIC favors C by 2.45.

**Winner: A-1cmt-iv-prop.** It is the 1-cmt IV model with linear elimination, natural-scale
proportional error, and diagonal IIV on CL and V.
- tvCl 2.607 L/h (RSE 4.5%)
- tvV 30.07 L (RSE 5.0%)
- CEps 0.209
- CL IIV 28% CV, V IIV 30% CV
- condition number 13.1

Saturable elimination is suggested but not established.

## Step-4a selection review (text-only, one dispatch)
Assumptions the reviewer named, with what happened to each:

| # | Assumption | Axis | Action |
|---|---|---|---|
| 5 | C's restart failure means C is unidentifiable, not that the start was poor | elimination | Fit C-pert2 (restart near the optimum). It returned to 1225.913 and is usable, so C's optimum is confirmed. Ranking unchanged. |
| 11 | No genuine (non-vestigial) 2-cmt optimum exists | n_cmt | Already tested: B-pert started at V2 30 L and collapsed again to V2 0.13 L with no SEs. |
| 9 | The IIV structure decision transfers | IIV | Fit G-pert, which re-converged to 1229.419. C with a Cl+V block was not fitted. |
| 12 | The Jacobian arithmetic is right | error | Checked: 2 × 555.260 = 1110.52. |
| 6 | The trough over-prediction is not the MM mechanism | elimination / error | From existing output: C reduces trough mean CWRES only from −0.59 to −0.41. |
| 7, 8 | CL is time-invariant across the 7 days, with no inter-occasion variability | time dependence | Untested; neither can be expressed in the RsNLME spec vocabulary. |
| 2, 3, 4 | Km identifiability; the Wald-interval reading; the LRT null distribution | elimination | Untested; each needs profiling or a bootstrap (several fits). |
| 10 | The TAD-pooled VPC is sensitive enough | diagnostic | Partly addressed by a TIME-axis render of the 1000-replicate VPC (coverage 1.00 / 0.93 / 1.00). |

Degenerate rejected alternatives the review named: B (2-cmt), E and F (combined error), and C's first
perturbed restart. Rejecting them on fit statistics says little. This caps n_cmt and residual at
`medium`.

## Untested assumptions
- Time-invariant clearance, with no inter-occasion variability on CL over days 1–7. Affects n_cmt and
  elimination; recorded as a limitation.
- The exact null distribution of the linear-vs-MM likelihood-ratio test, and Km identifiability by
  likelihood profile. Affects elimination; rated `medium`.
- IIV on peripheral parameters for a 2-cmt candidate was never fitted. Affects n_cmt; rated `medium`.
