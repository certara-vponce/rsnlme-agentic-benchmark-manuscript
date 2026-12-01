# Score report: council / dataset4

Generated: 2026-11-22T14:00:16+0100
Submission: submissions/council/dataset4-r10/output
Scorer version: 1.20.0  (rows produced by different versions are not automatically comparable)

## Structural recovery
**Match: 6/7 fields (85.7%)**

- FAIL `n_cmt`: truth=`1` submission=`2`
- PASS `absorption`: truth=`first_order` submission=`first_order`
- PASS `elimination`: truth=`linear` submission=`linear`
- PASS `tmdd.present`: truth=`FALSE` submission=`FALSE`
- PASS `multi_analyte.present`: truth=`FALSE` submission=`FALSE`
- PASS `cellular_kinetics.present`: truth=`FALSE` submission=`FALSE`
- PASS `residual.model`: truth=`combined` submission=`combined`

### Declared confidence (recorded, not scored)
- Overall structural call: **medium**

- `elimination`: declared **low**, outcome PASS
- `tmdd`: declared **medium**, outcome PASS
- `multi_analyte`: declared **high**, outcome PASS
- `cellular_kinetics`: declared **high**, outcome PASS

Where the declared confidence and the outcome disagree:
- `elimination`: declared **low** and right -- correct but hedged

These are observations, not a score. Formal calibration (is this workflow's confidence trustworthy across runs?) is a v2 metric and needs more than one run to mean anything.
### Declared confidence (base structural axes)
- Structural-axis summary (leaderboard `confidence_struct`, = most hedged of the three below): **low**

- `n_cmt`: declared **high**, outcome FAIL
- `absorption`: declared **medium**, outcome PASS
- `residual`: declared **low**, outcome PASS

Where the declared confidence and the outcome disagree:
- `n_cmt`: declared **high** and wrong -- a confident miss
- `residual`: declared **low** and right -- correct but hedged

## Parameter recovery
Mapping confidence (leaderboard `mapping_confidence`, = most hedged of the per-parameter tags below; excludes MISSING parameters): **label** (set by: theta_cl, theta_vc, theta_ka, theta_alag1, omega_etalcl, omega_etalvc, omega_etalka, sigma_prop_1, sigma_add_2) -- one family's most-hedged tag can drag the whole row's rating down even when every other family mapped by `label`; the per-parameter `[mapping: ...]` tags below are the row-by-row detail this single figure collapses.

- PASS `theta_cl`: truth=25.3535, est=26.3422 (natural), bias=3.9%  [mapping: label]
- WARN `theta_vc`: truth=112.8247, est=77.1363 (natural), bias=-31.6%  [mapping: label]
- FAIL `theta_ka`: truth=7.4522, est=2.8714 (natural), bias=-61.5%  [mapping: label]
- FAIL `theta_alag1`: truth=0.2144, est=0.3291 (natural), bias=53.5%  [mapping: label]
- WARN `omega_etalcl`: truth=0.074, est=0.1029 (variance), bias=39.0%  [mapping: label]
- FAIL `omega_etalvc`: truth=0.0389, est=0.1243 (variance), bias=219.7%  [mapping: label]
- WARN `omega_etalka`: truth=2.3798, est=0.8992 (variance), bias=-62.2%  [mapping: label]
- FAIL `sigma_prop_1`: truth=0.04, est=0.0148 (variance (SIGMA)), bias=-63.0%  [mapping: label]
- FAIL `sigma_add_2`: truth=1e-04, est=4e-04 (variance (SIGMA)), bias=267.6%  [mapping: label]

## Caveats
- Mapping confidence: parameters above are tagged `[mapping: label|convention|override]` -- `label` is a direct or alias/qualifier match on the row's own `;[LABEL]`, `convention` fell back to the positional table, `override` came from a cached `mapping.yml`. The notes below were NOT scored either way (not counted as PASS/WARN/FAIL, not counted as missing):

- THETA: 2 row(s) are EXTRA (name=VP/Q, label="VP"/"Q"): a recognised parameter family that truth does not contain -- the submission fitted something the simulator did not have. A comment, not a labelling failure; not scored as recovered.
- OMEGA: 1 diagonal row(s) could not be mapped to any truth parameter (name=OMEGA(4,4), label="IIV-ALAG1").

## Fit quality
- Worst |parameter bias|: 267.6%
- Worst RSE: 32%
- Worst |ETA shrinkage|: 23.6%
- DV~IPRED: R-squared 0.9713, slope 1.0325
- VPC bin coverage (observed percentile inside the simulated interval): 5th 0.833, median 0.833, 95th 0.833
- QPC score (prediction-corrected VPC, lower is better): 0.2944


## Operational
- Converged: TRUE
- Covariance step: successful
- Minimization caveat: FALSE
- OFV: -716.49892
- VPC performed: TRUE (2 candidate(s))
- RsNLME runs: 21
- Tokens: 72,951,169 (scope: complete)
- Wall clock: 2129 s
