# Run findings: council / dataset4-r8

Recorded, not applied. Scored misses are in `self-assessment.md`. Items here are cross-referenced to it where relevant.

## A — Architecture

### A1. Rule-triggered refinements fitted after stage 1 have no defined place in the stage-2 vote
**Severity: high — the decision unit changed silently, and it decided the run.**

The workflow votes on two stage-1 finalists. That leaves no slot for the §2.4/§6.2b/§6.2c/§1d extension candidates the panel rules require once fits exist. This run fitted 23 estimation runs beyond the two finalists:
- 2-cmt, a CL–V block and the transit-n ladder on B;
- tlag, tlag-with-IIV and 2-cmt on C.

The orchestrator had to improvise. It grouped the extensions into finalist *lineages* and put each lineage's best usable fit forward as the "representative". The stage-2 vote and the Chairman then compared two extension models: 2-cmt transit n=10, and 2-cmt lag+IIV. Neither had ever been proposed or peer-reviewed in stage 1.

Nothing in `nm-workflow-council.md` or `nm-council-review.md` sanctions this. Its consequences are also unexamined:
- Which variant counts as "representative" is an orchestrator judgement no agent reviews.
- A lineage's letter stays tied to its stage-1 proposal even after its absorption, compartment count and IIV have all changed.
- The best fit of the run (N, ΔAIC −62.7) lost under C's letter.

**Suggested change:** specify how extension candidates enter stage 2. Either:
- vote over the individual fitted variants rather than over letters; or
- define the representative rule explicitly (e.g. lowest AIC among usable fits on that base), and require the dossier to show the cross-lineage head-to-head of every pair of top variants.

### A2. Stage-1 promotion turned "absorption delay" into "transit" only because tlag is not a scored field
**Severity: high — it fixed which delay mechanism the peer review could rank, and the run's absorption axis was lost there (self-assessment: `absorption`).**

All five risk sections named an absorption delay, as "lag and/or transit". The promotion rule says a promoted candidate goes through the scored-field collapse check. A tlag variant would collapse into C (first_order), so the orchestrator built the promoted candidate as a Savic transit chain, the only scored-distinct delay form.

Stage-1 reviewers then ranked transit first unanimously, because it was the only candidate "testing the delay". The lag form survived only as an unscored note inside C.

**Suggested change:** let the collapse check treat structure-relevant unscored sub-fields (tlag, IIV on the delay) as distinguishing. Or let a promotion carry *both* concrete delay forms when risk sections name more than one.

### A3. Stage-1 Borda for C rests on one reviewer because four of five advisors were withheld from it
**Severity: medium — the most-agreed-upon proposal advanced only through the tie-break.**

C was credited to 4 personas, so only the Naive Fitter ranked it (n_reviewers = 1, mean 1.00, tied with A). It advanced on "fewest last places" (1 vs 4). That count is an artifact of A being shown to four reviewers and C to one. The per-reviewer averaging fixes the cap but not this asymmetry in the denominator.

**Suggested change:** when collapse leaves a candidate with fewer than 2 eligible reviewers, add one fresh neutral reviewer (no persona) who sees all candidates.

### A4. The Chairman and the stage-2 majority overrode a clear OFV/AIC winner on QPC and reproducibility
**Severity: high — it contradicts `aw-structural-candidate-panel` §1c ("QPC does not overrule a clear OFV/AIC/BIC winner by itself") and decided the scored absorption axis (self-assessment: `absorption`).**

ΔAIC was −62.7 for the lag model. The deciding arguments were:
- QPC 0.291 vs 0.164;
- CWRES-vs-TIME max |loess| 0.25 vs 0.13;
- a non-reproduced optimum. Every one of its three starts still beat the chosen model by more than 50.

The Chairman prompt says the ranking puts "diagnostics first" but gives no scale for how much diagnostic difference outweighs how much ΔAIC.

**Suggested change:** add explicit guidance to the stage-2 and Chairman prompts:
- a CWRES loess difference below about 0.3 that triggers no §1d condition is not a "diagnostics-first" disqualifier;
- a non-reproduced optimum that beats the alternative from every start is not evidence against the structure.

### A5. Adding a large lognormal IIV on tlag degraded the VPC, and that was read as evidence against lag absorption
**Severity: medium — a variance-model choice was attributed to the structural axis.**

The lag lineage's representative put IIV on both lag and KA (ω² 0.71 and 0.98). Its early-time VPC miss (simulated median 0.28 vs observed 0.58 in the 0–1 h bin) is the expected effect of a long-tailed lag distribution. A lag model with IIV on KA only, on the 2-cmt + block base, was fitted only without lag IIV (M), and the variant with KA IIV large and lag IIV absent was never explored further.

The Chairman read the VPC miss as "a better OFV with worse simulation does not win", against lag absorption as such.

