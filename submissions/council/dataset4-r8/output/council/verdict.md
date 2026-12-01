## Chairman verdict: dataset4-r8 (council, RsNLME)

I viewed all eight diagnostic plots, B and C, before deciding. I am not invoking the escape hatch:
- **(a) does not apply.** A's single advocate was eliminated for pure proportional error. C's own lineage covers A's structure with combined error, so A is not left untested.
- **(b) does not apply.** Every signal named in stage 1 was fitted:
  - absorption delay: lag, lag with IIV, and transit chains with n of 1, 3, 6 and 10;
  - a hidden distribution phase: 2-cmt on both bases;
  - saturable clearance: parallel Michaelis–Menten, which went to the zero boundary.
- **(c) does not apply.** The patterns both finalists share do not point to an axis nobody fitted:
  - the CWRES-vs-PRED downturn above about 0.65 ng/mL;
  - the p95 under-coverage around 4 h.

  Both are better explained by peak variability and by VPC binning (see part 3) than by a residual-error class or absorption form that was never tried. A transit-plus-KA hybrid would only refine the absorption axis the council already varied, so it is a next step, not a contested elimination.

### 1. Chosen structure
**Finalist B, the representative variant: 2-cmt, Savic transit absorption with n = 10, linear elimination, CL–V OMEGA block plus IIV on MTT, combined error.**
- −2LL −645.41, reproduced across 2/2 starts (−645.23, −645.41); condition number 437; AIC −623.41, BIC −577.59.
- CL 25.5 L/h (4.3%), V 98.3 L, V2 19.1 L, Q 9.45 L/h (RSE 31.5%, flagged), MTT 0.52 h.
- ETA shrinkage is 22% or less on every ETA.

**The vote and the objective function point different ways.** The stage-2 tally was 3–2 for B, a narrow majority. The objective function clearly favours C: ΔOFV −66.7, ΔAIC −62.7, ΔBIC −54.4, and even C's worst start beats B by about 52. I choose B anyway because the ranking rule puts diagnostics and minimization quality ahead of OFV, and on both B is better or equal:
- **CWRES vs TIME.** I read B's plot as flatter than C's. B's loess sits at about −0.15 for 0–1.5 h and is flat after that (max |loess| 0.13). C has a clearer negative band, about −0.25 over 0–2 h (max 0.25). So C's individual fits are still biased in the absorption phase despite its two extra absorption ETAs.
- **CWRES vs PRED and GOF.** These look almost identical for the two. Both show the same downturn of about −0.5 at the highest PRED, and the same bow in DV vs PRED above 0.6 ng/mL. They do not separate the finalists.
- **ETAs.** No ETA panel in either model is bimodal. B's MTT ETA has a sharp mode just below 0 with a right shoulder near +0.5, a mild skew worth watching. C's KA and lag ETAs are broad (ω² 0.98 and 0.71).
- **Minimization.** B's optimum reproduced and its condition number is 437. C's three starts disagree by up to about 15 points, the split between proportional and additive error moves between them, and its condition number is 877.
- **VPC.** B's QPC is 0.164 against C's 0.291, a gap well beyond the 0.02 tie margin. I confirmed the difference on the plots. C's simulated p05 falls to about 0.02 at 1.3 h against roughly 0.2 observed. Its simulated median at 0.5 h (about 0.28) lies below the observed 0.58, outside C's own confidence interval. B's intervals cover both.

C's likelihood gain is real. But it comes from large lognormal IIV on an abrupt lag and on KA. When that IIV is simulated at population level it produces too many late-absorbing subjects, so the gain does not carry into a usable population model. On this rule, a better OFV with worse diagnostics and worse simulation does not win.

### 2. Where the council agreed and where it clashed
**Agreed:**
- Disposition is linear: a single dose level makes Michaelis–Menten untestable, and when tried, Vmax went to the boundary.
- Combined error is needed, because of the record at the dose time and the low early concentrations. Every reviewer marked down A's proportional-only error.
- Both finalists recover nearly the same CL, about 25–26 L/h, which is the robust parameter.
- Every stage-1 risk section named an absorption delay as the main risk.

