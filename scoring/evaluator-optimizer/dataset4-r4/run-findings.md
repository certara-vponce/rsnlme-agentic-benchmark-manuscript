# Run findings: evaluator-optimizer / dataset4-r4

These are recorded, not applied: this session has seen the rung's score, so nothing below was changed in skills, workflows or scripts. Scored misses are explained in `self-assessment.md`. Items here cross-reference it rather than restating it.

## A — Architecture

### A1. A fit that failed only its SE step was rejected as a structure, and the remedy was later applied asymmetrically
**Severity: high. It decided both structural misses on this run.**

What happened:
- In iteration 1, `iter1-1cmt-oral-tlag-comb` converged (RetCode 2) with plausible estimates. The only quality flag was "no standard errors" (err1.txt: "non.pos. def. numerical Hessian").
- The Evaluator's brief (`nm-eo-evaluate.md`: "Convergence ... covariance step success" is weighed first) led it to treat this as deficiency #1 and demand a different absorption mechanism.
- In iteration 3 the Evaluator rescued a near-singular 2-cmt fit with an SE-method re-check (`std_err: Hessian`). That remedy was never offered to the iteration-1 model.
- The iteration-1 fit also never received the §5a perturbed-start re-fit, because "unusable" fits are excluded from §5a.

There is currently no path by which an SE-only failure gets a precision re-check before a structural verdict. Lag-time models routinely produce non-smooth -2LL surfaces in Tlag, so they are the class this hits hardest.

**Suggested change:**
- `nm-eo-evaluate.md` and `aw-rsnlme-execution` §4b: classify "no SEs, estimates finite and plausible, no other flag" as a **precision failure**. It entitles the candidate to one perturbed-start re-fit and one alternative-SE-method re-check (these count against the fit budget) before any structural REVISE that cites it.
- `aw-structural-candidate-panel` §5a: extend the perturbed-start rule to SE-only-unusable fits.

### A2. The pre-committed 2-cmt trigger rested on a CWRES signature the iteration-1 model already showed
**Severity: high. The trigger produced the n_cmt miss (see `self-assessment.md`).**

What happened:
- The Evaluator carried forward the rule "late CWRES loess ≥ +0.3 → fit 2-cmt". The late drift (+0.44 at 8–9 h) was present in iteration 1, the no-lag model and every 1-cmt transit fit.
- The 2-cmt was fitted only on the transit base. No experiment asked whether the drift survives on the first-order + lag base.
- The skill text (`aw-structural-candidate-panel` §1d) names two readings of a terminal-only trend: an extra compartment or a missing additive error. It does not name absorption misspecification as a third.

**Suggested change:**
- §1d / §6.2b: add absorption-shape misspecification as a third reading of a terminal-phase CWRES trend.
- When the trend is the stated reason for adding a compartment, require the compartment to be tested on the best alternative absorption base as well, or require evidence that the trend is absent there.

### A3. No rule covers a pre-committed adoption rule whose stated premise turns out false
**Severity: medium. The decision was resolved by ad-hoc negotiation outside the loop.**

What happened:
- The iteration-3 Evaluator pre-committed rule (ii) (a -2LL window of -604.5 to -609.5) on the premise "a different SE method changes only the reported precision, never the -2LL". With `stdErr = "Hessian"` the engine re-estimated, and both starts landed at -599.47.
- The orchestrator returned to the Evaluator with SendMessage after the final iteration, which is a step the workflow does not define, to obtain a ruling. The Evaluator ruled the rule "met by intent", and the ruling favoured the more complex model.
- The architecture's stated reason for pre-commitment ("keeps large, unestimable OFV gains from being argued into a structure claim after the fact") was exactly what got bent.

**Suggested change:**
- `nm-workflow-evaluator-optimizer.md` §4 should say what happens when a probe the Evaluator demanded on its final iteration produces an outcome its rule did not anticipate. Options:
  - (a) apply the rule literally and fall back;
  - (b) allow exactly one post-loop clarification, recorded as such.
- Pick one and state it, so two runs facing the same event do not resolve it two ways.

### A4. Cheap ODE fits plus the §2.4 "fit anyway" rule let one iteration consume 17 fits chasing a multimodal surface
**Severity: medium. The budget was not binding, but most of iteration 2 measured optimizer noise.**

