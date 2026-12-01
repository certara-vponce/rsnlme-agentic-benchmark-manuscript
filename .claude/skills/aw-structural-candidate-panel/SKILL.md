---
name: aw-structural-candidate-panel
description: Choose a small panel of structural candidates to fit when exploring a PK dataset whose true structure is unknown, and rank the results — on RsNLME. Load this in the model-build step of any fitting workflow, deciding which compartment counts, elimination and absorption models, error models and IIV layouts to try. Covers the candidate axes (including when saturable elimination masquerades as an extra compartment), error-model class and domain, initial estimates, the perturbed re-fit, the OFV/AIC/BIC ranking and its comparability limits, and picking a winner. Engine syntax for each candidate lives in aw-rsnlme-execution; this project's file conventions (EXPLORE.md, where candidates go) are in aw-submission-output.
---

# Structural-candidate panel

After EDA cues a rough structural hypothesis, the next step is to fit a small, deliberately bounded set of alternatives and compare them. The goal is **not** an exhaustive model search — it is to land on a defensible base structure before adding covariates.

This skill is the decision methodology — panel shape, ranking, diagnostic checks, and the one
binding coverage requirement (§6.2b). How a candidate is written and run is the engine skill's job
(`aw-rsnlme-execution` §2–§4). Where candidate
files go and how the outcome is reported is this project's own convention, covered by
`aw-submission-output` §1.

## 1. Panel size and shape

A panel is 3–5 candidates. More is waste; fewer means structure isn't being tested. Each candidate is a small variation around the EDA-suggested base:

- **Compartment count.** Always test ±1 cmt versus the base hypothesis. If EDA suggests 2-cmt, fit (1-cmt, 2-cmt, 3-cmt).
- **Elimination linearity.** Whenever the EDA reports a saturable-elimination cue — or reports that the compartment-count cue is *ambiguous* — the panel **must** include a nonlinear-elimination candidate. See §1a; this is not optional, and adding a compartment is not a substitute for it.
- **Absorption model.** For oral data, optionally test "no ETA on KA" vs "ETA on KA". Skip if pre-Cmax sampling is too sparse to support either.
- **Error model.** Default proportional. If DV reaches LLOQ or has a clear additive floor, also fit combined. A wide dynamic range spanning multiple orders of magnitude is not by itself evidence for a log-transformed error model (`Y = IPRED * EXP(EPS)`, or the equivalent additive-on-log form, which behaves like proportional error at small residual CV) — it is also the classic proportional-error signature. If a log-scale candidate is fit because the data "looks lognormal," always fit a plain-proportional candidate alongside it and pick between them on OFV/diagnostics (§5–§6), not on visual impression. Note that this is a choice of **domain**, not of class: both of those are constant-CV models, so a log-domain candidate is not a different error class from the proportional one it is being compared against (see "Class and domain of the error model" below).
- **OMEGA structure.** Default diagonal. For rich datasets (≥ 30 subjects, ≥ 6 PK observations/subject, 2-cmt), an OMEGA BLOCK on CL+V **must** be fit and compared, not merely "also" considered — a diagonal-only panel structurally cannot detect a correlated IIV structure the data supports, and this richness threshold is exactly where that becomes identifiable. See §1b.

Pick the smallest set that crosses the decision boundary EDA flagged. Do not test along multiple axes simultaneously — one variation per candidate keeps the comparison interpretable.

### What "compartment count" counts

Every time you state a compartment count — in a candidate name, a proposal, a comparison table, a
review — it means **the disposition compartments of the dosed parent species, excluding depot and
transit compartments.** Not the number of ODE states, and not the number of compartments in the generated model.

On a single-species model the distinction barely arises. On a linked model — a parent feeding one or
more downstream species, each with its own compartments — the two numbers diverge by several, and
**two candidates counted differently are not comparable.** A parent with central + peripheral feeding
two downstream species is a **2-compartment** model, whatever its total state count is; counting the
whole system in one candidate and the parent's disposition in another makes identical structures look
different and different structures look identical, which quietly corrupts the ranking in §5.

State the count under this convention from the first proposal onward, not just in the final write-up.
The divergence happens while candidates are being proposed and compared, which is before any
reconciliation step would catch it. When the species differ in their own disposition compartments,
give the parent's count as *the* count and list the per-species counts alongside it.

### What a transit chain's `n` and `MTT` mean

Savic's convention: `n_transit` counts the **transit compartments only**. The chain has `n + 1` stages
in series, the `n` transit compartments plus the absorption depot, and every stage empties at
`KTR = (n + 1) / MTT`. `MTT` is then the mean time from dose to arrival in central, in hours. A chain
of `n` stages at `(n + 1)/MTT` overstates `MTT` by `(n + 1)/n`. RsNLME's `absorption: transit` builds
this chain. Declare `n_transit` under this convention in
`structure.yaml`.

### Class and domain of the error model

Name the error model by the **variance structure it implies on the natural scale** — additive,
proportional, combined — and state separately **which scale the residual model works on**. They are
independent, and conflating them misdescribes correct models: error that is additive on a
log-transformed DV *is* constant-CV, i.e. the same class as natural-scale proportional error. Calling
it "additive" describes the algebra of the block rather than the model.

**Start with proportional error on the natural scale.** Log-transform-both-sides (LTBS) is the
alternative when the DV spans two to three orders of magnitude or the run is numerically fragile —
it buys stability there (Byon et al., *Population Pharmacokinetic Analysis Guidance*, CPT:PSP
appendix). Either way, state which domain each candidate was fitted in.

**Settle the structural model before refining the residual-error model** (same source). Varying both
in one step confounds them: an error-model change can absorb structural misfit and make the wrong
structure look adequate.

**Zero-prediction records under proportional error.** An observation the model predicts as exactly
zero — at `TIME=0`, or at dose time on any oral model — has zero variance under pure proportional
error and aborts the fit at iteration 0. `aw-eda-pmx` flags such records. The remedy is a small
**fixed** additive floor, and it must be **identical across every candidate in the panel** so it
cancels in every ΔOFV. Engine syntax: `aw-rsnlme-execution` §2.

