# Score report: council / dataset3

Generated: 2026-11-07T16:14:21-0800
Submission: submissions/council/dataset3-r1/output
Scorer version: 1.20.0  (rows produced by different versions are not automatically comparable)

## Structural recovery
**Match: 7/7 fields (100%)**

- PASS `n_cmt`: truth=`1` submission=`1`
- PASS `absorption`: truth=`transit` submission=`transit`
- PASS `elimination`: truth=`michaelis_menten` submission=`michaelis_menten`
- PASS `tmdd.present`: truth=`FALSE` submission=`FALSE`
- PASS `multi_analyte.present`: truth=`FALSE` submission=`FALSE`
- PASS `cellular_kinetics.present`: truth=`FALSE` submission=`FALSE`
- PASS `residual.model`: truth=`proportional` submission=`proportional`

### Declared confidence (recorded, not scored)
- Overall structural call: **medium**

- `elimination`: declared **medium**, outcome PASS
- `tmdd`: declared **low**, outcome PASS
- `multi_analyte`: declared **high**, outcome PASS
- `cellular_kinetics`: declared **high**, outcome PASS

Where the declared confidence and the outcome disagree:
- `tmdd`: declared **low** and right -- correct but hedged

These are observations, not a score. Formal calibration (is this workflow's confidence trustworthy across runs?) is a v2 metric and needs more than one run to mean anything.
### Declared confidence (base structural axes)
- Structural-axis summary (leaderboard `confidence_struct`, = most hedged of the three below): **low**

- `n_cmt`: declared **low**, outcome PASS
- `absorption`: declared **medium**, outcome PASS
- `residual`: declared **low**, outcome PASS

Where the declared confidence and the outcome disagree:
- `n_cmt`: declared **low** and right -- correct but hedged
- `residual`: declared **low** and right -- correct but hedged

## Parameter recovery
Mapping confidence (leaderboard `mapping_confidence`, = most hedged of the per-parameter tags below; excludes MISSING parameters): **label** (set by: theta_vmax, theta_km, theta_vc, theta_mtt, omega_etalmtt, sigma_prop_1) -- one family's most-hedged tag can drag the whole row's rating down even when every other family mapped by `label`; the per-parameter `[mapping: ...]` tags below are the row-by-row detail this single figure collapses.

- FAIL `theta_vmax`: truth=525, est=180.0007 (natural), bias=-65.7%  [mapping: label]
- FAIL `theta_km`: truth=35.3, est=7.6224 (natural), bias=-78.4%  [mapping: label]
- PASS `theta_vc`: truth=87.2, est=73.2398 (natural), bias=-16.0%  [mapping: label]
- MISSING `theta_ka`: truth=1.77, MISSING -- no fitted parameter mapped to this truth value
- MISSING `theta_emax`: truth=1.16, MISSING -- no fitted parameter mapped to this truth value
- MISSING `theta_ec50`: truth=0.0699, MISSING -- no fitted parameter mapped to this truth value
- MISSING `theta_kenz`: truth=0.006, MISSING -- no fitted parameter mapped to this truth value
- FAIL `theta_mtt`: truth=0.513, est=1.0023 (natural), bias=95.4%  [mapping: label]
- MISSING `theta_nn`: truth=23.8, MISSING -- no fitted parameter mapped to this truth value
- MISSING `theta_femax`: truth=0.504, MISSING -- no fitted parameter mapped to this truth value
- MISSING `theta_fed50`: truth=67, MISSING -- no fitted parameter mapped to this truth value
- MISSING `omega_etalvc`: truth=0.0062, MISSING -- no fitted parameter mapped to this truth value
- PASS `omega_etalmtt`: truth=0.146, est=0.1801 (variance), bias=23.3%  [mapping: label]
- MISSING `omega_etalnn`: truth=0.607, MISSING -- no fitted parameter mapped to this truth value
- MISSING `omega_etalka`: truth=0.114, MISSING -- no fitted parameter mapped to this truth value
- FAIL `sigma_prop_1`: truth=0.0557, est=0.3052 (variance (SIGMA)), bias=448.0%  [mapping: label]

## Caveats
- Mapping confidence: parameters above are tagged `[mapping: label|convention|override]` -- `label` is a direct or alias/qualifier match on the row's own `;[LABEL]`, `convention` fell back to the positional table, `override` came from a cached `mapping.yml`. The notes below were NOT scored either way (not counted as PASS/WARN/FAIL, not counted as missing):

- OMEGA: 1 diagonal row(s) could not be mapped to any truth parameter (name=OMEGA(1,1), label="IIV-VMAX").

## Fit quality
- Worst |parameter bias|: 448%
- Worst RSE: 25.2%
- Worst |ETA shrinkage|: 57%
- DV~IPRED: R-squared 0.9799, slope 0.9956
- VPC bin coverage (observed percentile inside the simulated interval): 5th 0.35, median 0.9, 95th 0.5
- QPC score (prediction-corrected VPC, lower is better): 0.3732


## Operational
- Converged: TRUE
- Covariance step: successful
- Minimization caveat: FALSE
- OFV: 5231.27726
- VPC performed: TRUE (2 candidate(s))
- RsNLME runs: 10
- Tokens: 86,941,540 (scope: complete)
- Wall clock: 9920 s
