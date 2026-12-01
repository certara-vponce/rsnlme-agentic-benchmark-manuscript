# Score report: evaluator-optimizer / dataset1

Generated: 2026-11-06T10:38:31-0800
Submission: submissions/evaluator-optimizer/dataset1-r1/output
Scorer version: 1.20.0  (rows produced by different versions are not automatically comparable)

## Structural recovery
**Match: 7/7 fields (100%)**

- PASS `n_cmt`: truth=`1` submission=`1`
- PASS `absorption`: truth=`none` submission=`none`
- PASS `elimination`: truth=`linear` submission=`linear`
- PASS `tmdd.present`: truth=`FALSE` submission=`FALSE`
- PASS `multi_analyte.present`: truth=`FALSE` submission=`FALSE`
- PASS `cellular_kinetics.present`: truth=`FALSE` submission=`FALSE`
- PASS `residual.model`: truth=`proportional` submission=`proportional`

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

- `n_cmt`: declared **medium**, outcome PASS
- `absorption`: declared **low**, outcome PASS
- `residual`: declared **low**, outcome PASS

Where the declared confidence and the outcome disagree:
- `absorption`: declared **low** and right -- correct but hedged
- `residual`: declared **low** and right -- correct but hedged

## Parameter recovery
Mapping confidence (leaderboard `mapping_confidence`, = most hedged of the per-parameter tags below; excludes MISSING parameters): **label** (set by: theta_cl, theta_vc, omega_etalcl, omega_etalvc, sigma_prop_1) -- one family's most-hedged tag can drag the whole row's rating down even when every other family mapped by `label`; the per-parameter `[mapping: ...]` tags below are the row-by-row detail this single figure collapses.

- PASS `theta_cl`: truth=2.7183, est=2.6075 (natural), bias=-4.1%  [mapping: label]
- PASS `theta_vc`: truth=31.5004, est=30.0773 (natural), bias=-4.5%  [mapping: label]
- PASS `omega_etalcl`: truth=0.09, est=0.0789 (variance), bias=-12.4%  [mapping: label]
- PASS `omega_etalvc`: truth=0.09, est=0.0927 (variance), bias=3.0%  [mapping: label]
- PASS `sigma_prop_1`: truth=0.04, est=0.0437 (variance (SIGMA)), bias=9.1%  [mapping: label]

## Fit quality
- Worst |parameter bias|: 12.4%
- Worst RSE: 20.7%
- Worst |ETA shrinkage|: 3.6%
- DV~IPRED: R-squared 0.9108, slope 0.9871
- VPC bin coverage (observed percentile inside the simulated interval): 5th 1, median 0.933, 95th 1
- QPC score (prediction-corrected VPC, lower is better): 0.1845


## Operational
- Converged: TRUE
- Covariance step: successful
- Minimization caveat: FALSE
- OFV: 1232.36456
- VPC performed: TRUE (2 candidate(s))
- RsNLME runs: 5
- Tokens: 39,754,570 (scope: complete)
- Wall clock: 1421 s
