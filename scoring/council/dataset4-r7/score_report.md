# Score report: council / dataset4

Generated: 2026-11-21T13:02:50+0100
Submission: submissions/council/dataset4-r7/output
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
- `residual`: declared **medium**, outcome PASS

Where the declared confidence and the outcome disagree:
- `absorption`: declared **low** and right -- correct but hedged

## Parameter recovery
Mapping confidence (leaderboard `mapping_confidence`, = most hedged of the per-parameter tags below; excludes MISSING parameters): **label** (set by: theta_cl, theta_vc, theta_ka, theta_alag1, omega_etalcl, omega_etalvc, omega_etalka, sigma_prop_1, sigma_add_2) -- one family's most-hedged tag can drag the whole row's rating down even when every other family mapped by `label`; the per-parameter `[mapping: ...]` tags below are the row-by-row detail this single figure collapses.

- PASS `theta_cl`: truth=25.3535, est=25.5986 (natural), bias=1.0%  [mapping: label]
- PASS `theta_vc`: truth=112.8247, est=90.8289 (natural), bias=-19.5%  [mapping: label]
- FAIL `theta_ka`: truth=7.4522, est=3.0877 (natural), bias=-58.6%  [mapping: label]
- PASS `theta_alag1`: truth=0.2144, est=0.2023 (natural), bias=-5.6%  [mapping: label]
- WARN `omega_etalcl`: truth=0.074, est=0.1061 (variance), bias=43.3%  [mapping: label]
- FAIL `omega_etalvc`: truth=0.0389, est=0.099 (variance), bias=154.6%  [mapping: label]
- WARN `omega_etalka`: truth=2.3798, est=1.5947 (variance), bias=-33.0%  [mapping: label]
- PASS `sigma_prop_1`: truth=0.04, est=0.0477 (variance (SIGMA)), bias=19.2%  [mapping: label]
- WARN `sigma_add_2`: truth=1e-04, est=2e-04 (variance (SIGMA)), bias=59.7%  [mapping: label]

## Caveats
- Mapping confidence: parameters above are tagged `[mapping: label|convention|override]` -- `label` is a direct or alias/qualifier match on the row's own `;[LABEL]`, `convention` fell back to the positional table, `override` came from a cached `mapping.yml`. The notes below were NOT scored either way (not counted as PASS/WARN/FAIL, not counted as missing):

- THETA: 2 row(s) are EXTRA (name=VP/Q, label="VP"/"Q"): a recognised parameter family that truth does not contain -- the submission fitted something the simulator did not have. A comment, not a labelling failure; not scored as recovered.

## Fit quality
- Worst |parameter bias|: 154.6%
- Worst RSE: 41.4%
- Worst |ETA shrinkage|: 19.6%
- DV~IPRED: R-squared 0.884, slope 1.1001
- VPC bin coverage (observed percentile inside the simulated interval): 5th 0.833, median 1, 95th 0.833
- QPC score (prediction-corrected VPC, lower is better): 0.1752


## Operational
- Converged: TRUE
- Covariance step: successful
- Minimization caveat: FALSE
- OFV: -574.0721
- VPC performed: TRUE (2 candidate(s))
- RsNLME runs: 16
- Tokens: 64,219,395 (scope: complete)
- Wall clock: 1609 s
