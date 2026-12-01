## Chairman verdict — dataset3-r1 council (RsNLME, FOCE-ELS)

I viewed all eight diagnostic plots before deciding. I am **not** using the escape hatch. The three conditions are not met:
- **(a)** C was the only multi-advisor candidate the narrowing removed, and the orchestrator's extension probe fit it on the same data and error rules. The fit was unusable (no SEs, Tlag pinned at the data edge) and its -2LL was 5588.30, which is 357 worse than A's with the same parameter count. Its evidence gap is closed. Mixed linear+MM appeared only in two advisors' risk sections, never as a proposal. The condition for trying it (Km collapsing or running away) did not happen: Km is 7.62 mg/L, RSE 13%, inside the observed range.
- **(b) and (c)** The one signal neither finalist settles is time-dependent clearance (autoinduction). It shows as negative CWRES bands at TIME ≈ 170 h and ≈ 500 h in both models. Every advisor named it, and the record states the engine's spec grammar cannot express it as a structural form. It is not an unfitted alternative the council overlooked; it is a known axis that the panel's model types cannot represent. I list it as the next step instead.

### 1. Chosen structure
**Finalist A**:
- one compartment
- transit absorption: n_transit fixed at 5, MTT estimated (1.00 h)
- pure Michaelis–Menten elimination: Vmax 180 mg/h, Km 7.62 mg/L, V 73.2 L
- IIV diagonal on Vmax and MTT (IIV on V removed at the boundary)
- proportional error in the log domain

It converged and is usable: -2LL 5231.28, AIC 5245.28, BIC 5285.32, condition number 208, all RSEs below 14% except ω² MTT (25%). A perturbed-start re-fit reached the same minimum. The vote was 5–0 for A and the plots agree with it.

### 2. Where the council agreed and where it clashed
**Agreed in stage 1 (all five advisors):**
- one compartment: the washout tail shows no slower phase
- saturable elimination as the leading hypothesis: SAD AUC/dose power exponent 1.28, CI excludes 1
- autoinduction is the largest feature, and no candidate can represent it

**Clashed on two axes:**
- **Absorption: transit chain (A) vs first-order plus lag (C, the 3-advisor majority).** The majority argued that a median of only 2 pre-Cmax samples per rich subject cannot separate the two. The fits settled it the other way: lag to transit is Δ-2LL −357 for no extra parameters, and Tlag sat at 0.4522–0.4525 h in both lag fits, immediately below the earliest sample (0.4542 h). So the lag is set by where sampling starts, not located by the data.
- **Elimination: linear (B, promoted from the risk sections as a mechanism control) vs MM.** The sharpest argument for B was that steady-state 600 vs 1200 mg dose-normalised concentrations are nearly proportional, so MM fitted to pooled data might be absorbing induction rather than true saturation. That argument was never refuted. It was outweighed by fit evidence: Δ-2LL −153 for linear to MM with lag absorption, and ΔAIC = ΔBIC = −510 for B vs A.
- **Stage-1 tie.** A and C tied at mean Borda 2.00. A advanced on first-place count, which brings back the popularity penalty that mean Borda is meant to remove. The extension probe on C makes that procedural caveat moot.
- **Stage 2.** No clash: 5–0 for A. Every reviewer flagged the same caveats: MTT shrinkage 57% and the occasion-structured CWRES.

**What the plots show:**
- **A's VPC:** the simulated median and 95th percentile follow the observed curves out to about 12 h after dose, including the high upper tail of about 10–15 mg/L at 8–12 h.
- **B's VPC:** the simulated 95th percentile stays flat at about 4–5 mg/L while the observed rises to about 10 mg/L. The simulated median falls to about 0.2 mg/L at 12 h against about 0.6 observed. This is the pattern expected when a linear model is fitted to saturating elimination.
- **CWRES vs TIME:** both models have the same occasion offsets (negative at TIME ≈ 170 h and ≈ 500 h, centred at ≈ 340 h and ≈ 1340 h). This is a structural pattern, not a funnel. A residual-error change will not remove it.
- **B's CWRES:** has an extra cluster of −4.5 to −6 at TIME ≈ 0, PRED ≈ −1 to +0.5 (an early-absorption misfit from the lag). A does not have it.
- **A's CWRES:** has a handful of values near +5 at TIME ≈ 0.
- **ETA panels:** η-Vmax in A and η-CL in B are unimodal and roughly symmetric, so there is no clustering that would suggest a missing categorical covariate. The MTT and Ka panels are past the 30% shrinkage flag (57% and 52%). Their shapes are mostly prior, so I read nothing into them beyond B's long left tail on η-Ka (a few slow absorbers down to −3).

### 3. Blind spots the council caught
- **The lag time sitting at the sampling edge.** Stage-2 reviewers R1–R5, with R3 most directly, showed that B's apparent precision (Tlag RSE 0.1%, condition number 10626) is set by where sampling starts, not identified by the data. The same failure recurred in C's extension fit. A single proposer following the 3-advisor lag preference would probably have taken that low RSE at face value.
- **Linear as a mechanism control.** Promoting B from the risk sections forced an explicit test of whether MM is real. A proposer who wrote MM first, as three advisors did, would not have quantified the elimination axis at all. Separately, the orchestrator's deconfounding probe (fitting C) separated the absorption gain (−357) from the elimination gain (−153).
- **The natural-scale error failure.** The additive SD was pinned at the engine's 0.001 lower bound, triggered by the 1e-4 floor and the pre-dose records. It was caught on the first fit, and a single rule was applied to every candidate: exclude 101 pre-dose records and use log-domain error.
- **The occasion-structured CWRES bands** (R1, R2, R4, R5). They mean Vmax and Km may partly encode induction. Km 7.6 mg/L should not be read as true capacity until that is checked.
- **One thing I see in the plots that nobody mentioned.** In both GOF plots the observations at the 1e-4 floor (log DV ≈ −9.2) form a horizontal line, and their CWRES are pinned at about +2.5 (A) and +2.2 (B), at PRED −10 and at TIME ≈ 520 h. These records behave like a censoring floor fitted as if they were real values. Under the BLQ-gating rule this is only a signal if the data carry an LOQ or censoring indicator, so I flag it rather than act on it.

### 4. One concrete next step
**Test whether A's Michaelis–Menten parameters are absorbing autoinduction.** Two ways:
- Add time-varying clearance to A: either inter-occasion variability on Vmax, or an enzyme-turnover / time-on-treatment term on Vmax (custom PML with textualmodel(), if a modeler takes it beyond the panel grammar).
- Or, at minimum, refit A on the uninduced SAD/day-1 data only.

Then check two things:
1. Do the TIME ≈ 170 h and ≈ 500 h CWRES bands disappear?
2. Does Km stay near 7.6 mg/L with an acceptable RSE?

If Km drifts upward or becomes unidentifiable once induction is modelled, the saturation in A is induction misattributed to capacity limitation, and the Vmax and Km reported here should not be interpreted mechanistically.

## Appendix: letter -> persona key
- A = mechanistic-advocate (canonical text, n_transit 5); collapse credit: naive-fitter (n_transit 4).
- B = promoted from risk sections (all 5 personas named linear elimination as the fallback); no proposer.
- C = diagnostics-skeptic (canonical text); collapse credit: minimalist, pragmatist. Not a finalist; fit-tested as an extension probe (fit #6, unusable).
