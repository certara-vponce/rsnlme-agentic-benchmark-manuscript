# Self-assessment: council / dataset2-r1

Structural recovery 7/7 (all PASS). Parameters: 4 PASS / 0 WARN / 1 FAIL; 5 truth parameters MISSING
(target-binding system parameters); 3 submitted rows unmapped (VMAX, KM, IIV-VMAX).

## Axis: sigma_prop_1 — FAIL (bias +61.2%)
- **Declared confidence going in:** residual (class) `medium`; no confidence attaches to the SIGMA value itself.
- **Evidence available at decision time:** the EDA's monotone-decline check put residual noise at roughly 15–25% CV.
  The submitted log-domain residual SD came out at 0.254. The finalist with a peripheral compartment, and the
  natural-scale variants, all landed at 0.244–0.254. So the inflation was stable across every structure fitted,
  which means no candidate in the panel would have removed it.
- **Classification:** `data_limitation` — partly also an engine limitation. Truth is a full target-binding model,
  and the run fitted its Michaelis–Menten reduction. Any systematic misfit of the reduction (expected at low
  concentrations, where free drug approaches the target pool) has nowhere to go except the residual term. The
  full model was proposed (candidate B, promoted from three risk sections) and eliminated in rationale-only
  review. It also cannot be written in the RsNLME spec grammar, so it could not have been fitted even if it had
  advanced. Whether the inflation is the MM approximation or the log-domain choice cannot be told apart from
  this run: the natural-scale fits gave a similar SD.
- **Where the miss originated:** stage-1 narrowing (B eliminated 5/5 last) together with the engine's model
  vocabulary. Not an advisor's reasoning: three advisors named the alternative.

## The five MISSING parameters (target-binding system parameters) — not a verdict band, but the main recovery gap
- **Declared:** tmdd `medium`; approximation declared `mm`.
- **Evidence at decision time:** every stage-1 reviewer argued, coherently, that free-drug-only data cannot
  identify kon/koff/kdeg/kint/R0, and the panel skill (§1a item 3) says not to put full TMDD in a first panel.
  The structural declaration (tmdd present) scored PASS. Only the parameterisation could not be scored.
- **Classification:** `data_limitation` plus a tooling gap. The design measures free drug only, and the
  engine's spec offers no TMDD route. If the route existed, a fixed-kdeg/koff exploratory fit (suggested by one
  reviewer) was within budget: 13/30 fits were used.

## Calibration notes (PASS axes worth recording)
- `n_cmt`: declared `low`, outcome PASS — "correct but hedged". The 2-cmt finalist won the nested LRT in both
  error domains (ΔOFV −13.3 log, −14.9 natural, 2 df). Its tiny peripheral volume (0.14–0.16 L) was most likely
  absorbing the MM-vs-full-TMDD mismatch, as two stage-2 voters guessed. Here the LRT pointed the wrong way, and
  the council's identifiability/plausibility reasoning, the BIC tie and QPC got it right. The `low` rating was
  appropriate given the evidence available.
- `elimination` `high` → PASS; `tmdd` `medium` → PASS; `absorption` `high` → PASS; `residual` `medium` → PASS.