What happened:
- The Evaluator asked for transit with n = 3 (n = 1 and n = 5 if budget allowed). Each fit took about 30–60 s, so the orchestrator scanned n = 1, 3, 4, 5, 6, 7, 10, 15 and 20 with multiple starts (fits 2–18).
- Between-start spread at a fixed n (0.2 to 60 points) was as large as the between-n differences. The scan therefore could not resolve n, and the selected n = 10 "best" did not reproduce.
- No rule tells the orchestrator to stop scanning an integer structural axis once start-to-start variance swamps the signal.

**Suggested change:** `aw-structural-candidate-panel` §5a / `aw-autonomous-execution` §2.4: when two starts of the same candidate differ by more than about 5 -2LL points, require reproducibility (best two of three starts within 3 points) before that candidate can anchor further exploration. Cap integer-axis scans (n_transit) at the values the critique named, plus one bracket.

### A5. From iteration 2 on, fresh Generators mostly transcribed the Evaluator's plan
**Severity: low. This is an architecture observation, not a defect.**

What happened:
- The iteration-3 Generator "declined no demands" and reproduced the Evaluator's 6-run fit plan verbatim.
- The iteration-2 Generator's only independent contribution was correctly noting that the engine's transit chain has no Ka.
- The Evaluator's critiques specify probes, initial-value schemes and fit plans, so the Generator's degrees of freedom are near zero.
- The architecture's contrast axis (a separate critic plus an independent proposer) degrades to a single persistent agent planning through an intermediary.

**Suggested change:** consider limiting the Evaluator to deficiencies plus a mechanism-level probe, leaving start schemes and fit plans to the Generator. Alternatively, record that the Generator role is expected to be thin after iteration 1.

## B — Tooling

### B1. RsNLME FOCE-ELS returns "converged" optima that differ by up to 60 -2LL points across starts on a small closed/ODE model
**Severity: high. It is quiet: each fit looks converged and usable on its own.**

What happened:
- 1-cmt transit n = 10 reached -600.29 (RetCode 2, usable), -540.25 (RetCode 3) and -559.53 (RetCode 3).
- n = 7 reached -588.01 and -550.10, both RetCode 1 and usable.
- 2-cmt n = 10 reached -623.31, -603.03 and -584.54.
- The better optima consistently had a different residual split (proportional CV about 0.16 / additive SD about 0.021, against about 0.20 / 0.013). That suggests the combined-error parameters create separate basins.
- The plausibility gate's "needs perturbed confirmation" fires only on RetCode 3, but two RetCode 1 fits of the same model (n = 7) were 38 points apart.

**Suggested change:**
- `aw-rsnlme-execution` §4: document the multimodality, and recommend ≥ 2 starts for any candidate whose -2LL enters a decision, regardless of RetCode.
- Consider having `fit_candidate.R` record the start vector in `fit_summary.yaml` so start-dependence is auditable.
- A dev check of whether `fast_optimization: InnerAD` contributes is worth one experiment.

### B2. Setting `std_err: Hessian` changes the -2LL, not just the reported SEs
**Severity: medium. It invalidates the natural assumption that an SE method is a post-estimation choice.**

What happened: `iter3-2cmt-transit5-comb-hessA` / `-hessB` were initialised at optima of -605.50 and -608.41 with identical model and data, and only `std_err` changed. Both re-estimated to -599.48 and -599.46. `fit_candidate.R` passes `std_err` straight to `engineParams(stdErr=)`. The spec grammar documents only `Sandwich`, and `aw-engine-selection` §4 fixes sandwich as the shared setting without saying what to do when the sandwich covariance fails.

**Suggested change:**
- Document the accepted `std_err` values and this side effect in `aw-rsnlme-execution` §2.
- Decide in `aw-engine-selection` §4 whether an SE-method fallback is permitted. If it is, specify that the reported -2LL must come from the sandwich fit.

### B3. `rsnlme_to_outputs.R` writes `n_vpc_candidates: 1` irrespective of how many candidates were VPC'd
**Severity: low. The field is quietly wrong unless the workflow overrides it.**

What happened: three candidates had VPCs under `analysis/` (2-cmt n5 warm, 1-cmt n3 and the final model). The adapter seeded 1, and the orchestrator corrected it by hand to 3. Its closing message lists "vpc fields if a VPC was produced" as still to fill, but it had already filled them.

**Suggested change:** count `vpc_summary.yaml` files under `analysis/` (as `fit_count.R` does for fits), or leave the field unset and say so.

### B4. A `---` line in `output/evaluator-optimizer/critiques.md` breaks the fit-report render
**Severity: low. It fails loudly, but the cause is non-obvious.**

