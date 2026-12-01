# Score report: orchestrator-workers / dataset2

Generated: 2026-11-06T04:19:15-0800
Submission: submissions/orchestrator-workers/dataset2-r1/output
Scorer version: 1.20.0  (rows produced by different versions are not automatically comparable)

## Structural recovery
**Match: 7/7 fields (100%)**

- PASS `n_cmt`: truth=`1` submission=`1`
- PASS `absorption`: truth=`none` submission=`none`
- PASS `elimination`: truth=`mixed` submission=`mixed`
- PASS `tmdd.present`: truth=`TRUE` submission=`TRUE`
- PASS `multi_analyte.present`: truth=`FALSE` submission=`FALSE`
- PASS `cellular_kinetics.present`: truth=`FALSE` submission=`FALSE`
- PASS `residual.model`: truth=`proportional` submission=`proportional`

### Declared confidence (recorded, not scored)
- Overall structural call: **medium**

- `elimination`: declared **high**, outcome PASS
- `tmdd`: declared **medium**, outcome PASS
- `multi_analyte`: declared **high**, outcome PASS
- `cellular_kinetics`: declared **high**, outcome PASS
### Declared confidence (base structural axes)
- Structural-axis summary (leaderboard `confidence_struct`, = most hedged of the three below): **medium**

- `n_cmt`: declared **medium**, outcome PASS
- `absorption`: declared **high**, outcome PASS
- `residual`: declared **medium**, outcome PASS

## Parameter recovery
Mapping confidence (leaderboard `mapping_confidence`, = most hedged of the per-parameter tags below; excludes MISSING parameters): **label** (set by: theta_cl, theta_vc, omega_etalcl, omega_etalvc, sigma_prop_1) -- one family's most-hedged tag can drag the whole row's rating down even when every other family mapped by `label`; the per-parameter `[mapping: ...]` tags below are the row-by-row detail this single figure collapses.

- PASS `theta_cl`: truth=0.2, est=0.2209 (natural), bias=10.4%  [mapping: label]
- PASS `theta_vc`: truth=3, est=2.8925 (natural), bias=-3.6%  [mapping: label]
- MISSING `theta_t0`: truth=0.1, MISSING -- no fitted parameter mapped to this truth value
- MISSING `theta_kdeg`: truth=0.1, MISSING -- no fitted parameter mapped to this truth value
- MISSING `theta_kint`: truth=1, MISSING -- no fitted parameter mapped to this truth value
- MISSING `theta_kon`: truth=1, MISSING -- no fitted parameter mapped to this truth value
- MISSING `theta_koff`: truth=0.1, MISSING -- no fitted parameter mapped to this truth value
- PASS `omega_etalcl`: truth=0.09, est=0.073 (variance), bias=-18.9%  [mapping: label]
- PASS `omega_etalvc`: truth=0.09, est=0.0751 (variance), bias=-16.6%  [mapping: label]
- PASS `sigma_prop_1`: truth=0.04, est=0.0452 (variance (SIGMA)), bias=13.0%  [mapping: label]

## Caveats
- Mapping confidence: parameters above are tagged `[mapping: label|convention|override]` -- `label` is a direct or alias/qualifier match on the row's own `;[LABEL]`, `convention` fell back to the positional table, `override` came from a cached `mapping.yml`. The notes below were NOT scored either way (not counted as PASS/WARN/FAIL, not counted as missing):

- THETA: 2 labelled row(s) could not be mapped to any truth parameter (name=VMAX/KM, label="VMAX"/"KM"). Either truth has no such parameter (the submission fitted something truth does not contain) or the label is not one the mapper recognises. Not scored as either recovered or extra.

## Fit quality
- Worst |parameter bias|: 18.9%
- Worst RSE: 26.1%
- Worst |ETA shrinkage|: 3.3%
- DV~IPRED: R-squared 0.957, slope 1.0334
- VPC bin coverage (observed percentile inside the simulated interval): 5th 0.949, median 0.91, 95th 0.949
- QPC score (prediction-corrected VPC, lower is better): 0.2931


## Operational
- Converged: TRUE
- Covariance step: successful
- Minimization caveat: FALSE
- OFV: -166.36248
- VPC performed: TRUE (1 candidate(s))
- RsNLME runs: 20
- Tokens: 87,978,977 (scope: complete)
- Wall clock: 2739 s
