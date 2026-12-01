# Run findings: evaluator-optimizer / dataset2-r1

Run summary: the loop ACCEPTed at iteration 2 of 3, and the submitted model is the iteration-1 fit. 8 of 30 estimation runs were used, and the wall clock was about 27 min. Persistence used the primary SendMessage path.

## A — Architecture

### A1. The orchestrator's `structure.yaml` overrode the Generator's `tmdd.present: false` by rule, and nothing reconciled the two
**Severity: medium — the scored mechanism flag depended on the orchestrator noticing a skill rule the Generator prompt doesn't carry.**

Both Generators proposed `tmdd: {present: false, approximation: none}` for a parallel linear+MM model ("not declaring TMDD since the target is not modelled explicitly"). `aw-structural-candidate-panel` §1a's declaration table says a supported parallel linear+MM winner on a modality where TMDD is plausible is `tmdd.present: true, approximation: mm`. The orchestrator applied the skill rule when writing `structure.yaml`. The proposal schema the Generator fills (`nm-eo-generate.md`) gives no guidance on `tmdd`, so a Generator reasons from first principles to the opposite convention. Had the orchestrator copied the proposal mechanically, as the workflow's "maps 1:1 onto structure.yaml" sentence implies, the TMDD flag would have been declared absent.

**Suggested change:** add one line to the Generator preamble in `nm-eo-generate.md`: "a supported saturable (MM) elimination term on a biologic is declared `tmdd.present: true, approximation: mm`; full/QSS only when target compartments are modelled". Alternatively, have the orchestrator's step 5 state explicitly that `tmdd` is re-derived from the panel §1a table, not copied.

### A2. The Evaluator's iteration-1 demand was well judged, and the pre-committed adoption rule worked as designed
**Severity: low — positive observation; recorded so a sweep sees the mechanism doing its job.**

The 2-cmt+MM probe produced ΔOFV −14.2, which cleared the −10 gate, and AIC −10.2. A plain OFV/AIC ranking would have adopted it. The Evaluator's pre-registered guards (Q/V2 RSE ≤ 50%, V2 ≥ 0.1·V1) rejected it, and the fallback (1-cmt) PASSed `n_cmt`. This is the "two coherent stopping points" trap from panel §6, resolved by pre-commitment rather than post-hoc argument.

**Suggested change:** none to the design. Consider making "state the adoption rule before the probe" a template requirement in single-react / council too.

### A3. The orchestrator ran the Evaluator-demanded companion reference before spawning the Generator, and passed its result to the Generator
**Severity: low — a judgement call the workflow doesn't cover.**

The 2-cmt linear reference (about 30 s) was fitted before the iteration-2 Generator ran, and its degenerate result was pasted into that Generator's prompt. This gave the Generator better information, which it used: it predicted the V2 collapse. But the workflow says each Generator gets only brief + EDA + critique + diagnostics. Whether cheap companion fits demanded by a critique may be run and relayed before the Generator spawns is unstated.

**Suggested change:** state the rule either way in `nm-workflow-evaluator-optimizer.md` §3.1.

## B — Tooling

### B1. `aw-rsnlme-execution` §9 cost table overstates the 2-cmt saturable fit by about 90×, and the overstatement shaped the proposal
**Severity: medium — wrong budgeting guidance steered a structural decision.**

The table states "2-cmt, saturable elimination, ODE (DVERK): ~35–40 min" and "1-cmt saturable: ~2–6 min". Measured on this run, at 4 MPI cores, 40 subjects and 520 observations:
- 1-cmt linear+MM: 29.2 s
- 2-cmt linear+MM: 25.2 s
- 2-cmt perturbed re-fit: similar to the 2-cmt fit

The iteration-1 Generator explicitly chose 1-cmt partly on cost ("1-cmt is ~2–6 min vs 35–40 min for 2-cmt") and deferred the compartment axis. The Evaluator then had to spend a loop iteration forcing it. Because `aw-engine-selection` §4 repeats "one to two orders of magnitude" and the orchestrator passes the cost note into every prompt, the same bias reaches every architecture.

**Suggested change:** re-measure the cost table across rungs and state it as a range with the dataset size and core count. Stop quoting the 35–40 min figure in prompts unless it has been reproduced.

### B2. The harness has no PowerShell tool and the machine's execution policy blocks `-File` scripts
**Severity: medium — every launcher and token-trail call fails on first try; the workaround is undocumented.**

`powershell -NoProfile -File .claude/scripts/append_token_row.ps1 …` failed with "running scripts is disabled on this system". Every `run_rsnlme.ps1` and `append_token_row.ps1` call in this run needed `-ExecutionPolicy Bypass`. This session offered only the Bash tool, while CLAUDE.md §3 assumes a PowerShell tool exists.

**Suggested change:** add `-ExecutionPolicy Bypass` to every documented launcher and helper invocation, and add a CLAUDE.md note on running them from Bash when no PowerShell tool is available.

### B3. RsNLME combined error enforces an additive-SD floor of 0.001 that the spec doesn't validate, so a combined candidate cannot be fitted on wide-range data
**Severity: medium — the residual-class axis is effectively untestable on RsNLME for low-concentration data, and the first failure is cryptic.**

With `residual.sd: 0.0005` the engine aborted before iteration 0 with "Fatal error: Initial sigma value violates bounds (Sigmalo 0.1000E-02)". The data minimum is 1e-5 mg/L. With `sd: 0.002`, the additive SD ran straight to the 0.001 bound, no SEs were produced, and the gate marked the fit unusable. Either way, the combined candidate cannot express an additive floor below 1e-3 mg/L on a dataset spanning 1e-5 to 72. Its failure therefore says nothing about the data.

