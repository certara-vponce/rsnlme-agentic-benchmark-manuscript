# Evaluator critiques — dataset3 (evaluator-optimizer, RsNLME v7r)

# Iteration 1 — Evaluator critique (verbatim; persistent Evaluator, spawned at iteration 1)

## Verdict
REVISE

## Ranked deficiencies
1. **Fit is unusable — no standard errors.** Covariance step failed (Stderr empty for every parameter, condition number NA). Proximate cause is almost certainly the IIV on V: ω² collapsed to 9.0e-07 with 99.7% shrinkage (ETA2 panel spans only ±1e-5) — a pure-prior, unestimable term. As fitted, this candidate cannot be submitted regardless of OFV.
2. **Named CWRES-vs-PRED structural trend: low concentrations / troughs systematically over-predicted** (verified on PNG): loess ≈ −0.5 across log PRED −10 to −3, returning to ≈0 only above log PRED 0; the Ph3 typical-trough stacks at log PRED ≈ −4.2 and −2.6 carry CWRES down to −4. Pure MM forces low-concentration clearance to equal Vmax/Km = 23.1 L/h, which is too low for the multiple-dose troughs. This is a named, concentration-range-specific trend — sufficient on its own to justify REVISE. (It is a negative bias, not a positive terminal trend, so the combined-error requirement is not triggered.)
3. **CWRES-vs-TIME bias = unexpressed time-dependent clearance** (verified): loess ≈ +0.2 at Day 1/SAD, ≈ −0.4 over 170–500 h (Day 7/8, week 2, Day-22 washout; Day-8 band at −2 to −3.5), ≈ −0.2 at week 8. EDA trigger T1 fired. Autoinduction is not expressible in this engine, so this cannot be fully fixed — only partially absorbed.
4. **Absorption IIV is mostly prior:** nMeanDelayTime shrinkage 50.6%; the ETA3 panel is a sharp spike at 0 with a right-skewed tail to ~+1.0 (skewed/subset-driven, but the shrinkage caveat means the shape is not a firm finding). n_transit = 5 remains an untested assumption — secondary to 1–3.
5. **Residual SD large** (log SD 0.559), consistent with time-invariant clearance absorbing induction; the 1e-4 floor obs form a flat row at log DV −9.2 in both GOF panels (censoring-like placeholder values fitted as real data) — noted only, since data handling is fixed.

Panels with nothing to flag: CWRES exceedance 0.2% beyond ±4 (far below 15%); DV vs IPRED tight; ETA1 (Vmax) roughly symmetric with 3.1% shrinkage; EPS shrinkage 11.6%; Km = 8.3 mg/L lies inside the observed concentration range (saturation identifiable in principle; T3 not fired).

