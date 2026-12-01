## Chairman verdict: dataset4-r1 council (RsNLME, FOCE-ELS)

I viewed all eight plots. I did not invoke the escape hatch. Candidate A was the only stage-1 proposal, and it is the base of Finalist A, so condition (a) does not apply. The transit-delay signal was tested by Finalist B, so (b) does not apply. Two signals remain shared by both finalists: a dip near Cmax and a miss at the 95th percentile at 2–4 h. Neither one points to a specific unfitted alternative that would explain them as well as the shared structure does, so (c) is not clearly met. The budget is also spent (30/30).

### 1. Chosen structure
**Finalist B.** It has 2 compartments with linear elimination. Absorption is a Savic transit chain with n = 8 (Ktr = 9/MTT, no Ka, no lag). IIV is a CL–V block plus diagonal IIV on MTT, with none on Q or V2. Residual error is proportional on the natural scale. The TIME-0 record at the dose instant is excluded.
- −2LL is −645.52 with 10 parameters. A perturbed start reproduced the same value.
- Condition number is 154. RSEs: CL/F 5%, V/F 6%, V2/F 22%, MTT 11%, Q/F 55%.
- The vote was **5/5 for B**, and I agree with it.

### 2. Where the council agreed and where it clashed
**Stage 1 was unanimous, even blind.** All five proposals were identical: 1-cmt, first-order absorption plus population Tlag, combined error. That includes the advisor who saw no EDA. All five also named the same primary risk (a gradual absorption delay that one lag would misfit) and the same secondary risk (a hidden fast distribution phase). The fits confirmed both risks:
- **Transit beat lag on every common footing.** On the 1-cmt base the gap was −558 vs −520. On the final 2-cmt footing it was −645.5 vs −579.8, which is ΔAIC 67.8 with one fewer parameter.
- **A second compartment, which the stage-1 rationale argued against, was needed.** It removed the terminal CWRES-vs-TIME under-prediction (loess about +0.5 at 8 h) that every 1-cmt fit showed.

The stage-1 rationale was wrong on two points:
- It said the post-peak decline was mono-exponential.
- It chose combined error. The additive component collapsed to its bound once the TIME-0 record was excluded.

**Stage 2 agreed on the verdict but differed on the shared defects.**
- **Size of the dip near Cmax.** Reviewers 2, 3 and 4 noted that A's CWRES-vs-PRED dip is milder (about −0.25) than B's (about −0.5). The plots confirm this: A's loess is flatter at high PRED. This is the one visual point that favours A.
- **The first VPC bin.** Reviewer 4 flagged that B's simulated median there (about 0.43) is below the observed 0.59, where A's is about 0.52. B's simulated 5th percentile in that bin also sits at about 0.
- **Overall weighting.** All five judged these smaller than A's problems: condition number 2416, V2 RSE 92%, and Ka IIV with a CV near 160% and a detached right tail. I agree.

**One more point in B's favour.** In A's DV-vs-IPRED panel, a cluster of observations has IPRED around 0.7–0.8 but observed values near 0.03. These look like delayed-onset subjects that a sharp lag cannot fit individually. B's IPRED panel has almost none of these, and that pattern backs the vote.

### 3. Blind spots the council caught
- **The absorption challenger came from the risk sections.** The rule that promotes the risk all five named (stage 1 → B) brought in the transit challenger. A single proposer would most likely have fitted only the lag model. That model was confidently proposed 5/5 and turned out to be about 68 AIC points worse.
- **A's Ka ETA tail as evidence of a distributed delay** (stage 2, Reviewers 1–3 and 5). They read A's inflated Ka IIV and its tail of ETAs at +2 to +3 as a lag forcing a sharp onset onto a gradual delay, not as noise. The ETA histograms confirm it: A's Ka panel has detached mass beyond +2, and B's MTT panel has none.
- **Shared defects were named as shared** (stage 2, all five). They did not count the dip near Cmax, the bow in DV-vs-PRED at high concentrations, or the 2–4 h 95th-percentile miss for or against either finalist, because both show them. Both VPCs have the observed 95th percentile flat at about 1.1 from 2 to 4 h, above the simulated band. Both IPRED loess curves run above the identity line above about 1.0. So the highest individual concentrations are slightly under-predicted by both models. This is unresolved and belongs to the model family, not to B.
- **Q/F is weakly identified in both** (55% and 62%), as Reviewers 3–5 noted. The peripheral compartment is supported by the removed terminal trend and by OFV. Its parameters are not precise.

**A remaining caution on B.** Its MTT ETA histogram is somewhat right-skewed and piles up at the right edge, around +1.1. Shrinkage is 19%, so this is data-driven. A minority of slow absorbers may still be compressed by a log-normal MTT.

### 4. One concrete next step
**Check that n = 8 is the true optimum of the transit stage count and not an artefact of local minima.** The profile from the fitting log is not smooth:
- On the 2-cmt diagonal base it rose steadily up to n = 8 (−612.9), then fell by 42 points at n = 12 (−571.1).
- On the block footing it was −630.5 at n6, −645.5 at n8 and −605.2 at n10. That is a 40-point drop over two stages, which is implausibly sharp for a quantity that should vary smoothly.

A modeler should first refit n = 7, 9 and 10 with several perturbed starts, or estimate the number of stages continuously (gamma/Erlang input). That would settle whether the neighbours of n = 8 were simply under-converged. If they were, the selected MTT, the stage count and the size of the shared dip near Cmax may all move. This is cheap to check, it bears directly on the only structural choice that separated the finalists, and it is the most likely way the chosen model is mis-specified.

## Appendix: letter -> persona key
| letter | origin |
|---|---|
| A | diagnostics-skeptic (canonical text); identical proposals from minimalist, mechanistic-advocate, naive-fitter, pragmatist |
| B | promoted from risk sections (named by all 5 personas) — no proposing persona |

Finalist run directories: A = `A-2cmt-oral-tlag-prop-excl-fs-blkClV`; B = `C-2cmt-transit8-prop-excl-fs-blkClV`
(the `C-` prefix marks the 2-cmt refinement of B's transit lineage, not a separate stage-1 candidate).