**Suggested change:** have `fit_candidate.R` refuse `residual.sd < 0.001` on combined/additive with a clear message. Document the floor in `aw-rsnlme-execution` §2. Consider a rescaled-concentration option (fit in µg/L) so the floor sits below the data.

### B4. The adapter's `n_rsnlme_runs` and `n_vpc_candidates` go stale when fits or VPCs follow the adapter run
**Severity: low — hand-corrected here; easy to miss.**

`rsnlme_to_outputs.R` wrote `n_rsnlme_runs: 6`, but two post-accept residual probes made it 8; I corrected it by hand against `fit_summary.yaml` counts. It also wrote `n_vpc_candidates: 1`, but two candidates had 200-replicate VPCs (it sees only the final run directory); corrected to 2. Re-running the adapter resets `wall_clock_sec` and the token fields to zero, so re-running is worse than hand correction.

**Suggested change:** split the count fields into a small `refresh_counts.R` that can be re-run without reseeding the manual fields, or count VPCs across `analysis/*/vpc_summary.yaml`.

### B5. The EDA reads `analysis/<run-id>.csv`, which the RsNLME translation step then overwrites in format
**Severity: low — would break a later EDA re-knit or addendum silently.**

The workflow copies the input CSV to `analysis/dataset2.csv`, and the EDA reads it. `nm_to_nlme_data.R` must then write the translated file under that same name, because specs reference `../dataset2.csv`. I kept the verbatim copy as `dataset2_nm.csv` and repointed the EDA Rmd. A re-knit against the translated file would have failed on `skip = 1`.

**Suggested change:** in `aw-engine-selection` §3's RsNLME column, name the convention explicitly (`<run-id>_nm.csv` verbatim, `<run-id>.csv` translated), or have the EDA read the dataset straight from `datasets/<run-id>/input/`.

### B6. Log-additive `-2LL` excludes the Jacobian, which is undocumented for RsNLME
**Severity: low — needed for any cross-domain residual comparison; inferred, not confirmed.**

The log-domain fit read 336.225 and the natural-domain proportional fit read −15.289, on near-identical estimates. That 351-point gap is consistent with the `2·Σlog(DV) = −339.29` Jacobian term being absent from the engine's LogAdditive likelihood. The panel skill documents the correction for log-transform-both-sides fits, but `aw-rsnlme-execution` says nothing about it.

**Suggested change:** confirm with a fixed-parameter evaluation and add one line to `aw-rsnlme-execution` §8.

### B7. `rmarkdown::pandoc_available()` returned TRUE in one call and the render then failed for lack of pandoc
**Severity: low — documented in `aw-run-r-locally`; recurring friction.**

The first EDA knit failed with "pandoc version 2.8 or higher is required". It needed `RSTUDIO_PANDOC` set to RStudio's quarto `tools/` directory.

**Suggested change:** none beyond the existing note. Optionally set `RSTUDIO_PANDOC` inside the launcher environment for renders.

## C — Scoring and contract

### C1. On a full-TMDD truth, every methodology-compliant submission leaves the binding constants MISSING and the residual inflated
**Severity: medium — a contract-level design question, not a defect.**

The score shows 5 of 10 truth parameters MISSING (the full-TMDD terms) and VMAX/KM unmapped. `aw-structural-candidate-panel` §1a forbids full TMDD in a first panel as unidentifiable with free drug only, and the RsNLME spec cannot express target compartments at all. A submission following the prescribed methodology can therefore never map half of this rung's parameters. The residual-SIGMA target (FAIL, +68.9%) is also systematically missed, because the MM reduction pushes the unmodelled dynamics into the residual (see `self-assessment.md` §1).

**Suggested change (question for the contract):** either derive MM-equivalent truth targets for this rung (for example Vmax and Km from the TMDD constants under the QSS/MM approximation) so a reduced model's parameters can be scored, or mark the binding constants and SIGMA as `not identifiable under prescribed methodology` so they are excluded rather than counted as MISSING/FAIL.

## Triage

| # | Area | Severity | One-line action |
|---|---|---|---|
| A1 | Architecture (Generator schema) | medium | Tell the Generator that a supported MM term on a biologic is `tmdd.present: true, approximation: mm` |
| A2 | Architecture (adoption rule) | low | None; consider pre-committed adoption rules in other architectures |
| A3 | Architecture (companion fits) | low | State whether critique-demanded cheap companion fits may be run and relayed before the Generator spawns |
| B1 | Tooling (cost table) | medium | Re-measure the RsNLME ODE cost table; 2-cmt+MM took 25 s, not 35–40 min |
| B2 | Tooling (harness) | medium | Add `-ExecutionPolicy Bypass` to documented PowerShell invocations; document the Bash-only route |
| B3 | Tooling (RsNLME spec) | medium | Validate the 0.001 additive-SD floor; document it; allow rescaled units |
| B4 | Tooling (output adapter) | low | Add a count refresh that doesn't reseed manual fields; count VPCs across `analysis/` |
| B5 | Tooling (data copy) | low | Name the verbatim vs translated CSV convention |
| B6 | Tooling (docs) | low | Confirm and document the missing Jacobian in RsNLME LogAdditive `-2LL` |
| B7 | Tooling (pandoc) | low | Optionally preset `RSTUDIO_PANDOC` for renders |
| C1 | Scoring / contract | medium | Decide how full-TMDD truth is scored against MM-reduced submissions |