**Clashed:**
1. **Type of delay.** One side favoured a smooth transit chain (B). The other favoured "plain first-order, then a lag before any transit" (the four advisors behind C).
2. **What stage 2 should count most.** Reviewers 4 and 5 put likelihood first, and the ranking held whichever of C's starts was trusted. Reviewers 1–3 put population simulation and reproducibility first.
3. **Reading B's transit ladder.** Reviewer 5 read −2LL improving as n rose 1 → 6 → 10 as the data wanting an abrupt delay followed by first-order uptake, which is C's mechanism. Reviewers 1–3 read B's better VPC as the stronger evidence. Both readings are partly right; see part 4.
4. **Central volume.** V differs between the finalists (98 vs 80 L). This is the KA/V trade-off C's own proposal warned about, and it means V is less certain than CL.

### 3. Blind spots the council caught
- **Stage-1 reviewers on A** saw that pure proportional error breaks on the record at the dose time. A single-proposer run starting from A would have hit this at the first fit.
- **Several stage-1 reviewers** argued that the fair comparator for B is C plus a lag with IIV, not plain C. C's lineage followed that advice, and it produced the strongest-likelihood fit of the run. Without it, B would have won against a weak comparator (−489.59).
- **One stage-1 reviewer** warned that fixing n = 3 forces the same diffuse sigmoid on every subject. B's ladder confirmed it: n = 3 gave −617.40 and n = 10 gave −645.41.
- **All five risk sections** named a hidden 2-cmt phase. Both lineages then found it: ΔOFV −25.9 for 2 df on B's base and −60.5 for 2 df on C's. A 1-cmt-only workflow, as every base proposal was, would have stopped there.
- **Stage-2 reviewers 1–3** found that C's OFV advantage hides a breakdown in population-level simulation (p05 collapsing, early median outside its confidence interval). That pattern is easy to miss when ranking on AIC alone.
- **A caveat neither side raised:** both VPCs show observed p95 above the simulated interval near 4 h. The plot shows this is mostly binning. The 2.1–4.3 h bin mixes high values sampled at 2.2–3.1 h (about 1.1 ng/mL) with 4 h points, so it says little about structure.

### 4. One concrete next step
**Fit one hybrid model on B's final base: a transit chain feeding a first-order KA, with n estimated or a lag-plus-transit option.** This is the single most useful check, and the remaining budget of up to 3 runs covers it. It tests directly whether the 57-point gain along B's n ladder, and C's further 67-point advantage, come from a sharper delay followed by first-order uptake that B lacks:
- If the hybrid takes most of C's OFV gain while keeping B's VPC (QPC near 0.16), adopt it.
- If not, B stands.

When reporting B, flag two uncertainties:
- **The peripheral compartment is weakly identified.** Q has an RSE of 31.5% and V2 is small.
- **V depends on the absorption model.** It is 98 L in B against 80 L in C.

Re-run the VPC with time bins aligned to the nominal sampling times, to settle the 4 h p95 question.

---

## Appendix: letter -> persona key (appended by the orchestrator; not seen by the Chairman)
| Letter | Persona(s) |
|---|---|
| A | naive-fitter |
| B | (none — promoted from risk sections, 5/5) |
| C | minimalist (canonical text), diagnostics-skeptic, mechanistic-advocate, pragmatist |

Stage-2 voters: B — minimalist, mechanistic-advocate, diagnostics-skeptic; C — pragmatist, naive-fitter.
Orchestrator note on next step: the transit + KA hybrid was not fitted. §2.4's fit-anyway trigger requires ≥ 25% of the budget remaining (3/30 = 10% remained), and the RsNLME transit spec deliberately carries no Ka, so the hybrid is not expressible on this engine without new tooling. Recorded as an open question.
