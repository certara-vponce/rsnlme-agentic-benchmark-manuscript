---
name: aw-eda-pmx
description: Pharmacometric exploratory data analysis on a simulated dataset before any model is fit. Load this in the EDA step of any fitting workflow (single-react, council, orchestrator-workers, evaluator-optimizer all load it), when asking "what does the data look like?" before structural exploration, or when the user wants a one-page picture of a run's input CSV. Covers the design-integrity gate that runs before any shape block is interpreted (dose-record vs observation-time consistency, and whether sampling jitter is real), the standard plot panel, the summary tables to compute, the calibration the outlier / secondary-peak / nominal-time-binning rules require before their counts mean anything, the NCA-based exposure metrics, and the two deliverables produced from one computation — the agent-facing `submissions/<arch>/<run-id>/analysis/eda_notes.md` + PNGs, and the human-facing R Markdown EDA report (`eda-report.Rmd` / `.html`).
---

# Exploratory PMX EDA

EDA is the first stage of the multistep workflow: look at the data **before** fitting anything. The
output is a small, scannable report that informs the workflow's model-build step.

The panel below follows the EDA section of a standard pop-PK analysis plan. Every plot and table
exists to answer named questions — those questions are stated alongside each block, and §4 is where
the answers get written down. A plot rendered but not interpreted is not a deliverable.

## 1. Inputs

The EDA runs on a blinded dataset at `datasets/<run-id>/input/` (the run-id is `dataset<k>`, e.g. `dataset1`):

- `<run-id>.csv` — the event-record dataset (`C, ID, TIME, DV, AMT, EVID, MDV, CMT, DVID, RATE, ADDL, II, [covariates]`).
- `README.md`, `dps.xlsx` — dataset documentation sidecars. **Read them before plotting** — the study
  brief, units, and any BLQ/assay statement live there, not in the CSV.

The dataset's generation code and `datasets/<run-id>/truth/truth.yaml`
are **sealed** — a fitting workflow must **not** read them during EDA (blinding). No truth values or
truth-aware overlays are consulted at this stage.

### 1a. Establish the design first

Before plotting, derive these from the CSV + README and state them at the top of `eda_notes.md`.
Most blocks below are conditional on them, and getting them wrong silently invalidates the panel:

| Fact | How to derive | What it gates |
|---|---|---|
| **Dose levels / cohorts** | distinct `AMT` on `EVID` 1/4 records | Dose-normalized blocks; stratification |
| **Treatment arms** | an arm/treatment column, **if one exists** | Stratification; the design table |
| **Single vs multiple dose** | `ADDL`/`II` populated, or >1 dose record per subject | The NCA interval for exposure metrics |
| **Analytes** | distinct `DVID` (or `CMT`) on observation rows | Whether the panel repeats per analyte |
| **Sampling richness** | observations per subject vs the cohort's nominal schedule | Whether individual profiles are subset |
| **Covariates** | non-reserved columns | The covariate + exposure-covariate blocks |
| **BLQ handling** | the README's BLQ/LLOQ statement; a BLQ/flag column if present | The BLQ block, and the residual-error recommendation |
| **Modality** | the README study brief (small molecule / mAb / ADC / cell / oligo) | Whether the ADA block applies |

Four traps:

- **Stratify by the columns that exist, not the ones you expect.** Do not facet by `ARM`, `STUDY`,
  `TRT` or similar unless that column is genuinely in the CSV. Where there is no arm/treatment
  column, **dose level is the stratifying axis**, and the design table says so explicitly.
- **Covariates repeat on every row.** Reduce to one baseline record per subject before any covariate
  distribution, summary table, correlation or exposure-covariate plot, or the distributions get
  weighted by how many samples each subject happens to have.
- **Absence of a BLQ column is not evidence of no BLQ, and neither is a clean-looking `DV`.** Take
  the answer from the README's explicit statement. If the README is silent and there is no flag
  column, record "BLQ status not documented" — do not infer an LLOQ from the smallest observed `DV`.
- **Any Cmax-relative or early-timepoint statistic** (e.g. "X% of Cmax reached by time T") must be
  attributed to its **assigned nominal sample time** from the dataset's own schedule (the README's "PK
  sampling schedule (nominal times)" list) — assigned by §3.0's rule, which is *not* nearest-value —
  never to the median of raw *actual* `TIME` values inside an
  ad hoc window. Actual draw times drift around their nominal target; labeling a pooled window by its
  own raw-time median invents a timepoint nothing was actually sampled at and, because concentration is
  changing fastest during early absorption, silently mixes earlier and later true concentrations under
  one misleading label. This happened for real: a window of actual times 0.02–0.36 h (all drawn against
  the **nominal 0.25 h** timepoint) was labeled "~0.15 h" — its own raw-time median — and the resulting
  34%-of-Cmax figure was quoted as if it applied to true t=0.15 h, a timepoint no sample in the set was
  actually drawn at. Report the **nominal time**, the **actual-time range** pooled into it, and **n**
  together, e.g. "34% of median Cmax at nominal t=0.25 h (actual range 0.02–0.36 h, n=43)" — never a
  bare fraction with no nominal time and range attached.

**Multi-analyte runs (>1 `DVID`):** the individual, spaghetti, dose-normalized and exposure blocks
are computed **per analyte** — never pool analytes on one axis. Either facet by analyte or emit one
file per analyte (`…-dvid1.png`, `…-dvid2.png`, …).

### 1b. One EDA per dataset — extended, not repeated

**EDA runs once for a given dataset, unless the user asks for a re-run.** It is not repeated per
candidate model, per loop iteration, or per worker. Downstream steps read `eda_notes.md`; they do not
regenerate it.

The baseline panel in §2 is a **standard recipe, identical for every dataset** — it does not need to
be redesigned per run-id. What *is* per-dataset is the judgement that follows:

1. Render the baseline panel and write both deliverables (§5): `eda_notes.md` + PNGs, and the R Markdown
   report (`eda-report.Rmd` / `.html`).
2. **Assess completeness for this specific dataset** and record the verdict: does the standard panel
   actually answer §4's questions here, or does this design need something the recipe doesn't cover?
   State it either way — "standard panel sufficient" is a finding, not silence.
3. If a downstream step (model-build, an Evaluator critique, a worker, the user) asks something the
   EDA didn't answer, **append to the existing `eda_notes.md` under `## Addenda`**, naming who asked,
   what was added, and what it showed. Do not regenerate the panel and do not start a second notes
   file — the record should show how the EDA grew and why.

This keeps one auditable EDA per dataset while letting agent feedback extend it.

### 1c. Design integrity — run this before interpreting any shape block

Two record-level defects can invalidate every shape-reading block in §2 while leaving the rendered
panel looking entirely clean:

1. **`TIME` disagrees with the dose history** — an observation timestamped on the wrong side of its
   own dose, so a post-dose peak is recorded as a pre-dose trough.
2. **`TIME` disagrees with `DV`** — `DV` generated on the nominal sampling grid while `TIME` carries
   jitter around it, so the concentration and the timestamp describe different instants.

Both are observed, not hypothetical. Both are silent in blocks A–H: a within-interval concentration
*rise* reads as a secondary-peak mechanism, and an inflated early concentration reads as fast
absorption. The NCA, the variability tables and the outlier screen say nothing. So these checks run
**first**, from the blinded bundle alone, and their verdict goes at the top of `eda_notes.md` beside
the §1a design facts — because every §2 interpretation is conditional on it.

Emit one figure, `00-design-integrity.png`: (i) DV split by which side of its dose each near-dose
sample falls on, per intra-regimen dose time; (ii) within-nominal-bin `log DV` against actual-time
deviation from nominal, for the steep-region timepoints, with the fitted slope annotated.

#### 1c-i. Dose ↔ observation time consistency — multiple-dose designs

Run whenever `ADDL`/`II` are populated or any subject carries >1 dose record. Five cheap
computations; report each as a **number with its comparison**, never as a bare pass/fail:

