---
name: aw-run-findings
description: Write the per-run findings file after a fitting run is scored — architecture and tooling improvements observed while executing the run, captured as dev-actionable items. Load this at every architecture's post-scoring findings step (the step after the self-assessment). Covers what belongs here versus in self-assessment.md, the category/severity scheme, and the rule that a fitting session records findings but never applies them.
---

# Per-run findings

After a fitting run is scored, two reflective artifacts get written, and they answer different
questions:

| File | Question | Scope |
|---|---|---|
| `self-assessment.md` | *Why did this scored axis miss?* | Only axes the score report marks WARN or FAIL |
| **`run-findings.md`** | *What should the architecture, the tooling, or the project do better?* | Anything observed while executing the run |

Both live in `scoring/<arch>/<run-id>-r<N>/`. This skill owns the second.

## 1. Why this file exists separately

`self-assessment.md` is keyed to the score report's WARN/FAIL list. That makes it precise about
recovery accuracy and blind to everything else: a run can score a clean 7/7 while hitting a broken
helper script, a misleading plot annotation, a duplicated dispatch prompt and a sub-agent that
returned before its run finished — and none of it belongs in a file organised by scored axes.

Those observations are the most perishable knowledge a fitting run produces. They exist only in the
session transcript, they are obvious while the run is fresh and unrecoverable afterwards, and they
are exactly what a dev session needs in order to improve the benchmark rather than just measure it.
Write them down while they are cheap.

**A finding does not need to have caused a scored miss to belong here.** Most will not have.

## 2. What goes in

Three categories. Not every run produces items in all three.

### A — Architecture

The workflow's own design: decomposition, what each agent is and isn't asked to do, where a judgement
runs unchecked, gates, loop structure, prompt construction, information flow between agents.

Useful things to notice: a stage whose output nothing reviews; a described property that no longer
matches behaviour; an instruction a compliant run had to argue its way out of; duplicated prompt text
where one dropped clause would be a silent correctness hole; an agent making a recommendation it
lacks the context to make well.

### B — Tooling

Scripts under `submissions/scripts/`, the launcher, skill reference material, report templates,
harness behaviour.

Highest value: anything that **fails quietly**. A helper that emits a plausible wrong number is worse
than one that errors, because it survives review. A reference table that is wrong for the installed
version. A default that is unsafe under parallel execution and only safe because every call site
remembers to override it. A rendering path that silently drops content.

### C — Scoring and contract

Scorer behaviour, `truth.yaml` mapping conventions, leaderboard schema, artifact contract. Includes
scoring-*design* questions — e.g. a rung whose truth parameterisation guarantees WARNs for any
submission following prescribed methodology. Frame these as questions for a contract-level decision,
not as defects.

## 3. Entry format

Per item:

```
### <ID>. <One-line claim, stated as the problem not the fix>
**Severity: <high | medium | low> — <why that severity, in a clause>.**

<What was observed, with the specific numbers, file paths, or messages. Cite the evidence, not an
impression.>

<Why it matters — the consequence if left alone. For a quiet failure, say what it looks like when it
bites.>

**Suggested change:** <concrete and scoped enough that a dev session can act without re-deriving the
diagnosis.>
```

IDs are `A1, A2, … B1, B2, … C1, C2, …` so the triage table can reference them.

**Severity is about consequence, not effort:**

- `high` — caused (or could cause) a wrong result, or a mandated control that is not actually working.
- `medium` — wastes real budget, risks a wrong result under plausible conditions, or makes a contract
  field unusable.
- `low` — friction, clarity, or a one-off cost already absorbed.

Close with a triage table: `| # | Area | Severity | One-line action |`, one row per item, so a dev
session can prioritise without reading the whole file.

## 4. Rules

- **Record, never apply.** A fitting session that has seen its rung's score is no longer blind for
  that rung, so it must not edit skills, workflow files, or scripts that shape fitting decisions.
  Write the finding and stop. A dev session triages.
  - Narrow exception: a change with no bearing on any fitting decision — a rendering bug, a wrong
    reference table, a helper that fails to populate a field — may be fixed if the user asks for it
    directly. Record it here as fixed-in-session with what changed, so the dev session knows not to
    re-triage it.
- **Cite evidence, not impressions.** "The shrinkage helper reads the wrong `omega.csv` row, so it
  reports 0.0007% instead of 3%" is actionable. "Shrinkage
  parsing seems off" is not.
- **Attribute to a place in the pipeline**, where one applies — which worker, which step, which
  script. A finding a dev session cannot locate is a finding it cannot fix.
- **Write it even when there is nothing to report.** A one-line file saying the run was clean is
  itself informative when someone later sweeps the ladder for patterns; a missing file is ambiguous
  between "clean" and "skipped".
- **Do not duplicate `self-assessment.md`.** If a finding explains a scored miss, it belongs there.
  Cross-reference rather than restating — though a skill defect that *both* caused a miss and is
  worth fixing generally can legitimately appear in both, from its two different angles.
- **Do not restate sealed content.** Same rule as the self-assessment: reflect on the comparison the
  score report already published, do not open a second channel for `truth.yaml`.

## 5. How it gets used

A dev session sweeps `scoring/*/*/run-findings.md`, triages by severity across runs, and folds
recurring items into the relevant skill, workflow file, or script. Findings that recur across
architectures are the strongest signal — they indicate shared infrastructure rather than one
workflow's quirk.

The step sits at the end of a long workflow file, after the result has already been reported, so it
is easy to skip. Write the file before the final summary, and write a one-line file when the run was
clean (§4), so a missing file always means "skipped".
