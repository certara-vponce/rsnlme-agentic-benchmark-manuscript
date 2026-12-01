---
name: aw-fit-diagnostics
description: Heuristics for judging whether a fitted population-PK model is acceptable on RsNLME — convergence, boundary estimates, condition number, RSE thresholds, ETA/EPS shrinkage, missing standard errors, the GOF/CWRES/ETA panels, and comparing two runs. Load this when summarizing a run and flagging issues, deciding whether a model is acceptable, or troubleshooting a problematic fit. Where each number lives in the engine's output is `aw-rsnlme-execution` §4 and §6.
---

# Fit diagnostics: deciding if a run is acceptable

A run can finish "successfully" and still have serious problems. Use these checks to flag them. Where
each number comes from in the output is `aw-rsnlme-execution` §4 and §6.

> **What these checks cannot see.** Everything below judges whether the optimizer behaved and whether
> the estimates are precise. **None of it detects a solver or data encoding that computed the wrong
> prediction.** A dose that is silently mis-encoded (a bolus fit to an infusion, a compressed `ADDL` dose
> history) gives clean convergence, good RSEs, low shrinkage and a sound condition number — a good fit to
> the wrong system, and every check on this page passes.
>
> So a clean report here is not a statement that the model is right. Where two encodings of one
> system disagree, reconcile them at fixed parameters (`aw-structural-candidate-panel` §5), and read the
> translation record (`<stem>_translation.yaml`, `aw-rsnlme-execution` §1) against the data.

## 1. Convergence

Converged means `aw-rsnlme-execution` §4: `RetCode` 1–3 **and** `usable: yes`. `RetCode` 4 is the
iteration limit (raise `num_iterations` or improve initial estimates); 5+ is divergence, typically a
misspecified or non-identifiable model.

**When re-starting a problematic run, perturb the omega initial values before the theta ones** — omega
initial values move the fit far more than theta initial values, and moving one at a time keeps the cause
attributable (Byon et al., *Population Pharmacokinetic Analysis Guidance*, CPT:PSP appendix). Note also
that the published guidance asks for **≥3 sets of perturbed initial estimates on every model** as
routine protection against local minima; where the fit budget allows only one start per candidate, a
converged run is not evidence of a *global* minimum and should not be described as one.

## 2. BOUNDARY warnings

A final estimate at or within 0.1 % of a bound is a boundary estimate (the driver's lower bound of 0 on
`tvVmax`, `tvKm` and `tvTlag`, or an omega variance at 0).

Treat as a soft failure. Either:
- The parameter wants to go beyond the bound — widen it.
- The parameter is effectively zero/infinity — reparameterize (e.g., remove that eta from `iiv.params`, fix the theta to a value, or simplify the model).

A common case: an omega variance hitting its lower bound of 0. This means the random effect contributes nothing — remove the parameter from `iiv.params` (and its entry in `iiv.values`).

**Caveat on that reading.** A near-zero IIV estimate does not establish that the parameter has no
between-subject variability — it can equally mean the data cannot support estimating it, or that the
variance itself has shrunk on sparse data. Where the ETA is mechanistically expected, the published
guidance prefers **fixing** the variance to deleting the random effect (Byon et al., *Population
Pharmacokinetic Analysis Guidance*, CPT:PSP appendix).

## 3. Condition number

The condition number of the correlation matrix of estimates (`Overall.csv: Condition`) measures parameter identifiability:

| Range | Interpretation |
|---|---|
| < 100 | Well-conditioned. |
| 100–1000 | Moderately ill-conditioned. Acceptable but flag. |
| > 1000 | Ill-conditioned. Likely an identifiability issue — check the parameter correlations for values near ±1. |
| > 10000 | Effectively non-identifiable. Reparameterize. |

If the standard-error step fails entirely (see section 5), the condition number is `NA` and cannot be computed.

A **successful** standard-error step is not itself evidence of a well-identified model. One or more
off-diagonal correlations near ±1 means the model may still be over-parameterized, and a clean covariance
step can be a symptom of having settled in a local minimum rather than a global one (Byon et al.,
*Population Pharmacokinetic Analysis Guidance*, CPT:PSP appendix). Inspect the correlations whatever the
condition number says.

## 4. RSE (Relative Standard Error)

`RSE_i = 100 * SE_i / |estimate_i|`. Thresholds:

| Parameter type | "Good" | "Acceptable" | "Concerning" |
|---|---|---|---|
| Fixed effects (theta) | < 20% | < 30% | > 50% |
| Random effects (omega) | < 30% | < 50% | > 70% |
| Residual error (`CEps`) | < 30% | < 50% | > 70% |

