# Self-assessment: evaluator-optimizer / dataset4-r3

Score: structure 4/7 (57%); parameters 2 PASS / 2 WARN / 1 FAIL, 3 truth parameters MISSING. Every miss traces
to three axes, all declared `medium`. The loop **did fit the correct structure (iteration 1: 1-cmt, first-order +
Tlag, combined)** and then revised away from it. That is this architecture's distinctive failure mode on this
run: a REVISE that removed a correct mechanism, not a probe that was never demanded.

## absorption — FAIL (declared medium)
- **Declared:** transit (n = 3); truth first_order (+ lag, per the score report's `theta_alag1`).
- **Evidence at decision time:**
  - Iteration 1 (first-order + Tlag) converged with plausible estimates (Tlag 0.210 h, ω²Ka 2.16) but had no
    sandwich SEs.
  - The Evaluator attributed the missing SEs to Ka/Tlag non-separability and read ω²Ka ≈ 2.2 (~280% CV) as
    misspecification, through EDA trigger T2 ("Ka IIV > ~100% CV → lag/transit").
  - Transit then beat Tlag by -2LL 38 with one fewer parameter.
  - Later evidence contradicted the SE attribution: the same SE failure (finite-difference Hessian Cholesky
    failure with score SEs intact) recurred on the smooth transit model and on every perturbed start. So the
    failure was an engine numerical property, not a Ka/Tlag identifiability signal.
  - Iteration 1 never got a §5a perturbed-start re-fit. Its -516.02 may not have been its best optimum (a fixed
    Tlag makes the likelihood non-smooth), so the 38-point comparison against transit is unconfirmed.
- **Classification: `skill_gap`.**
  - (1) The EDA trigger T2 that I wrote treats large ω²Ka as evidence for a lag/transit change even when a lag
    is already in the model. `aw-eda-pmx` §1c-ii explicitly says a large OMEGA(KA) does not by itself indicate
    a defect or misspecification, and the score report confirms a large Ka IIV was genuine.
  - (2) Missing SEs were treated as a structural verdict before checking whether they were structure-specific.
  - (3) The Evaluator's own fallback (IIV on Tlag) was pre-committed but never run, because transit passed its
    screen.
- **Suggested fix:**
  - `nm-eo-evaluate` / `aw-rsnlme-execution` §4: when sandwich SEs are blank but the engine log shows
    "Score based std error successful" with a Hessian Cholesky failure, treat it as a technical SE failure (try
    Fisher-score, or a perturbed start) before letting it drive a structural REVISE.
  - `aw-eda-pmx` §4: forbid "large Ka IIV" as a structural trigger on its own.

## n_cmt — FAIL (declared medium)
- **Declared:** 2; truth 1.
- **Evidence at decision time:**
  - The EDA's pooled median decline was mono-exponential over 2–8 h (identical slopes). The per-subject late
    flattening was modest (46/68, ratio 0.87).
  - All 1-cmt fits showed a late positive CWRES drift (+0.44 iteration 1, +0.5 iteration 2). The drift
    persisted in the defect-excluded fit, which ruled out a missing additive term.
  - 2-cmt removed the drift with well-determined Q/Vp (RSE 22%/14.5%) and ΔOFV -33.8 on 2 df, so it passed both
    the χ² and the "added parameters identifiable" convention in `aw-structural-candidate-panel` §6.
  - The drift was also present on the iteration-1 fit, which carried the true structure. So the CWRES trend was
    not evidence of a missing compartment. It most plausibly reflects FOCE-ELS CWRES behaviour under a very
    large absorption IIV, or an absorption-model mismatch that the peripheral compartment absorbed.
  - 2-cmt was only ever tested on the transit base, never on the iteration-1 first-order + Tlag base.
- **Classification: `skill_gap`** (borderline `well_calibrated_miss`: the diagnostics did point to 2-cmt, and
  the rating was `medium`).
- **Suggested fix:**
  - `aw-structural-candidate-panel` §1d/§6: a terminal CWRES trend observed while an absorption ω² > 1 is in
    the model should be confirmed by a VPC or NPDE check before it motivates an extra compartment.
  - When two axes change across iterations (absorption, then compartments), test the compartment change on the
    earlier absorption base as well before declaring it.

## residual — FAIL (declared medium)
- **Declared:** proportional; truth combined.
- **Evidence at decision time:**
  - The Evaluator ACCEPTed a **combined**-error model.
  - Post-ACCEPT, I applied `aw-autonomous-execution` §2.6, treating ID 33's TIME = 0 observation (DV 0.0322) as
    a localised data defect. On the 475-observation set the additive SD hit its 0.001 bound, so I submitted the
    proportional form.
  - A non-zero observation at the dose time is exactly what an additive error component produces at a zero
    prediction. With combined-error truth, the record was most likely signal, not a defect. Excluding it removed
    the only observation that informed the additive term.
- **Classification: `skill_gap`** (orchestrator decision, my own).
  - (1) An at-dose observation consistent with additive noise was escalated from an EDA "fitting hazard" to a
    §2.6 "localised defect" with no evidence of a timing error.
  - (2) The residual class was changed after the ACCEPT on the strength of a bound collapse on the reduced record
    set, overriding the accepted model.
- **Suggested fix:**
  - `aw-autonomous-execution` §2.6: the defect-excluded re-fit must keep the accepted structure **including its
    residual class**; a bound collapse there is reported as sensitivity, not adopted.
  - `aw-eda-pmx` §1c: one low-level observation at the dose time in a single-dose study is a fitting hazard,
    not a localised defect, unless something else shows the timestamp is wrong.

## Parameters
- `theta_vc` WARN (-22%), `omega_etalvc` FAIL (+220%), `omega_etalcl` WARN (+33%): these are consequences of
  the n_cmt miss. A 2-cmt central volume and its IIV are not the 1-cmt V. CL is unaffected (PASS, +1.3%), as
  expected when total exposure is well described.
- `theta_ka`, `theta_alag1`, `omega_etalka` MISSING: consequence of the absorption miss. The Savic transit
  parameterisation has no Ka or lag. The rejected iteration-1 fit had estimated both, close to the values the
  score report quotes.
- `sigma_prop_1` PASS (-4%).
- `elimination`, `tmdd`: declared `low` (untestable with a single dose level) and correct — hedged, as the
  design forces.
