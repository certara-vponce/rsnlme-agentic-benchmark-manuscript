# Score report: single-react / dataset4

Generated: 2026-11-08T21:00:33-0800
Submission: submissions/single-react/dataset4-r2/output
Scorer version: 1.20.0  (rows produced by different versions are not automatically comparable)

## Structural recovery
**Match: 4/7 fields (57.1%)**

- FAIL `n_cmt`: truth=`1` submission=`2`
- FAIL `absorption`: truth=`first_order` submission=`transit`
- PASS `elimination`: truth=`linear` submission=`linear`
- PASS `tmdd.present`: truth=`FALSE` submission=`FALSE`
- PASS `multi_analyte.present`: truth=`FALSE` submission=`FALSE`
- PASS `cellular_kinetics.present`: truth=`FALSE` submission=`FALSE`
- FAIL `residual.model`: truth=`combined` submission=`proportional` -- different variance structures (combined vs proportional)

### Declared confidence (recorded, not scored)
- Overall structural call: **medium**

- `elimination`: declared **medium**, outcome PASS
- `tmdd`: declared **medium**, outcome PASS
- `multi_analyte`: declared **high**, outcome PASS
- `cellular_kinetics`: declared **high**, outcome PASS
### Declared confidence (base structural axes)
- Structural-axis summary (leaderboard `confidence_struct`, = most hedged of the three below): **medium**

- `n_cmt`: declared **medium**, outcome FAIL
- `absorption`: declared **high**, outcome FAIL
- `residual`: declared **medium**, outcome FAIL

Where the declared confidence and the outcome disagree:
- `absorption`: declared **high** and wrong -- a confident miss

## Parameter recovery
Mapping confidence (leaderboard `mapping_confidence`, = most hedged of the per-parameter tags below; excludes MISSING parameters): **label** (set by: theta_cl, theta_vc, omega_etalcl, omega_etalvc, sigma_prop_1) -- one family's most-hedged tag can drag the whole row's rating down even when every other family mapped by `label`; the per-parameter `[mapping: ...]` tags below are the row-by-row detail this single figure collapses.

- PASS `theta_cl`: truth=25.3535, est=25.7433 (natural), bias=1.5%  [mapping: label]
- PASS `theta_vc`: truth=112.8247, est=94.0251 (natural), bias=-16.7%  [mapping: label]
- MISSING `theta_ka`: truth=7.4522, MISSING -- no fitted parameter mapped to this truth value
- MISSING `theta_alag1`: truth=0.2144, MISSING -- no fitted parameter mapped to this truth value
- WARN `omega_etalcl`: truth=0.074, est=0.0981 (variance), bias=32.5%  [mapping: label]
- FAIL `omega_etalvc`: truth=0.0389, est=0.1081 (variance), bias=178.0%  [mapping: label]
- MISSING `omega_etalka`: truth=2.3798, MISSING -- no fitted parameter mapped to this truth value
- PASS `sigma_prop_1`: truth=0.04, est=0.0342 (variance (SIGMA)), bias=-14.5%  [mapping: label]

## Caveats
- Mapping confidence: parameters above are tagged `[mapping: label|convention|override]` -- `label` is a direct or alias/qualifier match on the row's own `;[LABEL]`, `convention` fell back to the positional table, `override` came from a cached `mapping.yml`. The notes below were NOT scored either way (not counted as PASS/WARN/FAIL, not counted as missing):

- THETA: 2 row(s) are EXTRA (name=Q/VP, label="Q"/"VP"): a recognised parameter family that truth does not contain -- the submission fitted something the simulator did not have. A comment, not a labelling failure; not scored as recovered.
- THETA: 1 labelled row(s) could not be mapped to any truth parameter (name=MTT, label="MTT"). Either truth has no such parameter (the submission fitted something truth does not contain) or the label is not one the mapper recognises. Not scored as either recovered or extra.
- OMEGA: 1 diagonal row(s) could not be mapped to any truth parameter (name=OMEGA(3,3), label="IIV-MTT").

## Fit quality
- Worst |parameter bias|: 178%
- Worst RSE: 52.5%
- Worst |ETA shrinkage|: 19.4%
- DV~IPRED: R-squared 0.9368, slope 1.0728
- VPC bin coverage (observed percentile inside the simulated interval): 5th 0.833, median 1, 95th 0.833
- QPC score (prediction-corrected VPC, lower is better): 0.1632


## Operational
- Converged: TRUE
- Covariance step: successful
- Minimization caveat: FALSE
- OFV: -636.25764
- VPC performed: TRUE (1 candidate(s))
- RsNLME runs: 26
- Tokens: 40,591,550 (scope: complete)
- Wall clock: 1893 s