**Suggested change:** in `aw-structural-candidate-panel`, when a VPC miss is confined to the phase governed by one ETA, require a variant of the losing model with that ETA removed before the VPC is used to reject the structural axis.

## B — Tooling

### B1. The RsNLME sandwich covariance step fails on most tlag and many ODE fits from the first start
**Severity: medium — it cost about 6 estimation runs of the 30 budget, purely to obtain SEs.**

"No SEs" (non-PD numerical Hessian, exit 4) hit:
- D, D-p1 (tlag, both starts);
- B, E, E-p1, G (×3), K, L, L-p1 (transit/ODE);
- F.

Some of these recovered SEs on a perturbed restart: B-p1, K-p1, L-p2. Every tlag-only fit failed. The engine log says "Hessian based standard error computation failed in Cholesky factorization step". This is consistent with the likelihood not being smooth in tlag.

**Suggested change:**
- Document in `aw-rsnlme-execution` §4 that tlag models routinely fail the sandwich step on this engine.
- Consider a launcher option to retry the covariance step alone at the optimum (no re-estimation, not counted against the budget), so an SE failure does not cost a full re-fit.

### B2. The transit spec cannot express transit + KA, which blocked the Chairman's named next step
**Severity: medium — the engine refused a structure that both lineages' evidence pointed at.**

`pml_absorption.R` emits the Savic chain with "deliberately NO Ka". The Chairman's next step (transit chain feeding a first-order KA) could not be written as a spec. The transit-n ladder (n = 1/3/6/10: −590.7 / −617.4 / −640.1 / −645.4) and the lag lineage both point toward a sharp delay followed by first-order uptake.

**Suggested change:** add an optional `structure.transit_ka: true`, or `absorption: transit-first-order`, that keeps Ka after the chain. Document the MTT/Ka redundancy caveat beside it.

### B3. Higher-n transit fits land in distant local minima from reasonable starts
**Severity: medium — single-start rankings along the n ladder would have been wrong.**

| Fit | First start | Re-fit |
|---|---|---|
| K (n=6) | −632.48 | −640.14 |
| L (n=10) | −581.22 | −645.23 / −645.41 |

The first L start ranked n=10 below n=3. Without §5a's re-fits the ladder would have been read as peaking at n=6 or n=3.

**Suggested change:** note in `aw-rsnlme-execution` §2 (transit) that n ≥ 6 chains need a re-fit started from a converged neighbouring-n solution before they are ranked.

### B4. The NCA chunk in the EDA silently broke on a column-name collision
**Severity: low — it was caught at knit time, but the failure mode is generic.**

PKNCA's wide output already carries `tlast`. A `left_join` with a locally built `tlast` table created `tlast.x`/`tlast.y`. `mutate(cav = auclast / tlast)` then resolved `tlast` to the *global data frame*, and the knit failed with "need numeric data". The same pattern could produce a wrong number instead of an error.

**Suggested change:** in `aw-eda-pmx` §3.7, note that PKNCA results already contain `tlast`/`tmax`, and say not to join locally derived columns of the same name.

## C — Scoring and contract

### C1. A Savic transit fit is scored "MISSING" on KA and lag even when its MTT carries the same delay information
**Severity: low — a scoring-design question, not a defect.**

`theta_ka`, `theta_alag1` and `omega_etalka` are reported as MISSING, and MTT as an unmapped extra. That is correct under the current rule (different quantities). It does mean every transit submission on a lag-generated rung scores 3/9 parameters missing whatever its fit quality.

**Contract question:** should the score report carry a delay-equivalence comment (MTT vs lag + 1/KA) for reader context, without scoring it?

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture (stage 2) | high | Define how post-stage-1 extension fits enter the vote and which variant represents a finalist |
| A2 | Architecture (stage 1 promotion) | high | Let collapse/promotion keep tlag vs transit distinct when risk sections name both |
| A4 | Architecture (Chairman / stage 2) | high | Bound how much CWRES/QPC difference may overturn a clear ΔAIC; say a non-reproduced but uniformly better optimum is not disqualifying |
| A3 | Architecture (stage-1 Borda) | medium | Add a neutral reviewer when collapse leaves a candidate with < 2 eligible reviewers |
| A5 | Panel skill (VPC reading) | medium | Require a variant with the offending ETA removed before a phase-local VPC miss rejects a structural axis |
| B1 | Tooling (RsNLME SEs) | medium | Document routine tlag sandwich failure; add a covariance-only retry at the optimum |
| B2 | Tooling (transit spec) | medium | Add a transit + first-order KA absorption option |
| B3 | Tooling / RsNLME skill | medium | Warn that high-n transit chains need a neighbour-seeded re-fit before ranking |
| B4 | EDA skill (NCA) | low | Warn about the PKNCA `tlast` name collision |
| C1 | Scoring | low | Consider a non-scored delay-equivalence note for transit vs lag |
