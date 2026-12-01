# Coordinator synthesis — dataset4-r1 (orchestrator-workers, RsNLME v7, replicate 2)

## Selection rationale (step 6)

**Selected: L-2cmt-transit5-comb-blockClV at its perturbed-start optimum** (run directory
`L-2cmt-transit5-comb-blockClV-pert`; −2LL −635.727, 11 parameters, condition number 334, all SEs
estimated). The model is 2-cmt with linear elimination. Absorption is a Savic transit chain with
5 transit compartments (MTT 0.588 h, Ktr = 6/MTT). IIV is a Cl–V block (r 0.67) plus a diagonal MTT
term; residual error is combined.

The structure-proposer's one-pass batch (A–E) answered one axis cleanly. A transit chain (D) beat
first-order absorption (A) by 64.8 at equal parameter count, with both fits clean and confirmed by
perturbed starts. First-order + Tlag (C) was unusable. Dropping ETA(Ka) (E) sent Ka to the bolus
limit.

Every later step came from a worker recommendation or a methodology rule:
- **Cl–V block.** I (§6.2c) improved D by 37.2 for 1 df.
- **Stage count.** The bracket G/H and J/K/M was named by D's diagnostics worker and by the
  proposer. On 1-cmt, n=5 was best: n=7 was unusable and n=9 was worse.
- **Second compartment.** This was named by B's diagnostics worker. Re-tested on the improved
  absorption and IIV structure (L vs J), it gained 29.2 for 2 df, i.e. 14.6 per added parameter.
  That clears both the χ² rule (5.99) and the >10/parameter convention, so they agree. Q and V2 are
  determined (RSE 18% / 12.5%, Q/CL 0.50, no boundary). The confirmed optimum's Q–V2 correlation is
  0.69; the first start's was 0.956.
- **Stage count on 2-cmt.** O (n=3) is usable but 18.3 worse. P (n=7) is unusable (refused SE
  step), with −2LL only 1.5 lower at the same parameter count.
- **Third compartment.** Q (3-cmt) is unusable and no better than L.

Diagnostics on the winner are the cleanest of the panel:
- CWRES-vs-TIME is flat. CWRES-vs-PRED shows a mild downward trend into the population peak
  (PRED 0.6–0.85 ng/mL at 1–2 h is slightly over-predicted).
- ETA shrinkage is at most 14%, EPS shrinkage 20.6%, and 0.2% of CWRES fall beyond ±4 (one record,
  ID 46 at 1.5 h).
- No EDA trigger fired.

The VPC (1000 replicates) covers the median in every bin (cov_p50 1.00). Its one miss is the
observed 95th percentile above the band at 2–4 h (cov_p95 0.83). QPC is 0.181, largest penalty
pen_interval.

**§6.2b (binding).** N (L + IIV on V2) showed 85.8% shrinkage on V2 and no SEs, which fired the
shrinkage limb on L's added compartment. The nonlinear alternative R (1-cmt transit5 + block +
parallel linear+MM) was fitted. Vmax collapsed to its bound and −2LL equals J's.

Read on the confirmed optimum, L's peripheral THETAs are well determined. Under §6.2b that makes the
finding "no IIV on V2", not "wrong axis".

Linear elimination is declared by necessity: one dose level cannot identify saturable elimination.

**Tie-break / convention record.** No tie: every nested step cleared its χ² threshold by a wide
margin. QPC was not needed as a tie-breaker. Only one finalist reached the VPC, because L vs J was
not close.

## Step-4a selection review (text-only reviewer, one dispatch)

The reviewer listed 11 assumptions the rationale makes without a fit behind them, and flagged the
rejected alternatives that were themselves degenerate (C, B-pert, E, F, K, P, N, Q, R). Its sharpest
point: the only nonlinear fit (R) was built on 1-cmt. So "MM posing as the second compartment" was
never tested on the chosen structure.

**Extension fitted (one, per 4a):** S = L + parallel linear+MM. S nests L (Vmax = 0), yet it
converged 6.2 *worse* than L (−629.52). That is a local optimum, and MM bought nothing. Km is
entangled with the peripheral parameters (r(Km,V2) 0.948, r(Km,Cl2) 0.903). Step 6 was re-run once
and L is unchanged.

## Untested assumptions

These were raised by the review and not fitted. Each caps the rating of the axis it touches at medium
or lower in `structure.yaml`.

1. **Stage count between 5 and 7 on 2-cmt** — absorption. P (n=7) was degenerate; n=6 and an
   estimated (continuous) n were not fitted. Absorption is rated medium.
2. **Transit + lag, or a lag on 2-cmt** — absorption. Lag-time absorption was tested only on 1-cmt
   (C), where it was degenerate. Absorption is rated medium.
3. **Whether the 2nd compartment partly absorbs absorption-phase misfit** — n_cmt. Sampling ends at
   9 h and the EDA terminal slope was mono-exponential. J's terminal +0.36 CWRES drift is compatible
   with either reading. n_cmt is rated medium, and 3-cmt (Q) was degenerate.
4. **Cl–V block on 2-cmt against a diagonal 2-cmt fit** — IIV, not a scored axis. The only 2-cmt
   diagonal transit fit (F) was degenerate.
5. **IIV on Q and a full Cl–V–MTT block** — IIV, not scored. N's V2 IIV was degenerate. The VPC p95
   miss at 2–4 h might reflect missing variability here.
6. **Residual-error class** — residual. Combined error was on every candidate; proportional-only and
   LTBS were never fitted. Residual is rated low.
7. **Elimination linearity** — elimination. Untestable by design (one dose level). Elimination is
   rated low.
8. **Comparable optima** — ranking. G, O, P and others were fitted from a single start. L itself
   moved 2.97 between starts, and its global optimum is not established by two starts.

## Budget

25 of 30 estimation runs used, with no technical retries and no fit that died at iteration 0. One
VPC simulation, which is exempt. The 30-run cap did not bind. The VPC worker named an optional
probe (IIV on Q/V2 or a full block); with 20% of the budget left it was not owed under §2.4
(threshold 25%).