| Check | Computation | It fires when |
|---|---|---|
| **Near-dose bracket** | For each intra-regimen dose time, take the observations falling within a narrow window either side (±`min(1 h, 0.05·II)`) and compare the pre-dose side against the post-dose side — median ratio, plus a within-subject paired test where subjects contribute to both sides. | The two sides **do not differ**. A dose must raise the central concentration; a null difference means the records are not on the side their `TIME` claims. Median ratios of 0.94–1.09 with every p > 0.47 is what this looked like on a real bundle. |
| **Expected increment** | Size the step a dose *must* produce: `AMT / Vc_apparent`, with `Vc_apparent` taken from the first dose (IV bolus: `AMT / C(first post-dose)`; otherwise from `Dose/AUC` and the terminal slope). An order of magnitude is enough. | The observed step is a small fraction of the expected one. A 250 mg bolus into an apparent Vc of 29 L must roughly double a 10 mg/L trough — if it visibly does not, the timestamps are wrong, not the pharmacology. |
| **Monotonicity across a dose-free interval** | Pair each subject's consecutive observations that bracket **no** dose record, and count the pairs where concentration rises. | Any material count. After a bolus the central concentration is a sum of decaying exponentials with positive coefficients — monotone decreasing. A rise across a dose-free interval is *impossible*, not merely odd. 17/17 subjects rising a median 3.4-fold is a decisive result, and it needs no model. |
| **Dose-free trough** | Where the design provides a nominal time that sits the same interval after its preceding dose as an intra-regimen time but has **no** dose at it (typically the first post-last-dose sample), compare the two. | They differ by more than variability explains. Two nominally equivalent post-dose intervals reading 8-fold apart is a timing inconsistency, not accumulation. |
| **Duplicate / collided times** | Count exact duplicate `(ID, TIME)` pairs among observation records, and `(ID, TIME)` collisions between an observation and a dose record. | Any. Duplicates are the signature of times floored or rounded onto a grid — the resolution is lost, and two samples from different instants become indistinguishable. An observation sharing `TIME` with its own dose is resolved by **record order**, so its predicted value depends on row position rather than on the design; say which side the row order puts it on. |

**Trough-only branch.** When the doses after the first carry only pre-dose samples, the bracket and
the expected increment have no post-dose side. Report both as "not computable: trough-only design",
never as passed. Use two checks in their place:
- **Dose-free trough comparison.** Compare a sample taken `τ` after the last dose (no dose follows it)
  with the pre-dose troughs, which also sit `τ` after their preceding dose. A ratio near 1 at steady
  state is consistent; a large gap is a timing inconsistency, the same reading as the table's
  dose-free trough row.
- **Accumulation against the first-interval slope** (§3.7a). It is also a structural cue.

Also flag, separately: any observation with a non-trivial `DV` timestamped **before the subject's
first dose** (and not documented as a predose/baseline sample), and any observation whose `TIME` is
near zero — below a few percent of the first nominal post-dose time — carrying a substantial fraction
of that subject's Cmax. Report the earliest observation time per subject with its `DV` as a fraction
of that subject's Cmax; that one statistic makes the diagnosis obvious.

Flag any `EVID=0` record at `TIME=0` or before the first dose as a **fitting hazard**, not just a data
oddity: every oral model predicts it as exactly zero, so under purely proportional error it has zero
variance and aborts the run at iteration 0 (zero residual variance). Name the consequence and the
remedy (a fixed additive floor, identical across the panel — `aw-rsnlme-execution` §2, `residual:`) in `eda_notes.md`.

§4's secondary-peak bullet already says a re-peak lining up with an `ADDL` dose is the schedule rather
than the drug. This block is the test behind that sentence, and it separates the third possibility —
the schedule is right and the *timestamps* are wrong.

#### 1c-ii. `TIME` ↔ `DV` consistency — is the sampling jitter real?

Actual draw times normally drift around their nominal target, and **when `DV` was generated at those
same perturbed times the jitter is genuinely benign for the fit**: the recorded pair is the truth,
fitting at the actual `TIME` is exactly right, and the only casualty is a binned EDA
summary. That is the case the §2 aesthetics note and §1a's nominal-labelling trap are about.

**When `DV` sits on the nominal grid and only `TIME` was perturbed, the jitter is not benign — it
breaks parameter recovery, and the engine's use of actual `TIME` is what makes it damaging rather than
what makes it safe.** The model is then required to explain a near-Cmax concentration at a time the
concentration had not yet been reached. The mismatch is absorbed by whatever parameter can move
fastest: an absorption-rate term and its IIV inflate (a measured `Ka` IIV variance of 1.68 on a rung whose
truth was far smaller), residual variance inflates to cover the rest, and both come out of the run
looking precise — RSEs, shrinkage and condition number all pass. On a multiple-dose grid the same
perturbation puts samples on the wrong side of a dose, which is 1c-i.

**A large `Ka` IIV variance does not by itself indicate this defect.** Genuinely variable or delayed
absorption produces the same inflated absorption-rate IIV, and between-subject CVs of 100–300% occur in
real oral PK, so the magnitude alone cannot tell a timing artifact from a mechanism. Read it only
together with the decisive test below (does `DV` track the actual draw time?), and never as evidence
against an absorption mechanism the design could resolve.

**The decisive test: within one nominal timepoint, does `DV` track the actual draw time?** If the
jitter is real, a subject drawn early on a steep limb reads lower and one drawn late reads higher, so
the within-bin association between `log DV` and the actual-time deviation from nominal carries the
sign of the local slope, and is strongest where the profile is steepest. If `DV` was generated on the
nominal grid, that association is **absent** — the deviation carries no information about the
concentration.

Compute, for each nominal timepoint in the steep region (early absorption, and the first two post-dose
draws of any interval): the Spearman correlation of `log DV` against the actual-time deviation from
nominal, with `n` and the local slope's expected sign. Two corroborating reads:

- Per-subject scatter about a smooth should be **looser** against nominal time than against actual
  time when the jitter is real. If it is *tighter* against nominal in the steep region, `DV` was
  generated on the nominal grid.
- Report the jitter in **relative** terms as well as absolute — deviation as a fraction of the nominal
  time, per nominal timepoint. ±0.4 h is trivial against a 24 h target and enormous against a 0.25 h
  one, and a README calling the deviations "minor" is describing the absolute figure. On one bundle
  early-region deviation ran ~29% of nominal against ~1% later; actual times for the 0.25 h nominal
  draw spanned 0.01–0.63 h.

**What to record, and what not to conclude.** State which of the two cases the data supports, with the
correlations and `n` behind it. If the jitter is real, say so — that closes the question and the shape
blocks read normally. If `DV` is on the nominal grid, or if 1c-i fires, then:

- Say which records are affected, how many, and what fraction of the dataset they are.
- State the **expected direction** of the bias on the fit — which parameter family will absorb it
  (absorption rate and its IIV first, then residual variance; on a multiple-dose grid, clearance via
  the corrupted trough structure) — so the model-build step is not surprised by it.
- Name the **sensitivity fit** that would measure it: the same structure restricted to the records the
  defect does not touch (a day-1-only window, or the region where relative jitter is small), compared
  against the all-data fit. A demonstration beats an argument here, and it is one extra invocation.
- Do **not** decide on the EDA's own authority whether the submitted fit should exclude the affected
  records. That is a workflow-policy question, not an EDA finding; surface it with the numbers and let
  the orchestrator's policy settle it.

Never write that large relative jitter is harmless because the engine uses actual `TIME`. Whether it is
harmless depends entirely on whether `DV` was generated at those same times, and this block is how you
find out.

## 2. The standard panel

§1c's integrity gate runs before all of these, and its verdict qualifies how every shape block below
is read. Blocks A, B and D always run; C, E, F, G, H and I are conditional on §1a, and **not optional
when the design supports them**.

Each block is rendered **once** and lands in both deliverables (§5): as a numbered PNG in
`submissions/<arch>/<run-id>/analysis/` for the agent-facing record, and as a figure in the
human-facing R Markdown report. Do not compute a block twice — see §6.

### A. Individual profiles — one panel per subject

| File | Content |
|---|---|
| `01-individual-panels-linear.png` | DV vs TIME, **one facet per subject**, linear y |
| `02-individual-panels-log.png` | Same, log10 y |

Page at ~12 subjects per PNG (`01-individual-panels-linear-p1.png`, `-p2.png`, …); order subjects by
dose level so a page stays within a cohort where possible, annotate each facet with the subject's
dose, and use a **shared y across pages** (a free y hides between-subject differences — say which you
used). **Make the facet label an ordered factor.** A pasted character label
(`"ID 1 (80 mg)"`) sorts lexicographically — ID 1, 10, 11, 12, 2, 3 … — which silently breaks the
by-dose ordering and mixes cohorts on one page. Build the level order from `arrange(dose, ID)`.
With multiple analytes, use one chunk per analyte so the emitted filenames identify the analyte
rather than conflating analyte with page number. Observed points shown as points *and* connected line: the connecting line is what makes phases
and secondary peaks readable.

