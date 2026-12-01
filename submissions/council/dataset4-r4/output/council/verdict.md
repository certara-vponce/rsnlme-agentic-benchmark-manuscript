## Chairman's Final Verdict (round 2, binding)

I viewed all 12 plots (gof, cwres, eta and vpc for A, B and C) before writing this.

### 1. Chosen structure
**Finalist B: 2-compartment disposition, linear elimination, proportional residual error. Absorption is a Savic transit chain with n = 15 (Ktr = (n+1)/MTT, no Ka). IIV is diagonal on CL, V and MTT.** Estimates: CL/F 24.6 L/h, V/F 100.8 L, Q/F 7.7 L/h, V2/F 21.1 L, MTT 0.48 h, proportional SD 0.177.

**The contested candidate won.** Adding it changed the decision because it is the only finalist that removes the structural signal both original finalists share:
- **CWRES vs TIME is flat.** I checked this on the plot: the loess stays within ±0.2 and ends at about −0.1 at 9 h. A rises to +0.45 and C to +0.4 at 8–9 h.
- **The low-PRED CWRES rise is gone.** A and C sit at about +0.4 at PRED < 0.2. B is at about +0.05.
- **The model is better by a large margin and not over-parameterised.** −2LL is −111.7 vs A for +1 parameter, and BIC improves by 105. The condition number is 187, against 558 for A.
- **A's ETA(Ka) right tail is gone.** A has a cluster at +2 to +3 with ω² 2.21. B's ETA(MTT) runs about −1.1 to +1.3 with moderate right skew and 23% shrinkage.
- **The VPC is better early on.** The simulated 5th percentile at 0.5 h now reaches about 0 and covers the near-zero early observations that C misses.
- **The remaining misfit comes from the 2-compartment term, not the absorption delay.** The 1-compartment transit controls (n=3 at −558.7, n=10 at −587.5) keep the terminal trend; going to 2 compartments removes it.

In the original two-finalist field, A beat C on absorption only (lag vs none). That ranking still stands, but B makes it irrelevant.

**Stage count:** I endorse **n = 15**, the dossier fit. It has the best −2LL in the table (−632.3), an acceptable condition number (187), and Q/V2 RSEs (36% and 40%) no worse than the alternatives in a practical sense. My confidence is in the class, not the exact count:
- The −2LL surface over n is rugged: n=10 gives −620.5, n=20 gives −618.1, and n=15 gives −576/−577 from two of its three starts.
- So n is not sharply identified anywhere between about 10 and 20. MTT ≈ 0.5 h is the quantity that holds up.
- I chose n=15 over n=20 because n=20 was fit from only one start. n=20's tighter Q RSE (15%) is noted.

**Vote tally caveat:** B had no stage-2 vote; the vote was A 5/5. The tally does not formally favour B. What tips the decision:
- All five stage-2 voters wrote that the panel-extension 2-compartment + transit evidence beats both finalists, and called A "the better of two misspecified models".
- All five stage-1 risk sections named exactly B's two features.
- B's diagnostics fix the signal the vote itself flagged.

### 2. Where the council agreed and where it clashed
**Agreed:**
- Linear elimination, as one mechanism class. The parallel Michaelis–Menten test (Vmax → 7e-5) confirmed this.
- Proportional error. A's combined-error additive SD collapsed to 0.0011.
- Some absorption delay was needed.
- 5/5 stage-1 risk sections flagged a hidden distribution phase and transit/smooth absorption.
- Stage 2: A over C, 5/5, on ΔOFV −27.4 and C's early-VPC miss.

**Clashed:**
- Stage 1 split 3–2 between C (no lag) and A (Tlag).
- B was ranked last by 4 of 5 reviewers as specified (2-cmt, first-order), even though every reviewer named its risk. 4/5 would fit it only with an absorption-delay treatment.
- 3 reviewers argued a fixed Tlag cannot carry between-subject onset variation. A's inflated ω²(Ka) of 2.21 and its ETA tail bore this out.
- 2 reviewers treated the 49/69 concave-up sign skew (p ≈ 0.001) as real; the others discounted it. B's fit vindicates the two.

### 3. Blind spots the council caught
- **The shared terminal misfit.** A single proposer following the stage-1 majority would have shipped C, or at best A after one lag test. Both carry the same terminal misfit, which only the cross-proposal risk sections (5/5) and the round-1 contested elimination brought forward.
- **Tlag cannot carry onset variability.** The stage-1 reviewer critique (3 reviewers) predicted A's ω²(Ka) inflation and Ka-ETA tail before any fit.
- **Absorption and distribution are coupled.** Stage-1 reviewers (4/5) said B should be fit only with an absorption-delay treatment. The panel extension confirmed that 2-cmt + Tlag stays ill-conditioned (cond 1588, Q RSE 62%), while 2-cmt + transit is well conditioned. Fitting the plain 2-cmt structure alone would have rejected the distribution phase wrongly.
- **Start sensitivity.** The round-1 caveat on multiple starts showed that the n=15 optimum is reached from only 1 of 3 starts. A single-run workflow would have reported either −576 or −632 without knowing about the other.

### 4. One concrete next step
**Confirm the B optimum is global before anyone relies on the Q/V2 estimates:**
- Re-estimate n=15 from at least 5 more dispersed starts.
- Fit an estimated-n (continuous NTR) Savic variant from the same starts.
- Check that THETAs and −2LL settle at about −632 or better, and that the subjects whose ETAs move between the −576 and −632 optima are not a distinct subgroup.

Watch two residual issues from the plots alongside this:
- **Overprediction near the peak.** B's CWRES-vs-PRED falls to about −0.6 at PRED > 0.75 ng/mL.
- **High-percentile under-coverage at 2–4 h.** The observed 95th percentile sits above the simulated CI in all three VPCs, B included.

Together these point to IIV structure, such as a CL–V correlation or IIV on Q/V2, rather than to structure.

## Appendix: letter -> persona key
| Letter | Structure (as finally fitted) | Personas |
|---|---|---|
| A | 1-cmt, first-order + Tlag, linear; proposed combined error, fitted proportional (additive SD collapsed) | diagnostics-skeptic (canonical text); mechanistic-advocate (independent duplicate) |
| B | 2-cmt linear, proportional — promoted from risk sections (5/5); re-specified with Savic transit n=15 absorption via the Chairman's contested elimination | none (risk-section promotion) |
| C | 1-cmt, first-order, linear, proportional | minimalist (canonical text); pragmatist, naive-fitter (independent duplicates) |