**An LTBS guard epsilon must sit far below the data: ≤ 1e-3 × the smallest observed DV, never a
fixed 0.001.** Its only job is to keep `log()` finite if a prediction underflows to zero. Once it
approaches the data it becomes a floor on the prediction — a structural change disguised as a
numerical guard, on exactly the wide-range datasets LTBS is for. It fails quietly and in the model's
favour: the fit converges, CWRES looks *better*, and nothing says the low tail was flattened. Two
measured rungs: DV spanning 6.86 orders with a minimum of 1e-05, where a `+0.001` guard mapped
log(1e-05) from −11.5 to −6.9 and erased the tail that held the linear-vs-saturable signal; and a rung
whose deciding nonlinearity signal sat at a cohort median of 2.65e-4, a quarter of the guard. `1e-12`
is the safe default for concentration data.

**BLQ: exclude (M1) or model (M3).** Excluding BLQ records is defensible when the BLQ fraction is
small and shows no systematic trend; once the **postdose** BLQ fraction reaches about 10 %, model it
(M3, with a likelihood method such as Laplacian) (same source). `aw-eda-pmx` §3.2 computes the
postdose fraction — pooling predose BLQ in can argue for M3 on a clean profile. In the spec, M3 is
`residual.bql: true` with `columns.blq` (`aw-rsnlme-execution` §2); it switches the method to
Laplacian, and its `-2LL` is not comparable with a non-M3 fit's (§5).

## 1a. Elimination linearity — the axis most often missed

**Extra compartments and saturable elimination produce the same qualitative picture**: curvature in
log-DV vs time that a 1-cmt linear model cannot fit. A panel built only on the compartment-count axis
will therefore "explain" saturable elimination by adding a compartment, declare a linear model, and
never test the mechanism at all. When that happens the tell is a 2-cmt model that wins on OFV but has
an ill-determined peripheral compartment — near-zero IIV on Q or V2, **>50% ETA shrinkage** on the
peripheral terms, or a covariance step that will not complete. **Read that pattern as "wrong axis",
not as "needs better initial estimates".** This is not just a warning to keep in mind while building
the panel — §6.2b makes fitting the nonlinear alternative a **requirement** before any winner showing
this pattern can be finalized.

### When to include a nonlinear candidate

Include one if **any** of these holds:

- EDA reports `AUC_last/dose` rising with dose level, or dose-normalized profiles that do not superpose.
- EDA reports the terminal slope as shallower at higher doses.
- EDA calls the compartment-count cue ambiguous.
- A linear panel's best candidate shows the ill-determined-peripheral pattern described above.
- The molecule is a biologic whose target is expected to be saturable at therapeutic doses **and** the
  design has more than one dose level (i.e. the data *could* show it).

If the dataset has only **one dose level**, a saturable model is generally not identifiable from the
data. Do not fit one blindly: record in `EXPLORE.md` that the axis is untestable by design and that a
linear declaration is therefore an assumption, not a finding. Silence here reads as if the axis had
been tested and passed.

### The candidates, in order of preference

1. **Parallel linear + Michaelis–Menten** — a linear clearance path plus a saturable one. This is the
   first choice: it nests the linear model (as `VM → 0`), so the pair is directly comparable, and it is
   the standard reduced description of a saturable elimination pathway operating alongside linear
   clearance.
2. **Pure Michaelis–Menten** — saturable path only. Fit this when the parallel model drives the linear
   `CL` to ~0, which is itself the answer.
3. **Full target-mediated (target + complex compartments)** — do **not** put this in a first panel.
   With free-drug-only observations its parameters are not identifiable, and it will burn the fit
   budget on a model that cannot be estimated. A reduced/approximated saturable model is the correct
   representation of what the data can support.

### Implementation

Saturable elimination has no closed-form solution, so it forces the ODE solver and costs
accordingly (`aw-engine-selection` §4). In the spec it is `elimination: linear-plus-mm` (parallel,
candidate 1) or `michaelis-menten` (pure, candidate 2) (`aw-rsnlme-execution` §2). Give initial
estimates for `tvVmax` and `tvKm` (and `tvCl` on the parallel form); an omitted one silently starts
at 1.

Practical notes, in rough order of how often they bite:

- **`KM` is only identifiable if observed concentrations span it.** If `KM` ≫ Cmax the saturable term
  collapses to a linear one (`VM/KM` behaves like a clearance) and `VM`/`KM` become unidentifiable
  individually while their ratio is fine; if `KM` ≪ Cmin the path is effectively zero-order. Initialise
  `KM` near the **median observed concentration**, which is where the curvature information is, and
  read a `KM` that runs away to a boundary as "the data does not locate it" rather than a bad start.
- **Put IIV on the linear parameters first** (`CL`, `VC`). IIV on `VM`/`KM` is rarely supported at
  benchmark sample sizes; adding it is a common cause of the near-zero-OMEGA / high-shrinkage pattern.
- **An ODE candidate runs far slower than a closed-form one** — often by an order of magnitude. Budget for it
  (§4) and do not silently drop the candidate because it is slow; a dropped candidate is a result that
  was never measured.

### Declaring what you fitted

`structure.yaml` must describe **the model you actually fitted and defended**, not the most impressive
mechanism available:

| What won the panel | `elimination` | `tmdd.approximation` |
|---|---|---|
| linear only | `linear` | `none` |
| parallel linear + MM | `mixed` | `mm` |
| pure MM (linear path → 0) | `michaelis_menten` | `mm` |

Set `tmdd.present: true` when a saturable elimination component is **supported by the fit** — it
clears the nested comparison in §6 and its parameters are determined — **and** target-mediated
disposition is the plausible mechanism for the modality. Do not set it merely because the molecule is
a biologic, and do not set it on the strength of a saturable term whose `VM`/`KM` are ill-determined:
that is asserting a mechanism the data did not establish. If a saturable model fits better but its
parameters are poorly determined, the honest submission is the saturable structure *with* that
limitation stated in `notes` and in `EXPLORE.md`.

