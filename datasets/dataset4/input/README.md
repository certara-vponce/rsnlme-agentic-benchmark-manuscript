# dataset4 - Population PK Analysis Dataset

## Compound and indication

Moxonidine, an oral antihypertensive, in patients with congestive heart failure (CHF).

## Analysis objective

Characterise the population pharmacokinetics of moxonidine after a single oral dose.

## Study design

74 CHF patients, single oral dose of 100 ug (one dose level).

**PK sampling:** 3-8 samples per subject over 0-9 hours post-dose.

**Measured analyte:** plasma moxonidine concentration (ng/mL; DVID 1).

## Dataset files

- `dataset4.csv` - analysis-ready dataset (one row per event). Not stored in this repository: it is built
  from the moxonidine example data in the xpose R package (Karlsson et al., J Pharmacokinet Biopharm
  1998;26(2):207-246) with `Rscript scripts/build_dataset4.R`.
- `dps.xlsx` - dataset preparation specification (column definitions, units, coding).

## Dataset notes

- Concentrations in ng/mL; time in hours relative to the dose.
- No covariates are provided.
- Missing observations are not included (rows dropped, not flagged MDV=1).
- No below-quantification-limit (BLQ) records in this dataset.
- Dose records: EVID=1, CMT=1 (depot); observation records: EVID=0, CMT=2 (central).
- RATE, II and ADDL are unused (single dose).