Omega RSEs are reported relative to the **variance**, not the SD — they look larger than you might expect. If reporting RSE on the SD scale (`shrinkage-corrected ω`), divide variance RSE by ~2 as a rough conversion.

A parameter with no standard error — a blank `Stderr` in `theta.csv` — was not estimated precisely enough to report; flag it.

Hessian-derived SEs assume an asymptotic, symmetric sampling distribution. Where a bootstrap is
available, the published guidance prefers bootstrap confidence intervals to the asymptotic RSE for any
parameter-uncertainty statement, since a bootstrap makes no symmetry assumption (Byon et al.,
*Population Pharmacokinetic Analysis Guidance*, CPT:PSP appendix). Stratify such a bootstrap on the
relevant design features (dose, population).

## 5. Missing standard errors

The RsNLME equivalent of a failed covariance step is an all-blank `Stderr` column, which the
plausibility gate flags as unusable (`aw-rsnlme-execution` §4b). A single blank or implausibly large
`Stderr` on an otherwise populated column marks that parameter as poorly identified: check its
correlation with the others and whether it sits at a bound.

When a model converges but has no standard errors, it likely has too many parameters for the data, or
two parameters are nearly perfectly correlated. Do not discard a converged run on this ground alone if
it is `usable: yes` — the point estimates still stand; report it as "no SEs available" rather than as a
failed run (Byon et al., *Population Pharmacokinetic Analysis Guidance*, CPT:PSP appendix).

## 6. ETA shrinkage

η-shrinkage measures how much the individual ETA estimates have been pulled toward zero by the prior:

```
shrinkage(η) = 1 - SD(empirical_η) / SD(model_η)
             = 1 - SD(EBE_η) / sqrt(omega_diag)
```

