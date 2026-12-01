# Score report: single-react / dataset3

Generated: 2026-11-07T06:39:51-0800
Submission: submissions/single-react/dataset3-r1/output
Scorer version: 1.20.0  (rows produced by different versions are not automatically comparable)

## Structural recovery
**Match: 6/7 fields (85.7%)**

- PASS `n_cmt`: truth=`1` submission=`1`
- PASS `absorption`: truth=`transit` submission=`transit`
- FAIL `elimination`: truth=`michaelis_menten` submission=`mixed`
- PASS `tmdd.present`: truth=`FALSE` submission=`FALSE`
- PASS `multi_analyte.present`: truth=`FALSE` submission=`FALSE`
- PASS `cellular_kinetics.present`: truth=`FALSE` submission=`FALSE`
- PASS `residual.model`: truth=`proportional` submission=`proportional`

### Declared confidence (recorded, not scored)
- Overall structural call: **medium**

- `elimination`: declared **medium**, outcome FAIL
- `tmdd`: declared **medium**, outcome PASS
- `multi_analyte`: declared **high**, outcome PASS
- `cellular_kinetics`: declared **high**, outcome PASS
### Declared confidence (base structural axes)
- Structural-axis summary (leaderboard `confidence_struct`, = most hedged of the three below): **medium**

- `n_cmt`: declared **medium**, outcome PASS
- `absorption`: declared **high**, outcome PASS
- `residual`: declared **medium**, outcome PASS

## Parameter recovery
Mapping confidence (leaderboard `mapping_confidence`, = most hedged of the per-parameter tags below; excludes MISSING parameters): **label** (set by: theta_vmax, theta_km, theta_vc, theta_mtt, omega_etalmtt, sigma_prop_1) -- one family's most-hedged tag can drag the whole row's rating down even when every other family mapped by `label`; the per-parameter `[mapping: ...]` tags below are the row-by-row detail this single figure collapses.

- FAIL `theta_vmax`: truth=525, est=10.0972 (natural), bias=-98.1%  [mapping: label]
- FAIL `theta_km`: truth=35.3, est=0.7254 (natural), bias=-97.9%  [mapping: label]
- PASS `theta_vc`: truth=87.2, est=72.1249 (natural), bias=-17.3%  [mapping: label]
- MISSING `theta_ka`: truth=1.77, MISSING -- no fitted parameter mapped to this truth value
- MISSING `theta_emax`: truth=1.16, MISSING -- no fitted parameter mapped to this truth value
- MISSING `theta_ec50`: truth=0.0699, MISSING -- no fitted parameter mapped to this truth value
- MISSING `theta_kenz`: truth=0.006, MISSING -- no fitted parameter mapped to this truth value
- FAIL `theta_mtt`: truth=0.513, est=0.8967 (natural), bias=74.8%  [mapping: label]
- MISSING `theta_nn`: truth=23.8, MISSING -- no fitted parameter mapped to this truth value
- MISSING `theta_femax`: truth=0.504, MISSING -- no fitted parameter mapped to this truth value
- MISSING `theta_fed50`: truth=67, MISSING -- no fitted parameter mapped to this truth value
- MISSING `omega_etalvc`: truth=0.0062, MISSING -- no fitted parameter mapped to this truth value
- WARN `omega_etalmtt`: truth=0.146, est=0.1017 (variance), bias=-30.3%  [mapping: label]
- MISSING `omega_etalnn`: truth=0.607, MISSING -- no fitted parameter mapped to this truth value
- MISSING `omega_etalka`: truth=0.114, MISSING -- no fitted parameter mapped to this truth value
- FAIL `sigma_prop_1`: truth=0.0557, est=0.2467 (variance (SIGMA)), bias=343.0%  [mapping: label]

## Caveats
- Mapping confidence: parameters above are tagged `[mapping: label|convention|override]` -- `label` is a direct or alias/qualifier match on the row's own `;[LABEL]`, `convention` fell back to the positional table, `override` came from a cached `mapping.yml`. The notes below were NOT scored either way (not counted as PASS/WARN/FAIL, not counted as missing):

- THETA: 1 row(s) are EXTRA (name=CL, label="CL"): a recognised parameter family that truth does not contain -- the submission fitted something the simulator did not have. A comment, not a labelling failure; not scored as recovered.
- OMEGA: 1 diagonal row(s) could not be mapped to any truth parameter (name=OMEGA(1,1), label="IIV-CL").

## Fit quality
- Worst |parameter bias|: 343%
- Worst RSE: 20.2%
- Worst |ETA shrinkage|: 63.5%
- DV~IPRED: R-squared 0.981, slope 1.0032
- VPC bin coverage (observed percentile inside the simulated interval): 5th 0.4, median 0.8, 95th 0.4
- QPC score (prediction-corrected VPC, lower is better): 0.4338


## Operational
- Converged: TRUE
- Covariance step: successful
- Minimization caveat: FALSE
- OFV: 4699.78494
- VPC performed: TRUE (2 candidate(s))
- RsNLME runs: 22
- Tokens: 68,718,247 (scope: complete)
- Wall clock: 52655 s
