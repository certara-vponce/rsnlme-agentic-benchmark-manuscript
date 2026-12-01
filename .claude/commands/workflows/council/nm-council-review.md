---
description: Anonymize council candidates and run a peer-review / voting round (stage 1 rationale-only narrowing, or stage 2 fit-informed voting)
argument-hint: <run-id> [r<N>] <stage:1|2>
---

Run one peer-review round of the council workflow for run `$ARGUMENTS` (first token: run-id; optional
`r<N>` replicate; last token: `1` or `2`; `<run-dir>` = `<run-id>-r<N>`). This command is invoked twice by `/workflows/council/nm-workflow-council` — once
to narrow 5 stage-1 proposals to 2 finalists (rationale only, no fitting), and once to gather a
fit-informed vote between the 2 already-fitted finalists.

**Same blinding rule as `/workflows/council/nm-council-advisors`: the orchestrating session is the
only thing that reads project files. Every reviewer sub-agent receives only pasted text and carries
the same "do not attempt file-system access" guard as the advisor prompts** — with one deliberate,
bounded exception added stage-2 reviewers get narrow, path-scoped
`Read` access to the two finalists' rendered diagnostic PNGs only (see stage 2's BLINDING block
below). Stage 1 (pre-fit, no plots exist yet) is untouched.

---

## Stage 1 — rationale-only narrowing (5 -> 2)