What happened: the template inlines `critiques.md` raw with `cat()`. A markdown horizontal rule (`---`) followed by text is parsed by pandoc as a YAML metadata block ("YAML parse exception at line 3, column 41 ... pandoc document conversion failed with error 64"). This was fixed in the output copy by replacing `---` with `* * *`.

**Suggested change:** have `fit-report-template.Rmd` sanitise inlined markdown (`gsub("^---\\s*$", "* * *", ...)`), or wrap it in a fenced block.

### B5. `aw-eda-pmx` §3.0 nominal-schedule derivation fails on protocol-variant schedules
**Severity: low. It was caught by the skill's own sanity check and corrected.**

What happened: an 8-point modal grid misassigned protocol variants (a 1.75 h sample landed in the 0.5 h bin; max |log(actual/nominal)| was 1.6). This contaminated the first jitter test, which produced spurious positive Spearman values at 0.5–1.5 h. A 16-point union grid fixed it. The skill says "derive the modal set" but gives no rule for a bundle where subjects follow different protocol schedules.

**Suggested change:** §3.0: when the largest |log(actual/nominal)| exceeds about 0.5, rebuild the grid as the union of the observed time clusters before trusting any binned statistic.

### B6. Assembling `eda_notes.md` with `Get-Content -Raw` on PowerShell 5.1 produced mojibake
**Severity: low. Self-inflicted and repaired, but the skill states only the writer rule.**

What happened: BOM-less UTF-8 files read with `Get-Content -Raw` decode as ANSI. Arrows and em dashes became `â†’` / `â€”` once re-written as UTF-8. The fix was to re-decode through code page 1252.

**Suggested change:** `aw-eda-pmx` §6 encoding note: state the reader rule too. Read with `[System.IO.File]::ReadAllText($p, [Text.Encoding]::UTF8)`, never with `Get-Content`, when the file will be rewritten.

## C — Scoring and contract

### C1. A Savic transit chain and a first-order + lag absorption are scored as unrelated, and MTT is unmappable
**Severity: medium. This is a contract question, not a defect.**

What happened:
- The score report lists `theta_ka`, `theta_alag1` and `omega_etalka` as MISSING, and MTT/IIV-MTT as unmappable.
- As n grows, an Erlang chain approaches a pure delay of MTT followed by a fast input. The fitted MTT (0.53 h) and the iteration-1 Tlag + 1/Ka (0.21 + 0.21 h) describe the same delay.
- The structural axis is a raw string match (`transit` ≠ `first_order`), which is correct as a structural claim. Parameter recovery, however, cannot credit any of the absorption information.

**Question for a contract decision:** should absorption parameters be scorable through a derived quantity (mean absorption time = Tlag + 1/Ka against MTT), or is "different parameterization, unmapped" the intended outcome, as it is for cellular-kinetics rate constants?

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture / Evaluator brief, aw-rsnlme-execution §4b | high | Treat an SE-only failure as a precision problem: one perturbed start plus an alt-SE re-check before any structural REVISE |
| A2 | aw-structural-candidate-panel §1d/§6.2b | high | Add absorption misspecification as a reading of a terminal CWRES trend; test an added compartment on the alternative absorption base |
| A3 | nm-workflow-evaluator-optimizer §4 | medium | Define what happens when a final-iteration pre-committed rule's premise breaks |
| A4 | panel §5a / autonomy §2.4 | medium | Require reproducibility before a candidate anchors exploration; cap integer-axis scans |
| A5 | evaluator-optimizer design | low | Decide whether the Evaluator should prescribe fit plans or leave them to the Generator |
| B1 | aw-rsnlme-execution §4, fit_candidate.R | high | Document RsNLME start-dependence; require ≥ 2 starts for decision-relevant fits; record start vectors |
| B2 | aw-rsnlme-execution §2, aw-engine-selection §4 | medium | Document `std_err` values and their re-estimation side effect; rule on an SE fallback |
| B3 | rsnlme_to_outputs.R | low | Derive `n_vpc_candidates` from vpc_summary.yaml files, or leave it unset |
| B4 | fit-report-template.Rmd | low | Sanitise `---` in inlined architecture markdown |
| B5 | aw-eda-pmx §3.0 | low | Rebuild the nominal grid from time clusters when max log-deviation > 0.5 |
| B6 | aw-eda-pmx §6 | low | State the UTF-8 reader rule for PowerShell 5.1 |
| C1 | CONTRACT / scorer | medium | Decide whether transit MTT can be scored against Tlag + 1/Ka |
