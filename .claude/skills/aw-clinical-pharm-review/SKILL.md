---
name: aw-clinical-pharm-review
description: Clinical-pharmacology review of a fitted population-PK model's covariate structure and parameter values against what is known about similar molecules. Load this when reviewing a candidate spec and its fit to judge whether covariates make mechanistic sense, whether reference values are plausible for the drug class (small molecule, mAb, oncology agent, pediatric population), and whether important covariates are missing. Asks "does this make pharmacological sense for the molecule?"
---

# Clinical-pharmacology review

This is the clinical-pharmacologist lens. It does not check spec syntax or estimation mechanics — those belong to `aw-rsnlme-execution` and `aw-fit-diagnostics`. The questions answered here are:

- Are the parameter values plausible for the drug's molecular class and route?
- Are the covariates that are *included* mechanistically defensible?
- Are the covariates that should be there but *aren't* a problem?
- Do effect sizes look clinically meaningful, or are they noise dressed up in p-values?

The review is grounded in published pop-PK precedent for the major molecule classes the user works with.

## 0. Identifying the molecule

Before any class-specific check runs, the reviewer needs to know what kind of molecule it's looking at. The resolution chain below tries each source until enough context is available — and **never blocks the review**. If everything fails, the review still runs with a "class unknown" mode that skips class-specific sections rather than firing them wrongly.

### 0.1 Resolution order

Walk this list top to bottom; stop at the first source that yields useful info, then continue down only to fill gaps.

1. **`drug.yml` sidecar in the run's analysis dir** (e.g., `submissions/<arch>/<run-id>-r<N>/analysis/drug.yml`). Read it first — explicit, persistent, no per-invocation cost. See `aw-submission-output` §7 for the schema and where it goes.
2. **The spec and dataset README** — the candidate `<tag>.yaml` comments or `input/README.md` may name the drug or class. Parse for any token that looks like a drug name.
3. **Web lookup** — when a drug *name* is known (from `drug.yml` or the README) but `class`/`route`/`elimination`/typical-PK values are missing, run a `WebSearch` (or `WebFetch` on a known page, only if web access is permitted) with a query like `<drug-name> population pharmacokinetics clearance volume covariates`. Extract: drug class, primary route, elimination pathway (renal/hepatic %), polymorphic enzymes if any, typical reported CL/V/half-life, key covariates from published pop-PK models. **Cache results back to `drug.yml`** in the run dir so future reviews don't re-fetch.
4. **Inference from the model and dataset** — works even with no name:
   - CL units (L/h vs L/day) and CL magnitude → small molecule (L/h, 0.1–100) vs mAb (L/day, 0.1–0.5).
   - V1 / Vss magnitude → mAb (3–7 L) vs small molecule (30–500 L).
   - Half-life (from CL/V) → mAb (1–4 weeks) vs small molecule (hours).
   - Structure → target-mediated or saturable elimination is typical of mAbs; transit absorption is more common for oral small molecules.
   - Dataset clues — TIME units, DOSE magnitude, sampling cadence (hourly vs weekly).
5. **Ask the user once** — only after the above. Lead with the best inferred guess so the question is "confirm or override?" not "what is this?". Example: *"Inferred drug class: small molecule, IV (CL≈4 L/h, V1≈10 L, 2-cmt). Confirm or override [small-molecule | mab | onco-sm | onco-mab | peds | other]?"* If the user provides info, write it to `drug.yml` for next time.

### 0.2 `drug.yml` schema

See `aw-submission-output` §7 for the full schema and file location. The reviewer treats missing
fields as "fetch or infer" — nothing here is mandatory.

### 0.3 Graceful degradation when class is unknown

If after all sources the class is still unknown, the review **still runs** with these modifications:

