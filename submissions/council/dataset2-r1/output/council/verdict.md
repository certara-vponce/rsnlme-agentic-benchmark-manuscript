## Chairman verdict: council dataset2-r1 (engine: RsNLME, FOCE-ELS)

I viewed all eight diagnostic plots before deciding. I did not use the escape hatch, because none of its three conditions is clearly met:
- **(a) not met.** Full TMDD (B) had no stage-1 advocate. It only appeared in three advisors' "biggest risk" sections, which is not support.
- **(b) not met.** The specific data signal (late decline steeper than mid, in 33/40 subjects, strongest at low dose) is covered by the Michaelis-Menten (MM) term both finalists share. CWRES-vs-TIME is flat out to day 60 in both fits, and the linear-only reference fit with its late CWRES drift of about -1.2 is what that signal looks like when it is not handled.
- **(c) not met.** The error-domain axis was fitted (natural-scale vs log-domain proportional, on C's structure), so it is not an untested axis.

### 1. Chosen structure
**Finalist C: 1-compartment IV, linear CL plus a parallel Michaelis-Menten (Vmax, Km) elimination path.** IIV is diagonal on CL, V and Vmax; error is proportional, fitted in the log domain.
- Estimates (RSE): CL 0.211 L/d (5.9%), V 2.97 L (4.9%), Vmax 0.0362 mg/d (32.9%), Km 0.198 mg/L (34.3%).
- Fit: -2LL 330.79, condition number 37.5, QPC 0.194, all 13 VPC median bins covered.

This follows the stage-2 majority (C 3, A 2). I am not overriding anyone.

### 2. Where the council agreed and where it clashed
**Agreed:**
- All five advisors read the dose-ordered nonlinearity the same way: CL falls 0.38 to 0.18 L/d, AUC/dose has a power slope of 1.115, and late decline is steeper than mid. All chose linear plus saturable elimination over linear-only. The reference fit confirms this by a wide margin: the linear 1-cmt model scores -2LL 444 against 331 for C.
- All five ranked full TMDD (B) last. Their reasoning: it collapses to the same low-concentration limit, and its system parameters cannot be identified from free drug alone. The engine's model grammar also cannot express B.

**Clashed:** the only real dispute was whether to add a peripheral compartment, which is the only thing separating A from C.
- **Case for A:** A wins the nested test by ΔOFV -13.3 on 2 df (p about 0.001) and AIC by 9.3, and its optimum was reproduced from perturbed starts.
- **Case for C:**
  - BIC is tied (ΔBIC -0.78).
  - The gain is 6.6 per added parameter, below the more-than-10-per-parameter convention.
  - A's V2 of 0.141 L is about 5% of V1, which is not a plausible mAb peripheral volume.
  - A's Q and V2 RSEs are 45% and 41%; adding IIV on V2 blows them up to 183% and 147% with 77% shrinkage.
  - A's proposal-start fit stopped at a local optimum.

**Plot check:**
- **DV-vs-PRED:** A's population-prediction loess rises clearly above identity below PRED of about -5 to -6. C's stays on identity down to about -8.5. This favours C.
- **CWRES-vs-PRED:** C dips to about -0.3 at the very lowest PRED, while A stays within about ±0.15. This favours A slightly, and is the point the two A voters relied on.
- **CWRES-vs-TIME:** both flat with no funnel, so the residual variance structure is acceptable in both.
- **ETAs:** nearly identical, unimodal, no clustering. Vmax shrinkage is 39-40% in both, so read little into the shape of that panel.
- **VPCs:** practically indistinguishable. A's simulated median runs slightly under the observed median in the last bin.

The two low-concentration signals conflict, the predictive diagnostics marginally favour C, and A's extra compartment has no physiological reading. Together these support the majority.

### 3. Blind spots the council caught
- **A's reported fit was a local optimum.** The perturbed-restart protocol found that A's own initial values had stopped at -2LL 326.59 with V2 0.24 L and no SEs. A single-proposer run would probably have reported that fit or discarded A on the strength of it.
- **The challenger was named before any fitting.** In stage 1, reviewers of C named "2-cmt + linear + MM" as the challenger, and reviewers of A flagged its unsupported Q/V2. So the 1-cmt choice was actually tested, not assumed.
- **A's extra compartment was shown to be soaking up curvature.** In round 2, two C voters (the 2nd and 4th votes) used the IIV-on-V2 probe (77% shrinkage, RSE 183/147%) to show this rather than describing real distribution. A single modeler looking only at the LRT would probably have accepted A.
- **B was rejected on mechanism, not just parsimony.** Stage-1 reviewers dismissed full TMDD because the low-dose late steepening is not a full-TMDD-specific signature, rather than simply because it had more parameters.

### 4. One concrete next step
Check whether A's likelihood advantage survives a change of error domain. Refit A with natural-scale proportional error and redo the A-vs-C comparison on that scale.
- **Why:** on C's structure, the natural-scale fit beat the log-domain fit by 13.8 in -2LL. That is almost exactly the size of A's ΔOFV over C (13.3). A's small peripheral compartment may be absorbing error-domain misfit at the extremes of the 6.9-log concentration range.
- **If the gap shrinks below about 6 on 2 df:** C is confirmed, and the final model should probably move to natural-scale proportional error.
- **If the gap persists:** look harder at a short early distribution phase.

Either way, report the Vmax/Km correlation and their roughly 33% RSEs as the main identifiability caveat of the final model.

## Appendix: letter -> persona key
(appended by the orchestrator after the verdict was final; the Chairman never saw it)

| Letter | Source | Collapse credits |
|---|---|---|
| A | mechanistic-advocate (canonical) | naive-fitter |
| B | promoted from risk sections (minimalist, pragmatist, mechanistic-advocate) | — |
| C | diagnostics-skeptic (canonical) | minimalist, pragmatist |

Stage-2 votes: C — minimalist, diagnostics-skeptic, mechanistic-advocate; A — pragmatist, naive-fitter.

## Orchestrator addendum: result of the Chairman's next step (fit after the verdict)
A refit with natural-scale proportional error (two starts): -2LL -37.244 / -37.244 (Q 0.042 L/d RSE ~22%, V2 0.162 L RSE ~22%, cond 43.9).
C with natural-scale proportional error (two starts): -2LL -22.336 / -22.336 (cond 37.8-38.2).
A vs C on the natural scale: ΔOFV -14.91 on 2 df — the gap PERSISTED (and A's peripheral parameters became better determined).
Per the verdict's own branch, this points toward "a short early distribution phase" rather than error-domain misfit. The verdict is binding under the
workflow (no re-entry path), so C is submitted as chosen; the contrary probe result is carried into structure.yaml (n_cmt confidence low; notes) and run-findings.