Thresholds, on the **SD scale** (computed by `rsnlme_diagnostic_tables.R` with the population-SD formula,
which matches the engine's own `omega.csv` figure; `aw-rsnlme-execution` §6):

| Shrinkage | Interpretation |
|---|---|
| < 20% | Low — η is well-informed by the data. Individual fits are reliable. |
| 20–30% | Moderate. Treat individual-fit plots with caution. |
| > 30% | High. The η is mostly prior, not data. Do not interpret individual ETAs; covariate analyses based on EBEs are unreliable. |

**A stricter external line, worth knowing when reading a DV-vs-IPRED plot.** Some published guidance
draws a single cut at 20%: above it, EBE-based diagnostics are treated as uninformative, and it asks
that η-shrinkage be verified < 20% *before* a DV-vs-IPRED plot is used diagnostically at all, since a
sparsely-informed IPRED shrinks onto the observation and manufactures an apparently good fit (Byon et
al., *Population Pharmacokinetic Analysis Guidance*, CPT:PSP appendix). The three bands above remain
this project's interpretation; the point to carry over is that a DV-vs-IPRED plot gets *less*
trustworthy, not more, as shrinkage rises — so state the figure alongside the plot.

A high shrinkage on one ETA but not others is informative: typically means the corresponding parameter is not well-identified per subject (e.g., V2 in a 2-cmt model where the distribution phase is poorly sampled).

For example, a 2-cmt IV run might show ETA shrinkage 11.4%, 10.8%, **24.0%**, 11.5% — the peripheral-volume shrinkage is borderline because the dataset doesn't sample the early distribution phase densely.

## 7. EPS shrinkage

ε-shrinkage measures shrinkage of residuals:

```
shrinkage(ε) = 1 - SD(IWRES) / 1
```

Thresholds:

| Shrinkage | Interpretation |
|---|---|
| < 20% | Low — residual diagnostics are interpretable. |
| 20–30% | Moderate. |
| > 30% | High. Standard goodness-of-fit plots based on individual residuals (IWRES vs IPRED) lose discriminating power. Use CWRES instead. |

Rising ε-shrinkage alone pushes the IWRES distribution away from normality — do not read that
departure as evidence of misspecification.

## 8. Gradient inspection

(Not used.) RsNLME writes no final-gradient file. `Overall.csv`'s `RetCode` and the `usable` flag in
`fit_summary.yaml` carry the optimizer's verdict (§1). A flat objective function shows up instead as a
blank or very large `Stderr` and a high condition number (§3, §5), and the response is the same: the
data cannot inform that parameter, so remove it or fix it rather than reparameterizing around it.

## 8b. Named failure signature: wrong data encoding

A model whose dose or observation columns are mapped wrongly **fits** rather than erroring: flat
convergence, parameters near their initial estimates, a residual error an order of magnitude too large,
or a bolus fit to an infusion. It is an encoding defect, not an identifiability one — no restart fixes
it. Check the translation record and the `fit_summary.yaml` fields (`infusion:`, the column mapping)
against the data (`aw-rsnlme-execution` §1 and §2).

## 9. Putting it together: the "summary card"

When reporting a run, structure the output as:

```
Run: <name>
Status: <SUCCESS | TERMINATED | WARN: ...>
-2LL: <neg2ll>  (N=<n>)
RetCode: <1-3 converged | 4 | 5+>  |  usable: <yes | no>  |  quality_flags: <list>

Parameter         Estimate    RSE%    Notes
<theta label>         ...      ...     <BOUNDARY? near-zero? at upper bound?>
...
omega(i,i)           ...      ...
...
CEps                 ...      ...

Condition number: <x>  (<good/moderate/ill-conditioned>)
ETA shrinkage (SD%): <list per ETA>  <flag any >30%>
EPS shrinkage (SD%): <value>          <flag if >30%>

Flags:
- <e.g. tvKa RSE = 87% — absorption rate poorly determined>
- <e.g. omega(2) shrinkage 42% — individual CL estimates not reliable>
- <e.g. condition number 4500 — possible non-identifiability>
```

If `Flags:` is empty, the run is clean. If multiple flags fire, the model needs work before it's interpretable.

## 10. Comparing two runs

When comparing two candidates:

- **Δ-2LL (ΔOFV)** is the headline number, and only comparable within the engine and within the same likelihood (an M3 fit's -2LL is not comparable with a non-M3 fit's, `aw-rsnlme-execution` §2). Negative Δ-2LL means run B has better fit than run A.
  - For nested models, ΔOFV is approximately χ² distributed with df = difference in number of estimated parameters. Significance thresholds: ΔOFV = 3.84 (p=0.05, 1 df), 5.99 (2 df), 7.81 (3 df), 10.83 (p=0.001, 1 df).
  - For non-nested models, ΔOFV is descriptive only — pair with AIC/BIC.
  - **Treat a result just past the threshold as suggestive, not decisive.** The likelihood-ratio
    test's actual Type I error rate is estimation-method-dependent and can be inflated, so
    the nominal p-value overstates the evidence; some published guidance therefore declines to attach
    a p-value to a ΔOFV at all and uses ΔOFV > 10 per added parameter instead (Byon et al.,
    *Population Pharmacokinetic Analysis Guidance*, CPT:PSP appendix). The χ² thresholds above remain
    this project's criterion — pair a marginal result with the identifiability evidence rather than
    resting on the threshold alone. **When the two conventions disagree on which model to keep, see
    `aw-structural-candidate-panel` §6 ("two coherent stopping points"):** the more elaborate
    model wins only if the parameters it adds are themselves well determined. A run that treated the
    two as interchangeable and picked the permissive one lost two structural axes.
  - **Adding or dropping an ETA is not an ordinary LRT.** The null hypothesis puts the variance on the
    boundary of the parameter space, so the χ² reference distribution is conservative and the Type I
    error inflated — badly so when several random effects are added at once on thin data. Never add or
    remove an ETA on ΔOFV alone; pair it with RSE, shrinkage and identifiability evidence (same
    source).
- **Parameter shifts** — flag any parameter that changes by > 50% (could indicate structural change worth investigating).
- **Flag changes** — a flag that fires in B but not A (or vice versa) is more informative than the raw ΔOFV in many cases.

## 11. Visual diagnostics (GOF / CWRES / ETA panels)

Sections 1–10 are all numeric summaries — margins, thresholds, single numbers. A candidate can pass every one of them and still show a **pattern** in the residuals or ETAs that no summary statistic surfaces. Render the three panels from the candidate's `residuals.csv` and `Eta.csv` (read through `submissions/scripts/rsnlme_diagnostic_tables.R`, `aw-rsnlme-execution` §6) and actually look at them (`Read` the PNGs) before deciding accept/revise or picking a winner — visual diagnostics **complement** the numeric table above, they don't replace it.

**DV vs PRED / IPRED scatter.** Points should scatter evenly around the identity line across the whole concentration range. A systematic bow or curve away from the line at high or low concentrations means the error model or structural model is misspecified in that region (e.g. proportional error assumed but an additive floor is visible at low DV). IPRED should hug the line tighter than PRED — if they look equally scattered, ETA shrinkage is likely high (§6) and the individual fit isn't adding information.

**CWRES vs TIME "funnel" shape.** Residual spread that widens or narrows systematically over time means the **residual-error model's variance structure** is wrong for that time range (e.g. proportional error assumed, but the absolute residual spread grows with concentration rather than shrinking) — reconsider additive vs proportional vs combined.

**CWRES vs PRED trend.** A slope, U-shape, or systematic sign flip — rather than a random cloud around 0 — is the classic tell for **structural** misspecification, not residual-error misspecification. A wrong compartment count or wrong absorption/elimination shape shows up here even when CWRES vs TIME looks clean. This is the key distinction between the two CWRES panels: TIME → residual-error model; PRED → structural model.

**Caveat — a positive CWRES trend confined to the terminal phase is ambiguous.** Under-weighted low
concentrations (a missing additive error component) give systematically positive terminal residuals,
the same signature as a missing disposition compartment. OFV cannot separate the two: both add
parameters that absorb the same misfit. Fit a combined-error candidate before or alongside the extra
compartment, and do not treat ΔOFV as discriminating between them.

**CWRES magnitude.** Points routinely outside ±4–6 in clusters (not just occasional outliers) — flag as a poor fit regardless of what OFV says. OFV can look acceptable while a whole subset of the data is systematically off.

**ETA distribution — bimodality or multiple visible clusters.** Suggests either a missing categorical covariate that splits the population (genotype, formulation, etc.), or — rarer — a genuine mixture population a single-peak IIV distribution can't express. Do not "fix" this by adding IIV magnitude; it's a structural/covariate signal, not a variance-tuning one.

**ETA distribution — visibly skewed or truncated at one side.** Often means the parameter's distributional assumption (log-normal, etc.) is wrong for that parameter, or the parameter is hitting a boundary for a subset of subjects — cross-check against BOUNDARY warnings (§2).

**Reading a shrunk ETA's histogram.** When the annotated shrinkage % for that ETA is > 30% (§6), the histogram is mostly showing the *prior*, not the data. Do not read shape features (bimodality, skew) from a high-shrinkage ETA's panel as if they were data-driven findings — note the shrinkage caveat explicitly whenever citing that panel. An ETA panel labeled "(shrinkage: n/a)" means no shrinkage value was found, not zero shrinkage — treat it the same as a high-shrinkage caveat until confirmed otherwise.

The remaining rules in this section follow Byon et al., *Population Pharmacokinetic Analysis Guidance*
(CPT:PSP appendix).

**Residual panels take precedence over concordance panels.** DV-vs-PRED/IPRED shows *that* there is a
discrepancy; the residual panels show *where* and *of what kind*. Weight the residual panels more
heavily when judging adequacy.

**|IWRES| vs IPRED is the dedicated constant-variance check.** With a smooth added, a horizontal
(zero-slope) line across the IPRED range means the residual-error variance assumption holds; a sloping
smooth implicates the **residual-error** model specifically — which separates it cleanly from
CWRES-vs-PRED above, which implicates the structural model.

**Prefer CWRES to WRES.** WRES is computed from the FO approximation even on a FOCE run, so it
routinely shows misspecification that is not there.

**Plot residuals against both time axes.** Time-after-dose and study time answer different questions;
on a long-duration profile also try log(time), and on intensive multiple-dose sampling plot one dosing
interval at a time against TAD rather than pooling intervals.

**Histogram / QQ of CWRES and IWRES.** Both should be unimodal and symmetric about zero; asymmetry
usually shows more clearly in the CWRES histogram. As ε-shrinkage rises the IWRES distribution departs
from normality for that reason alone — check §7 before calling it misspecification.

**Outlier definition.** Take |CWRES| > 6 as the working definition of an outlying observation. An
outlier is *influential* only if refitting without it moves a key fixed effect by more than 20% — that
sensitivity refit, not the residual magnitude, is what could justify exclusion. Keep outliers in
throughout model building and revisit them only on the final model, documenting any exclusion.

**Stratify the panels by the design.** Pooled panels mask lack-of-fit specific to one dose level,
cohort or study; stratify (or at least colour) by dose/regimen, and by time window when the half-life
is long relative to the sampling span.

**Panels show only the non-censored records.** On a dataset with substantial BLQ or dropped
observations, a clean-looking panel is partly a selection effect — state the censoring rate alongside
any GOF conclusion.

**ETA mean.** An ETA whose mean is clearly different from zero on a key parameter is not centred —
investigate it rather than noting it and moving on.

**Putting it in the decision.** These panels are the *first* thing to weigh, ahead of whether
minimization succeeded and the RSEs, and ahead of the OFV/AIC/BIC ranking. A candidate that wins on
OFV/AIC/BIC but shows a CWRES-vs-PRED trend or ETA bimodality the alternatives don't have is not
disqualified — but say so explicitly in the comparison (§9's `Flags:` list, or the
structural-candidate-panel's ranking table), rather than silently picking the OFV winner. Their most
useful role is forward-looking: a named pattern on this candidate is the best evidence for what the
next one should change, so read them while there is still budget to act on them.