## 1b. OMEGA structure — a correlated block the diagonal default cannot see

A diagonal-IIV panel cannot distinguish "no covariance" from "covariance the panel never tested for" —
those two situations produce different fits, but only one of them was ever a candidate. On a rich
dataset (≥ 30 subjects, ≥ 6 PK observations/subject, 2-cmt), fit **both** a diagonal-IIV candidate and
an OMEGA BLOCK on CL+V, and rank them on the same criteria as any other candidate pair (§5–§6) — the
richness threshold is precisely where a block structure becomes identifiable, so "diagonal was good
enough" is a claim the panel should have tested, not defaulted into. This applies regardless of
compartment count or modality; it is not specific to any one dataset profile.

On RsNLME, a CL+V-only block is `iiv.block_params: [Cl, V]` (`aw-rsnlme-execution` §2). `block: true`
correlates every eta and is a different, weaker test (3 df with Ka).

## 1c. VPC and QPC — the predictive check at the final choice

**When: once, at the final choice between the remaining candidates.** A VPC costs a simulation, and
its value is in discriminating models that already survived the numeric ranking (§6 items 1–3), not
in screening a panel. Fit and rank first; when the field is down to the finalists, each finalist gets
a **200-replicate** VPC (`aw-vpc` §3), and the model finally chosen gets the **1000-replicate** VPC
that is promoted to `output/vpc/`.

**The number is QPC, computed, never read off a plot.** On each finalist's 200-replicate prepared
`.rds`, run

```
Rscript --no-init-file submissions/scripts/write_qpc.R --data <finalist's _vpc_data.rds> `
  --rid <run-id> --out <the finalist's run dir>/vpc/qpc_stats.csv
