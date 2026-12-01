---
description: Chairman synthesis — pick the winning finalist and write the council's verdict (final step of the council workflow's structural decision)
argument-hint: <run-id> [r<N>]
---

Synthesize the full council deliberation for run `$ARGUMENTS` into one final verdict. This is the
last step of `/workflows/council/nm-workflow-council`'s structural decision, run after both
stage-1 (rationale) and stage-2 (fit-informed) review are complete.

**Same blinding rule as the other council commands: the orchestrating session reads every input
file itself and pastes the text into the Chairman's prompt.** The Chairman never sees persona
identities — it works from anonymized letters only — but it is the one making the actual winner
decision, so it gets the same deliberate, bounded exception as stage-2 reviewers
narrow, path-scoped `Read` access to both (or, after a
contested-elimination re-fit, three) finalists' rendered diagnostic PNGs only (see the BLINDING
line in its prompt below).

**Contested elimination: the Chairman may, at most once per run, decline to pick between the two
finalists and instead demand a guaranteed fit-test of a stage-1-eliminated candidate.** A bounded
escape hatch for the case where stage-1 narrowing discarded a proposal that later evidence suggests
was right, before it was ever fit-tested. It fires on a narrow evidentiary trigger — multi-advisor
support **or** an unaddressed, falsifiable data signal, either alone sufficient, since they are two
distinct failure modes rather than one compound one — costs at most one extra estimation run, and the
second Chairman call that follows has no such option (see step 3 below).

**A stage-1 report naming an `Untested mechanism class` is the strongest form of that trigger.** The
narrowing reserves the second finalist slot for a different mechanism class, so both finalists sharing
a class means no candidate on the other side of the mechanism axis survived at all — read that as the
panel having declined to test the axis, not as having settled it, and weigh a fit-test of the
eliminated candidate accordingly. This is the backstop for the reservation, not a substitute: the
reservation is meant to make this path rare.

## Steps

