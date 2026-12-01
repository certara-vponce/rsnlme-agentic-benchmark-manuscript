# Self-assessment: single-react / dataset1-r2

All axes PASSed: structural 7/7 and parameters 5/0/0 (worst |bias| 12.4%, on OMEGA(CL)). There are no WARN or FAIL entries to classify.

Calibration note (not a miss): `elimination` and `tmdd` were declared **low** and turned out right, so the scorer reports them as "correct but hedged".

The low rating reflected the evidence available at decision time. Pure Michaelis-Menten won on −2LL (Δ4.4) and AIC (Δ2.4), and lost on BIC (Δ2.0) and identifiability (Km 51 mg/L, above the observed range; RSE 56–62%). The EDA saw concave day-1 curvature in 29/40 subjects, and with a single dose level dose-proportionality could not be tested.

A `medium` rating would arguably have been equally defensible. On this design the hedge is a `data_limitation` (single dose level), not a workflow defect.