```

It applies the leaderboard's fixed rules (`qpc.R`, `aw-vpc` §5a) — prediction-corrected,
unstratified, `eqcut` bins counted from the blinded input, `TIME` or `TAD` by design — so every
finalist of a run is scored on the same bins and axis, whatever its own renders used.

Read from `qpc_stats.csv` (one row per analyte; average over analytes):

| Field | Meaning | Better |
|---|---|---|
| `qpc_score` | weighted sum of the six penalties below (weights 0.35/0.20/0.15/0.10/0.10/0.10) | lower |
| `pen_cov_med` | 1 − coverage of the observed median by the simulated median's CI | lower |
| `pen_cov_tail` | the same for the 5th/95th percentile lines | lower |
| `pen_mae` | observed-vs-simulated percentile distance, in band widths | lower |
| `pen_drift` | trend of the percentile residuals over the x axis (Spearman) — a structural bias | lower |
| `pen_sharp` | width of the simulated bands relative to the median — over-stated variability | lower |
| `pen_interval` | interval score relative to the median — width plus misses | lower |
| `cov_p05`/`cov_p50`/`cov_p95` | coverage per percentile line, as context | higher |

**Comparability.** Every penalty is bounded to [0, 1] and dimensionless; with `sharp_ref` and
`interval_ref` unset (the leaderboard rule) no penalty is scaled against another model. Two finalists
of one run are therefore comparable, with one model-specific term: `pen_interval` is scaled by each
model's own simulated median. When finalists differ mainly in `pen_interval`, say so rather than
calling the difference decisive.

**Name the largest penalty.** Report the score with its largest weighted penalty, e.g.
`0.31 (pen_drift)`. That penalty says *what* is wrong — a drift is a structural trend, a tail penalty
is variability, a sharpness penalty is over-stated IIV — and is the forward-looking hint for the next
candidate if one is still affordable.

**How it enters the choice — §6:** after GOF, minimization/RSE and OFV/AIC/BIC; it **breaks the tie**
when OFV cannot separate the finalists (non-nested, or ΔAIC below about 2). It does not overrule a
clear OFV/AIC/BIC winner by itself; a finalist chosen despite a clearly worse QPC (a difference of
0.05 or more, or a larger `pen_cov_med`/`pen_drift`) needs the reason in `EXPLORE.md`.

**Tie-break rule — common seed, 0.02 margin.** Simulate every finalist with the launcher's default
seed (`run_rsnlme.ps1`, 1234); never pass a per-finalist `--seed`. QPC decides
only when the finalists' `qpc_score` differ by **more than 0.02**; at or below that, report both
scores as indistinguishable and fall through to BIC. Why: at 200 replicates one fit's score moved
0.118–0.128 across seeds (SD ≈ 0.005, so a difference of two scores has SD ≈ 0.007); 0.02 is about
2 SD of that difference, and a shared seed cancels little noise across different structures.

**Recommendation (provisional threshold), not a gate:** if `cov_p50` is below **0.80** (the observed
median outside the simulated CI in more than 20% of bins) — on this unstratified pcVPC that is a
systematic misfit, not a small-N stratum — revisiting the panel (an alternate error model,
absorption, or elimination structure) is the indicated response. It does not disqualify a candidate
that wins on the ranking; record it and stand behind the call.

**Consequence (CONTRACT §5):** the leaderboard QPC of the chosen model is no longer
an independent check — the architecture optimised it. It measures how well the run's own selection
used predictive performance.

Record each finalist's QPC in `EXPLORE.md`'s `qpc` column (§5b).

## 1d. GOF/CWRES/IIV reliability — rendered for every candidate, and it shapes the next one (provisional threshold)

**Status: provisional.** As with §1c's `cov_p50` threshold, the numbers below have no empirical basis from
this project's own data yet; revisit once real fits have been checked against them. Nothing here
disqualifies a candidate — GOF/CWRES issues are disclosed and acted on, never used to override the
ranking (§5's `visual_flags` column, §6.3).

**Render these for every candidate you fit, not just the winner.** Unlike the VPC (§1c, one run at the
final choice), the GOF/CWRES/ETA panel is cheap — it reads the tables a fit already produced (`residuals.csv`, `Eta.csv`, `omega.csv`;
`submissions/scripts/rsnlme_diagnostic_tables.R` loads them in a standard shape, `aw-rsnlme-execution`
§6). Its main value is *forward-looking*: a named CWRES-vs-PRED pattern on candidate *n* is the best available
evidence for what candidate *n+1* should change. Read it as you go and let it steer the panel, rather
than saving it for a verdict at the end.

**Any one of the following is worth acting on — independently, do not wait for more than one to
appear.** Requiring *all* conditions together (an AND rule) is a known failure mode of this kind of
check: two independent failure signatures rarely coincide on the same candidate, so an AND rule can
let both pass unremarked even though either alone was diagnostic. Hence an OR:

1. **CWRES magnitude.** More than **15% of CWRES points beyond ±4** (computed from the `CWRES`
   column of `residuals.csv`) — a provisional starting threshold,
   analogous to §1c's `cov_p50` < 0.80 number, not a settled constant. The `% beyond ±6`
   figure the same line prints is a severity indicator on a candidate that already crossed the ±4
   threshold, not a second independent trigger.
2. **A systematic CWRES-vs-PRED trend/U-shape, or a GOF bow, named to a specific concentration range
   or pattern** — not a generic "flagged" note. This stays qualitative/visual, the same epistemic
   status as `aw-vpc` §4's distinction between genuine misfit and a small-N stratum (a visual call
   this methodology accepts as such): the write-up must name where the pattern occurs (e.g. "CWRES-vs-PRED
   shows a dip-then-flatten U-shape concentrated in the PRED 5–15 ng/mL band" — not "CWRES-vs-PRED
   trend" alone). A named pattern satisfies this condition; an unnamed "flagged" note does not.
   **A positive trend confined to the terminal phase is ambiguous** between an extra disposition
   compartment and a missing additive error component (under-weighted low concentrations give the
   same signature), and ΔOFV cannot separate them. Fit a combined-error candidate before or alongside
   the extra compartment — the third branch of the caution §1a already carries for curvature
   (compartment vs saturable elimination).
3. **ETA or EPS shrinkage >30%** (`aw-fit-diagnostics` §6/§7) **on a term that is decisive for
   this candidate's structural claim** — the specific IIV or residual-error term that differentiates
   it from an alternative, not any shrinkage anywhere in the model. Above that the EBEs that term
   drives are mostly prior rather than data, so any ETA-based or IPRED-based read on that axis is
   weak evidence. This is an earlier bar than §6.2b's compound
   peripheral-compartment condition (>50% shrinkage *or* a near-zero boundary *or* a failed
   covariance step, scoped to an added compartment), and it applies to any decisive term, not only an
   added peripheral compartment.

**When any condition holds:** the indicated response is to try an alternate error model, IIV
structure, absorption, or elimination structure — and on the next candidate, aim the change at the
signature you actually saw. **None of this disqualifies the candidate**: one that wins on OFV/AIC/BIC
with a condition holding may still be selected.

Record which condition(s) held, the specific CWRES%/named pattern/shrinkage%, and the term involved,
in `EXPLORE.md`'s `visual_flags` column; if you selected the candidate anyway, say in Open Questions
why the signature did not change the choice.

## 2. Candidate selection by data profile

Base the starting panel on the EDA findings and the dataset README (route, modality, sampling density). Typical starting panels:

| Data profile | Default panel |
|---|---|
| oral small molecule | 1-cmt oral prop · 2-cmt oral prop · 1-cmt oral prop without ETA(KA) |
| IV small molecule | 1-cmt IV prop · 2-cmt IV prop · 2-cmt IV combined |
| biologic / mAb, **single dose level** | 2-cmt IV prop · 2-cmt IV combined · 2-cmt SC (first-order absorption) prop |
| biologic / mAb, **multiple dose levels** | 1-cmt IV prop · 2-cmt IV prop · **1-cmt IV parallel linear + MM** · (add 2-cmt + MM only if both axes are independently supported) |
| PK/PD indirect inhibition | (PK only) 1-cmt oral prop · (PKPD) 1-cmt oral PK + indirect kin-inhibition · same w/ Emax |
| cell/gene-therapy or adoptive-transfer product (single infusion, delayed/rising then declining profile, dose and observation in the same compartment) | **no-absorption cellular-kinetics candidate** (expansion/contraction rate structure, e.g. biexponential or compartmental growth-then-decline) · **depot-repurposed-as-KA candidate**, fitted for comparison, not assumed |

The two biologic rows differ **only** by whether the design can show saturable elimination — with one
dose level it cannot, so a nonlinear candidate would be unidentifiable (§1a). Any profile can acquire a
nonlinear candidate: an ascending-dose small molecule with a rising `AUC_last/dose` gets one too. The
modality suggests where to look; **the design and the EDA decide.**

A single-infusion product with a delayed or rising peak is not automatically an absorption profile.
For a cell/gene-therapy or adoptive-transfer modality, that rise usually reflects **in-vivo expansion
or trafficking**, not extravascular absorption — the dose and the observation typically share a
compartment (no depot), which a genuine absorption model wouldn't have. A depot-repurposed-as-`KA`
candidate can still fit this shape numerically, but declaring `absorption: first_order` from that fit
asserts a mechanism the data doesn't support — a structural mislabel, not a modeling error, and one
that survives even when the fit looks clean. Always fit the no-absorption cellular-kinetics candidate
alongside the depot candidate for this profile and choose between them on the ranking rules (§5–§6),
not by which one converges first.

**Parameterize this modality in landmark terms, and label it so — the choice decides whether
parameter recovery can be scored at all.** An expansion/contraction profile is conventionally
described by observable landmarks: peak level (`CMAX`), time to peak (`TMAX`), fold-expansion
(`FOLDX`), the two contraction rates (`ALPHA` fast, `BETA` slow), and the **fraction on the fast
phase (`FB`)** that splits them. That is the vocabulary a truth file for this modality uses, and
those canonical spellings resolve by identity in the scorer with no alias needed.

⚠️ **All six names, and only these spellings.** This list and the scorer's landmark set
(`param_mapping.R`, and `aw-truth-scoring` §2) must move together: a name in one and not the other
is scored as a wrong answer when it is only a spelling the matcher never learned. `FB` was missing
from *this* list while the scorer recognised it, and the gap cost real recovery — on the CAR-T rung
the arm that labelled the split fraction `FB` mapped 92% of truth's parameters, while an arm that
called the same quantity `FRACA` mapped 67%, the difference being that one name resolves and the
other does not. If you fit a biphasic split, label it `FB`. A mechanistically equivalent rate-constant form — growth rate, stimulus-decay rate,
inter-compartment rates, baseline — describes the same curve and may fit it just as well, but its
parameters are **different quantities**: nothing maps a growth rate onto a fold-expansion. A
rate-constant submission therefore scores **zero** recovered parameters however good the fit.

This is not a scorer limitation to be widened away. `param_mapping.R` deliberately refuses to alias
mechanistic rates onto landmarks, because pairing them would report a bias between two different
measurements — a wrong number where an honest "unmapped" belongs. **A real run learned this the
expensive way: 7/7 structural recovery and 0/12 parameters, entirely from the coordinate choice.**
If the rate-constant form is the one you want to fit, fit it — but expect the parameter axis to be
unmeasurable, and say so in `structure.yaml`'s `notes:`.

If the data profile is ambiguous, default to the panel suggested by EDA's compartment-count cue plus the ±1-cmt bracket — **plus a nonlinear-elimination candidate**, since "ambiguous curvature" is precisely the case the two axes are confounded in.

### The same unmeasurability shows up with any FIXed conversion constant, not just rate-constant coordinates

A **FIXed stoichiometric or unit-conversion constant on a linked multi-analyte model** is the same
mechanism as the rate-constant case above, not a different one: a coordinate choice defensible for
fitting (only the *ratio* of the constant to a clearance/volume is identifiable, so the constant is
FIXed at an assumed value to let the rest of that arm's parameters estimate) makes every downstream
parameter on that arm **scale with the FIXed value rather than with truth**. A real run FIXed a
payload mass-fraction constant this way; all four payload-arm parameters came out biased by the same
~20–25× factor, uniformly, even though the payload sub-model's *shape* was correctly recovered — the
fit was right and every parameter it reported was unmeasurable against truth regardless.

If a submission FIXes such a constant, **`structure.yaml`'s `notes:` must name every parameter that is
conditional on it** — the same disclosure the rate-constant case above requires — so a large uniform
bias on one arm reads as the coordinate artifact it is, not as a failed fit. See `aw-submission-output`
§2.

## 3. Initial estimates and required blocks

Every candidate in the panel, regardless of which axis it varies:

- Set initial estimates from EDA defaults: V from terminal-phase visual extrapolation, CL from
  `dose / AUC`, KA = 1, OMEGA = 0.04 (≈ 20 % CV), residual `sd` = 0.2 for proportional error (the
  spec takes a standard deviation, not a variance). Without EDA
  guidance, adult oral/IV scale is V ≈ 1–100 L, CL ≈ 0.1–100 L/h, KA ≈ 0.5–2 /h.
- **Supply an estimate for every structural parameter the structure implies**, and **keep each one
  O(1) by choosing its units** — roughly `1e-4 … 1e4`. A parameter whose natural scale is cells, copy
  numbers or IU is rescaled (`N0 = θ × 1e6`), with the factor stated in its label and the submission
  notes. RsNLME starts anything omitted at 1 and can drift badly from there
  (`aw-rsnlme-execution` §2).
- Every candidate carries the spec defaults (`aw-rsnlme-execution` §2); the shared settings are in
  `aw-engine-selection` §4.

Where each candidate's file gets written and how the exploration gets reported is a project
convention, not a methodology question — see `aw-submission-output` §1 for this project's version.

## 4. Running the panel

Each candidate runs through `scripts/run_rsnlme.ps1`, and its success is judged by
`aw-rsnlme-execution` §4: `usable: yes` in `fit_summary.yaml` (not `converged` alone).

If a candidate **fails to converge**, do not retry with different initials in this stage. Record the failure, move on. The failure itself is data — usually the structure is over-parameterized for the dataset.

**One exception, for ODE (saturable-elimination) candidates only:** a saturable-elimination candidate whose `KM` was
initialised far from the observed concentration range can fail for a reason that is about the start
value, not the structure. One retry with `KM` re-initialised near the median observed concentration is
allowed — log both attempts in `EXPLORE.md`. A second failure is a finding: record it and move on.

Budget note: an ODE candidate can take an order of magnitude longer than the analytic
candidates in the same panel. That is expected. **Do not drop it to save time** — a nonlinear candidate
that was never run leaves the elimination axis untested, which is the specific failure §1a exists to
prevent. If it must be dropped, `EXPLORE.md` records that the axis went untested and why.

## 5. Ranking

### Comparability: one solver, one data domain

**OFVs from log-domain and natural-domain fits are not comparable either.** Transforming the DV
changes the measure the likelihood is computed against. Rank within one domain where you can; when a
cross-domain comparison is unavoidable, add the Jacobian term to the log-domain OFV —
`OFV_comparable = OFV_log + 2 × Σ log(DV)` over exactly the observations that entered the objective
— and show the term. On one rung it was 6228.32: the log-domain winner read 501.18 raw and 6729.5
corrected, against 7042.4 for the natural-scale candidate; skipping it would have reversed the
conclusion by ~5500 points, always in the log-domain fit's favour. AIC and BIC inherit the correction.

**Rank on OFV only where candidates share a solver, or where the solvers have
been reconciled at a single fixed parameter vector** — one evaluation, no estimation, identical
parameter values, same data — and agree to several decimals across the whole
time range. For a linear system the independent reference is a matrix-exponential solve
(`Matrix::expm`, the infusion as `K⁻¹(expm(Kt) − I)b`) compared against one subject's population
prediction.

The OFV is computed *by* the engine, so a solver that mishandles the dose reports a different
objective function, not a worse one — it can easily be the one that looks better, and a large ΔOFV
between two solvers is as consistent with a solver defect as with a structural difference. **Never
resolve a solver disagreement by preferring the better objective function**, and note that agreement
between two *fitted* optima proves nothing either: a flexible random-effects model absorbs much of a
dose error, so two estimated fits can land close together with one solver wrong. The comparison is
only informative at fixed parameters.

Where a panel mixes solvers — a closed-form candidate against an ODE one, say — either reconcile
them or report the comparison as solver-confounded rather than presenting the ΔOFV
as a structural result.

### 5a. Confirm each optimum first — one perturbed re-fit per surviving candidate

**Before ranking anything on OFV/AIC/BIC, re-fit every surviving candidate from at least one
deliberately perturbed set of initial estimates, and rank on the better of the two optima.** A single
converged run is not evidence of a *global* minimum; it is evidence of *an* optimum reachable from
where you happened to start. A candidate that re-converges to the same OFV from a different start is
evidence its optimum is global. A candidate that lands materially lower from the perturbed start was
being ranked on a local minimum, and comparing single-start OFVs can therefore rank the right
structure below a rival purely because of where the two runs started — a conclusion about initial
estimates dressed up as a conclusion about structure.

- **Perturb the IIV initial values (`iiv.values`) before `initial_estimates`.** The omega starts move
  the fit far more than the fixed-effect starts, so they are the more informative perturbation, and moving one block at a time keeps any
  change in the result attributable (`aw-fit-diagnostics` §1).
- Scale it so the start is genuinely different, not a rounding away — e.g. OMEGA up/down by a factor
  of ~3-5, and if you also move THETAs, by ~2-fold.
- **Cost: one extra fit per surviving candidate, and no more.** This runs on the candidates that
  converged, after §4, not on the whole initial panel; failed candidates stay failed (§4's no-retry
  rule is unchanged). Published guidance asks for ≥3 perturbed starts on every model as routine
  protection against local minima; one is the proportionate version that fits the panel budget.
- Record both OFVs. Where only one start was affordable for a candidate, say so rather than
  describing its optimum as global.
- **These re-fits count against whatever fit budget the workflow is running under**, and when the two
  compete they take priority over adding a further candidate: confirming the ordering of the
  candidates you have is worth more than a candidate you cannot rank reliably. If the budget covers
  only some, spend it on the candidates whose OFVs are close enough that the ordering turns on them,
  and record which candidates went unconfirmed.

### 5b. The comparison table

Build a comparison table across the converged candidates, using each one's confirmed (better) optimum
from §5a. The ranking columns:

| Column | Source | Lower is better? |
|---|---|---|
| `tag` | candidate slug | — |
| `n_params` | count of estimated fixed effects + free IIV (co)variances + free residual terms | — (used in AIC/BIC) |
| `OFV` | `fit_summary.yaml: neg2ll` | yes |
| `AIC` | `OFV + 2 * n_params` | yes |
| `BIC` | `OFV + n_params * log(n_obs)` | yes |
| `cond_num` | `Overall.csv` (`aw-rsnlme-execution` §4) | yes (lower → better-identified) |
| `max_rse_theta` | max RSE% across fixed effects (a missing SE counts as inf) | yes |
| `max_eta_shrink` | max SD-scale ETA shrinkage % (`omega.csv` `Shrinkage` row; `aw-rsnlme-execution` §6) | yes |
| `flags` | comma-list of diagnostic concerns from `aw-fit-diagnostics` (BOUNDARY, RSE > 50%, shrinkage > 30%, cond > 1000) | fewer |
| `visual_flags` | one-line notes from the GOF/CWRES/ETA panels (e.g. `CWRES-vs-PRED trend`, `ETA2 bimodal`, `clean`) — see `aw-fit-diagnostics` §11 for how to read them | fewer — **the note must carry the specific figures §1d names (CWRES % beyond ±4, the named concentration-range/pattern, and the shrinkage % + term), not a terse qualitative label.** "clean" or "CWRES trend" alone is not enough to act on or to review afterwards: the whole point of this column is that the next candidate can be aimed at the signature it records |
| `qpc` | §1c's QPC from the finalist's 200-replicate VPC (`<run dir>/vpc/qpc_stats.csv`): the score with its largest penalty and `cov_p50`, e.g. `0.31 (pen_drift), cov_p50 0.75`. `NOT YET RUN` for any candidate that did not reach the final choice, since that is where the VPC is run (§1c) | lower |

`visual_flags` is the auditable record that GOF/CWRES/ETA diagnostics ran for a candidate, so its
presence in this table *is* the audit trail, not a separate mechanism. `qpc` is the parallel record for the predictive
check, backed by the `qpc_stats.csv` the finalist's VPC produced (a computed number, not a claim) — see
`aw-vpc` §5 for when a VPC is required to be promoted into a submission's `output/`.

## 6. Picking a winner

The winner is **not** just the lowest OFV. Apply this decision rule.

**Weigh the inputs in this order**, whatever the architecture: first the **GOF/CWRES/ETA
diagnostics** (§1d — rendered for every candidate, so available for all of them), then **whether
minimization succeeded and what the RSEs are** (`aw-fit-diagnostics` §1/§4), then the
OFV/AIC/BIC ranking below (the χ² rule in item 2, then items 3-4), and last **QPC** at the final
choice (§1c; item 4). A lower OFV on a model whose CWRES shows a named systematic trend, or
whose minimization did not succeed, or whose key parameters carry uninterpretable RSEs, is not the
better model — it is a better number attached to a worse fit. None of these overrides the ranking
mechanically; the order says what to look at first and what to explain if you go against it.

### When there are two coherent stopping points, added complexity must be identifiable, not merely significant

This project states **two** stopping conventions, in two places: the χ² rule in item 2 below, and
`ΔOFV > 10` per added parameter (`aw-fit-diagnostics` §"ΔOFV"). They can disagree, and when they
do the disagreement is not a technicality — it is the choice of winner. A run that hit this named
*"exactly two coherent stopping points"* in its own verdict, found no rule saying which governs, took
the permissive branch, and lost two structural axes: it declared a 3-compartment model with saturable
elimination where the truth was 2-compartment linear.

**The rule: when the two conventions disagree, the more elaborate model wins only if the parameters
it adds are themselves well determined.** Significance is a statement about the *fit*; identifiability
is a statement about the *parameters you are about to report*. An extra compartment that clears χ²
while its own `Q` and peripheral volume are indeterminate has bought likelihood by adding flexibility
that absorbs noise — you cannot report what it estimated, so preferring it trades a parameter you
could have recovered for one you cannot.

Concretely, prefer the simpler model when it clears χ² but **all** of these hold:

- the per-added-parameter OFV gain is under ~10 and roughly **constant** across successive
  elaborations — in the run above, A→B bought 6.67 per parameter and B→C bought 6.73, and all three
  BICs sat within 2.1 units of each other. Each step buying about the same amount is the signature of
  nothing being distinguished: real structure produces one large step, not a uniform drift;
- the simpler model is **better conditioned** (there, condition number 89.5 against 938 and 365);
- the added parameters are **ill-determined** in the elaborate model, while the simpler model's are
  not (there, every THETA under 20% RSE in the simpler model).

State which convention you applied and why, in the comparison table (§7). Two conventions with no
recorded choice between them is how the same evidence produces two different winners on two runs.

1. **Filter out failed runs** — not converged, or not usable, per the engine skill §4.
2. **For nested pairs** (1-cmt vs 2-cmt, prop vs combined error), apply the χ² rule from
   `aw-fit-diagnostics` §10: ΔOFV ≥ 3.84 for 1 df at p=0.05, 5.99 for 2 df. A more complex model
   wins over a simpler one only if it clears the threshold for the parameter-count difference **and
   also survives item 3** — clearing the threshold is necessary, not sufficient. A 2-cmt model that
   clears it while its peripheral parameters are ill-determined has not won — and §6.2b requires the
   nonlinear alternative to be fitted before it can be finalized.
2a. **Comparing linear against saturable elimination** — the two pairs behave differently, so do not
   treat them alike:
   - **Linear vs parallel linear + MM** *is* nested (`VM = 0` recovers the linear model), adding
     `VM` + `KM` → **2 df → ΔOFV ≥ 5.99**. Because the null sits on a parameter boundary the χ²
     threshold is approximate and mildly conservative; treat a result just past it as suggestive and
     lean on the identifiability columns (§5) rather than the p-value alone.
   - **Linear vs pure MM is *not* validly nested** — the linear model is the `KM → ∞` limit, an
     infinite boundary, so an LRT does not apply. Compare these on **AIC/BIC and identifiability**,
     never on a χ² threshold.
   - **A saturable candidate wins on OFV but has ill-determined `VM`/`KM`** (either at a boundary, RSE
     very large, or the pair strongly correlated): report that the mechanism is *suggested but not
     established*. Do not silently fall back to the linear model, and do not present the saturable fit
     as if its parameters were determined. Both halves of that sentence matter.
   - Compare a saturable candidate against the **best linear candidate**, not against the 1-cmt
     baseline — otherwise an extra compartment and a saturable path get credited for the same curvature.
2b. **Coverage requirement — binding, and the one rule in §6 that is.** If the winning candidate added
   a compartment relative to the simplest disposition candidate in the panel, AND that added compartment's own IIV term shows >50% ETA
   shrinkage, sits at a near-zero boundary (Q or the peripheral volume), or its covariance step did
   not complete — the signature of curvature being absorbed by the wrong axis — then a
   nonlinear-elimination candidate (§1a) **must actually be fitted and ranked** before this winner is
   finalized, even if that means generating one now. Having "considered" the axis, or named it as a
   caveat, does not satisfy this; only a fitted candidate in the comparison table (§7) does.

   - **The reference is the panel's fewest-compartment candidate, not the EDA's recommendation.** An
     EDA that recommends 2-cmt does not exempt a 2-cmt winner: that recommendation may itself be
     saturable curvature read as a compartment.
   - **Read the limbs on the §5a-confirmed optimum, not on the first converged start.** A local
     minimum can put the peripheral ETA at a boundary or skip the covariance step on its own.
   - **On sparse peripheral designs the shrinkage limb fires even when the compartment is real.**
     Troughs only after day 1 carry little between-subject information on Q or the peripheral volume.
     Precise peripheral THETAs do not exempt the winner: a spurious compartment that absorbs saturable
     curvature can be precise too. Fit the nonlinear candidate anyway. If it loses and the peripheral
     THETAs are well determined, the finding is "drop that ETA", not "wrong axis".

   **A limb that cannot be evaluated is not a limb that passed.** The shrinkage limb needs an
   estimated IIV term on the added compartment (Q or the peripheral volume). The default panel puts
   IIV on clearance and central volume only, so on it that limb has nothing to read. If no candidate
   carries IIV on the added compartment, the shrinkage limb is **unevaluated**: either fit a candidate
   that does before accepting the added compartment, or fall back on the other two limbs *and* rate the
   `n_cmt` axis no higher than `medium`, stating "shrinkage limb unevaluated" as the basis. Never
   record the requirement as cleared on the strength of a limb that had no term to test.

   **Why this one is binding while §6.2c–§6.2e are not — the distinction is worth understanding, not
   just obeying.** Those are *quality* judgments: they say a fit looks untrustworthy, and a competent
   modeler can reach or reject that conclusion from the same evidence, so the decision belongs to
   whoever is reading the diagnostics. This one is a *coverage* requirement. It does not tell you
   which model to prefer — it tells you to run an experiment you have not run. You cannot weigh
   evidence from a model that was never fitted, so the gap is invisible from the inside: the choice
   is not between two candidates, it is between one candidate and an unexamined alternative. That
   asymmetry is why judgment cannot substitute here.

   **It still does not disqualify anything.** Once the nonlinear candidate has been fitted and ranked,
   the linear winner may well win on the ranking — and if it does, it wins. The requirement is to
   *test* the axis, not to prefer either answer.

   **The converse is required on the same footing: also fit the candidate with that compartment
   removed.** This rule as originally written sent a misbehaving compartment in one direction only —
   toward adding a nonlinear arm — which is a trap, because the two axes compete for the same
   curvature. On the run that motivated this, the added shallow compartment was degenerate (`Q3` RSE
   169.4%, `Q3`–`V3` correlation 0.995); the saturable arm's two parameters then absorbed that
   degeneracy, and the resulting ΔOFV was read as evidence *for* saturable elimination. **The
   compartment error manufactured the evidence for the elimination error**, and both were declared.
   Truth had neither.

   So when the signature fires, the comparison table must contain all three: the misbehaving
   added-compartment model, the nonlinear alternative, and the model with the compartment dropped. A
   degenerate compartment is evidence that *something* is absorbing curvature it should not — it is
   not evidence about which axis, and removing the suspect term is the cheaper of the two experiments.

   §1 already requires a nonlinear candidate in the panel whenever EDA cues saturable elimination or
   calls the compartment cue ambiguous. This is the backstop for the case §1 cannot catch: EDA gave no
   cue, and the signature only appeared *after* the added-compartment model was fitted.

   **Record which of those two put the candidate in the panel** — the evidence at panel-design time, or
   this requirement after the fact. Whether a nonlinear candidate gets tested on the evidence or only
   when a rule compels it is a real property of the search, and it is not recoverable from the fitted
   models afterwards: both paths leave the same set of candidate specs behind. Note also that this requirement
   only fires when the winner *added a compartment* and that compartment is ill-determined, so runs
   where it never fires are the ones that still show the unprompted behaviour.
2c. **Recommendation, checked before finalizing any winner:** if the dataset meets §1b's richness
   threshold (≥ 30 subjects, ≥ 6 PK observations/subject, 2-cmt), it can support an OMEGA BLOCK on
   CL+V, so fitting one and comparing it against the best diagonal candidate is the indicated move —
   judged on the same nested χ² rule as any other 1-df-per-covariance-term addition (§6.1). If
   it is not fitted, record that in `EXPLORE.md`'s Open Questions as an untested axis.
2d. **Recommendation (provisional threshold — see §1c), applied at the final choice, where the
   VPC is run:** if a finalist's `cov_p50` (from its `qpc_stats.csv`) is below 0.80, revisiting the
   panel is the indicated response. It does not disqualify a candidate that wins on OFV/AIC/BIC;
   report the number and, if you select it anyway, why.
2e. **Recommendation (provisional threshold — see §1d), read on every candidate as it is fitted:** if a
   candidate's rendered diagnostics show (a) more than 15% of CWRES points beyond ±4, (b) a named
   systematic CWRES-vs-PRED trend/U-shape or GOF bow tied to a specific concentration range, or
   (c) >30% ETA/EPS shrinkage on the IIV/residual term decisive for its structural claim — any one is
   enough to act on — then the panel should gain a candidate aimed at that signature. Unlike 2d this
   costs nothing extra: it reads the tables the fit already produced, so it is available while there
   is still budget to use it. It does not disqualify anything; `visual_flags` remains non-overriding
   (§5, §6.3).
3. **Diagnostic and identifiability comparison — applied to every candidate, not only non-nested or
   tied ones.** This is where the weighing order above lands: run it on the item-2 winner before
   accepting it, and use it directly to choose among non-nested or tied candidates. Prefer the one
   with:
   - Fewer flags from §5.
   - Lower max RSE on THETAs (precision).
   - Lower max ETA shrinkage (information per subject).
   - Lower condition number (identifiability).
   - No unresolved `visual_flags` (§5) that the numeric columns didn't already catch. A candidate that
     wins on OFV/AIC/BIC but shows a CWRES-vs-PRED trend or ETA bimodality the alternatives don't
     have is not disqualified — whether it sits below or above §1d/§6.2e's numbers — but say so
     explicitly in the comparison (§7) rather than silently picking on OFV alone; see
     `aw-fit-diagnostics` §11. Crossing those numbers raises what you must explain, not what you
     are allowed to choose.
4. **Tie-breaker — QPC, then BIC, then AIC.** When OFV cannot separate the finalists (non-nested, or
   ΔAIC below about 2) and item 3 does not either, the finalist with the lower `qpc_score` (§1c)
   wins **if the gap exceeds 0.02** (both simulated on the default seed, §1c); name its largest
   penalty and the other's in the comparison. At a gap of 0.02 or less, lower BIC wins, then lower
   AIC.
   A finalist chosen on OFV/AIC/BIC despite a clearly worse QPC needs the reason in `EXPLORE.md`.

If two candidates are within ΔOFV < 3.84 and have similar diagnostics, present both and ask the user to choose — there isn't enough information to pick.

## 7. Reporting

Write up the comparison and the winner's justification (see `aw-submission-output` §1 for this
project's `EXPLORE.md` template and where it goes) before moving on to fitting the chosen structure
further. Whatever format your project uses, the report needs: the full candidate list, a comparison
table across the ranking columns in §5, which candidate won and by which decision rule, and open
questions (untested axes, caveats).

## 8. Caveats

- This is base-model selection only. Covariate effects and refinements are downstream.
- **Never use truth recovery to pick the winner** — in a project with an independent scoring/held-out
  step, doing so defeats the point of having one. The winner is picked by data-driven criteria only;
  scoring against any ground truth (sealed, held-out, or otherwise) happens **after** and
  independently, never as an input to the selection itself.
- The panel should always include the EDA-suggested base, even if it's "obviously" wrong — comparison is meaningless without a baseline.
- **"Add a compartment" is a reflex, not a diagnosis.** The compartment-count axis is the one every
  panel exercises, so unexplained curvature tends to get absorbed by it whatever its real cause. Before
  concluding "+1 compartment", check the elimination axis (§1a) and the peripheral compartment's own
  identifiability. A 2-cmt model that wins on OFV while its peripheral parameters are ill-determined is
  usually the wrong-axis signature, not a model that needs better initials.
- The elimination axis needs **more than one dose level** to be testable at all. On a single-level
  design, a linear declaration is an assumption; say so rather than letting it read as a finding.
- For a mAb dataset with multi-arm dosing, the candidate that splits IV vs SC into different bioavailability parameters is not in the default panel — flag it as a follow-up if the diagnostics show arm-dependent residuals.