Preconditions: `analysis/council/round1/raw/<persona-slug>.md` exist for all non-collapsed personas
(written by `/workflows/council/nm-council-advisors`); at least 3 distinct candidates survived the
duplicate-collapse check (if only 2 survived, this command is skipped entirely — the orchestrator
sends both straight to stage 2; if only 1 survived, stage 2's comparison is skipped too).

1. **Anonymize.** Assign each distinct candidate a randomized letter (A, B, C, … — order unrelated to
   persona identity or the order advisors were listed). Write a scrubbed copy of each to
   `analysis/council/round1/candidate-<letter>.md`: strip any self-identifying language, persona
   references, or "as the X advisor" framing, keeping only the `## Candidate structure proposal`,
   `### Rationale`, and `### Biggest risk` sections. Write the private mapping (letter → persona
   name(s), noting collapse credits) to `analysis/council/round1/key.md`. **`key.md` is never
   included in any sub-agent prompt — the orchestrator alone reads it, to know which candidate to
   withhold from each reviewer in the next step.**

2. **Spawn 5 reviewer sub-agents** (one per persona — a *fresh* call, no memory of that persona's own
   stage-1 proposal). Each reviewer's prompt contains: the shared preamble below, then the text of
   every anonymized candidate **except the one belonging to that persona** (via `key.md`; if that
   persona's proposal was collapsed into a candidate that also credits another persona, still
   withhold it from both credited personas' reviews).

   ```
   You are one of 5 independent peer reviewers for a panel of anonymous candidate PK structural-model
   proposals. You do not know who wrote any of them (not even whether one is your own). Review each
   candidate on structural plausibility and identifiability given the study design described inside
   each candidate's rationale. Do not attempt file-system access — everything you need is pasted below.

   For each candidate, in the order given, write one line: the letter, a 1-sentence critique, and the
   single biggest blind spot you see in it. Then give your full best-to-worst rank order of all the
   candidates shown to you (e.g. "Rank: B > D > A > C").

   Rank on what the described evidence supports and on what a fit would be able to distinguish --
   not on prior expectation of what is usual. In particular: **parsimony alone is not a reason to
   rank a candidate last.** If a candidate is the only one testing a mechanism the study brief or
   the exploratory findings point at, saying "the simpler model is more likely" is a prior, not a
   critique of that candidate -- rank it on whether the data described could actually identify it,
   and if you rank it low, name the evidence that argues against the mechanism rather than its
   novelty. A candidate no one else duplicates is not thereby weaker.
   ```

3. **Aggregate — Borda count, averaged per reviewer.** For a reviewer ranking *k* candidates, award
   `k` points to the 1st choice, `k-1` to the 2nd, down to `1` point for last. Then, for each
   candidate, compute

   ```
   mean Borda = (sum of its points) / (number of reviewers who actually ranked it)
   ```

   > **Divide by the number of reviewers who saw it — not by 5.** A candidate withheld from N
   > personas by the duplicate-collapse rule is ranked by only `5 - N` reviewers, so a raw *sum* caps
   > its attainable score while leaving the other candidates' cap untouched — a candidate can be
   > *algebraically* unable to finish first purely because several advisors agreed with it. Popularity
   > must not be a scoring penalty. Record `n_reviewers` per candidate so a thin denominator (and the
   > wider variance that comes with it) is visible rather than hidden inside an average.

3a. **Classify each candidate by mechanism class before advancing anything.** A candidate's class is
   its combination of the *mechanism-defining* axes — elimination linearity (linear vs
   saturable/mixed), and each of target-mediated disposition, multi-analyte linkage, and cellular
   kinetics present/absent. Candidates differing only in compartment count, absorption order, error
   model or IIV layout are the **same** class; those are base-structure variations, not different
   mechanisms. Write the class beside each candidate in `scoreboard.csv`.

3b. **Advance two finalists, reserving the second slot for a different mechanism class.**
   - **Finalist 1** = the highest mean Borda overall.
   - **Finalist 2** = the highest mean Borda among candidates whose mechanism class **differs** from
     Finalist 1's, whenever at least one such candidate exists. Only if every remaining candidate
     shares Finalist 1's class does Finalist 2 fall back to the highest mean Borda overall.

   **Why the reservation exists.** Rationale-only ranking is the weakest instrument in this workflow:
   reviewers are judging text, before any data has spoken, and a mechanism that is unfamiliar or less
   parsimonious is exactly the kind of candidate a panel down-ranks on priors. Advancing the top two
   by score alone therefore lets a *majority preference* eliminate the only candidate that would have
   tested a distinct mechanism — and once both finalists share a class, no amount of fit-informed
   voting in stage 2 can recover it, because the mechanism was never fitted. The reservation costs
   nothing: still exactly 2 fits, still the same budget. It buys the one thing stage 2 cannot supply
   for itself — a fitted comparison across the mechanism axis rather than within one side of it.

   This is deliberately a *structural* reservation, not a scoring adjustment. Re-weighting scores to
   favour minority proposals would distort the peer review; reserving a slot leaves every score
   untouched and changes only what the panel is required to put to the test.

3c. **If the reservation changes which candidate advances, say so.** Record in
   `scoreboard.csv` (`advanced_reason` = `top_score` | `mechanism_reservation`) and name it in the
   step-6 report. If a mechanism class is present among the proposals but ends up in **neither**
   finalist, name that class and the letter that carried it — an untested mechanism must be visible,
   not silently dropped, and the Chairman's contested-elimination path exists precisely for it.

4. **Tie-break cascade**, applied only if needed to fill a finalist slot, and **within whichever pool
   that slot draws from** (all candidates for slot 1; the different-class candidates for slot 2 when
   the reservation applies): (a) most 1st-place votes wins; (b) if still tied, fewest last-place votes
   wins; (c) if still tied, spawn one dedicated tie-break sub-agent given only the tied candidates'
   anonymized text plus the critiques they received, and ask it to pick one. Write the outcome to `analysis/council/round1/tiebreak.md`
   (omit this file if no tie-break fired).

5. Write `analysis/council/round1/scoreboard.csv` with columns
   `letter,borda_sum,borda_mean,n_reviewers,mechanism_class,firsts,lasts,advanced,advanced_reason`
   (`advanced` = `true`/`false`).

6. Report: `Stage 1: Finalists = <letter1> (<mean1>, <class1>, top_score), <letter2> (<mean2>,
   <class2>, <top_score|mechanism_reservation>).` If any mechanism class present in the proposals
   advanced neither finalist, add: `Untested mechanism class: <class> (candidate <letter>).`

Hand off to the orchestrator's stage-2 fit step, then back to this command with stage `2`.

---

## Stage 2 — fit-informed voting (2 finalists)

Preconditions: both finalists have been fit on RsNLME (a `<tag>.yaml` spec run with
`scripts/run_rsnlme.ps1`, per the orchestrator's step 5 — not by this command) and the orchestrator has written one anonymized dossier per finalist to
`analysis/council/round2/finalist-<letter>.md`, reusing each finalist's stage-1 letter. Each dossier
contains: the candidate's structure block + rationale excerpt (from stage 1) plus its real fit
diagnostics — OFV, converged / `usable` status, condition number, any RSE>50%(THETA)/
>70%(OMEGA,SIGMA) flags, any shrinkage>30% flags, any boundary estimate — scrubbed of persona
identity and of the spec tag/filename (which could leak the persona via naming). The orchestrator has
also copied each finalist's rendered diagnostic PNGs to an anonymized path,
`analysis/council/round2/finalist-<letter>-plots/{gof,cwres,eta}.png` (copied and renamed from
`analysis/<letter>-<tag>/diagnostics/*.png`, stripping the real `<tag>` for the same reason the
dossier text is scrubbed).

1. **Spawn 5 reviewer sub-agents**, same 5 personas as stage 1 (including the Naive Fitter — judging
   real fit diagnostics needs no EDA exposure, so its stage-1 exclusion from EDA does not apply
   here). **No candidate is withheld this round** — with only 2 finalists, excluding "own" would
   leave nothing to compare, and the evidence (not raw intuition) is doing the work now. Each
   reviewer sees both dossiers and both finalists' plots.

   ```
   You are one of 5 independent reviewers choosing between 2 already-fitted candidate PK structural
   models for the same dataset. You are shown each candidate's structure and its real fit
   diagnostics.

   BLINDING — you have no general file-system access. You may use the **Read** tool, but **only** on
   these exact six paths: `analysis/council/round2/finalist-A-plots/gof.png`, `.../cwres.png`,
   `.../eta.png`, and the equivalent three paths for finalist B. Do not use Glob, Grep, Bash,
   PowerShell, or Skill, and do not `Read` anything else — never `datasets/<run-id>/truth/` or
   `code/`, never a project-state doc, never anything that could reveal a persona identity beyond the
   letter. Everything else you need is pasted below.

   View both finalists' plots before voting. A CWRES-vs-TIME funnel means the residual-error variance
   structure is wrong; a CWRES-vs-PRED trend or U-shape means structural misspecification (the key
   distinction between the two); a bow in the DV-vs-PRED/IPRED scatter means the error/structural
   model is wrong in that concentration range; ETA bimodality/clustering means a missing covariate,
   not a variance-tuning fix; ETA skew/truncation means a wrong distributional assumption or a
   boundary-hitting subset. A panel labeled shrinkage > 30% (or "n/a") is mostly prior, not data —
   don't read shape off it as a finding without noting the caveat.

   A candidate with poor RSE or high shrinkage on its distinguishing parameters is weakly
   *identified* at this sample size — that is a different claim from the mechanism being *wrong*.
   Before voting against a candidate on identifiability grounds alone, check whether it also loses
   on the fit statistic by a margin that actually clears a threshold: nested candidates need
   ΔOFV past the χ² cutoff for their degrees-of-freedom difference (3.84 for 1 df, 5.99 for 2 df);
   non-nested candidates need a real AIC/BIC gap, not just a numerically smaller OFV. A small,
   non-significant OFV difference plus bad RSE/shrinkage on the losing candidate's own parameters
   means the data can't distinguish the two models well — not that the worse-identified one is
   incorrect.

   Cast exactly one vote for the candidate you would select, and justify it by citing at least one
   concrete diagnostic number (OFV **and** the threshold it does or doesn't clear, an RSE%, a
   shrinkage%, or the condition number) **or** a specific visual observation (e.g. "candidate B's
   CWRES-vs-PRED shows a clear downward trend, suggesting structural misspecification") — not just a
   structural preference.

   Respond as: `Vote: <letter>` followed by 2-4 sentences of justification.
   ```

2. Write each raw vote to `analysis/council/round2/votes/<persona-slug>.md`.
3. Tally the majority (best of 5) to `analysis/council/round2/tally.md`
   (`letter,votes_for,voter_personas`). **This tally is advisory input to the Chairman, not a
   binding decision** — `/workflows/council/nm-council-chairman` may synthesize a different verdict
   if the deliberation record (stage-1 rationale + stage-2 diagnostics + this tally) supports it, but
   must explain why if it overrides a clear majority.
4. Report: `Stage 2: <letter> received <n>/5 votes.`

Hand off to `/workflows/council/nm-council-chairman $ARGUMENTS` next.