## Required next probe
Fit **1-cmt, transit absorption (n_transit 5, unchanged), parallel linear-plus-Michaelis–Menten elimination (CL + Vmax, Km)**, same log-additive residual, with diagonal IIV on **CL, Vmax, and MTT — drop the IIV on V** (it collapsed and is the most likely cause of the covariance failure). Initial values: CL ≈ 10 L/h, Vmax ≈ 120 mg/h, Km ≈ 8 mg/L, V ≈ 70 L, MTT ≈ 1.1 h, ω² ≈ 0.1 each. Motivation: the data show both saturable elimination at high concentrations (SAD AUC/dose 1.66×, slower 3–8 h decline) and higher-than-pure-MM clearance at trough concentrations (CWRES-vs-PRED ≈ −0.5 below log PRED −3); pure MM cannot express both, linear+MM can, and it is the best expressible stand-in for the unexpressible autoinduction (expect it to absorb part of the induced-trough bias without removing the CWRES-vs-TIME trend). If budget allows one technical retry, spend it on pure MM with the IIV on V removed (iteration 1's structure minus nV), so a usable, SE-bearing baseline exists for comparison and as fallback.

## Adoption rule and fallback
Adopt linear+MM only if ALL of:
(a) `usable: yes` with standard errors reported for every THETA and OMEGA (no-SE or rounding-error terminations are not adoptable regardless of OFV gain);
(b) ΔOFV ≤ −6.0 vs iteration 1's −2LL 5345.195 (≈2 df: CL θ + ω_CL; removal of the ω² = 9e-07 nV term costs essentially nothing in likelihood);
(c) |CWRES-vs-PRED loess| for log PRED < −3 drops from ≈0.5 to ≤ 0.30;
(d) identifiability: CL not at a boundary (RSE ≤ 50%, estimate not ≈0), Vmax not at boundary/collapsing toward 0, Km within the observed range (< ~45 mg/L, T3 not firing), no THETA RSE > 50% or OMEGA RSE > 70%, condition number < 1000.
Guard: if CL → 0 the model has reduced to pure MM; if Vmax → 0 or Km → very large it has reduced to linear — report as that reduced model, not as support for linear+MM.
Fallback: if (a) fails or (b)–(d) fail, keep pure MM without nV (the technical retry), adopted only if `usable: yes`. If both are unusable, iteration 3 must target estimability rather than a new mechanism (simplify IIV to Vmax and MTT only, and consider a smaller fixed n_transit to address the 50.6% MTT shrinkage). In all cases the final write-up must state that autoinduction is not expressible and that a residual CWRES-vs-TIME bias of ≈ +0.2/−0.4 is expected.

## Rationale
The diagnostic panels largely confirm the orchestrator's read. Calibration is reasonable in aggregate (0.2% CWRES beyond ±4, tight DV–IPRED, a well-behaved Vmax ETA), but two things decide this iteration. First, the fit is not submittable: no SEs on any parameter and a collapsed IIV on V (99.7% shrinkage) — the classic cause of a covariance-step failure, and fixed by removing that term. Second, the CWRES-vs-PRED panel shows a named, systematic over-prediction of low concentrations/troughs (loess ≈ −0.5 below log PRED −3), on top of the expected induction signature in CWRES vs TIME. The model's −2LL of 5345.2 carries no weight while it has no SEs and a named structural trend.

The Generator's mechanism choice was sound — saturable elimination is well supported by the SAD data, and pure MM produced an in-range Km (8.3 mg/L). But the pure-MM limit fixes low-concentration clearance at Vmax/Km, and the trough residuals say that is too low. Parallel linear+MM is the natural, nested, expressible next step: it adds exactly one clearance term that acts where the bias is, and the Generator itself named it as the next probe. I am not demanding 2-cmt: EDA shows a single disposition phase down to ~1e-3 mg/L, and the concave SAD decline (slower at 3–8 h than at 8–24 h) points to saturation, not an extra compartment. The CWRES trend is negative, not a positive terminal-phase trend, so a combined-error probe is not mandated.

Autoinduction is the true unresolved mechanism behind the time bias and cannot be expressed here; neither iteration will be judged on removing the CWRES-vs-TIME trend — only on usability, the low-concentration bias, and identifiability under the pre-committed rule above. With 2 iterations left and ~24-min ODE fits, this probe also keeps a usable fallback (pure MM without nV) one technical retry away. No previous demands to check — this is iteration 1.

---

# Iteration 2 — Evaluator critique (verbatim; persistent Evaluator re-addressed via SendMessage — primary path)

## Verdict
REVISE

## Ranked deficiencies
1. **Induction-driven trough bias unchanged; my criterion (c) failed.** CWRES-vs-PRED (verified on PNG) still sits at ≈ −0.35 to −0.40 across the dense trough band (log PRED −6 to −3) vs the pre-committed ≤ 0.30. By-occasion means show the induction signature untouched: Day-1 24-h troughs +1.23 (iter1 +1.27, n=76), Day 7–8 pre-dose troughs −1.74 (iter1 −1.74, n=103); CWRES vs TIME still ≈ +0.25 at 0–24 h and ≈ −0.25 from 300–1340 h. This is the unexpressible time-varying clearance; linear+MM halved the Day-22 washout bias (−0.57 → −0.30) but did nothing to the Day-1-vs-Day-7 trough split.
2. **New positive terminal/low-concentration upturn.** The CWRES-vs-PRED loess crosses 0 near log PRED −7 and rises to ≈ +0.9 at log PRED −10; the sparse tail is dominated by the 1e-4 floor observations sitting at CWRES ≈ +2.5 (visible as the flat row at log DV −9.2 in DV-vs-PRED, DV-vs-IPRED and the VPC). Under my own rule, a positive trend confined to the terminal phase calls for a combined-error candidate, and none has been fit.
3. **Km relocation is a structural claim that may be floor-driven.** Km dropped from 8.3 to 1.14 mg/L (CI 0.87–1.41) and Vmax from 191 to 15 mg/h — the model now reads the nonlinearity as a low-capacity, high-affinity path saturated above ~7 mg/L. Km is identified by low-concentration behaviour, exactly where the 80 placeholder floor values sit with full log-scale weight. Whether Km = 1.1 reflects the drug or that artifact is untested.
4. **QPC median coverage below threshold, partly binning.** qpc_score 0.484, cov_p50 0.667 < 0.80; largest penalties pen_cov_med (0.117) ≈ pen_cov_tail (0.117). The default eqcut render has one [23.8, 24) h bin holding 31% of obs (spans a phase); on nominal bins p50 coverage is 0.9. In the overall VPC the pooled 24-h trough bin shows the observed median (≈ −1.3) and observed 5th percentile (≈ −6.3) above the simulated (≈ −1.8 and −7.2) — consistent with #1 (induced and non-induced troughs pooled) plus the floor tail.
5. **Two random-effect terms poorly informed.** nVmax shrinkage 53.3%, nMTT 51.5% (nMTT ETA still a spike at 0 with a right tail to ~+1.0) — mostly prior, shapes not readable as findings; nCl (13.5%) is well informed and symmetric. Noted, not decisive.

What is not a problem: usable: yes; all SEs present (largest THETA RSE 15.5% for Vmax; OMEGA variance RSEs 7–14%); condition number 71.9; EPS shrinkage 11.8%; CWRES exceedance 0.3% beyond ±4; DV vs IPRED tight.

## Required next probe
Keep everything else from iteration 2 (1-cmt, transit n=5, parallel linear+MM, diagonal IIV on CL, Vmax, MTT, no IIV on V) and change **only the residual error: from log-additive to combined additive + proportional** — log-domain form if the spec supports a combined class there, otherwise the linear-domain combined form — with all structural/IIV starts from iteration 2's estimates, proportional SD ≈ 0.5 and additive SD ≈ 0.002 mg/L. Data feature: the positive CWRES upturn at log PRED < −7 carried by the 1e-4 floor values; an additive floor lets those values count as "near zero, uninformative" rather than exact log-scale data that drag Km and the trough fit. This directly tests whether the 1e-4 floor values are what put Km at 1.1 mg/L. Do not add a compartment (EDA shows one disposition phase; the remaining trough bias is induction, which nothing expressible fixes). Run the iteration-3 VPC/QPC under identical fixed rules (write_qpc.R, 200 replicates, seed 1234, same bins).

## Adoption rule and fallback
Adopt the combined-error model only if ALL of:
(a) usable: yes with sandwich (or Hessian) SEs for every parameter (no-SE / rounding-error terminations not adoptable);
(b) the additive SD is estimable (RSE ≤ 70%, not collapsing to a boundary ≈ 0 — if it collapses the model has reduced to iteration 2; keep iteration 2);
(c) likelihood: if the domain is unchanged (log), ΔOFV ≤ −3.84 for the 1 added parameter; if the domain changes to linear, the likelihoods are not nested/directly comparable — compare −2LL_linear against −2LL_log + 2·Σlog(DV) over the 2274 fitted observations (orchestrator computes the Jacobian correction) and require ΔAIC ≤ −10;
(d) diagnostics: CWRES-vs-PRED loess for log PRED < −7 falls from ≈ +0.9 to within ±0.5, AND the dense trough band (log PRED −6 to −3) is no worse than −0.40, AND max |loess| vs TIME no worse than 0.41;
(e) QPC: qpc_score ≤ 0.484 under identical rules and cov_p50 ≥ 0.667;
(f) no THETA RSE > 50%, condition number < 1000, Km still finite and in range.
Report regardless: whether Km moved outside iteration 2's 95% CI (0.87–1.41 mg/L) — if it did, the Km = 1.1 reading is floor-sensitive and must be stated as a caveat in the submission.
Fallback: if any of (a)–(f) fails, submit **iteration 2** (iter2-1cmt-transit5-lmm-ltbs) as the final model, with a write-up that states: autoinduction is not expressible in this engine; the remaining Day-1 (+1.23) vs Day-7/8 (−1.74) trough CWRES split and the ≈ ±0.25 CWRES-vs-TIME bias are its expected consequence; and criterion (c) of my iteration-1 rule was not met.

## Rationale
Were my iteration-1 demands met? The Generator implemented the required probe exactly, and the pre-committed rule was **partly met**: (a) usable with SEs — met; (b) ΔOFV ≤ −6 — met (−28.15; ΔAIC −26.1, ΔBIC −20.4; −33.4 vs the pure-MM retry); (d) identifiability guards — met (CL, Vmax, Km all finite with RSE ≤ 15.5%, Km in range, condition number 71.9); (c) low-concentration CWRES bias ≤ 0.30 — **not met** (dense band only improved from ≈ −0.5 to ≈ −0.35/−0.40, and the sparse tail flipped to ≈ +0.9). So by the strict letter of my rule iteration 2 is not "adopted" — but the named fallback (pure MM without nV) also failed (still unusable), which shows my iteration-1 diagnosis was wrong: the collapsed nV was not the cause of the covariance failure; the pure-MM optimum is Hessian-indefinite in the Km direction, itself evidence against pure MM. Iteration 2 is therefore the only usable candidate and is the default submission; I count it that way, not as having passed my rule.

Why REVISE rather than ACCEPT: one iteration remains, and there is one untested, data-motivated change — the floor-driven positive terminal tail is precisely the signature that mandates a combined-error candidate, and it bears directly on the model's headline structural claim (Km location), which moved sevenfold between iterations and is identified at the bottom of the concentration range where the placeholder values live. That costs ~1–2 h and 1 of 27 remaining runs. I am not asking for a compartment (no data support) or another attempt at the trough split (induction, not expressible). The pre-committed rule ensures the probe can only win by being usable and better on both likelihood and the named diagnostics; otherwise iteration 2 is submitted with honest caveats.

---

# Iteration 3 — Evaluator critique (verbatim; persistent Evaluator re-addressed via SendMessage — primary path)

## Verdict
REVISE — budget exit: iteration 3 is rejected under the pre-committed rule; submit the iteration-2 structure, specifically the perturbed-start refit `iter2p-1cmt-transit5-lmm-ltbs-perturbed`.

## Ranked deficiencies
1. **Iteration 3 is unusable and structurally degraded, not merely technically failed.** The additive SD (CEps) finished at 0.00100, on its 0.001 lower bound; SE step aborted, condition number NA. On the natural-DV scale the saturable path effectively vanished (Vmax 2.93 mg/h, Km 0.082 mg/L, nVmax shrinkage 81.7% — ETA2 is a spike within ±0.03), and the fit is now visibly misspecified at high concentration (verified on PNGs): CWRES vs PRED rises monotonically from ≈ −0.35 at troughs to ≈ +1.0 at PRED 30 mg/L, DV vs IPRED bows clearly above identity beyond ~10 mg/L, and DV vs PRED shows the SAD high-dose peaks (30–46 mg/L observed) against predictions of 15–29 mg/L. This is the "lower bias in one range, new named trend in another" case: the model lost the dose-dependent saturation the SAD data demand. It is also far worse on the Jacobian-corrected common scale: Δ(−2LL) +312.2, ΔAIC +314.2 vs iteration 2.
2. **Unexpressible time-dependent clearance persists in every candidate.** Day-1 24-h trough mean CWRES ≈ +1.2 and Day 7–8 pre-dose troughs ≈ −1.7 in iterations 1, 2, 2p and 3 alike; CWRES vs TIME ≈ +0.25 at 0–24 h, ≈ −0.2 from 300 h onward. This is autoinduction, which the engine cannot express. It must be disclosed as a known misspecification of the submission.
3. **Km location is weakly identified; its sandwich CI understates the uncertainty.** The two iteration-2 fits differ by 0.94 in −2LL yet give Km 1.139 (RSE 12.2%) vs 0.815 (RSE 4.2%) — the latter outside the former's own 95% CI (0.87–1.41) — and changing the residual weighting moved Km by another order of magnitude (0.082 in iter3). What is robust is the low-concentration clearance CL + Vmax/Km = 24.6–24.7 L/h (agreeing to <1%) and CL itself (11.4–12.3 L/h).
4. **Two random effects are mostly prior:** nVmax ≈ 53% and nMTT ≈ 51% shrinkage in the iteration-2 basin; nMTT ETA right-skewed; n_transit = 5 was assumed throughout and never tested.
5. **The 1e-4 floor values were fitted as exact data in log space**, driving the positive CWRES tail (≈ +0.9 to +1.0 below log PRED −7, unchanged in the perturbed fit's panel). Iteration 3's attempt to down-weight them failed (see #1); the residual question of how they bias Km is unresolved within budget.
6. **Iteration-2 VPC/QPC median coverage weak, partly binning:** qpc_score 0.484, cov_p50 0.667 on default eqcut (one bin spans a phase); p50 coverage 0.9 on nominal bins. No QPC yet for the perturbed refit.

## Required next probe
None — loop budget exhausted. Two confirmation steps (estimation/simulation, not a new loop iteration) before output is written: (1) run the 200-replicate VPC/QPC on `iter2p-1cmt-transit5-lmm-ltbs-perturbed` under the identical fixed rules (write_qpc.R, seed 1234, same bins); (2) optionally one more perturbed start of the same spec (e.g. Km ≈ 2, Vmax ≈ 25) to check whether a third point in the basin moves Km again — report its Km; adopt only under the guard below.

## Adoption rule and fallback
Iteration-2 rule (a)–(f) applied to iteration 3: (a) usable with SEs — FAIL (SE step aborted, no SEs); (b) additive SD estimable (RSE ≤ 70%, not at bound) — FAIL (CEps on 0.001 bound); (c) Jacobian-corrected ΔAIC ≤ −10 (linear domain) — FAIL (ΔAIC +314.2); (d) diagnostics — FAIL (log-scale tail criteria not readable on the natural axis; trough region ≈ −0.3, not worse than −0.40, but max |loess| vs TIME 0.43 > 0.41, and a new named trend to +1.0 at high PRED with an IPRED bow); (e) QPC — moot (no VPC; unusable); (f) precision/identifiability — FAIL (no SEs; Km 0.082 technically in range but at its floor with a collapsed saturable path). Iteration 3 is rejected; the pre-committed fallback applies: submit the iteration-2 structure.

Which iteration-2 fit: the perturbed-start refit `iter2p-1cmt-transit5-lmm-ltbs-perturbed` — same spec, same basin, lower optimum (−2LL 5316.108, ΔOFV −0.94), usable with all SEs, condition number 57.2 (vs 71.9), CWRES pattern indistinguishable (verified on PNG). Guard: once its QPC exists, keep it only if qpc_score ≤ 0.534 (0.484 + 0.05) and cov_p50 ≥ 0.60; if either fails, submit the original iteration-2 fit (5317.048; QPC 0.484), which has a VPC.

Disclose in the fit report and run_meta: (1) autoinduction is not expressible in this engine; Day-1 trough under-prediction (+1.2 CWRES), Day 7–8 trough over-prediction (−1.7) and the ≈ ±0.25 CWRES-vs-TIME bias are its expected consequence; parameters describe a time-averaged, predominantly induced state (~1500 of 2354 obs are multiple-dose steady state); (2) Km location is poorly identified (0.82–1.14 across starts, sensitive to residual weighting; sandwich CIs understate this) — robust quantities are low-concentration clearance ≈ 24.7 L/h and high-concentration linear CL ≈ 11–12 L/h; (3) iteration-1 criterion (c) not met (low-concentration CWRES bias ≈ −0.35/−0.40 vs ≤ 0.30; floor-value tail ≈ +1.0); (4) the 1e-4 floor observations were fitted as exact data — iteration 3's down-weighting attempt failed, so their influence on Km is unresolved; (5) nVmax and nMTT shrinkage ≈ 50% (EBEs uninformative); n_transit = 5 assumed; (6) iteration-2 QPC (cov_p50 0.667) is binning-sensitive.

## Rationale
Were my iteration-2 demands met? The Generator implemented the probe faithfully, using the only combined form the engine offers (natural domain). The probe answered its question clearly — negatively. The additive term collapsed to its bound, SEs were lost, and the natural-scale weighting traded away the saturation signal for the troughs: peaks are now under-predicted by up to ≈ +1 CWRES and the SAD dose-nonlinearity that justified MM in the first place is gone. It fails every applicable criterion (a)–(d), (f), so under the rule committed before the run it cannot be adopted. The large Km shift it produced is not evidence for a "true" lower Km; it is evidence that Km's location depends on how the low-concentration data are weighted — which becomes a disclosed caveat rather than a structural change.

Final ranking of candidates:
| Rank | Candidate | Usable | −2LL (log scale) | Notes |
|---|---|---|---|---|
| 1 | iter2p (perturbed refit of linear+MM) | yes | 5316.108 | cond 57; QPC pending |
| 2 | iter2 (original linear+MM) | yes | 5317.048 | cond 72; QPC 0.484; fallback if iter2p's QPC materially worse |
| — | iter3 (combined error) | no | (natural scale; ΔAIC +314 vs iter2) | high-concentration misspecification |
| — | iter1 pure MM | no | 5345.195 | Hessian indefinite at Km |
| — | iter1r pure MM without nV | no | 5350.432 | Hessian indefinite at Km |

Linear+MM beats pure MM by ΔOFV −28 to −34, and pure MM has no usable fit.

Why not ACCEPT: the submitted model carries a known, unexpressible misspecification (induction) and an imprecisely located Km. Every expressible probe the data motivated has now been fit (saturable elimination, the parallel linear path, a floor-tolerant residual model), and the data do not support an extra compartment — so the end state is "best usable model, submitted with disclosed caveats", not "model qualified without reservation".

---

