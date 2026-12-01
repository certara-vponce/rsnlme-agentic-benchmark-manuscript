# Score report: council / dataset2

Generated: 2026-11-07T11:05:53-0800
Submission: submissions/council/dataset2-r1/output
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
- Overall structural call: **low**

- `elimination`: declared **high**, outcome PASS
- `tmdd`: declared **medium**, outcome PASS
- `multi_analyte`: declared **high**, outcome PASS
- `cellular_kinetics`: declared **medium**, outcome PASS
### Declared confidence (base structural axes)
- Structural-axis summary (leaderboard `confidence_struct`, = most hedged of the three below): **low**

- `n_cmt`: declared **low**, outcome PASS
- `absorption`: declared **high**, outcome PASS
- `residual`: declared **medium**, outcome PASS

Where the declared confidence and the outcome disagree:
- `n_cmt`: declared **low** and right -- correct but hedged

## Parameter recovery
Mapping confidence (leaderboard `mapping_confidence`, = most hedged of the per-parameter tags below; excludes MISSING parameters): **label** (set by: theta_cl, theta_vc, omega_etalcl, omega_etalvc, sigma_prop_1) -- one family's most-hedged tag can drag the whole row's rating down even when every other family mapped by `label`; the per-parameter `[mapping: ...]` tags below are the row-by-row detail this single figure collapses.

- PASS `theta_cl`: truth=0.2, est=0.2107 (natural), bias=5.4%  [mapping: label]
- PASS `theta_vc`: truth=3, est=2.9675 (natural), bias=-1.1%  [mapping: label]
- MISSING `theta_t0`: truth=0.1, MISSING -- no fitted parameter mapped to this truth value
- MISSING `theta_kdeg`: truth=0.1, MISSING -- no fitted parameter mapped to this truth value
- MISSING `theta_kint`: truth=1, MISSING -- no fitted parameter mapped to this truth value
- MISSING `theta_kon`: truth=1, MISSING -- no fitted parameter mapped to this truth value
- MISSING `theta_koff`: truth=0.1, MISSING -- no fitted parameter mapped to this truth value
- PASS `omega_etalcl`: truth=0.09, est=0.0709 (variance), bias=-21.2%  [mapping: label]
- PASS `omega_etalvc`: truth=0.09, est=0.079 (variance), bias=-12.2%  [mapping: label]
- FAIL `sigma_prop_1`: truth=0.04, est=0.0645 (variance (SIGMA)), bias=61.2%  [mapping: label]

## Caveats
- Mapping confidence: parameters above are tagged `[mapping: label|convention|override]` -- `label` is a direct or alias/qualifier match on the row's own `;[LABEL]`, `convention` fell back to the positional table, `override` came from a cached `mapping.yml`. The notes below were NOT scored either way (not counted as PASS/WARN/FAIL, not counted as missing):

- THETA: 2 labelled row(s) could not be mapped to any truth parameter (name=VMAX/KM, label="VMAX"/"KM"). Either truth has no such parameter (the submission fitted something truth does not contain) or the label is not one the mapper recognises. Not scored as either recovered or extra.
- OMEGA: 1 diagonal row(s) could not be mapped to any truth parameter (name=OMEGA(3,3), label="IIV-VMAX").

## Fit quality
- Worst |parameter bias|: 61.2%
- Worst RSE: 50.9%
- Worst |ETA shrinkage|: 40.4%
- DV~IPRED: R-squared 0.9928, slope 1.0026
- VPC bin coverage (observed percentile inside the simulated interval): 5th 1, median 1, 95th 1
- QPC score (prediction-corrected VPC, lower is better): 0.1871


## Operational
- Converged: TRUE
- Covariance step: successful
- Minimization caveat: FALSE
- OFV: 330.79186
- VPC performed: TRUE (2 candidate(s))
- RsNLME runs: 13
- Tokens: 75,286,634 (scope: complete)
- Wall clock: 2312 s
