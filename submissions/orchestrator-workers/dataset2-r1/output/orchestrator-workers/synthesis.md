# Coordinator synthesis — orchestrator-workers / dataset2 / RsNLME (dataset2-r1)

## Decomposition actually executed

| Stage | Worker(s) | Output |
|---|---|---|
| EDA | 1 tool-using EDA worker | `analysis/eda_notes.md` (+ 21 PNGs, `eda-report.html`), triggers T1–T9 |
| Structure proposal | 1 text-only proposer | `analysis/proposals.md`: A–D + conditional E |
| Fit (wave 1) | 4 fitters in parallel | A, B, C, D |
| Diagnose + confirm | 3 diagnostics + 3 §5a fitters in parallel | A, C, D diagnosed; A, C, D perturbed starts |
| Extensions | 3 fitters | E (2-cmt+MM), F (Cl–V block), D on nominal time (§2.6) |
| Nominal-time panel | 6 fitters | A', C', E', E'-pert, D'-pert, G' |
| Probes | 2 fitters | H (combined error), I (high-Km start) |
| Final choice | 1 diagnostics worker with 1000-rep VPC + QPC | D' |
| Selection review (step 4a) | 1 text-only reviewer | assumptions list (below) |
| Review follow-ups | 3 fitters | J (2-cmt+MM mAb start), G'-pert, H-v2 (died pre-iteration 0) |

25 worker dispatches + 1 review. 20 of 30 estimation runs.

## Data-integrity decision (pre-registered)

The EDA localised a time-axis defect: concentrations sit on the nominal sampling grid while the
recorded TIME carries ±10 % jitter that does not track them (coefficient 0.02, 95 % CI −0.42 to 0.46
vs 1.0 expected). Before the nominal-time fit returned, the coordinator recorded
(`analysis/data_policy_decision.md`) that the primary submission would be the selected structure on
the record set re-timed to nominal times, with the actual-TIME fit as sensitivity. The nominal-time
fit then dropped −2LL by 151 on the same 520 DVs, lowered the proportional SD from 0.251 to 0.213,
removed the late-vs-early residual-variance inflation that had fired T7 on every actual-TIME fit, and
halved the Vmax/Km RSEs.

## Selection rationale (step 6, re-run once after the review)

D' — 1-cmt IV, parallel linear + Michaelis-Menten elimination, natural-scale proportional error,
diagonal IIV on CL and V, nominal-time record set — is selected. On the **elimination** axis the
saturable path is decisive on both record sets (Δ−2LL 107.8 on actual TIME, 158.5 on nominal, 2 df),
it removes most of the linear model's dose-ordered CWRES/ETA-CL signature, and Vmax/Km are determined
(RSE 21/26 %) and reproduced from a 100-fold higher Km start (I) and a perturbed start. On
**compartments**, 2-cmt was fitted five times (linear; +MM on both record sets; three starts) and
never gained more than 4.97 for 2 df — and the mAb-typical start (J) gained 0.12 with V2 collapsing
from 2.5 to 0.025 L. On the **error model**, natural proportional beats its log-additive twin by 12.2
and 21.6 Jacobian-corrected −2LL at equal parameter count; the low-concentration stratum is not
compressed (T8 not fired). On **IIV**, a Cl–V covariance (Δ 0.001) and IIV on Km (Δ 2.77, confirmed,
58 % shrinkage on the added eta) were not adopted — the latter clears the 2.71 boundary-mixture value
by 0.06 but fails §6's rule that added complexity must itself be identifiable. Visual flags on the
winner: DV-vs-PRED bows above identity above ~25 mg/L; 100 mg mean CWRES positive in every window.
VPC flags: 100 mg median above simulation in all 13 bins, 1 mg below; QPC 0.293 (pen_interval),
cov_p50 0.923. No alternative carried a usable fit without this signature, so it is disclosed, not
used to change the choice.

## Step 4a selection review — assumptions not fitted or measured, and what was done

| # | Assumption (axis) | Single fit? | Action |
|---|---|---|---|
| A1 | 1-cmt adequate — but all 2-cmt fits degenerate (n_cmt) | yes | **Fitted J** (mAb-typical start): Δ 0.12, V2 → 0.025 L, cond 2e5. Still degenerate → `n_cmt` rated **medium** |
| A2 | 2-cmt linear collapse says little once MM is present (n_cmt) | yes | covered by J |
| A3 | χ²(2) reference for a boundary null (n_cmt) | no fit | noted; moot — best usable-or-not Δ ≤ 4.97 |
| B1 | One saturable path captures all dose nonlinearity (elimination/TMDD) | partly | **Untested** — dose-on-CL/V diagnostic fit not run; QSS/full TMDD not expressible in the spec. `tmdd` rated **medium** |
| B2 | No higher-Km optimum | yes | already tested by I (Km 10 start → 0.112) |
| B3 | Linear comparator A' unconfirmed (RetCode 3) | yes | not fitted — Δ 158.5 cannot turn on its start; actual-TIME A re-converged identically |
| C1 | No additive floor needed (residual) | yes | **Attempted (H-v2)** — impossible on this engine: additive-SD floor 1e-3 mg/L ≫ min DV 1e-5. `residual` rated **medium** |
| D1 | IIV-on-Km rejection judged against χ²(1) | yes | **Fitted G'-pert**: Δ 2.77 confirmed; retained the identifiability argument (58 % shrinkage) |
| D2 | Cl–V covariance null carried to nominal set | yes | **Untested** on nominal set (actual-TIME r = 0.007) |
| D3 | IIV on Vmax never tried | yes | **Untested** |
| E1 | Nominal-time policy | — | pre-registered; actual-TIME fit reported as sensitivity |

Degenerate rejected alternatives (uninformative rejections, as the reviewer named them): B, E, E',
E'-pert, H, and J.

## Untested assumptions (carried into `structure.yaml` confidence)

- Residual dose-nonproportionality (100 mg under-prediction) has no tested structural explanation → `tmdd: medium`.
- No usable 2-cmt fit exists → `n_cmt: medium`.
- Combined error not fittable on this engine/scale → `residual: medium`.
- Cl–V covariance on the nominal set and IIV on Vmax not fitted (IIV structure; not a rated axis).