**Subsetting when there are too many subjects.** Individual panels are for reading shape, and a
sparsely-sampled subject has no shape to read. So:

- Classify each subject as **rich** or **sparse**: rich = has ≥75% of the nominal observation times
  for its cohort (derive the nominal schedule as the modal set of nominal times within the cohort).
- **Only subset when it is actually needed** — beyond ~24 subjects (2 pages). At or below that, plot
  everyone.
- When subsetting, plot the **rich** subjects and skip the sparse ones. Record the threshold used, how
  many subjects were skipped, and their IDs.
- **Never let a cohort disappear.** If an entire dose level is sparse by design, plot that cohort's
  richest subjects anyway — otherwise a whole dose level becomes invisible in the block that reads
  shape, which is exactly where a dose-dependent shape change would show.
- Skipped subjects remain in blocks B and D, so nothing drops out of the record.
- If the design is **sparse throughout** (population-PK style, a few samples per subject), say so and
  note that block A is uninformative here — the shape questions get answered from block B instead.

Questions this answers:
- **How many phases are in the profiles?** Count distinct log-linear segments on `02-`.
- **Do the profiles exhibit secondary peaks?** See the detection rule in §3.
- **Does absorption appear first order?** Smooth single peak with an immediate rise → first order. A
  flat-then-rise start → absorption lag or a transit chain. A near-linear rise to a plateau →
  zero-order input. `t_max` drifting later at higher doses → saturable absorption.
- **Are there any outlier concentrations?** Flag per §3; never drop (§7).

### B. Population overlay (spaghetti)

| File | Content |
|---|---|
| `03-spaghetti-linear.png` | DV vs TIME, one line per subject, linear y, median overlay |
| `04-spaghetti-log.png` | Same, log10 y |

Facet by dose level whenever >1 exists, and by any genuine arm/trial-feature column per §1a.

