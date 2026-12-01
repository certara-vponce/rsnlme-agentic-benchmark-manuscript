# Score report: evaluator-optimizer / dataset4

Generated: 2026-11-18T19:21:19+0100
Submission: submissions/evaluator-optimizer/dataset4-r4/output
Scorer version: 1.20.0  (rows produced by different versions are not automatically comparable)

## Structural recovery
**Match: 5/7 fields (71.4%)**

- FAIL `n_cmt`: truth=`1` submission=`2`
- FAIL `absorption`: truth=`first_order` submission=`transit`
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
- `cellular_kinetics`: declared **medium**, outcome PASS

Where the declared confidence and the outcome disagree:
- `elimination`: declared **low** and right -- correct but hedged
- `tmdd`: declared **low** and right -- correct but hedged

These are observations, not a score. Formal calibration (is this workflow's confidence trustworthy across runs?) is a v2 metric and needs more than one run to mean anything.
### Declared confidence (base structural axes)
- Structural-axis summary (leaderboard `confidence_struct`, = most hedged of the three below): **low**

- `n_cmt`: declared **medium**, outcome FAIL
- `absorption`: declared **medium**, outcome FAIL
- `residual`: declared **low**, outcome PASS

Where the declared confidence and the outcome disagree:
- `residual`: declared **low** and right -- correct but hedged

## Parameter recovery
Mapping confidence (leaderboard `mapping_confidence`, = most hedged of the per-parameter tags below; excludes MISSING parameters): **label** (set by: theta_cl, theta_vc, omega_etalcl, omega_etalvc, sigma_prop_1, sigma_add_2) -- one family's most-hedged tag can drag the whole row's rating down even when every other family mapped by `label`; the per-parameter `[mapping: ...]` tags below are the row-by-row detail this single figure collapses.

- PASS `theta_cl`: truth=25.3535, est=25.4189 (natural), bias=0.3%  [mapping: label]
- PASS `theta_vc`: truth=112.8247, est=91.4546 (natural), bias=-18.9%  [mapping: label]
- MISSING `theta_ka`: truth=7.4522, MISSING -- no fitted parameter mapped to this truth value
- MISSING `theta_alag1`: truth=0.2144, MISSING -- no fitted parameter mapped to this truth value
- WARN `omega_etalcl`: truth=0.074, est=0.098 (variance), bias=32.5%  [mapping: label]
- FAIL `omega_etalvc`: truth=0.0389, est=0.1244 (variance), bias=219.9%  [mapping: label]
- MISSING `omega_etalka`: truth=2.3798, MISSING -- no fitted parameter mapped to this truth value
- PASS `sigma_prop_1`: truth=0.04, est=0.0335 (variance (SIGMA)), bias=-16.3%  [mapping: label]
- FAIL `sigma_add_2`: truth=1e-04, est=2e-04 (variance (SIGMA)), bias=154.6%  [mapping: label]

## Caveats
- Mapping confidence: parameters above are tagged `[mapping: label|convention|override]` -- `label` is a direct or alias/qualifier match on the row's own `;[LABEL]`, `convention` fell back to the positional table, `override` came from a cached `mapping.yml`. The notes below were NOT scored either way (not counted as PASS/WARN/FAIL, not counted as missing):

- THETA: 2 row(s) are EXTRA (name=Q/VP, label="Q"/"VP"): a recognised parameter family that truth does not contain -- the submission fitted something the simulator did not have. A comment, not a labelling failure; not scored as recovered.
- THETA: 1 labelled row(s) could not be mapped to any truth parameter (name=MTT, label="MTT"). Either truth has no such parameter (the submission fitted something truth does not contain) or the label is not one the mapper recognises. Not scored as either recovered or extra.
- OMEGA: 1 diagonal row(s) could not be mapped to any truth parameter (name=OMEGA(3,3), label="IIV-MTT").

## Fit quality
- Worst |parameter bias|: 219.9%
- Worst RSE: 48.2%
- Worst |ETA shrinkage|: 19.4%
- DV~IPRED: R-squared 0.9345, slope 1.0816
- VPC bin coverage (observed percentile inside the simulated interval): 5th 0.833, median 1, 95th 0.833
- QPC score (prediction-corrected VPC, lower is better): 0.2086


## Operational
- Converged: TRUE
- Covariance step: successful
- Minimization caveat: FALSE
- OFV: -599.4793
- VPC performed: TRUE (3 candidate(s))
- RsNLME runs: 29
- Tokens: 68,942,917 (scope: complete)
- Wall clock: 2685 s
