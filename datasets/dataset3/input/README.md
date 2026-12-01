# dataset3 - Population PK Analysis Dataset

## Compound and indication

An oral small-molecule antitubercular agent. This dataset pools five studies spanning Phase 1
through Phase 3 of its clinical development program.

## Analysis objective

Characterise the population pharmacokinetics by pooling data across the full development
program.

## Study design (`STUDY` column)

| STUDY | Phase | N | Regimen | Sampling |
|---|---|---|---|---|
| 1 | Ph1 SAD | 24 | Single oral dose, 4 ascending-dose cohorts (600/1200/2100/2800 mg) | Dense, 9 timepoints to 24 h |
| 2 | Ph1 MAD | 24 | Oral 600 mg QD x21 days | Dense on Day 1, Day 8, and Day 22 (9 timepoints each) |
| 3 | Ph2 | 60 | Oral 600 mg QD x14 days | Day 1 (4 samples) + Day 7 (3 samples) |
| 4 | Ph3a | 150 | Oral 600 mg QD x84 days | 2 samples at week 2, 2 at week 8 |
| 5 | Ph3b | 150 | Oral 1200 mg QD x84 days | 2 samples at week 2, 2 at week 8 |

## Dataset files

- `dataset3.csv` - analysis-ready dataset (one row per subject-time-event).
- `dps.xlsx` - dataset preparation specification (column definitions, units, coding).

## Columns

`C` (ignore flag, unused), `ID`, `STUDY` (1-5, see table above), `TIME` (hours from each
subject's first dose), `AMT` (dose, mg), `RATE` (unused, oral), `II`/`ADDL` (dosing interval /
additional doses), `EVID` (1=dose, 0=observation), `CMT` (1=depot, 2=central), `DVID`
(analyte id, always 1), `MDV`, `DV` (plasma concentration, mg/L), `AGE` (years), `SEXF`
(0=male, 1=female), `WT` (kg, baseline body weight), `DOSE` (assigned dose level, mg).

## Dataset notes

- Concentrations in mg/L; time in hours relative to each subject's own first dose.
- Actual sampling times are recorded (within +/-10% of each nominal time's local spacing).
- Missing observations are not included (rows dropped, not flagged MDV=1).
- No below-quantification-limit (BLQ) records in this dataset.
- Dose records: EVID=1, CMT=1 (depot); observation records: EVID=0, CMT=2 (central).