Questions: is profile **shape** consistent across individuals? How large is between-subject
variability (§3's spread statistic)? Any **outlier subjects** — a whole curve displaced from the
bundle, as opposed to one displaced point?

### C. Dose-normalization — conditional on >1 dose level

The only way EDA can see whether elimination is linear. Not optional when the design supports it.

| File | Content | Why |
|---|---|---|
| `05-dose-normalized-spaghetti-linear.png` | `DV / dose` vs TIME, linear y, coloured by dose level, per-level median overlay | Superposition check on the scale where peak differences show |
| `06-dose-normalized-spaghetti-log.png` | Same, log10 y | Superposition check where terminal-slope differences show |
| `07-dose-normalized-exposure.png` | Per-subject dose-normalized AUC vs dose level (points + per-level median) | Direction of any nonlinearity, quantified rather than eyeballed |

Questions: does exposure appear **dose-proportional** (profiles superpose, AUC/dose flat)? Is there
evidence of **saturating (Michaelis–Menten) kinetics** (AUC/dose rising with dose)? Read both scales
together — see §4.

### D. Design, data quality and BLQ

| File | Content | Why |
|---|---|---|
| `08-sampling-histogram.png` | Nominal sample-time histogram, faceted by dose level / arm | Sparse vs rich; pre-Cmax coverage |
| `09-missingness.png` | Per-subject count of dropped + BLQ obs (stacked bar) | Whether missingness is uniform across subjects |
| `10-blq-by-time.png` | **Conditional on BLQ records existing.** Proportion of samples BLQ per nominal time, faceted by dose level, predose and postdose distinguished | Where on the profile the assay floor bites — the plot that drives the M-method choice |

### E. Covariate distributions — conditional on covariates existing

| File | Content | Why |
|---|---|---|
| `11-covariate-distributions-continuous.png` | Histogram per continuous covariate (facet panel), baseline record per subject | Distribution shape, range, outlier values |
| `12-covariate-distributions-categorical.png` | Bar plot of counts per level, per categorical covariate | Missing or under-represented categories |
| `13-covariate-correlation.png` | Correlation matrix of continuous covariates (Pearson, values printed in-cell) | Which covariates are collinear |
| `14-continuous-by-categorical.png` | Boxplot of each continuous covariate by each categorical covariate | Continuous–categorical confounding |

Questions: how are covariates distributed? Any outlier values? Any missing or under-represented
categories? Which pairs are **highly correlated**, and is the correlation high enough to prohibit
co-entry into one model (§3's threshold)?

Two notes on `12-` and `13-`:
- A box plot of a *categorical* covariate on its own has no distribution to show — the frequency bar
  plot is what answers "under-represented category". The boxplot idiom for categoricals appears at
  `14-` (continuous *by* categorical) and `16-` (exposure *by* categorical), which is where it
  carries information.
- With exactly **two** continuous covariates a 2×2 matrix is mostly whitespace: emit a labelled
  scatterplot with the coefficient annotated instead, same filename. With none or one, skip `13-`
  and say so.

### F. Exposure vs covariates — conditional on covariates existing

Exposure metrics come from the NCA in §3 — screening-level only, see the deferral note there.

| File | Content |
|---|---|
| `15-exposure-vs-continuous-cov.png` | Scatterplot of Cavg / Cmin / Cmax vs each continuous covariate, faceted metric × covariate, trend line + coefficient annotated |
| `16-exposure-vs-categorical-cov.png` | Boxplot of Cavg / Cmin / Cmax by each categorical covariate level |

**With >1 dose level, plot dose-normalized exposure** (`AUC/dose`, `Cmax/dose`) and label the axis as
normalized — see §3.7. On raw exposure these two figures show the dose range, and any covariate that
drifts across cohorts picks up a trend that is not its own.

Questions: which covariates exhibit **substantive exposure trends**? Which effects look
**clinically relevant** as opposed to merely present — judge on effect size across the observed
covariate range, not on a p-value (§3).

### G. Immunogenicity (ADA) — conditional on a biologic **and** ADA columns present

For a mAb, ADC, fusion protein or other biologic, **check for ADA / anti-drug-antibody /
immunogenicity columns** (titer, ADA status, neutralizing-antibody flag) and treat them as part of
the structural picture, not as safety metadata: ADA can accelerate clearance mid-profile, which
presents as time-varying CL and can masquerade as an extra compartment or as nonlinearity.

| File | Content |
|---|---|
| `17-ada-status-profiles.png` | Spaghetti (log y) coloured/faceted by ADA status, with the per-subject time of first ADA positivity marked |

If the modality is a biologic but there is **no** ADA column, record that explicitly — "biologic, no
immunogenicity data collected in this bundle" — rather than skipping the block silently. An
unmeasured ADA effect is a live alternative explanation for late-profile behaviour, and the reader
needs to know it was unmeasurable rather than absent.

### H. PD — conditional on PD observation rows

| File | Content |
|---|---|
| `18-pd-time-course.png` | PD DV vs TIME, one line per subject |
| `19-pk-pd-overlay.png` | PK (linear) and PD (linear) stacked, shared time axis |

### I. Trough accumulation — conditional on multiple dosing with pre-dose troughs

| File | Content |
|---|---|
| `21-trough-accumulation.png` | Observed trough per subject by dose number (log y), with the §3.7a superposition prediction from the first-interval λz as a line, and the median observed trough |

The numbers behind it are §3.7a's.

### Aesthetic conventions (consistent across the sandbox)

- ggplot2 `theme_bw()`, base font 11.
- Subject lines: `alpha=0.35`, size 0.4, grouped by `id`. In `01-`/`02-` (one subject per facet) use
  full opacity plus points.
- Median overlay: black, `size=1.0`, computed on the kept obs only, and **computed on binned
  nominal times — never on actual times**. Where actual sampling times are recorded (they usually
  are), every x value is unique, so a median or any `stat_summary` collapses to the raw observations
  and the "median" renders as a zigzag joining single points. Assign each actual time to a nominal
  time by §3.0's rule — not by nearest value — then summarise on that. Precompute the summary and add
  it as its own layer rather than relying on `stat_summary`. **Drop bins with fewer than 20
  observations from the overlay** (a straggler bin of n = 1 draws a spurious kink that reads as a real
  profile feature) and have `eda_notes.md` state which bins were excluded and why.
  **Do not assume the deviation is small.** It is small in absolute hours and can be very large
  relative to an early nominal time (~29% of nominal below 1 h on a real bundle, against ~1% later),
  which is what makes both the binning rule and §1c-ii's integrity check necessary. Binning is a
  *presentation* decision here; whether the deviation also threatens the fit is §1c-ii's question, and
  the answer is not automatically "no".
- BLQ rows shown as open circles at LLOQ (not omitted).
- Dropped rows are excluded from the plot — they're "real" missingness.
- Dose level is a discrete colour/facet variable, ordered numerically (not alphabetically).

## 3. Summary tables

Tabulate these in `eda_notes.md`. Tables are deliverables in their own right — the analysis-plan
questions in §2 are answered by the numbers here at least as much as by the plots.

### 3.0 Nominal-time assignment — the rule, because the obvious one is wrong

Almost everything below and several plots in §2 summarise on **nominal** time. The assignment from
actual `TIME` to nominal time therefore has to be specified, and **nearest-value assignment is the
obvious choice and the wrong one**: early nominal spacing is often comparable to the jitter (0.25 → 0.5
→ 1 h against ±0.4 h deviations), so several of one subject's samples collapse into one bin while its
neighbour starves. Measured on a 40-subject bundle, nearest-value put **43 samples into the 0.25 h
bin** and mis-stated the dropped-observation count by 20.

**Use a monotone, within-subject, one-to-one assignment on the log-time scale:**

1. Derive the cohort's nominal schedule (the modal set of nominal times within the cohort, per §1a).
2. Within each subject (and analyte, and dosing interval), sort observations by actual `TIME` and sort
   the nominal times.
3. Match them **order-preservingly** — the k-th observation to the k-th nominal time when the counts
   agree; when they differ, choose the order-preserving matching that minimises the total
   `|log(actual) - log(nominal)|`. Log scale, because a 0.1 h error means something entirely different
   at a 0.25 h target than at a 24 h one.

The assignment is then one-to-one by construction: a subject contributes at most one sample per bin,
and the ordering of the samples is preserved, which is the property nearest-value loses.

**Three sanity checks; report all three:**

- **No bin may hold more samples than there are subjects** in the cohort (per analyte, per interval).
  A bin that does means the assignment is broken — that is not a data finding.
- The count of assigned observations must equal the count of observations carried into the plot frame.
  If they differ, say where the difference went before using either number.
- Report the largest `|log(actual/nominal)|` any assignment incurred. A large one is a genuine
  protocol deviation worth naming; a large one *everywhere* means the nominal schedule was derived
  wrongly.

Where the CSV already carries an explicit nominal-time column, use it and skip all of this — check for
one first.

### 3.1 Design

- **Subjects per cohort and treatment** — N by dose level × arm (and by any other genuine trial
  feature). Include the total row, and flag any cell with **<6 subjects** as too small to support a
  stratified read. Where no arm column exists, say "single treatment; cohorts are dose levels".
- **Dosing** — route, dose amount + units, schedule (single / interval × addl), infusion duration
  where `RATE` is populated.
- **Sampling** — nominal times list; observations per subject (median, IQR); **rich vs sparse counts
  per cohort** with the §2-A threshold used; pre-Cmax sample count per subject (drives KA
  identifiability).
- **Analytes** — N observations per `DVID`, and the per-analyte time range. With >1 analyte also
  compute the pairwise median-concentration ratio by nominal time that §4's cross-analyte bullet
  requires; it is a table, so it belongs in this pass rather than a second one.

### 3.2 Record disposition and BLQ

- **Records** — N observations total, kept / dropped / BLQ counts, and log-DV median + IQR, min / max
  on the kept records.
- **DV range per analyte — min, max, median, and the span in orders of magnitude**
  (`log10(max / min)` on the kept, non-BLQ records; one row per `DVID`, or a single row when there is
  one analyte). This is not a redundant restatement of the record counts: **the span is what
  determines the right residual-error domain.** Proportional error on the natural scale writes the
  scaled residual as `(DV - IPRED) / IPRED`, which is bounded below at −1 no matter how badly the
  model over-predicts. Once an analyte spans more than roughly two to three orders of magnitude, a
  severalfold over-prediction at the low end registers as barely more than a one-sigma residual, and
  the likelihood cannot see it — the misfit is real and the objective function is nearly indifferent
  to it. A log-transformed-both-sides parameterization keeps the residual symmetric and unbounded in
  both directions, so the same misfit stays visible. Report the span whether or not it is large; a
  narrow span is the finding that natural-scale proportional error is safe here.
- **BLQ as categorical data** — the whole point is *where* the BLQ sits, so split it:

  | Stratum | Report |
  |---|---|
  | **Predose BLQ** | N and % of predose samples. Expected in a single-dose study; largely a data-handling matter (exclude, or set to zero) |
  | **Postdose BLQ** | N and % of postdose samples — **the one that drives the modelling approach** |
  | By dose level | % postdose BLQ per cohort — a floor that only bites the low cohorts is a different problem from one that bites all |
  | By nominal time | % BLQ per timepoint — locates the floor on the profile (terminal-phase censoring vs early scatter) |
  | By subject | N BLQ per subject; flag subjects who are majority-BLQ |

  Recommendation rule: **BLQ >10% of the dataset → recommend M3 (or M6) likelihood-based handling**
  rather than naive exclusion; ≤10% → note that naive exclusion is defensible and say so explicitly
  (Byon et al., *Population Pharmacokinetic Analysis Guidance*, CPT:PSP appendix). Judge the
  threshold on the whole-dataset rate. **Report the postdose rate beside it**, since a floor confined
  to predose samples is a data-handling matter while one that bites the measurable profile is a
  modelling problem — the split above is what makes that visible, and an earlier convention here
  judged the threshold on the postdose rate alone.
  If the README states there are no BLQ records, record that and mark the block not applicable.

### 3.3 Individual-profile screen

From block A, three counts, each with the rule used. **All three are heuristics calibrated on
monotone-decline PK and all three misfire outside it** — read §3.3a before quoting any of their
numbers.

- **Phases** — N subjects showing 1 / 2 / 3+ log-linear segments. On a non-monotone profile this
  question is not answerable by counting segments; use §3.3b instead.
- **Secondary peaks** — the bare "local maximum exceeding the preceding local minimum by >20%, with at
  least one sample either side" rule is **not usable as stated**: it measures scatter, not shape. Use
  §3.3a's four conditions and threshold sweep.
- **Outlier concentrations** — a point deviating from the subject's own *local trend* by more than
  ~3-fold on the log scale, or breaking monotone decline in an otherwise clean terminal phase. Report
  subject + time. Flag only — see §7.
  **Make the rule time-aware.** A bare "±3-fold of the mean of the two neighbouring samples" test
  fires constantly on a long-tailed profile whose sampling intervals widen (e.g. 72 → 168 → 336 h),
  because a genuine >3-fold drop between consecutive samples is expected there. Tested on a real
  bundle it flagged ~10% of all observations, which is a broken detector, not 10% bad data. Compare
  against the residual from a **local smooth in log-time** rather than the raw neighbour mean — and
  specify the smooth per §3.3a, because its degree and span decide whether the detector works at all.

### 3.3a Detector calibration — a flag rate is a property of the rule, not of the data

Both detectors have been measured firing on a quarter of the observations and on 88% of subjects on
real bundles. **A high flag rate is evidence the rule is mis-specified for this profile shape, never
evidence that the data is bad.** Calibrate first, then report the calibration alongside the count so a
reader can discount it.

**Outlier detector.** Residual from `loess(log10 DV ~ log(TIME))` fitted within subject (or within
cohort where a subject has too few points), flagging `|residual| > 0.5` (3-fold).

- Use **`degree = 2`** at a **span around 0.5**. A degree-1 local fit cannot follow a profile that
  rises 3 log units and falls 4: measured on such a bundle, `degree = 1, span = 0.9` flagged **134 of
  483 observations (27.7%)**, while `degree = 2, span = 0.5` flagged **10 of 483 (2.1%)**.
- Fit against **log time** wherever sampling intervals widen across the profile.
- **Acceptance gate: the flag rate must come in at or below ~3%.** Above that, retune — tighten the
  span, raise the degree, or fit within phase per §3.3b — and report the rate before *and* after. Two
  independent bundles produced 27.7% and 13.1% from the untuned rule; neither was a data problem.
- If no tuning brings it into range, state that the detector is uninformative on this profile rather
  than publishing the list.

**Secondary-peak detector.** The 1.2-fold threshold assumes a smooth profile with tight replicates, so
it fires on plateau noise: on an analyte with 1.4–3.1 log units of within-timepoint spread it flagged
**35 of 40 subjects (88%)**, and on another bundle it fired on plateau noise alone. Four conditions,
all required:

1. The rise is **monotone across ≥2 consecutive samples**. A single high point between two low ones is
   an outlier candidate, not a peak — and that is most of what the 1.2-fold rule catches.
2. At least **2 samples on each side** of the excursion.
3. The rise exceeds the profile's own local noise: **> 3× the residual SD measured by the outlier
   detector above**, and at least 1.5-fold in absolute terms. Do not assert a fixed fold-threshold on
   an analyte whose within-timepoint spread is multi-log.
4. Evaluated **within a single dosing interval** — each dose legitimately re-peaks — and cross-checked
   against §1c-i, because on a multiple-dose grid a corrupted timestamp manufactures exactly this
   signature.

**Sweep the threshold rather than asserting one.** Report the subject count at 2×, 3×, 5× and 10× (a
real sweep read 24/40, 11/40, 1/40, 0/40) and let the shape of that curve carry the finding. A rule
flagging more than about half the subjects is measuring noise, and saying so *is* the finding.

**One more sanity check that applies to every table in §3.** A spread statistic that comes out
degenerate — a zero-width IQR, or an identical median and IQR bound — on a stratum with more than one
subject is a bug, not a homogeneous cohort. The usual cause is a computed column silently shadowing an
existing one inside a `mutate()`/`summarise()` (a real occurrence collapsed the whole
dose-proportionality IQR to a point). Check for degenerate spreads before reading any of them.

### 3.3b Phase-slope decomposition — conditional on a non-monotone profile

Run this when the profile has a genuine growth phase — cell and gene therapies, expanding or
replicating species, anything that rises over days before declining. §4's "count distinct log-linear
segments" cue assumes monotone decline and has nothing to say here, and the standard panel has no
block that quantifies a growth phase or separates two decline rates.

Per subject, split at the maximum and fit a log-linear slope in each window — **expansion** (first
sample to Cmax), **contraction** (Cmax to the elbow), **late** (elbow onward) — reporting the slope,
the implied half-life, and the number of points per window. Then the count that carries the structural
finding: **in how many subjects is the late slope shallower than the contraction slope?** Two
distinguishable decline rates is the same evidence an extra compartment rests on, expressed in the
modality's own terms. On one bundle it was 35 of 36 subjects, with a late half-life of 120 d against
13.1 d — that run's single strongest structural finding, and the source of its growth- and death-rate
initial estimates.

Emit `20-phase-slopes.png` (per-subject slopes by window, coloured or faceted by cohort) plus the
table, and state the elbow rule used.

### 3.3c Frame the findings in the modality's vocabulary

The notes are read by downstream agents that mostly do not re-examine the CSV, so **the vocabulary is
load-bearing**. On one run the EDA described a cell-therapy expansion phase in small-molecule terms
("Tmax", "absorption ambiguity", "depot input") and three of the four advisors that read it proposed a
depot model, while the one advisor deliberately denied the EDA proposed the cellular-kinetics structure
that was correct. The text had explicitly said the axis was open; the words pulled readers anyway.

Take the framing from the README's modality. Call a rise an expansion when the modality is a
replicating cell product, not an absorption phase; call the decline a contraction or a death rate, not
elimination. Where the shape genuinely admits both readings, **name both in their own vocabulary in
the same bullet** rather than naming one and hedging it.

### 3.4 Between-subject variability

`IQR(log DV)` at a reference **nominal** time (e.g. the dosing-interval peak); CV roughly equals that
IQR. Compare to a CV of 30% landmark, and say whether the spread looks like a level shift (IIV on
CL/V) or a shape difference (IIV on a rate constant).

**Compute it within a dose cohort, then summarise across cohorts.** Pooling ascending-dose cohorts
makes this statistic measure the *dose range*, not between-subject variability — on a real 5-cohort
bundle the pooled figure read ~180%, which is not a plausible IIV, while the within-cohort medians
were 24–57%. If the design has one dose level the distinction is moot; say so rather than leaving it
ambiguous. Report the within-cohort median plus the range across cohorts, since one cohort deviating
badly is itself a finding.

### 3.5 Covariate summary tables

**Derive the covariate list from the data, do not hardcode it.** Take every column that is not a
reserved name (`C ID TIME DV AMT EVID MDV CMT DVID RATE ADDL II SS LLOQ BLQ DUR OCC`) and
classify it: numeric with more than ~5 distinct values is continuous, everything else categorical.
A skill that names `WT`/`AGE` explicitly will silently omit `EGFR`, `CRCL`, `ALB`, `RACE` or anything
else a future bundle carries.

- **Continuous covariates** — per covariate: **N, N missing, mean, SD, median, IQR, min–max**, on
  baseline records (one row per subject).
- **Categorical covariates** — per covariate: **n (%) per level**, N missing. Percentages are within
  stratum. Flag any level with **<10% of subjects** as under-represented, and any covariate that is
  **constant** across subjects (it cannot be tested at all).
- **Report the identical statistic set twice: at study level AND per treatment / cohort.** Not a
  reduced set for the stratified version — the same columns, so a cohort can be compared against the
  study as a whole and against its peers directly. A stratified table that carries only median (IQR)
  while the study-level table carries mean/SD/range cannot answer "is this cohort unusual?", which is
  the only reason to stratify. Lay it out long, one row per covariate × stratum, study level first.
- **This is the table that exposes dose confounding, so read it, don't just print it.** A covariate
  whose mean drifts across ascending cohorts is confounded with dose, and any exposure trend credited
  to it is partly a dose effect. On a real 5-cohort bundle the cohort means of `AGE` spanned 35–52
  years while the exposure–covariate screen was flagging `AGE` for every analyte — the two findings
  have to be reported together or the second one misleads. Name the offending covariate explicitly in
  §4's covariate bullet.
- **Order dose-derived stratum labels as a factor.** `paste0(dose, " mg")` is a string and sorts
  1400, 200, 500, 80, 900 — the same lexicographic trap as the block-A facet labels. Build the level
  order from the sorted numeric doses, study level first.
- **Covariate correlation** — pairwise Pearson **and** Spearman for continuous covariates, with N.
  Flag `|r| > 0.7` as **prohibiting co-entry into one model**; `0.5–0.7` as "co-entry possible but
  expect inflated standard errors". State the caveat that at Phase-1 N these coefficients are
  themselves noisy.
- **Continuous by categorical** — median (IQR) of each continuous covariate within each level of each
  categorical covariate, so a confound is visible as a number and not only as a boxplot.

### 3.6 Immunogenicity summary — conditional (see block G)

- **Subjects** — N and % ADA-positive vs ADA-negative (and never-tested, if that differs from
  negative); by dose level.
- **Samples** — N and % ADA-positive samples; and for positive subjects, the time of first
  positivity (median, range).
- **Titer** — if a titer column exists, median (range) among positives.
- Then the modelling-relevant read: do ADA-positive subjects' profiles decline faster after their
  first positive sample? Answer it from `17-`, in one line.

### 3.7 Exposure metrics — via NCA

Compute per subject (per analyte) using **`PKNCA`**, following standard NCA conventions rather than a
hand-rolled trapezoid. The point is that these numbers should mean the same thing they would in an
NCA report.

- Build the objects: `PKNCA::PKNCAconc()` on the observations, `PKNCA::PKNCAdose()` on the dose
  records, combine with `PKNCA::PKNCAdata()`, and compute with `PKNCA::pk.nca()`. Specify the
  intervals explicitly — do not rely on defaults. Check the parameter names available in the
  installed version with `PKNCA::get.interval.cols()` before requesting them.
- **Interval choice follows the design:**
  - *Single dose:* `0 → t_last`, requesting `cmax`, `tmax`, `auclast`, `cav`, `clast.obs`,
    `half.life`; add `aucinf.obs` + `aucpext.obs` only if you intend to use it.
  - *Multiple dose:* the **last complete dosing interval**, requesting `cmax`, `tmax`, `auctau`,
    `cav`, `ctrough`. If that interval holds only a trough, it is not estimable: run the NCA on the
    **first rich interval** (`0 → τ` after dose 1) instead, state that, and take the λz for §3.7a from
    it.
- **An interval must not start before the first measured concentration.** PKNCA refuses it —
  *"Requesting an AUC range starting (0) before the first measurement is not allowed"* — and returns
  **NA for the entire AUC family (`auclast`, `cav`) while `cmax` still computes normally**, so the
  failure is easy to miss: the table renders, just with NA where the exposure numbers should be. Since
  the first post-dose draw is almost never at t=0, decide and **state** the handling:
  - *IV infusion or extravascular:* add an explicit `C(0) = 0` record at the dose time. This is the
    standard convention and is what makes `start = 0` legitimate.
  - *IV bolus:* back-extrapolate C(0) from the first two log-concentrations instead — a zero would be
    wrong, because concentration is at its maximum at t=0.
  - *Or* start the interval at the first common sampling time across subjects, and say so.
- **Estimability guard — a non-estimable metric must fail loudly, never print `NA`.** After the NCA,
  check the fraction of subjects with a non-missing value for `cmax`, `auclast` and `cav`, tabulate it,
  and **stop** if the core family is largely missing rather than publishing a table of NAs. Reporting
  `NA` is indistinguishable from reporting a metric that was computed and found unremarkable — the
  same failure mode as a skipped parameter family silently passing as a complete result anywhere
  downstream. A coverage below 1 for `cmax`/`auclast`/`cav` means the **interval specification is
  wrong**, not that the drug is unusual.
- **Use a common interval across dose levels** for anything compared across cohorts. An AUC to each
  subject's own last sample is not comparable across cohorts followed for different durations —
  define the interval on the shortest common window and **state the window used**. This is the single
  easiest way to manufacture a fake nonlinearity.
- **Naming discipline:** in a single-dose design there is no trough, so report `Clast`, not `Cmin`.
  Calling it Cmin invites a steady-state reading of a value that has none.
- `Cavg` is **time-weighted** (`cav` = AUC / interval duration), never the arithmetic mean of the
  observed concentrations — that is a function of the sampling schedule as much as of the exposure.
- **Half-life / λz acceptance:** report the adjusted R² and the number of points in the terminal fit,
  and treat a half-life from <3 points or with poor adjusted R² as not estimable rather than
  reporting the number. If `aucinf` is used, report `%AUCextrap` and prefer `auclast` when
  extrapolation exceeds ~20%.
- Tabulate median (IQR) of each metric **by dose level**.

**Dose proportionality (only when >1 dose level exists).** Per dose level: N subjects, dose, median
`Cmax/dose`, median `AUC/dose` (on the common interval), and the ratio of the highest level's median
`AUC/dose` to the lowest's.
  - Report the ratio with its spread, not as a bare point estimate. With a small cohort the ratio is
    noisy, so judge it against the within-level spread you observe rather than against a fixed
    threshold — a ratio inside the cohorts' own IQR overlap is not evidence of anything.
  - **If there is only one dose level, say so explicitly:** "elimination linearity is not testable
    from this design (single dose level)". Do not leave the reader to infer linearity from silence —
    an untested assumption reported as nothing looks identical to a tested one that passed.

**Exposure–covariate trends — screening level only.** Per metric × covariate pair: for continuous, the
coefficient and the fold-change in the metric across the observed covariate range (10th → 90th
percentile); for categorical, the ratio of medians between levels. Judge **clinical relevance on
effect size** — a ≥1.25-fold change across the observed range is worth naming, a 1.05-fold change is
not, regardless of how tight the scatter looks.

**Run the screen on dose-normalized exposure whenever >1 dose level exists.** On raw exposure, dose is
by far the largest source of variation, so any covariate whose distribution drifts across ascending
cohorts inherits a trend that is really the dose. A real run screened raw `Cavg`/`AUC` and produced a
spurious ~1.6-fold "AGE effect" on *every* analyte, purely because the cohort means of AGE drifted
across the ascending design (§3.5's confounding table shows the same drift from the other side). Use
`AUC/dose` and `Cmax/dose`, name the metric as normalized, and read the result together with §3.5's
per-cohort covariate table — a trend that survives normalization and is not confounded with cohort is
the only kind worth carrying forward.

> **Deferral note — state this in the report.** NCA exposure metrics here are descriptive and
> design-limited: they are read off whatever samples exist, on one common interval, at Phase-1 N.
> The thorough exposure assessment happens **after** a PK model is established and model-derived /
> simulated exposures are available. Nothing in this block should be presented as an
> exposure–response finding, and any covariate trend named here is a lead to carry forward, not a
> conclusion.

### 3.7a Trough accumulation against the first-interval slope — conditional on multiple dosing

Run when a subject has troughs after several doses and the first interval is sampled well enough
for a terminal slope (§3.7's λz acceptance rules apply). It compares the observed accumulation with
what the first interval's λz predicts under linear superposition.

- **Prediction.** With `r = exp(−λz·τ)`, the trough `τ` after dose `k` relative to the trough `τ`
  after dose 1 is `R_pred(k) = (1 − r^k) / (1 − r)`. With irregular dosing or dose amounts, sum
  `AMT_i·exp(−λz·(t − t_i))` over the actual dose records instead. Example arithmetic: t½ 6 h and
  τ 12 h give `r = 0.25`, so `R_pred(5) = 1.33`.
- **Observed.** Per subject, `R_obs(k) = C_trough(k) / C_trough(1)`, on the troughs that sit `τ` after
  their preceding dose.
- **Report** the median `R_obs` against `R_pred` for the last dose, the count of subjects above the
  prediction, and the **implied half-life**: solve `(1 − r^k)/(1 − r) = median R_obs` for `r`, then
  `t½ = τ·ln 2 / (−ln r)`.
- **Reading.** Accumulation well above the prediction means something slower than the first-interval
  λz governs the troughs: a disposition phase that the first interval is too short to show, or
  clearance that falls with concentration or time. The block **does not** tell these apart. Carry it
  to model building as a cue on both the compartment axis and the elimination axis
  (`aw-structural-candidate-panel` §1a), and record it under "Conditional triggers" in
  `eda_notes.md`. Accumulation at or below the prediction is consistent with the first-interval slope
  being the terminal one.
- **Caveats.** If absorption is slow relative to elimination (flip-flop), the first-interval λz is
  the absorption rate, and the prediction is wrong in a known direction: say so when `tmax` is late
  relative to τ. Troughs not `τ` after their preceding dose need the summed form, not `R_pred(k)`.

### 3.8 Truth flag

Not applicable at EDA time. Truth is sealed at `datasets/<run-id>/truth/truth.yaml` and must not be
consulted during EDA (blinding); parameter counts and scoring are downstream.

## 4. Inferences to surface

The report is not just plots and tables — it cues the structural-exploration step. Add a "What this
data suggests" section with bullets answering:

- **Design integrity first (§1c).** State the verdict before anything else, because every bullet below
  is conditional on it: whether the dose records and observation times are mutually consistent, and
  whether the sampling jitter is real or `DV` sits on the nominal grid. If either check fires, give the
  affected record count, the expected direction of bias on the fit, and the sensitivity fit that would
  measure it — and say that the shape cues below are read *through* that defect. A clean verdict is
  also a finding: "dose/observation times consistent; jitter tracks DV" in one line.
- **Number of phases → compartment count.** Single-phase log-linear decline → 1-cmt is plausible.
  Curvature in log-DV vs TIME → 2-cmt is **one** explanation. Multiple inflections → 3-cmt or
  non-standard. **Curvature is not by itself evidence for an extra compartment** — saturable
  elimination bends a log-DV profile too, and so does time-varying clearance (including an ADA
  effect). Distinguish them with the elimination-linearity and ADA bullets before recommending a
  compartment count; if you cannot, say the cue is ambiguous and name both candidates rather than
  defaulting to "+1 compartment". On a **non-monotone** profile this cue comes from §3.3b's phase-slope
  decomposition instead — a late slope shallower than the contraction slope in most subjects is the
  same evidence, stated in the modality's own terms (§3.3c).
- **Secondary peaks.** Present in a meaningful fraction of subjects → enterohepatic recirculation, a
  dual/parallel absorption input, a dosing-record artifact, or a **timestamp** artifact. Quote §3.3a's
  threshold sweep, not a single count. Check the dose records **before** modelling a mechanism: a
  re-peak that lines up with an `ADDL` dose is the schedule, not the drug — and one that survives that
  check still has to clear §1c-i, because a mis-timestamped post-dose peak reads as a within-interval
  rise in every subject at once. A "mechanism" present in nearly all subjects is a data property far
  more often than a pharmacological one.
- **Absorption observability and order.** For extravascular data: how many pre-Cmax samples per
  subject? `< 2 typically` means KA will be poorly identifiable; recommend trying an analytical model
  without ETA on KA first. Report the shape cue from block A separately from the count — a
  flat-then-rise onset argues for a lag/transit candidate even when KA itself is well sampled. Any "X%
  of Cmax by time T" figure quoted here must follow §1a's nominal-time binning rule — label it by
  nominal sample time with the actual-time range and n, not by a raw actual-time bin median.
- **Elimination linearity** (whenever >1 dose level exists — otherwise state it is untestable). Read
  the dose-proportionality table and the three dose-normalized plots together:
  - Dose-normalized profiles **overlay** on both scales, AUC/dose flat across levels → consistent
    with linear elimination. Curvature, if present, points at distribution (an extra compartment).
  - AUC/dose **rises with dose** (high cohort's median clearly above the low cohort's) →
    **capacity-limited / saturable elimination**: apparent clearance falls as concentration rises. In
    a biologic this is the classic signature of a target-mediated (saturable) elimination pathway.
    Recommend a nonlinear-elimination candidate, not another compartment.
  - AUC/dose **falls with dose** → saturable *absorption* or solubility-limited input for an
    extravascular route; for IV it more often means a dosing/units error in the dataset — check
    before modelling it.
  - Terminal slope visibly **shallower at higher doses** in `06-` corroborates saturable elimination;
    a parallel shift with no slope change does not.

  Frame the recommendation so the model-build step can act on it, e.g.:

  > AUC/dose median rises ~1.8-fold across cohorts (lowest → highest, on the common NCA interval); dose-normalized profiles do not superpose. Saturable elimination is the leading explanation — include a parallel linear + Michaelis-Menten candidate alongside the linear panel.

  *(The wording above is a format illustration with invented magnitudes — do not treat it as an
  expected value for any dataset.)*
- **Immunogenicity.** ADA-positive subjects declining faster after first positivity → time-varying
  clearance; recommend that the structural search not attribute it to an extra compartment. Biologic
  with no ADA data → name it as an unmeasurable alternative explanation for late-profile behaviour.
- **Variability scale.** Spread of subject curves at a typical timepoint — see §3.4. Compare to a CV
  of 30% landmark, and say whether it looks like a level shift or a shape difference.
- **Outliers — points vs subjects.** Distinguish the two: an isolated concentration argues for
  residual-error/assay handling, a whole displaced curve argues for a genuinely different individual.
  Name them; recommend nothing beyond a post-base-fit review (§7).
- **Residual-error domain — an explicit recommendation, not a default.** From §3.2's per-analyte DV
  span, state which domain the fit should be performed in: natural-scale proportional error, or
  log-transformed-both-sides. Justify it by the span. A span beyond roughly two to three orders of
  magnitude argues for LTBS, because natural-scale proportional error bounds the scaled residual below
  at −1 and so cannot register a severalfold over-prediction at the low end as a large residual — the
  likelihood becomes nearly indifferent to a misfit a plot would show plainly. Name the domain per
  analyte when the spans differ. The `log-additive` residual model (`aw-rsnlme-execution` §2) is the log-transformed form.
- **Assay floor.** **Postdose** BLQ rate — if >10%, recommend M3/M6 handling rather than naive
  exclusion; if the floor is confined to the terminal phase of the low cohorts, say that, because it
  changes which parameters the censoring actually threatens.
- **Cross-analyte relationship over time — required whenever >1 `DVID`.** The per-analyte bullets
  above read each analyte on its own; this one reads the analytes *against each other*, which is where
  the linkage structure shows up. Tabulate, for each analyte pair, the **ratio of their median
  concentrations by nominal time** (§1a's binning rule applies), then state the inference:
  - **Ratio roughly constant across time** → consistent with a fixed stoichiometric or
    formation-rate-limited relationship; the linkage can be a simple fixed conversion, and the
    modelling effort belongs on each analyte's own disposition.
  - **Ratio varying systematically with time** → implicates the **linkage** between the analytes, not
    either analyte's own disposition. A rising or falling ratio is a formation/elimination-rate
    mismatch; recommend a candidate that varies the linkage (a distinct conversion or
    formation-rate-limiting step), not another compartment on whichever analyte looks worst.
  - **A transient excursion confined to a mid-profile window** is a structural signal about the
    linkage, and it is the one this table exists to catch — an all-times ratio averages it away.
    It is also easy to tabulate and then not interpret: if such a window is present, say which pair,
    which time range, and what it implies, or state explicitly that the ratio is stable throughout.
- **Covariate collinearity and confounding.** Name the pairs that cannot co-enter one model, with
  their coefficient, plus any covariate that tracks dose level or arm (from the stratified tables).
  Flat correlation matrix and balanced strata → no constraint, say so in one line.
- **Covariate–exposure signal.** Which covariates show a substantive exposure trend, with the
  fold-change across the observed range. Flat → don't burn iterations on covariates. **Note the scope
  boundary twice over:** this benchmark scores *structure*, and the definitive exposure assessment is
  deferred to post-model simulation (§3.7) — so a trend here is context for the modeller, not an
  instruction to build a covariate model.
- **Sampling balance.** Are some subjects very short (early dropout)? Per-cohort imbalance? Which
  subjects were excluded from block A as sparse?

Keep each bullet to one line, framed as **observation → recommendation**. Example:

> Pre-Cmax samples per subject: median 2 (IQR 1–3). KA likely identifiable but borderline — try one candidate with ETA on KA, one without.

## 5. Deliverables

One EDA pass produces **two** deliverables, for two different readers, from one computation (§6):

| Deliverable | Reader | Why this form |
|---|---|---|
| `analysis/eda_notes.md` + numbered PNGs | **Agents** — the model-build step, advisors, an Evaluator, a worker | Markdown is cheap to read and is the channel every downstream step actually consumes. The PNGs are the visual record, openable when an agent needs to look, but the *findings* must be in the text — a figure an agent has to open to understand is a finding that didn't get written down |
| `analysis/eda-report.Rmd` + `.html` | **Humans** | One scrollable document with figures and tables in narrative order, TOC, and folded code. A directory of 19 PNGs plus a markdown file is not a report |

Neither is optional, and neither is a re-run of the other. `analysis/` is free-form scratch — the
scorer ignores it — so both live there and no contract change is needed.

### 5.1 eda_notes.md layout

Write to `submissions/<arch>/<run-id>/analysis/eda_notes.md`:

```
# EDA: <run-id>
- Source: datasets/<run-id>/input/<run-id>.csv
- N subjects: <n>  | N obs kept: <n>  | BLQ: <n> (predose <n> / postdose <n>)  | Dropped: <n>

## Design (drives which blocks below apply)
- Dose levels / cohorts: <list>   | Single vs multiple dose: <which>
- Treatment arms: <list or "none — single treatment, cohorts are dose levels">
- Analytes (DVID): <list>         | Modality (from README): <which>
- Covariates found: <continuous: ...; categorical: ...>
- Sampling: <n> rich / <n> sparse subjects (threshold: <rule>)
- BLQ status (from README): <statement>   | ADA columns: <present / absent>
- Blocks skipped and why: <e.g. "C — single dose level; G — no ADA columns; H — no PD rows">

## Design integrity (§1c — read before any shape finding below)
- Dose <-> observation times: <consistent | inconsistent: N records (x% of dataset), which checks
  fired and their numbers>
- Sampling jitter: <real (DV tracks actual time: rho=<r>, n=<n>) | DV on nominal grid — jitter does
  NOT track DV>; relative deviation <x% early / y% late>
- Duplicate/collided (ID, TIME) rows: <n>
- If either fired: expected bias direction <which parameter family absorbs it>; sensitivity fit
  proposed <which records excluded>

## Plots
- 00-design-integrity.png
- 01-individual-panels-linear.png (p1..pN; sparse subjects excluded: <ids>)
- 02-individual-panels-log.png (p1..pN)
- 03-spaghetti-linear.png
- ...

## Summary tables
<the §3 tables, incl. the NCA interval used and the exposure-metric deferral note>

## What this data suggests
- <design integrity: the §1c verdict, restated as what it does to the cues below>
- <phases / compartment count — and whether the cue is confounded with nonlinearity or ADA>
- <secondary peaks>
- <absorption observability + order>
- <elimination linearity, or "untestable — single dose level">
- <immunogenicity, or "biologic, no ADA data collected">
- <variability scale>
- <outliers: points vs subjects>
- <residual-error domain: per-analyte DV span in orders of magnitude -> natural-scale proportional
  vs log-transformed-both-sides>
- <assay floor: postdose BLQ rate -> M-method recommendation>
- <cross-analyte median-concentration ratio by nominal time: constant vs time-varying, and any
  mid-profile excursion -> what it implies for the linkage; omit only when there is one analyte>
- <covariate collinearity + confounding with dose/arm>
- <covariate-exposure signal, on dose-normalized exposure (screening only; definitive assessment
  deferred post-model)>
- <sampling balance>

## Detector calibration (§3.0, §3.3a — so a reader can discount the counts above)
- Nominal-time binning: <rule used; max samples in any bin vs N subjects; largest |log(actual/nominal)|>
- Outlier detector: <loess degree/span; flag rate before tuning -> after; final n (x%)>
- Secondary peaks: <threshold sweep, e.g. 2x: n/N, 3x: n/N, 5x: n/N, 10x: n/N; threshold adopted and why>

## Completeness assessment (per §1b)
- <"standard panel sufficient for this dataset", or the specific gap + what was added>

## Conditional triggers (so later stages can check them against fitted models)
- <one line per condition the EDA made conditional, as: `T1: IF <condition on a fitted model, with the
  parameter and threshold> THEN <what it implies / what to revisit>` -- e.g. `T1: IF a fitted KA
  collapses toward ke (KA/ke < 1.5) THEN revisit absorption: flip-flop or a missing KA IIV`. Every
  "if X during fitting, revisit" sentence elsewhere in this file belongs here as a numbered trigger,
  stated so a reader holding only a candidate's `fit_summary.yaml` and `theta.csv` can say fired / not fired. Write
  `none` only if the EDA issued no conditional advice.>

## Addenda
<appended only when a downstream step asks something the EDA did not answer:
 "<date> — asked by <step>: <question>. Added <what>. Showed <result>.">

## Next
- Feeds the workflow's model-build step (structural-candidate panel) for this run.
- Candidate axes this EDA recommends exercising: <e.g. "compartment count (1 vs 2); elimination
  linearity (linear vs saturable)"> — the model-build step must cover every axis named here, or say
  why not.
```

### 5.2 The HTML report

Write `analysis/eda-report.Rmd` as a plain R Markdown report (`html_document`, with a table of
contents, `code_folding: hide`, `self_contained: yes`, and `ragg_png` / dpi-300 chunk defaults) and knit it
to `analysis/eda-report.html`. Title it `<run-id>` + "Exploratory Data Analysis". Use plain-markdown
blockquotes for the per-figure interpretation; no branding or sponsor block, and never populate any
header from a sealed source.

Report structure follows §2's blocks in order, each as a numbered section, with the block's questions
answered in a short blockquote under its figure and the §3 tables placed with the block they belong
to. Two rules that make it a report rather than a plot dump:

- **Every figure carries its interpretation adjacent to it.** A figure with no callout is not done.
- **Skipped blocks appear as sections that say why they were skipped** — same rule as the notes' the
  "Blocks skipped and why" line. A silently absent section reads as an untested assumption that
  passed.

The report is human-facing, so it may carry detail the notes compress: full NCA parameter tables, the
per-subject outlier listing, the stratified covariate tables. It must not carry anything the notes
contradict — if the HTML and the notes disagree, the computation was run twice (see §6).

## 6. Implementation pattern

Produce the panel inline (ggplot2) in the run's `submissions/<arch>/<run-id>/analysis/` dir — there is
no dedicated EDA script.

**Compute once.** The two deliverables of §5 are two *renderings*, not two analyses. Knit the report
and let knitr emit the PNGs as a side effect: name each chunk after its panel entry
(`01-individual-panels-linear`, `03-spaghetti-linear`, …) and set

```r
knitr::opts_chunk$set(fig.path = "", dev = "ragg_png", dpi = 300)
```

with the Rmd knitted from the analysis dir, so each chunk writes `<chunk-name>-1.png` there while the
same figure is embedded in the HTML. The PNGs and the report are then identical by construction. The
alternative — a script that writes PNGs plus an Rmd that recomputes them — drifts silently and is
what the "compute once" rule exists to prevent.

The steps:

1. Load the input CSV and read `input/README.md`; derive the §1a design facts (including BLQ
   status, modality and rich/sparse classification), the nominal-time assignment (§3.0), the plotting
   frame, and the **baseline-per-subject** covariate frame.
1b. Run the §1c design-integrity checks and settle the verdict. Do this **before** interpreting any
   shape block — if it fires, every §2 reading is conditional on it, and the notes must say so.
2. Compute the NCA exposure metrics with `PKNCA` on the explicitly-specified common interval (§3.7).
3. Compute the §3 summary tables into a list, **including the §3.3a detector calibration** (flag rates
   before and after tuning, the secondary-peak threshold sweep) and the §3.0 binning sanity checks.
4. Knit the report — blocks A, B, D always; C when >1 dose level; E/F when covariates exist; `10-`
   when BLQ records exist; G when the modality is a biologic **and** ADA columns exist; H when PD rows
   exist. Per analyte when >1 `DVID`. This emits `eda-report.html` (from `eda-report.Rmd`) **and** the numbered PNGs.
5. Write `eda_notes.md` with embedded relative-path image references, **including the "Blocks skipped
   and why" line and the completeness assessment** — a skipped block must be visible as a decision,
   not as an absence.
6. Emit a one-line summary: `EDA: <run-id> — N=<n>, obs=<n>, postdose BLQ=<x%>, phases <1|2|3+|mixed>,
   suggests <1-cmt | 2-cmt | inconclusive>, elimination <linear | saturable | untestable>`.

Do **not** re-run steps 1–6 for a later candidate, iteration or worker — see §1b; append to
`## Addenda` instead. An addendum that adds a figure re-knits the report so the two stay in sync.

**Encoding gotcha.** In PowerShell 5.1 every UTF-8 writer emits a byte-order mark except
`New-Object System.Text.UTF8Encoding($false)` (this includes `Out-File`/`Set-Content`/`Add-Content
-Encoding utf8`, `>` and `>>`). A BOM breaks R at parse time (`Error: unexpected input in "<BOM>"`).
Write any helper script, `.Rmd` or spec with:

```powershell
[System.IO.File]::WriteAllText($path, $text, (New-Object System.Text.UTF8Encoding($false)))
```

or use the `Write` / `Edit` tools, which do not add one.

Install R packages through `renv` (project-local); never use raw `install.packages()` calls. If a
required package is missing, fail loudly with the exact `renv::install("pkg")` invocation the user
should run — `PKNCA` in particular is required by §3.7 and is not part of the base project
environment (`renv::install("PKNCA")`, then `renv::snapshot()`). The correlation matrix needs no extra
package — `stats::cor()` plus `geom_tile()` + `geom_text()` is enough; don't add a dependency for it.

## 7. What this skill does *not* do

- It does not fit any model. Structural inference is observation-level only.
- It does not score recovery, and it does not read truth. `truth.yaml` is sealed at
  `datasets/<run-id>/truth/truth.yaml` and stays unread during EDA (blinding); scoring is downstream.
- It does not edit the data. Dropped rows stay dropped; BLQ rows stay BLQ. The dataset is a fixture.
- It does not decide what to do about a data-integrity defect it finds. §1c detects, quantifies, states
  the expected direction of bias and names the sensitivity fit; whether the submitted model excludes
  the affected records is a workflow-policy call made downstream, not an EDA finding.
- It does not run a covariate screen or build a covariate model. Blocks E and F are descriptive: they
  answer "what is in this dataset and what confounds what", not "which covariate belongs in the
  model".
- It does not perform the definitive exposure assessment. NCA metrics here are descriptive and
  design-limited; exposure–response work waits for model-derived and simulated exposures (§3.7).
- It does not run twice on the same dataset. One pass, extended via `## Addenda` (§1b).
- It does not compute the panel twice to serve its two deliverables. The HTML report and the PNGs come
  from one knit (§6); if they disagree, that is a defect, not a formatting difference.

When the user asks "should I drop subject X?" — the answer from EDA alone is "no; flag them in the
report and decide after a base fit".

## 8. Scale

**Know the scale before you start.** On a 40-subject, 3-analyte bundle the panel emitted **37 PNGs** and a **~24 MB
self-contained HTML** at dpi 300, because the individual-profile block multiplies out as
subjects ÷ 12 × 2 scales × analytes. Two consequences:

- **The rich/sparse subset rule reduces nothing when every subject is richly sampled** — it keys on
  sampling adequacy, but the file count is driven by subjects × analytes. If block A would exceed
  ~8 pages per scale, say so in the notes and either reduce to a stated per-cohort sample or drop the
  dpi for that block; do not silently emit 40 pages.
- Consider **dpi 150 for the report figures**, or `self_contained: false` with the PNGs referenced
  from disk, when the panel is this large. The PNGs are the agent-facing copy either way, so the
  embedded resolution only serves the human reader.
