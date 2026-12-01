# dataset1 — Population PK Analysis Dataset

## Compound and indication

Compound ANA-001 is a small-molecule agent under development administered by
**intravenous (IV) bolus** injection. This dataset supports characterisation of its
disposition pharmacokinetics after multiple IV doses.

## Analysis objective

Characterise the population pharmacokinetics (PK) of ANA-001 after multiple IV bolus doses in
healthy adult volunteers using a non-linear mixed effects (NLME) modelling approach.
Estimate typical values and between-subject variability for the key PK parameters.
Evaluate the influence of available subject-level covariates on PK.

## Study design

Phase 1, multiple ascending dose (MAD) study in 40 healthy adult volunteers.

**Dosing:** 250 mg IV bolus, once daily (every 24 h), 7 consecutive doses.

**PK sampling schedule (nominal times):**
- Day 1 (rich): 0.083, 0.25, 0.5, 1, 2, 4, 6, 8, 12, 24 h post-dose.
- Days 2–7 (trough): pre-dose (48, 72, 96, 120, 144, 168 h post first dose).

**Covariates collected:** body weight (WT, kg), age (AGE, years),
sex (SEXF; 0 = male, 1 = female).

## Dataset files

- `dataset1.csv` — analysis-ready dataset (one row per event).
- `dps.xlsx`     — dataset preparation specification (column definitions, units, coding).

## Dataset notes

- Concentrations in mg/L; time in hours relative to the first dose.
- Actual sampling times are recorded; deviations from nominal scale with the local sampling interval, and pre-dose (trough) samples deviate only into the pre-dose window.
- No below-quantification-limit (BLQ) records in this dataset.
- Missing observations are not included (rows dropped, not flagged MDV=1).
- Dose records: EVID=1, CMT=1 (central — IV bolus, no depot), ADDL and II on first dose record only.
- Observation records: EVID=0, CMT=1 (central), DV = plasma concentration (mg/L).
- RATE is unused (bolus dosing): '.' on all records.
