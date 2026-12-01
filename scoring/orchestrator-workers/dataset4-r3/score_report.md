# Score report: orchestrator-workers / dataset4

Generated: 2026-11-09T15:22:03-0800
Submission: submissions/orchestrator-workers/dataset4-r3/output
Scorer version: 1.20.0  (rows produced by different versions are not automatically comparable)

## Structural recovery
**Match: 5/7 fields (71.4%)**

- FAIL `n_cmt`: truth=`1` submission=`2`
- PASS `absorption`: truth=`first_order` submission=`first_order`
- PASS `elimination`: truth=`linear` submission=`linear`
- PASS `tmdd.present`: truth=`FALSE` submission=`FALSE`
- PASS `multi_analyte.present`: truth=`FALSE` submission=`FALSE`
- PASS `cellular_kinetics.present`: truth=`FALSE` submission=`FALSE`
- FAIL `residual.model`: truth=`combined` submission=`proportional` -- different variance structures (combined vs proportional)

### Declared confidence (recorded, not scored)
- Overall structural call: **medium**

- `elimination`: declared **low**, outcome PASS
- `tmdd`: declared **low**, outcome PASS
- `multi_analyte`: declared **high**, outcome PASS
- `cellular_kinetics`: declared **high**, outcome PASS

Where the declared confidence and the outcome disagree:
- `elimination`: declared **low** and right -- correct but hedged
- `tmdd`: declared **low** and right -- correct but hedged

These are observations, not a score. Formal calibration (is this workflow's confidence trustworthy across runs?) is a v2 metric and needs more than one run to mean anything.
### Declared confidence (base structural axes)
- Structural-axis summary (leaderboard `confidence_struct`, = most hedged of the three below): **low**

- `n_cmt`: declared **medium**, outcome FAIL
- `absorption`: declared **low**, outcome PASS
- `residual`: declared **low**, outcome FAIL

Where the declared confidence and the outcome disagree:
- `absorption`: declared **low** and right -- correct but hedged

## Parameter recovery
Mapping confidence (leaderboard `mapping_confidence`, = most hedged of the per-parameter tags below; excludes MISSING parameters): **label** (set by: theta_cl, theta_vc, theta_ka, theta_alag1, omega_etalcl, omega_etalvc, omega_etalka, sigma_prop_1) -- one family's most-hedged tag can drag the whole row's rating down even when every other family mapped by `label`; the per-parameter `[mapping: ...]` tags below are the row-by-row detail this single figure collapses.

- PASS `theta_cl`: truth=25.3535, est=26.1018 (natural), bias=3.0%  [mapping: label]
- WARN `theta_vc`: truth=112.8247, est=74.9612 (natural), bias=-33.6%  [mapping: label]
- FAIL `theta_ka`: truth=7.4522, est=2.6137 (natural), bias=-64.9%  [mapping: label]
- WARN `theta_alag1`: truth=0.2144, est=0.3198 (natural), bias=49.2%  [mapping: label]
- WARN `omega_etalcl`: truth=0.074, est=0.1 (variance), bias=35.2%  [mapping: label]
- FAIL `omega_etalvc`: truth=0.0389, est=0.1217 (variance), bias=213.1%  [mapping: label]
- WARN `omega_etalka`: truth=2.3798, est=0.7602 (variance), bias=-68.1%  [mapping: label]
- WARN `sigma_prop_1`: truth=0.04, est=0.0213 (variance (SIGMA)), bias=-46.8%  [mapping: label]

## Caveats
- Mapping confidence: parameters above are tagged `[mapping: label|convention|override]` -- `label` is a direct or alias/qualifier match on the row's own `;[LABEL]`, `convention` fell back to the positional table, `override` came from a cached `mapping.yml`. The notes below were NOT scored either way (not counted as PASS/WARN/FAIL, not counted as missing):

- THETA: 2 row(s) are EXTRA (name=VP/Q, label="VP"/"Q"): a recognised parameter family that truth does not contain -- the submission fitted something the simulator did not have. A comment, not a labelling failure; not scored as recovered.
- OMEGA: 1 diagonal row(s) could not be mapped to any truth parameter (name=OMEGA(4,4), label="IIV-ALAG1").

## Fit quality
- Worst |parameter bias|: 213.1%
- Worst RSE: 26%
- Worst |ETA shrinkage|: 25.5%
- DV~IPRED: R-squared 0.9541, slope 1.0417
- VPC bin coverage (observed percentile inside the simulated interval): 5th 0.833, median 0.833, 95th 0.667
- QPC score (prediction-corrected VPC, lower is better): 0.3663


## Operational
- Converged: TRUE
- Covariance step: successful
- Minimization caveat: FALSE
- OFV: -665.329
- VPC performed: TRUE (1 candidate(s))
- RsNLME runs: 30
- Tokens: 51,375,447 (scope: complete)
- Wall clock: 2076 s
