# Score report: evaluator-optimizer / dataset4

Generated: 2026-11-08T14:51:25-0800
Submission: submissions/evaluator-optimizer/dataset4-r1/output
Scorer version: 1.20.0  (rows produced by different versions are not automatically comparable)

## Structural recovery
**Match: 5/7 fields (71.4%)**

- PASS `n_cmt`: truth=`1` submission=`1`
- FAIL `absorption`: truth=`first_order` submission=`transit`
- PASS `elimination`: truth=`linear` submission=`linear`
- PASS `tmdd.present`: truth=`FALSE` submission=`FALSE`
- PASS `multi_analyte.present`: truth=`FALSE` submission=`FALSE`
- PASS `cellular_kinetics.present`: truth=`FALSE` submission=`FALSE`
- FAIL `residual.model`: truth=`combined` submission=`proportional` -- different variance structures (combined vs proportional)

### Declared confidence (recorded, not scored)
- Overall structural call: **low**

- `elimination`: declared **low**, outcome PASS
- `tmdd`: declared **medium**, outcome PASS
- `multi_analyte`: declared **high**, outcome PASS
- `cellular_kinetics`: declared **high**, outcome PASS

Where the declared confidence and the outcome disagree:
- `elimination`: declared **low** and right -- correct but hedged

These are observations, not a score. Formal calibration (is this workflow's confidence trustworthy across runs?) is a v2 metric and needs more than one run to mean anything.
### Declared confidence (base structural axes)
- Structural-axis summary (leaderboard `confidence_struct`, = most hedged of the three below): **low**

- `n_cmt`: declared **low**, outcome PASS
- `absorption`: declared **high**, outcome FAIL
- `residual`: declared **medium**, outcome FAIL

Where the declared confidence and the outcome disagree:
- `n_cmt`: declared **low** and right -- correct but hedged
- `absorption`: declared **high** and wrong -- a confident miss

## Parameter recovery
Mapping confidence (leaderboard `mapping_confidence`, = most hedged of the per-parameter tags below; excludes MISSING parameters): **label** (set by: theta_cl, theta_vc, omega_etalcl, omega_etalvc, sigma_prop_1) -- one family's most-hedged tag can drag the whole row's rating down even when every other family mapped by `label`; the per-parameter `[mapping: ...]` tags below are the row-by-row detail this single figure collapses.

- PASS `theta_cl`: truth=25.3535, est=26.4463 (natural), bias=4.3%  [mapping: label]
- PASS `theta_vc`: truth=112.8247, est=108.924 (natural), bias=-3.5%  [mapping: label]
- MISSING `theta_ka`: truth=7.4522, MISSING -- no fitted parameter mapped to this truth value
- MISSING `theta_alag1`: truth=0.2144, MISSING -- no fitted parameter mapped to this truth value
- PASS `omega_etalcl`: truth=0.074, est=0.0923 (variance), bias=24.8%  [mapping: label]
- FAIL `omega_etalvc`: truth=0.0389, est=0.0808 (variance), bias=108.0%  [mapping: label]
- MISSING `omega_etalka`: truth=2.3798, MISSING -- no fitted parameter mapped to this truth value
- PASS `sigma_prop_1`: truth=0.04, est=0.0389 (variance (SIGMA)), bias=-2.8%  [mapping: label]

## Caveats
- Mapping confidence: parameters above are tagged `[mapping: label|convention|override]` -- `label` is a direct or alias/qualifier match on the row's own `;[LABEL]`, `convention` fell back to the positional table, `override` came from a cached `mapping.yml`. The notes below were NOT scored either way (not counted as PASS/WARN/FAIL, not counted as missing):

- THETA: 1 labelled row(s) could not be mapped to any truth parameter (name=MTT, label="MTT"). Either truth has no such parameter (the submission fitted something truth does not contain) or the label is not one the mapper recognises. Not scored as either recovered or extra.
- OMEGA: 1 diagonal row(s) could not be mapped to any truth parameter (name=OMEGA(3,3), label="IIV-MTT").

## Fit quality
- Worst |parameter bias|: 108%
- Worst RSE: 21.6%
- Worst |ETA shrinkage|: 22.6%
- DV~IPRED: R-squared 0.9227, slope 1.1234
- VPC bin coverage (observed percentile inside the simulated interval): 5th 0.667, median 1, 95th 0.833
- QPC score (prediction-corrected VPC, lower is better): 0.2706


## Operational
- Converged: TRUE
- Covariance step: successful
- Minimization caveat: FALSE
- OFV: -574.61084
- VPC performed: TRUE (2 candidate(s))
- RsNLME runs: 13
- Tokens: 57,736,840 (scope: complete)
- Wall clock: 2083 s
