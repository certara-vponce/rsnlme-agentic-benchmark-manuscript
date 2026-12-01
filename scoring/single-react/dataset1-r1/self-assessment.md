# Self-assessment: single-react / dataset1-r1

**All axes PASS** — structural 7/7, parameters 5 PASS / 0 WARN / 0 FAIL / 0 UNSCORED (worst |bias| 12.3 %, on ω²(Cl)). No WARN/FAIL entries to classify.

Calibration note (not a miss): `elimination` was declared **low** and was right, which the scorer calls "correct but hedged". The hedge was deliberate. The design has a single dose level, and the one probe on that axis (parallel linear + MM, `1cmt-iv-linmm-prop`) cleared χ² marginally (ΔOFV −6.45, 2 df) with unidentifiable Vmax/Km. So at decision time the data could not separate linear from saturable elimination. That limits the design rather than the workflow (`data_limitation`), and `low` was the accurate statement of the evidence.
