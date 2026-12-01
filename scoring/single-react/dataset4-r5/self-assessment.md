# Self-assessment: single-react / dataset4-r5

Scored by scorer 1.20.0: structural 4/7; parameters 3 PASS / 1 WARN / 1 FAIL / 3 MISSING.
Written after scoring; `output/` was not touched.

## absorption — FAIL (declared `medium`)
- **Evidence at decision time:** the EDA showed a heterogeneous delayed onset (31/74 subjects had Cmax at their first draw, several near zero at 0.5–1 h). Every transit candidate beat first-order on −2LL, and transit-8 beat 2-cmt first-order + lag by ~57. Both of those fits were confirmed from perturbed starts. Against transit: the lag model had the cleanest residuals of any candidate (CWRES-vs-PRED loess 0.12 vs 0.48). Also, the transit ODE −2LL was **not reproducible**: it moved 9–76 between starts, once at near-identical estimates.
- **Classification: `skill_gap`** (`aw-structural-candidate-panel` §5, "rank on OFV only where candidates share a solver, or where the solvers have been reconciled"). The decisive comparison put a closed-form fit (first-order + lag) against an ODE fit (transit chain). The run ranked them on −2LL without reconciling them at fixed parameters and without labelling the comparison solver-confounded. It had also already seen the ODE objective wander by tens of units. By the skill's own text, a large ΔOFV between solvers is "as consistent with a solver defect as with a structural difference". The run instead let that ΔOFV override the better GOF.
- **Suggested fix (for a maintainer):** make the solver-class mismatch a mechanical flag in the comparison table (`solver: closed|ODE` column, plus a warning when a ranking decision crosses classes). Give the RsNLME arm a fixed-parameter, single-evaluation mode (a `MAXEVAL=0` equivalent) so the §5 reconciliation is runnable on that engine.

## n_cmt — FAIL (declared `medium`)
- **Evidence at decision time:** 2-cmt beat 1-cmt in every pairing tested: first-order (−23.4), transit-3 (−34), and transit-8 + block (−27.9, the §6.2b converse). It also removed a late positive CWRES drift. Against it: IIV on V2 collapsed (ω² 8e-7, shrinkage 99.9%), a perturbed n=5 start showed a flat Cl2 ridge, and Q RSE was 35%. That is the wrong-axis signature §6.2b describes.
- **Classification: `skill_gap`**, coupled to the absorption miss. The §6.2b converse (drop the compartment) was fitted only under the absorption model that was then winning (transit). It was never fitted under the competing first-order + lag absorption. The 1-cmt lag fit that does exist (`1cmt-oral-tlag-prop`, an early diagonal-IIV fit) returned no SEs and was never re-fitted with the block or confirmed. An extra compartment can absorb an absorption-shape misfit as easily as an elimination one. §6.2b names only the elimination axis as the alternative explanation.
- **Suggested fix:** extend §6.2b's converse requirement. When two absorption hypotheses are still live, refit the compartment-dropped model under each, not only under the current leader. Also name absorption misspecification, alongside saturable elimination, as a cause of the degenerate-peripheral signature.

## residual.model — FAIL (declared `medium`)
- **Evidence at decision time:** a combined-error candidate was fitted once, on the first-order 1-cmt base. Its additive SD collapsed to 0.001 with no SEs, and the residual axis was never revisited on the final structure. The full-data sensitivity fit, which needed combined error for the TIME=0 record, estimated a non-trivial additive SD (0.0185 ng/mL). That information was available before finalizing and was not acted on.
- **Classification: `skill_gap`** (application of `aw-structural-candidate-panel` §1, "settle the structural model before refining the residual-error model"). The residual test ran first, on a structure the run later rejected, and was not repeated once the structure settled. The rating of `medium` acknowledged that the losing alternative was degenerate, which was correct. The re-test was simply never run, although 2 of 30 fits remained.
- **Suggested fix:** add an explicit final-structure residual re-test to the single-react orchestrator's step 6, before finalization. One combined-error fit on the chosen structure is a single cheap fit.

## Parameters
- **ω²(V) FAIL (+200%) and ω²(CL) WARN (+38%):** these follow from the structural misses. The extra compartment split the central volume (V −14.6% still PASSed), and the transit chain carried the absorption variability that truth puts on Ka. Inflated Cl–V IIV is the expected spill-over. Classification: consequence of the absorption/n_cmt `skill_gap` above, not a separate gap.
- **MISSING Ka, lag, ω²(Ka):** a direct consequence of declaring transit absorption, which has no Ka or lag. The rejected 2-cmt lag candidate estimated the lag at 0.208 h and Ka at 3.18 /h; those were available and not submitted.
- **CL PASS (+1.9%), prop SIGMA PASS (−17%):** robust across every candidate (CL 23.8–26.6 L/h).

## Calibration note
All three missed axes were declared `medium`, not `high`, and each `basis` named the specific weakness that turned out to matter: the lag GOF, the peripheral collapse and the degenerate combined fit. The confidence ratings were reasonable. The workflow had the contrary evidence in hand and did not let it override a solver-confounded likelihood margin.