- §1 reference table — report the estimate against *all* class ranges and note which one fits best. Surface as `[INFO]` not `[ISSUE]`.
- §2 high-value covariates — keep universal checks (body weight, age, sex). Mark class-specific items (ADA for mAb, tumor size for oncology) as `[INFO] skipped — drug class unknown`.
- §3 mAb specifics, §4 oncology specifics, §5 pediatric specifics — skip entirely with a one-line `[INFO] section skipped — class not identified` placeholder.
- §6 covariate-selection principles — run normally (these are class-agnostic).
- §7 red-flag punch list — run universal items (CL/V units, F1 for IV, OMEGA scale); skip class-specific ones (mAb half-life, no-renal-on-renal-drug) with `[INFO]`.

At the end of the review, append one line:
> *To enable class-specific checks, add `submissions/<arch>/<run-id>-r<N>/analysis/drug.yml` with at minimum `name:` or `class:`.*

### 0.4 Web-lookup query patterns

When falling through to web lookup, use queries like:

- `"<drug-name>" population pharmacokinetics` — finds pop-PK papers.
- `"<drug-name>" clearance volume distribution covariates` — extracts parameter values.
- `"<drug-name>" mechanism elimination metabolism` — fills in elimination pathway.
- `"<drug-name>" monoclonal antibody OR small molecule` — disambiguates class.

Prefer FDA label / EMA SmPC / published pop-PK reviews (Clin Pharmacokinet, CPT:PSP, J PKPD) over secondary sources. Extract only the structured fields needed for §1 (class, CL, V, half-life, route, elimination); ignore everything else. Write the extracted fields to `drug.yml`. If web lookup returns nothing useful or fails (offline, rate-limited, no clear match), fall through to inference + ask.

## 1. Drug-class reference table

Typical adult PK ranges. Use as sanity bounds when reading initial estimates (the spec's `initial_estimates`) and final estimates (`theta.csv`).

| Class | CL | V (total or V1) | Half-life | Typical structural model |
|---|---|---|---|---|
| Small molecule, oral | 5–100 L/h | 50–500 L | 2–24 h | 1- or 2-cmt oral |
| Small molecule, IV | 5–100 L/h | 30–300 L | 2–24 h | 1- or 2-cmt IV |
| Small molecule, high extraction | up to ~90 L/h | 50–300 L | 2–6 h | Hepatic-flow limited |
| mAb / Fc-fusion (linear) | 0.1–0.5 L/day | 3–7 L | 1–4 weeks | 2-cmt IV |
| mAb with TMDD | nonlinear, dose-dependent | 3–7 L | dose-dependent | 2-cmt + Michaelis-Menten or QSS-TMDD |
| Oncology small molecule | 5–100 L/h | 50–500 L | 12–48 h | 2-cmt IV/oral, often nonlinear at high dose |
| Oncology mAb (checkpoint inhibitor type) | 0.2–0.5 L/day | 4–8 L | 2–3 weeks | 2-cmt IV ± tumor-size/disease covariate |
| Pediatric (any class) | scale by allometry + maturation | scale by allometry | age-dependent | adult model + maturation function |

If the final `tvCl` is 0.3 L/day and the molecule is a small molecule, something is wrong (units, structural mismatch, or dataset error). If `tvCl` is 50 L/h on an mAb, also wrong. Flag mismatches.

For each class, the high-value covariates to expect are summarized below.

## 2. High-value covariates — the checklist

Per drug class, this is the list a clinical pharmacologist mentally runs through when seeing a candidate model. Missing items don't mean the model is wrong, but their absence should be deliberate (the modeler thought about it and decided it wasn't needed for *this* drug), not an oversight.

### Body weight / body size
- **Allometric scaling: 0.75 on CL, 1.0 on V.** Near-universal for small molecules and mAbs in mixed-population data. Fixing the CL exponent at 0.75 and the V exponent at 1.0 is the standard practice.
- Flag if absent in a dataset that spans a wide weight range (e.g., > 50% range around the median) or that mixes pediatrics with adults.
- For narrow-weight adult-only datasets (e.g., 60–90 kg), absence is acceptable but worth noting.
- BSA, lean body mass, or fat-free mass are alternatives — flag if BSA is used on a small molecule (less defensible than WT) without justification; flag missing FFM/LBM if the drug is highly lipophilic and the population includes obese subjects.

