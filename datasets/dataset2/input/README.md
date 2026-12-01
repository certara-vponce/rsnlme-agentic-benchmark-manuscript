# dataset2 - Population PK Analysis Dataset

## Compound and indication

Compound BNA-003 is a monoclonal antibody under development administered by
**intravenous (IV) bolus** injection. This dataset supports characterisation of its
disposition pharmacokinetics following a single dose across an ascending-dose range.

## Analysis objective

Characterise the population pharmacokinetics (PK) of BNA-003 after a single IV dose in healthy
adult volunteers using a non-linear mixed effects (NLME) modelling approach. Estimate typical
values and between-subject variability for the key PK parameters, and **assess dose
proportionality** of exposure across the studied dose range. Evaluate the influence of available
subject-level covariates on PK.

## Study design

Phase 1, single ascending dose (SAD) study in 40 healthy adult volunteers, in 5
dose cohorts of 8 subjects.

**Dosing:** single IV bolus at one of 1, 3, 10, 30, 100 mg (one dose level per subject).

**PK sampling schedule (nominal times, days post-dose):**
- 0.042, 0.25, 0.5, 1, 2, 4, 7, 10, 14, 21, 28, 35, 42, 56.

**Covariates collected:** body weight (WT, kg), age (AGE, years),
sex (SEXF; 0 = male, 1 = female).

## Dataset files

- `dataset2.csv` - analysis-ready dataset (one row per event).
- `dps.xlsx`     - dataset preparation specification (column definitions, units, coding).

## Dataset notes

- Concentrations in mg/L; time in days relative to the dose.
- Actual sampling times are recorded (within +/-10% of nominal).
- No below-quantification-limit (BLQ) records in this dataset.
- Missing observations are not included (rows dropped, not flagged MDV=1).
- Dose records: EVID=1, CMT=1 (central - IV bolus, no depot); single dose (ADDL/II unused).
- Observation records: EVID=0, CMT=1 (central), DV = plasma concentration (mg/L).
- AMT varies by subject (ascending dose cohorts); RATE is unused (bolus): '.' on all records.
