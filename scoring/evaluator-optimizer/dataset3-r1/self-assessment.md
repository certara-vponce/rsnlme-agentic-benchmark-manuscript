# Self-assessment: evaluator-optimizer / dataset3-r1

Scorer 1.20.0. Structural 6/7 (85.7%); parameters 2 PASS / 0 WARN / 4 FAIL, 10 of 16 truth parameters MISSING
(no counterpart in the submission). Written after scoring; `output/` was not touched.

## 1. Structural: `elimination` — FAIL (declared `mixed`, report: truth `michaelis_menten`)
- **Declared confidence going in:** medium (overall low).
- **Evidence at decision time:** EDA showed clear dose-nonlinearity (SAD AUC/dose +66%, beta 1.32) — a pure-MM
  structure was the iteration-1 proposal. That fit (−2LL 5345.2) and its retry (5350.4) converged but were
  rejected as *unusable* because the sandwich SE step failed (numerical Hessian non-positive-definite at Km);
  the engine log showed the score-based SEs had computed (RSE ≤ 20%). The Evaluator then demanded parallel
  linear + MM explicitly as "the best expressible stand-in for the unexpressible autoinduction", and it won by
  ΔOFV −28 to −34. So the linear path was introduced to absorb the time-varying clearance (Day-8 AUC 0.67×
  Day 1), not because a concentration-independent clearance was evidenced — and the declaration then recorded
  that surrogate as the mechanism.
- **Classification: `skill_gap`** (two compounding gaps, neither a data limitation):
  1. `aw-rsnlme-execution` §2 / the spec grammar cannot express time-varying (enzyme-turnover) clearance, so a
     rung whose dominant second mechanism is induction pushes every expressible structure to absorb it with a
     spurious extra clearance term. Suggested fix: add an induction / time-varying-CL spec option (or a
     documented custom-PML route), or at minimum a panel-skill rule that a term added *as a surrogate* for an
     unexpressible mechanism must not change the declared mechanism field (declare the structure the surrogate
     stands beside, and rate it low).
  2. The usability gate + the Evaluator's adoption rule treated "no sandwich SE" as disqualifying even when the
     failure was a numerical-Hessian (ODE) artefact and score-based SEs existed; this eliminated the pure-MM
     structure on a tooling criterion before its likelihood could be compared fairly. Suggested fix: in
     `aw-rsnlme-execution` §4b / `fit_candidate.R`, distinguish "Hessian non-PD, score SEs available" from
     "no SEs at all", and allow a `std_err: Fisher-Score` (or Auto-Detect) re-evaluation as a technical retry.
- Calibration: the axis was rated medium, not high — partially hedged, but still wrong at medium.

## 2. Parameter: `theta_vmax` FAIL (−97.9%) and `theta_km` FAIL (−97.5%)
- **Declared confidence:** elimination medium; Km location explicitly disclosed as weakly identified
  (0.81–1.14 across starts; 0.08 under combined error).
- **Evidence:** consequence of #1 — with a parallel linear path carrying most clearance (CL ≈ 12 L/h), the MM
  term collapsed to a low-capacity, high-affinity remnant (Vmax ≈ 11 mg/h, Km ≈ 0.9 mg/L). Iteration 1's pure
  MM had placed Km at 8.3 mg/L, Vmax 191 mg/h — closer in direction, though still low, consistent with the
  unexpressed induction pulling the time-averaged estimates.
- **Classification: `skill_gap`** (same root as #1; a surrogate clearance term re-partitions the saturable
  parameters). The instability of Km across same-spec starts was flagged and disclosed — the disclosure was
  correct, the structure was not.

## 3. Parameter: `theta_mtt` FAIL (+109.7%)
- **Declared confidence:** absorption low; `n_transit = 5` stated as assumed, never varied.
- **Evidence:** EDA saw a sigmoidal onset (5% of Cmax at 0.5 h); the Savic chain with a fixed n = 5 and no Ka was
  fitted throughout. The score report shows truth also carries a Ka and an estimated stage count (both
  MISSING here), so the fitted MTT absorbs delay that truth splits between a longer, faster chain and a
  first-order step — the parameterizations are not the same quantity.
- **Classification: `skill_gap`.** `aw-rsnlme-execution` §2 refuses `estimate_n_transit` and has no
  transit-plus-Ka form, and this loop (3 iterations, ODE fits 0.5–1.7 h each) never spent a candidate on n
  (the Evaluator ranked it secondary every iteration). Suggested fix: allow a transit + Ka variant (or a
  documented route to estimate n), and make an untested `n_transit` an explicit open axis the loop must
  either fit or rate low (it was rated low — the calibration held).

## 4. Parameter: `sigma_prop_1` FAIL (+452% on variance)
- **Declared confidence:** residual class medium (class PASSed).
- **Evidence:** log SD 0.555 throughout every log-domain fit; the Evaluator flagged it as inflated by the
  unexpressed time-varying clearance (Day-1 trough CWRES +1.2, Day-7/8 −1.75) and by the 80 retained 1e-4
  floor observations fitted as exact data.
- **Classification: `skill_gap`** (downstream of #1 — residual variance absorbs structural misfit the engine
  cannot represent). No separate fix beyond #1.

## 5. MISSING parameters (10 of 16)
- The submission had no counterpart for the truth's absorption rate, stage count, induction parameters,
  a bioavailability-related pair, and three IIV terms (one on V, which iteration 1 fitted and which
  collapsed to ~0). These are the same mechanisms named above as inexpressible (induction) or never varied
  (transit parameterization); no additional classification. One noted point: the declared IIV on CL and Vmax
  had no truth counterpart (CL is an EXTRA family in the report), which follows directly from #1.

## Passes worth recording
- `n_cmt` (1) and `absorption` (transit) PASSed while declared **low** (never fit-tested against 2-cmt or
  first-order) — correct but hedged; the low ratings were honest under the "untested → low" rule.
- `residual.model` (proportional class, log domain) PASSed at medium.
- `theta_vc` PASS (−19.3%, just inside the band) and `omega_etalmtt` PASS (+6.3%).

## Loop-specific attribution
- The structural miss did **not** survive because the Evaluator failed to demand a probe: the Evaluator's
  first demand (linear+MM) *introduced* the miss, deliberately, as an induction surrogate — the critic
  correctly diagnosed the induction signature (CWRES-vs-TIME, Day-1 vs Day-7/8 troughs) at every iteration
  but had no expressible mechanism to demand, and chose the nearest expressible proxy. The loop then spent
  its last iteration on a residual-error probe (combined error) that the engine could only offer in the
  natural domain, which failed. Budget exhaustion was not the binding cause; engine expressibility was.
