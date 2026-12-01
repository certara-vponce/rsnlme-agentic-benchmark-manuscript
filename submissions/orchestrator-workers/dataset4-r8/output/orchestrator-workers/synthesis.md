## Selection rationale (step 6)

**Winner: structure F — 2-cmt, first-order absorption with a lag time, linear elimination, diagonal
IIV on CL, V, KA and ALAG1, combined error — submitted as its fit on the defect-excluded record set
(K2, -2LL -679.62, 475 obs).** Every 1-cmt fit (B, D, E) left a positive terminal-phase CWRES bias
(6–9 h mean +0.26 to +0.47, EDA trigger T1); its 2-cmt counterpart F with the identical IIV layout
and error model removed it (+0.08) and improved -2LL by 69.2 for 2 df over E (χ² 5.99), with Q and
the peripheral volume well determined (RSE 16–18% and 11%) and condition number below 1000. IIV on
the lag was decisive within the lag models (F vs C: 144 points for 1 df). The absorption
alternatives lost: transit n=3 lost to lag + IIV(lag) at 1-cmt (D vs E, 57 points for 2 more
parameters, solver-confounded: ODE vs closed form), and its 2-cmt version (G) and a 1-cmt sequential
model (L) both failed their SE step. Adding IIV on the peripheral volume (H) or a CL–V block (I) never
reached the nested model's own optimum, so neither is evidence about the IIV structure; diagonal IIV
is kept. H2's 53% shrinkage on the peripheral-volume eta fired the §6.2b wrong-axis signature; the
required nonlinear candidate (J, pure Michaelis–Menten) collapsed to the infinite-Km linear limit and
the compartment-dropped model (E) is 69 points worse, so the second compartment is retained, with the
caveat that its distribution phase (alpha ≈ 1.3 h⁻¹) overlaps absorption. Per the run rules
§2.6, the one observation timestamped at its own dose (ID 33, TIME 0) is excluded in the primary fit;
the full-data fit of the same structure (F2, -680.44) agrees to within 1% on every structural
parameter. Each structure is ranked on the best of its perturbed starts (§5a); the lag-with-IIV
models showed start-dependent optima (F: -674.1 / -680.4 / -614.6; K: -664.2 / -679.6 / -664.2).
Visual/VPC flags carried by the winner and not by a usable alternative: early onset under-predicted
(VPC 0.25–1 h median above its CI), typical Cmax over-predicted (CWRES-vs-PRED to −0.6 above PRED
0.6), upper-tail variability under-predicted at 2–4 h. QPC 0.367 (pen_interval largest),
cov_p50 0.833. These are absorption-shape signatures that no fitted alternative resolved.

## Selection review (step 4a) and the extension it triggered

A text-only reviewer listed what the rationale assumes without having fitted or measured it. One
single-fit test was run (budget 24/30 after it): **L**, a 1-cmt model with flexible (sequential
zero-then-first-order) absorption and four etas, to test whether F's 2-cmt gain is really absorption
shape. L was unusable (SE step failed) and 121.7 points worse than F. The ranking was re-run once and
did not change.

## Untested assumptions

- **Elimination is linear** — untestable by design (one dose level); the MM candidate J never reached
  even its own linear limit (E). `elimination`/`tmdd` confidence: low.
- **Diagonal IIV, with no IIV on VP or Q and no CL–V covariance** — H and I are optimisation failures,
  not tests. (`iiv` is not a rated axis.)
- **Transit absorption at 2-cmt** was never fitted usably (G degenerate); transit stage counts other
  than 3 were not fitted. `absorption` confidence held at medium.
- **The 2-cmt gain is distribution, not absorption shape** — L tested it, but its rejection is weak
  because L was degenerate. `n_cmt` confidence held at medium.
- **Residual model**: combined error was used on every candidate and never compared with an
  alternative. `residual` confidence: low.
- **Global optimum**: three starts each on the winning structure; global optimality not proven.
- **Tail beyond 9 h**: sampling stops at 9 h, so a slower terminal phase cannot be excluded (a limit
  of the design, not testable by a fit).