### Renal function
- **Required when ≥ 30% of drug is renally excreted unchanged.** CrCL (Cockcroft-Gault), eGFR (CKD-EPI or MDRD), or measured GFR.
- Typical parameterization: `TVCL = tvCl * (CrCL/90)^beta` with exponent around 0.5–1.0, or piecewise by renal-function category.
- Flag missing renal covariate if you know (or the dataset README implies) the drug is renally cleared.
- Flag if the dataset has wide CrCL range (e.g., 30–150 mL/min) but no renal covariate.

### Hepatic function
- **For drugs with substantial hepatic metabolism** (most CYP substrates, UGT substrates, drugs with high extraction).
- Common covariates: bilirubin, AST/ALT, albumin, prothrombin time/INR, Child-Pugh category (A/B/C as categorical CL multipliers).
- Flag if the dataset includes hepatically impaired subjects (Child-Pugh B or C, or elevated bilirubin) but no hepatic covariate is tested.

### Age
- Usually a *confounder* with weight and organ function, not an independent driver. A standalone age effect on CL in adults often disappears when CrCL is added.
- **Meaningful in pediatrics** (maturation, see §5) and in elderly (declining organ function).
- Flag a standalone age effect retained in an adult model without exploring whether it's a CrCL surrogate.

### Sex
- Small effects typical (often < 15%). Often a confounder for body-size or fat distribution.
- Flag a sex effect > 30% retained without a mechanistic story — usually means a confounder wasn't adjusted for.

### Race / ethnicity / genotype
- Meaningful for drugs metabolized by polymorphic enzymes: **CYP2D6** (codeine, tamoxifen, atomoxetine), **CYP2C19** (clopidogrel, voriconazole, PPIs), **CYP2C9** (warfarin, phenytoin), **UGT1A1** (irinotecan, raltegravir), **NAT2** (isoniazid).
- For mAbs, race effects are usually small and likely confounded with body weight.
- Flag a race/ethnicity covariate retained without genotype data or mechanistic justification.

### Protein binding / albumin
- V effect for highly protein-bound drugs (free fraction > 95% bound).
- Albumin is the routine covariate for acidic drugs; α1-acid glycoprotein for basic drugs (e.g., lidocaine, propranolol).
- Flag missing albumin covariate on a drug with > 95% protein binding.

### Concomitant medications (DDI covariates)
- Binary on/off, or AUC-ratio-based, for known CYP inducers (rifampin, carbamazepine, phenytoin) and inhibitors (ketoconazole, ritonavir, clarithromycin).
- Transporter inhibitors (cyclosporine on OATP, rifampin on OATP1B) for transporter-cleared drugs.
- Flag if the dataset includes concomitant strong inducers/inhibitors but no DDI covariate.

### Disease state
- Oncology: advanced cancer often → lower CL than healthy volunteers (cachexia, organ-function decline).
- Inflammation: high CRP/IL-6 → suppressed CYP3A activity (relevant for some mAbs and for CYP3A-cleared small molecules).
- Flag a healthy-volunteer model applied uncritically to a patient dataset.

### ADA status (mAb-specific)
- ADA-positive subjects often show higher CL (immune clearance) and shorter half-life.
- Parameterize as a time-varying binary covariate, or stratify ADA+/ADA− subjects.
- Flag missing ADA covariate on an mAb model when ADA data exist.

## 3. Monoclonal antibody specifics

mAbs differ from small molecules in ways that change the review:

- **Linear vs target-mediated (TMDD).** If the molecule binds a target with appreciable abundance, expect dose- or concentration-dependent CL at low concentrations. Flag a purely linear mAb model when:
  - Low-dose data show faster apparent clearance than high-dose data, or
  - The target is known to be expressed at high copy number (e.g., soluble cytokine, abundant surface receptor).