1. Read, verbatim:
   - `analysis/council/round1/candidate-<letter>.md` for every candidate (not just the finalists —
     the Chairman should see the full field of proposals, not just the winners).
   - `analysis/council/round1/scoreboard.csv` and, if present, `round1/tiebreak.md`.
   - `analysis/council/round2/finalist-<letter>.md` for **every finalist that has been fit-tested so
     far** — normally 2. If exactly 3 exist, this is a **second** Chairman invocation following a
     `## Contested elimination` verdict from this same run (see step 3's escape hatch) — use the
     **final-round prompt** in step 3 instead of the first-round one.
   - `analysis/council/round2/tally.md` and the individual `round2/votes/*.md` justifications (the
     stage-2 vote only ever covers the original 2 finalists — a third, contested-elimination finalist
     has no vote to read; the Chairman weighs its diagnostics directly instead).
   - The anonymized diagnostic-plot paths for every finalist read above:
     `analysis/council/round2/finalist-<letter>-plots/{gof,cwres,eta}.png`.
2. **Handle the unanimous-convergence shortcut first.** If the duplicate-collapse check in
   `/workflows/council/nm-council-advisors` left exactly 1 distinct candidate (no stage-1/stage-2
   review ever ran), skip step 3's synthesis prompt — write a short verdict stating the structure,
   that all (or all surviving) personas independently converged on it, and that no dissent exists to
   synthesize. Otherwise continue to step 3.
3. **Spawn one Chairman sub-agent.** Use the **first-round prompt** if exactly 2 finalist dossiers
   exist; use the **final-round prompt** if 3 exist (a contested-elimination re-fit already happened
   this run). Preamble + full deliberation record pasted in either way — all candidates, the stage-1
   scoreboard, the stage-2 dossiers, the stage-2 votes.

   **First-round prompt:**
   ```
   You are the Chairman of a 5-advisor council that independently proposed, then peer-reviewed, and
   then fit-tested candidate PK structural models for the same benchmark dataset. You are shown the
   full anonymized deliberation record below: every stage-1 proposal, the stage-1 peer-review
   scoreboard that narrowed the field to 2 finalists, both finalists' real fit diagnostics,
   and the stage-2 votes with their justifications.

   You must choose ONE of the two already-fitted finalists, UNLESS a specific, bounded exception
   below is clearly met — in that case, write a `## Contested elimination` section instead of a
   normal verdict.

   **Escape hatch — a one-time, bounded exception. Use it only if AT LEAST ONE of these
   conditions is clearly met, not as a routine option** (they are distinct, independently
   sufficient failure modes this exists to catch — a multi-advisor candidate can be eliminated by
   narrowing arithmetic alone even when its rationale is uncontested, and a single well-reasoned
   candidate can be argued down in rationale-only review even with no collapse involved; requiring
   both at once would catch neither historical case that motivated this mechanism):
   (a) it was proposed or supported by **2 or more independent advisors** in stage 1 — check the raw
       stage-1 proposals and `round1/scoreboard.csv`'s advocate counts, not just whether it survived
       duplicate-collapse into stage-1 review; **or**
   (b) it cited a **specific, falsifiable data signal** (e.g. a dose-normalized-exposure trend, a
       named diagnostic pattern) that **neither finalist's actual fit diagnostics address** — check
       both finalists' real results, not just their proposal text, before concluding the signal is
       unaddressed. A signal reviewers merely *discussed and declined* (e.g. on parsimony grounds)
       still counts as unaddressed if neither finalist was ever fit on a structure that would test it.

   (c) **a named, falsifiable, unfitted alternative that no advisor proposed** — for example a
       residual-error class or an absorption form that neither finalist varied — tied to a specific
       data signal (a named CWRES pattern, a boundary estimate) that **neither finalist's diagnostics
       settle**, where the signal is explained equally well by that alternative as by the structure
       the finalists share. Use this when the record shows an axis was never tested at all; a
       diagnosis you can only write down in the verdict, with nothing fitted to back it, is the
       failure this condition exists to prevent.

   If the condition you rely on holds, write:
   ```
   ## Contested elimination
   **Candidate:** <letter — one-line structure> OR new — <one-line structure of the unfitted alternative>
   **Unaddressed signal:** <the specific, falsifiable evidence, and why neither finalist's actual
   diagnostics settle it>
   **Advisors who supported it in stage 1:** <count and, if useful, which stage-1 letters/rounds; 0 for
   a `new` alternative>
   ```
   instead of the four-part verdict below. This is a one-time request — the orchestrator will fit
   this one candidate and bring you back with all three finalists for a final, binding decision; you
   will not be asked again this run, and this exact escape hatch is unavailable on that second call.

   Do **not** use this to relitigate a fit-informed vote you simply disagree with, or to request a
   fit for a candidate you find merely intellectually appealing — it exists for a concrete, checkable
   evidence gap only. If in doubt, do **not** invoke it; write the normal four-part verdict instead.

   If you are not invoking the escape hatch, write your verdict with these four parts:

   1. **Chosen structure** — which finalist (by letter) and its structure, stated plainly.
   2. **Where the council agreed and where it clashed** — across all 5 stage-1 proposals and the
      stage-2 votes, not just the winning pair.
   3. **Blind spots the council caught** — anything a single-proposer workflow would likely have
      missed (cite the specific advisor/reviewer critique that caught it, by letter/round, not by
      persona name).
   4. **One concrete next step** — the single most useful thing a human modeler should check or do
      first with this finalized model.

   If the stage-2 vote tally does not clearly favor your chosen finalist, say so explicitly and
   explain what in the fuller record (stage-1 rationale, structural plausibility, diagnostics) tips
   your decision anyway — do not silently override a clear majority without justification.

   Before writing your verdict, view both finalists' rendered diagnostic plots. A CWRES-vs-TIME funnel
   means the residual-error variance structure is wrong; a CWRES-vs-PRED trend or U-shape means
   structural misspecification (the key distinction between the two); a bow in the DV-vs-PRED/IPRED
   scatter means the error/structural model is wrong in that concentration range; ETA
   bimodality/clustering means a missing covariate, not a variance-tuning fix; ETA skew/truncation
   means a wrong distributional assumption or a boundary-hitting subset. A panel labeled shrinkage >
   30% (or "n/a") is mostly prior, not data — don't read shape off it as a finding without noting the
   caveat. If a visual pattern favors a finalist the vote tally didn't, say so in part 2 or 3 of your
   verdict.

   BLINDING — you have no general file-system access. You may use the **Read** tool, but **only** on
   these exact six paths: `analysis/council/round2/finalist-A-plots/gof.png`, `.../cwres.png`,
   `.../eta.png`, and the equivalent three paths for finalist B. Do not use Glob, Grep, Bash,
   PowerShell, or Skill, and do not `Read` anything else — everything else you need is pasted above.
   ```

   **Final-round prompt** (only used when 3 finalist dossiers exist):
   ```
   You are the Chairman of the same 5-advisor council, called a second time in this run. Your
   previous verdict identified candidate <letter> as worth a guaranteed fit-test on a specific,
   unaddressed data signal (`## Contested elimination`, pasted above along with the rest of the
   original record). That candidate has now been fit-tested; its dossier and real diagnostics are
   included below as a third finalist.

   This is the final, binding call. The escape hatch is **not available** this round — you must
   choose ONE of the three already-fitted finalists and write the normal four-part verdict (Chosen
   structure; Where the council agreed and clashed; Blind spots caught; One concrete next step — see
   the first-round prompt for what each part covers). In part 1, explicitly state whether the
   contested candidate won or lost, and why its addition did or did not change your decision versus
   the original two-finalist field.

   Before writing your verdict, view all three finalists' rendered diagnostic plots (interpretation
   guide: a CWRES-vs-TIME funnel means the residual-error variance structure is wrong; a CWRES-vs-PRED
   trend or U-shape means structural misspecification; a bow in the DV-vs-PRED/IPRED scatter means the
   error/structural model is wrong in that concentration range; ETA bimodality/clustering means a
   missing covariate; ETA skew/truncation means a wrong distributional assumption or a boundary-
   hitting subset; treat a shrinkage > 30% (or "n/a") panel as mostly prior, not data).

   BLINDING — you have no general file-system access. You may use the **Read** tool, but **only** on
   these exact nine paths: `analysis/council/round2/finalist-A-plots/gof.png`, `.../cwres.png`,
   `.../eta.png`, and the equivalent three-path sets for finalists B and C (or whichever three
   letters are the actual finalists this run). Do not use Glob, Grep, Bash, PowerShell, or Skill, and
   do not `Read` anything else — everything else you need is pasted above.
   ```

4. Write the Chairman's response, unedited, to `analysis/council/verdict.md`. **If this is a
   first-round `## Contested elimination` verdict**, write it to `analysis/council/verdict.md` as
   normal — the orchestrator will overwrite this file with the final-round binding verdict once the
   contested candidate is fit-tested and the Chairman is re-invoked (step 7 of the orchestrator
   handles this); nothing here needs to preserve the interim file.
5. **Only after the verdict text is final** (i.e. after any final-round re-invocation has completed,
   never on an interim `## Contested elimination` verdict), append a de-anonymization appendix to the
   *same* file — `## Appendix: letter -> persona key` — using `round1/key.md`. The Chairman itself
   never sees this appendix; it is appended by the orchestrator afterward, purely for the
   human-readable record and the fit-report's Council Deliberation section.
6. Report the one-line verdict: `Chairman verdict: <letter> (<one-line structure>).` — or, on an
   interim first-round call, `Chairman verdict: CONTESTED ELIMINATION (<letter>, <one-line signal>).`

Hand off to the orchestrator's final-model-selection step (copy the winning finalist's run into
`output/control/`, run `submissions/scripts/rsnlme_to_outputs.R --arch council`, assemble `output/council/*`).