- TMDD parameterizations to expect: full TMDD (Mager-Jusko), quasi-steady-state (QSS), Michaelis-Menten approximation. The full TMDD model needs target turnover data; QSS/MM are the common practical choices.
- **Body-weight effect on CL** is typically present but often shallower than 0.75 — published estimates cluster around 0.4–0.8. Flag a fixed 0.75 exponent on a large mAb dataset where the exponent could be estimated.
- **FcRn-mediated recycling → long half-life.** An IgG with predicted half-life < 7 days suggests either non-IgG architecture (e.g., scFv, BiTE) or ADA. Flag short half-life on a stated IgG.
- **V scale**: V1 around 3–5 L (vascular volume); Vss around 6–9 L (vascular + interstitial). Flag V > 15 L on an mAb — likely a units or dataset error.
- Reference pop-PK models in the literature: tocilizumab, pembrolizumab, nivolumab, trastuzumab, infliximab. When asked "is this estimate reasonable for an mAb?", these are the comparators.

## 4. Oncology drug specifics

- **Disease state on CL** — advanced cancer often slows CL (cachexia, reduced hepatic blood flow, inflammation suppressing CYP3A). Common parameterization: ECOG status (0/1 vs ≥ 2) as a binary CL multiplier, or albumin as a continuous proxy for nutritional status.
- **Tumor size as a covariate on CL** has precedent for checkpoint inhibitors (pembrolizumab, nivolumab). Tumor burden ↑ → mAb CL ↑.
- **Nonlinear PK at high doses.** Saturable metabolism (small molecules) or saturable target binding (mAbs). Flag a linear model used over a > 10-fold dose range without justification.
- **Time-varying CL** observed for some checkpoint inhibitors (CL decreases over treatment as disease responds). Hard to fit but worth flagging if the dataset has > 6 months of follow-up.
- **Concomitant chemotherapy** — typically a binary covariate on CL or V; sometimes part of a stratified model.
- **Anti-cancer mAb references**: trastuzumab (HER2), bevacizumab (VEGF), pembrolizumab (PD-1), nivolumab (PD-1), atezolizumab (PD-L1), cetuximab (EGFR).

## 5. Pediatric / special-population specifics

- **Allometric scaling alone is insufficient below 2 years of age.** Add a maturation function on CL — typically a sigmoidal Hill function on postmenstrual age (PMA):
  ```
  MF = PMA**Hill / (TM50**Hill + PMA**Hill)
  TVCL = tvCl * (WT/70)^0.75 * MF
  ```
  Hill exponent and TM50 (PMA at half-maximal) are sometimes fixed from the Anderson & Holford reference values. Flag pediatric models with WT but no maturation.
- **Renal maturation:** GFR (mL/min/1.73m²) ≈ 10 at term birth, rising to adult values (~100) by 1–2 years of age. For renally cleared drugs in neonates/infants, this is essential.
- **Hepatic impairment categorical:** Child-Pugh A / B / C as discrete CL multipliers (e.g., A = 1.0 [reference], B = 0.7, C = 0.4). Flag continuous bilirubin/albumin used as the sole hepatic covariate on a clearly Child-Pugh-stratified dataset.
- **Pregnancy:** both V (plasma volume ↑, body water ↑) and CL (renal blood flow ↑, CYP3A4 ↑, CYP2D6 ↑, CYP1A2 ↓) change. Trimester-specific covariates are appropriate.
- **Geriatric:** typically captured by CrCL + WT; standalone age effect is usually a confounder.
- References: Anderson & Holford 2008/2009 maturation models; FDA/EMA pediatric guidance documents; Holford 2013 "Wright/Pediatrics" review.

## 6. Covariate selection — first principles

These are clinical-pharmacology *philosophy* checks, distinct from the statistical mechanics.

- **Pre-specify covariates of mechanistic interest.** A clinical pharmacologist starts from "what's the drug's elimination pathway?" and "what's the target population?", then writes down the candidate covariates before touching the dataset. Flag a model with a covariate set that looks data-mined (e.g., 6 covariates, no stated rationale).
- **Effect size matters more than statistical significance.** ΔOFV −3.84 (p=0.05) on a 5% PK effect is regulatory noise — not worth the model complexity. The threshold for clinical relevance is typically a 20–30% change in exposure at the covariate extremes.
- **Forward inclusion / backward elimination thresholds** (e.g., −3.84 / +10.83) are *statistical* gates; the clinical-relevance gate is separate. Report the effect-size table (e.g., "CL is 28% lower at CrCL = 30 vs 90 mL/min") alongside the ΔOFV.
- **Read the confidence interval, not just the point estimate.** Three cases, and they lead to
  different conclusions (Byon et al., *Population Pharmacokinetic Analysis Guidance*, CPT:PSP
  appendix): a **narrow** CI **including** the null → the data actively do not support an effect; a
  **narrow** CI **excluding** the null → the data support an effect; a **wide** CI **excluding** the
  null → there is an effect but the data cannot size it. "Narrow" and "wide" are judged against what
  would be clinically relevant for that parameter, not against a fixed width. Say which of the three
  applies — including for covariates concluded to have no effect, since "no effect" and "no
  information" are different findings and only the first supports a labelling statement.
- **Avoid post-hoc fishing.** If a covariate's effect is dominated by 2–3 outlying subjects, it's not a stable finding.
- **Don't use sex as a covariate proxy for body-size variation.** Add WT first; if a sex effect remains, then investigate.

## 7. Red flags — clinical-pharmacology side

Quick punch list:

- [ ] Allometric V exponent estimated (not fixed at 1.0) without strong reason.
- [ ] Allometric CL exponent estimated and outside 0.5–1.0 — implausible, likely confounded.
- [ ] Sex effect > 30% retained without mechanism — confounder for body-size or organ-function.
- [ ] No body-weight scaling in a dataset that includes pediatrics or wide-range adults.
- [ ] No maturation function in a model that includes children < 2 years.
- [ ] No renal covariate when the drug is known to be > 30% renally cleared.
- [ ] No hepatic covariate when the dataset includes hepatically impaired subjects.
- [ ] No ADA covariate on an mAb model with known immunogenicity data.
- [ ] Linear mAb model when TMDD is plausible (low-dose data, high-abundance target).
- [ ] Bioavailability not fixed at 1 for IV-only dataset.
- [ ] CL estimate > 100 L/h on an mAb (units error) or < 1 L/h on a small molecule (units error or dataset issue).
- [ ] Half-life estimate < 7 days on a stated IgG mAb.
- [ ] Covariate retained with effect size < 20% at the dataset extremes (clinically irrelevant).
- [ ] Race/genotype covariate without supporting genotype data or polymorphic-enzyme mechanism.

## 8. Output format

Emit the clinical section as:

```
== Clinical-pharmacology review ==
[OK]    <one-line finding>
[OK]    <one-line finding>
[WARN]  <finding> — <recommendation>
[ISSUE] <finding> — <recommendation>
...
```

Severity tags:
- `[OK]` — covariate is present and plausible, or absence is acceptable for this drug/population.
- `[WARN]` — defensible but worth discussion (e.g., allometric exponent estimated when fixing is conventional).
- `[ISSUE]` — likely missing important mechanism (e.g., no renal covariate on a renally-cleared drug) or an implausible value (e.g., CL 100× outside class range).

Where possible, cite the comparator molecule or class precedent in one phrase: "trastuzumab pop-PK has CL ~0.2 L/day with WT 0.75 — this estimate of 0.3 is in range". When a recommendation is to add a covariate, name the data column needed ("would need CrCL or eGFR in the dataset").

Group `[ISSUE]` first, then `[WARN]`, then `[OK]`. If `[ISSUE]` is empty, lead with "Covariate structure is clinically defensible for the stated drug class."
