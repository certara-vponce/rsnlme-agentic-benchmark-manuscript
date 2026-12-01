# scripts/rsnlme/pml_absorption.R
#
# Generates PML for the absorption routes `pkmodel()` cannot express, for
# `fit_candidate.R`'s `textualmodel()` path: `transit`, `zero-order` and `sequential`. It also
# emits `intravenous` / `first-order` candidates whose ELIMINATION `pkmodel()` cannot express
# (parallel linear + Michaelis-Menten, `linear-plus-mm`).
#
# WHY THIS FILE EXISTS. `pkmodel()` -- which builds every other candidate on this arm -- has
# no option for any of the three: its `absorption` argument is Intravenous | FirstOrder |
# Gamma | Weibull | InverseGaussian, the last three being `delayInfCpt()` distributed delays,
# not a transit chain, and none of them a zero-order input. The ENGINE is not the limitation.
# PML has `transit(var, mtt, n, ...)` natively (non-integer `n` allowed, up to 1000 stages),
# and zero-order input is just `dosepoint(..., duration = D)`. Only the built-in constructor
# lacks them. The benchmark's absorption vocabulary is
# none | first_order | zero_order | sequential | transit, and the scorer compares that axis
# as a string against the sealed truth, so a rung whose true absorption was any of these
# three was UNWINNABLE on this arm -- a structural axis forfeited by tooling rather than by
# reasoning.
#
# NO DATA DEPENDENCY. `duration` here is a model expression, so zero-order and sequential
# need NOTHING added to the dataset. A blinded fitting workflow may not
# modify `datasets/<run-id>/`. PML's `infdosevar` /
# `infratevar` options are the data-driven alternative and are deliberately NOT used.
#
# WHY IT GENERATES THE WHOLE MODEL. `textualmodel()` models are closed to the decorators
# `pkmodel()` models accept: `residualError()`, `randomEffect()` and `structuralParameter()`
# all refuse with "cannot be used for edited or textual models" (measured, not assumed). So
# the error model, the eta structure and the random-effect block must all be emitted here.
# `colMapping()` and `initFixedEffects()` DO work, so mapping and initial estimates stay on
# the shared path in `fit_candidate.R` and are not duplicated.

# Residual-error forms, in PML.
#
# The `combined` form is the one the engine itself builds for errorType
# "AdditiveMultiplicative" -- reproduced rather than reinvented so that a combined-error
# candidate means the same thing whichever constructor built it. `CEps` is the additive SD
# and `CMultStdev` the proportional component; the same trap documented in fit_candidate.R
# applies here, which is why the caller must supply prop_cv.
#' @param prefix The observation's PML name stem: `"C"` gives `CObs`/`CEps`/`CMultStdev`.
#'   One per analyte on a multi-analyte model, where each observation needs its own
#'   epsilon (two `error()` terms in one `observe()` is rejected at translation).
#' @param pred The prediction variable this observation is of -- `C` for the parent,
#'   `Cm` for a metabolite. Separate from `prefix` because the two differ on every
#'   analyte after the first.
.residual_pml <- function(residual_name, sd, prop_cv, bql = FALSE, aql = NULL,
                          prefix = "C", pred = "C") {
  obs_nm  <- paste0(prefix, "Obs")
  eps_nm  <- paste0(prefix, "Eps")
  mult_nm <- paste0(prefix, "MultStdev")
  obs <- switch(
    residual_name,
    "additive"     = sprintf("observe(%s = %s + %s)", obs_nm, pred, eps_nm),
    "proportional" = sprintf("observe(%s = %s * (1 + %s))", obs_nm, pred, eps_nm),
    "log-additive" = sprintf("observe(%s = %s * exp(%s))", obs_nm, pred, eps_nm),
    "combined"     = sprintf("observe(%s = %s + %s * sqrt(1 + %s^2 * (%s / sigma())^2))",
                             obs_nm, pred, eps_nm, pred, mult_nm),
    stop(sprintf(paste0("residual.model '%s' is not supported on the generated-PML ",
                        "absorption routes. Supported: additive, proportional, combined, ",
                        "log-additive. (These routes write their own PML and only these ",
                        "four forms are reproduced exactly as the engine builds them.)"),
                 residual_name), call. = FALSE)
  )

  # M3: a trailing `bql` option on observe() turns the point likelihood into a censored
  # one. The limit is NOT written here -- it rides in the observation column on censored
  # rows, which is RsNLME's only route for a per-record LLOQ (there is no LLOQ mapping
  # token). nm_to_nlme_data.R rule 4 is what puts it there.
  if (isTRUE(bql)) obs <- sub("\\)$", ", bql)", obs)

  # The UPPER limit is the asymmetric one, and it is written here as a literal because the
  # engine gives no other choice: `aql` has no mappable indicator term (measured -- the
  # mapping list of an aql model is CObs/A1/time/id, with no CObsAQL under any spelling),
  # so a per-record upper limit cannot be expressed at all. fit_candidate.R refuses
  # columns.aql for that reason; by the time we are here the limit is a single number.
  # Order follows the grammar's own (`bql` is parsed before `aql`), though both orders
  # were accepted when probed.
  if (!is.null(aql)) obs <- sub("\\)$", sprintf(", aql = %s)", format(aql, trim = TRUE)), obs)
  list(
    error   = sprintf("error(%s = %s)", eps_nm, format(sd, trim = TRUE)),
    observe = obs,
    # Only the combined model carries the extra proportional fixed effect.
    extra_stparm = if (identical(residual_name, "combined")) {
      sprintf("stparm(%s = tv%s)", mult_nm, mult_nm)
    } else NULL,
    extra_fixef  = if (identical(residual_name, "combined")) {
      sprintf("fixef(tv%s = c(, %s, ))", mult_nm, format(prop_cv, trim = TRUE))
    } else NULL
  )
}

# Disposition in the clearance parameterization.
#
# `inflow` is the absorption term entering the central compartment, as a PML expression, or
# NULL when the dose arrives directly (zero-order into central). It differs per route:
# `Ka * Aa` for sequential, `Ktr * At<n-1>` for the transit chain, nothing for zero-order.
# Passing it in rather than deriving it here keeps the chain arithmetic in one place.
#' @param extra_out An additional outflow from the central compartment, as a PML expression
#'   without its sign -- the formation clearance of a metabolite. Subtracted from A1 on top
#'   of elimination, because the parent loses that mass whether or not it is later observed.
.disposition_pml <- function(n_cmt, elimination, inflow = NULL, extra_out = NULL) {
  # Written so a leading "-" or "inflow - " negates every elimination path: the mixed form
  # carries its own internal minus rather than a parenthesised sum.
  elim <- switch(
    elimination,
    "michaelis-menten" = "Vmax * C / (Km + C)",
    "linear-plus-mm"   = "Cl * C - Vmax * C / (Km + C)",
    "Cl * C"
  )

  periph_out <- if (n_cmt >= 2) " - Cl2 * (C - C2)" else ""
  if (n_cmt >= 3) periph_out <- paste0(periph_out, " - Cl3 * (C - C3)")

  # With an inflow the elimination term is subtracted from it; without one it is the leading
  # term and needs its own sign.
  elim_head <- if (!is.null(inflow)) paste0(inflow, " - ") else "-"

  formation <- if (!is.null(extra_out)) paste0(" - ", extra_out) else ""

  lines <- c(
    sprintf("deriv(A1 = %s%s%s%s)", elim_head, elim, periph_out, formation),
    if (n_cmt >= 2) "deriv(A2 = Cl2 * (C - C2))",
    if (n_cmt >= 3) "deriv(A3 = Cl3 * (C - C3))",
    "C = A1 / V",
    if (n_cmt >= 2) "C2 = A2 / V2",
    if (n_cmt >= 3) "C3 = A3 / V3"
  )
  lines[!vapply(lines, is.null, logical(1))]
}

# The absorption routes this file generates. `fit_candidate.R` routes the last three away
# from pkmodel() always; `intravenous` and `first-order` come here only when the elimination
# is one pkmodel() cannot express (linear-plus-mm), and otherwise stay on pkmodel().
GENERATED_ABSORPTION <- c("intravenous", "first-order", "transit", "zero-order", "sequential")

# The covariate that carries data-driven infusion input into `dosepoint(..., rate =)` or
# `dosepoint(..., duration =)` on the generated path, and therefore the colMapping term
# name. Shared with fit_candidate.R rather than spelled in both: the built-in path's
# equivalents are `A1_Rate`/`A1_Duration`, which the engine names, so these are the
# spellings that could silently drift.
PML_INFUSION_COVARIATE <- c(rate = "Rate", duration = "Duration")
# Retained under the old name: the rate case is the one already referenced elsewhere.
PML_RATE_COVARIATE <- unname(PML_INFUSION_COVARIATE[["rate"]])

# Elimination forms the generator emits. `linear-plus-mm` is parallel linear + saturable
# (the first-choice nonlinear candidate, nested with linear
# at Vmax = 0); pkmodel(isSaturating = TRUE) is pure MM only.
GENERATED_ELIMINATION <- c("linear", "michaelis-menten", "linear-plus-mm")

# The transit chain, written out as explicit ODEs rather than via PML's built-in transit().
#
# WHY NOT THE BUILT-IN. `transit(Aa, MeanDelayTime, NTransit, out = -Ka * Aa)` -- the form the
# PML docs give as their canonical example -- puts a free `Ka` on the chain's outflow. Compare
# the engine's OWN delayed-absorption model, which `pkmodel(absorption = "Gamma")` emits:
#
#   dosepoint(A1); C = A1 / V
#   delayInfCpt(A1, MeanDelayTime, ShapeParamMinusOne, out = -Cl * C, dist = Gamma)
#
# There is no Ka anywhere: the delay IS the absorption, and `out =` carries whatever process
# follows the delayed compartment (here elimination). By that convention `out = -Ka * Aa`
# makes Ka an ADDITIONAL first-order step stacked on top of the chain, so the mean absorption
# time is MeanDelayTime + 1/Ka and the two parameters are redundant delays competing to
# explain the same lag. That is not the Savic model.
#
# WHAT THIS EMITS INSTEAD -- the reduced Savic form, with no `ka` and one rate for every
# transfer:
#
#   Ktr = (NTransit + 1) / MeanDelayTime
#   deriv(Aa  = -Ktr * Aa)                 <- transit 1, the dosed compartment
#   deriv(At1 =  Ktr * (Aa  - At1))        <- transits 2..n
#   ...
#   deriv(Ad  =  Ktr * (At<n-1> - Ad))     <- the absorption compartment
#   deriv(A1  =  Ktr * Ad - ...)           <- into central
#
# `n_transit` counts TRANSIT compartments, as in the paper, and the chain emits n+1 stages:
# the absorption compartment is the extra one. That is what makes the rate relation
# self-consistent -- arrival into central is Erlang(n+1, Ktr), so the mean really is
# (n+1)/Ktr = MTT, and the fitted MeanDelayTime is a mean transit time in hours rather than a
# chain-rate reparameterisation.
#
# VERIFIED against the engine's own built-in: simulating this chain against
# transit(Aa, MeanDelayTime, 3, ...) under identical parameters agrees to 0.0004% at k = n+1
# stages and differs by 4.8% at k = n+2, so the built-in uses Savic's convention and this
# reproduces it. Fitting both to one simulated dataset agreed to within 0.3% on every
# parameter, and the explicit chain was the faster of the two (23.9 s vs 35.0 s).
#

.transit_pml <- function(n_transit) {
  n <- as.integer(n_transit)
  # Savic's structure: the dose is administered into transit compartment 1, passes through
  # n transit compartments, and then through the ABSORPTION compartment into central. That is
  # n+1 stages in series, every one emptying at Ktr, which is what makes MTT = (n+1)/Ktr
  # self-consistent -- arrival into central is Erlang(n+1, Ktr), mean (n+1)/Ktr = MTT.
  #
  # Naming: Aa is transit 1 (the dosed one), At1..At<n-1> are transits 2..n, and Ad is the
  # absorption compartment. So `n_transit` counts TRANSIT compartments, matching the paper,
  # and the emitted chain is one compartment longer than that count.
  transits <- c("Aa", if (n >= 2) sprintf("At%d", seq_len(n - 1)))
  stages <- c(transits, "Ad")
  lines <- c(
    # The (n+1) numerator is emitted as a literal rather than carried as a frozen
    # `tvNTransit` fixed effect: a frozen fixef appears in theta.csv as though it had been
    # estimated, and the engine's own validator does not recognise `fixef(tv*(freeze) = ...)`
    # as binding the name (measured -- the warning disappears without the `(freeze)` suffix).
    # The count is recorded in the comment, in `fit_summary.yaml`, and in the emitted ODEs.
    sprintf("Ktr = %d / MeanDelayTime  # Savic (n+1)/MTT, n = %d transit compartment%s",
            n + 1L, n, if (n == 1) "" else "s"),
    "deriv(Aa = -Ktr * Aa)",
    vapply(seq_along(stages[-1]), function(i) {
      sprintf("deriv(%s = Ktr * (%s - %s))", stages[i + 1], stages[i], stages[i + 1])
    }, character(1)),
    "dosepoint(Aa)"
  )
  unlist(lines, use.names = FALSE)
}

# The term the absorption compartment contributes to the central compartment.
.transit_inflow <- function(n_transit) "Ktr * Ad"

# The structural parameters a structure has, in the canonical order the engine's own
# emission uses, so a generated model diffs cleanly against a built-in one.
#
# Per route, beyond disposition:
#   transit    MeanDelayTime, NTransit -- and deliberately NO Ka: in the reduced Savic form
#              every transfer, including the one into central, happens at the single rate
#              Ktr = (NTransit + 1) / MeanDelayTime. A free Ka alongside a free MTT is a
#              second, redundant delay parameter and is NOT this model. See .transit_pml().
#   sequential Ka, DurZero             -- zero-order fill of the depot, first-order out
#   zero-order DurZero                 -- infusion duration only; no depot, so no Ka
absorption_param_names <- function(absorption, n_cmt, elimination) {
  c(
    switch(elimination,
           "michaelis-menten" = c("Vmax", "Km"),
           "linear-plus-mm"   = c("Cl", "Vmax", "Km"),
           "Cl"),
    "V",
    if (n_cmt >= 2) c("Cl2", "V2"),
    if (n_cmt >= 3) c("Cl3", "V3"),
    if (absorption %in% c("first-order", "sequential")) "Ka",
    # No NTransit: the stage count is a literal in the emitted Ktr, not a parameter.
    if (identical(absorption, "transit")) "MeanDelayTime",
    if (absorption %in% c("zero-order", "sequential")) "DurZero"
  )
}

# Defaults are deliberately round numbers, and every one of them is reported by
# fit_candidate.R's existing "no initial estimate given for X" NOTE when the spec does not
# override it. They exist so the PML is syntactically complete, not as silent choices.
.DEFAULT_INITS <- c(Cl = 1, V = 10, Cl2 = 1, V2 = 10, Cl3 = 1, V3 = 10,
                    Vmax = 10, Km = 1, Ka = 1, MeanDelayTime = 1, NTransit = 3,
                    DurZero = 1,
                    # Metabolite: formation clearance out of the parent, then its own
                    # clearance and volume. Both of the latter are APPARENT (CLm/fm,
                    # Vm/fm) -- see .metabolite_pml().
                    Clf = 0.5, Clm = 1, Vm = 10)

# ---------------------------------------------------------------------------
# Multi-analyte: a parent and the metabolite formed from it.
# ---------------------------------------------------------------------------

# The analyte roles this generator can emit, as a map from the canonical role
# to the PML name stem its observation and epsilon take. The stem is
# NOT the contract's label_qualifier -- that is a separate, longer token (see
# MULTIANALYTE_QUALIFIER) chosen so it cannot collide with a label of our own vocabulary.
MULTIANALYTE_PREFIX <- c(parent = "C", metabolite = "M")

# The contract's `label_qualifier` for each role: the token this submission puts in its own
# ;[LABEL]s so the scorer can tell which species a parameter belongs to.
#
# THREE LETTERS, UNDERSCORE-SEPARATED (`CL_MET`), and neither half of that is cosmetic.
# param_mapping.R tests a qualifier as a whole token of the label OR as a trailing suffix of
# one, and label_tokens() splits on any non-alphanumeric. So `CL_MET` tokenizes to
# ("CL", "MET") and matches as a WHOLE TOKEN, leaving base `CL`.
#
# A single letter would have been the obvious choice and is a trap: our own label vocabulary
# already ends in most of them. With qualifier `P` for the parent, the peripheral volume
# `VP` would resolve as base `V` + species parent -- silently reporting a peripheral volume
# as a central one. `M` collides with `KM` the same way. No existing label ends in the token
# `PAR` or `MET`, and the underscore makes the match a whole token rather than a suffix, so
# the collision cannot be reintroduced by adding a label later.
MULTIANALYTE_QUALIFIER <- c(parent = "PAR", metabolite = "MET")

# Metabolite disposition: one compartment, formed from the parent at Clf.
#
# WHAT IS AND IS NOT IDENTIFIABLE. Clf is a formation clearance -- mass leaving the parent
# into the metabolite -- so the parent's total clearance is Cl + Clf and both halves are
# estimable from parent data alone. The metabolite's own Clm and Vm are NOT separately
# identifiable from plasma metabolite concentrations: without a molar conversion and a known
# fraction metabolized they are apparent values (CLm/fm, Vm/fm), as any
# parent-metabolite model written this way gives apparent values. That is a property of the
# data, not of this code, so it is documented rather than worked around -- but it is why
# `fm` is deliberately NOT a parameter here: adding it would create a second, exactly
# redundant scaling and an unidentifiable model that still converges.
.metabolite_pml <- function() {
  c(
    "deriv(Am = Clf * C - Clm * Cm)",
    "Cm = Am / Vm"
  )
}

# The parameters a parent-metabolite structure adds on top of the parent's own.
.metabolite_param_names <- function() c("Clf", "Clm", "Vm")

# Block covariances start at this correlation, so the start is positive definite at any variance.
BLOCK_START_CORR <- 0.1

#' Resolve the spec's iiv fields into omega sections, for both constructors.
#'
#' `values`: one variance per parameter in `params` order, or one value recycled; a FULL block
#' also takes the lower triangle row-wise (k(k+1)/2 values, unambiguous for k >= 2).
#' @return list of sections list(etas, diagonal, values); values NULL when the spec gave none.
omega_sections <- function(iiv_params, values = NULL, block = FALSE, block_params = NULL) {
  k <- length(iiv_params)
  if (k == 0) return(list())
  if (isTRUE(block) && !is.null(block_params)) {
    stop("iiv.block and iiv.block_params are both set. Use block: true for one block over ",
         "every iiv.params entry, or block_params: [...] for a block over a subset.",
         call. = FALSE)
  }
  if (!is.null(block_params)) {
    block_params <- as.character(block_params)
    bad <- setdiff(block_params, iiv_params)
    if (length(bad) > 0 || anyDuplicated(block_params) || length(block_params) < 2) {
      stop(sprintf(paste0("iiv.block_params must name at least two distinct parameters, all ",
                          "of them in iiv.params (%s); got: %s"),
                   paste(iiv_params, collapse = ", "), paste(block_params, collapse = ", ")),
           call. = FALSE)
    }
    # Checked here so both constructors refuse alike: on pkmodel() an unset eta starts at 1.0.
    if (is.null(values)) {
      stop("iiv.block_params needs iiv.values (one variance per iiv.params entry).",
           call. = FALSE)
    }
  }
  in_block <- if (isTRUE(block)) iiv_params else iiv_params[iiv_params %in% block_params]
  if (length(in_block) < 2) in_block <- character(0)  # a one-parameter block is a variance
  in_diag <- setdiff(iiv_params, in_block)

  vals <- if (is.null(values)) NULL else as.numeric(unlist(values))
  n_tri <- k * (k + 1) / 2
  full_block <- length(in_block) == k
  if (!is.null(vals)) {
    ok <- length(vals) %in% c(1, k) || (full_block && length(vals) == n_tri)
    if (!ok) {
      stop(sprintf(paste0("iiv.values has %d value(s) for %d parameter(s). Expected %d ",
                          "(one variance per parameter, in params order)%s."),
                   length(vals), k, k,
                   if (full_block) sprintf(", or %d (the lower triangle row-wise)", n_tri) else ""),
           call. = FALSE)
    }
  }

  sections <- list()
  if (length(in_block) > 0) {
    bv <- if (is.null(vals)) NULL else if (length(vals) == n_tri && k > 1) {
      vals
    } else {
      v <- stats::setNames(rep_len(vals, k), iiv_params)[in_block]
      unlist(lapply(seq_along(v), function(i) {
        c(signif(BLOCK_START_CORR * sqrt(v[i] * v[seq_len(i - 1)]), 6), v[i])
      }), use.names = FALSE)
    }
    sections[[length(sections) + 1]] <- list(etas = paste0("n", in_block), diagonal = FALSE,
                                             values = bv)
  }
  if (length(in_diag) > 0) {
    dv <- if (is.null(vals)) NULL else unname(stats::setNames(rep_len(vals, k), iiv_params)[in_diag])
    sections[[length(sections) + 1]] <- list(etas = paste0("n", in_diag), diagonal = TRUE,
                                             values = dv)
  }
  sections
}

#' Contract `iiv.structure` (diagonal | block | mixed) for a set of omega sections.
iiv_structure <- function(sections) {
  has_block <- any(!vapply(sections, `[[`, logical(1), "diagonal"))
  if (!has_block) "diagonal" else if (length(sections) == 1) "block" else "mixed"
}

#' One PML ranef() statement holding every section; NULL when there are no etas.
#' Also used by vpc_candidate.R (digits = 10) so fit and VPC serialize omegas one way.
ranef_pml <- function(sections, default_var = 0.1, digits = 6) {
  if (length(sections) == 0) return(NULL)
  parts <- vapply(sections, function(s) {
    v <- s$values
    if (is.null(v)) {
      k <- length(s$etas)
      v <- if (s$diagonal) rep(default_var, k) else {
        unlist(lapply(seq_len(k), function(i) c(rep(BLOCK_START_CORR * default_var, i - 1),
                                                default_var)))
      }
    }
    sprintf("%s(%s) = c(%s)", if (s$diagonal) "diag" else "block",
            paste(s$etas, collapse = ", "),
            # Per element: format() on a vector pads to a common width or goes scientific.
            paste(vapply(v, format, character(1), digits = digits), collapse = ", "))
  }, character(1))
  sprintf("ranef(%s)", paste(parts, collapse = ", "))
}

#' Build the PML for an absorption route `pkmodel()` cannot express
#'
#' @param absorption One of `GENERATED_ABSORPTION`: "transit", "zero-order" or "sequential".
#'   "zero-order" infuses into central over `DurZero` with no depot. "sequential" fills the
#'   depot over `DurZero` as a zero-order input, which then empties first-order at `Ka` --
#'   the whole dose, with no split.
#' @param n_cmt Disposition compartments of the dosed species (1-3), excluding depot and
#'   transit compartments -- the benchmark's `n_cmt` definition.
#' @param elimination One of `GENERATED_ELIMINATION`: "linear", "michaelis-menten" or
#'   "linear-plus-mm" (Cl * C + Vmax * C / (Km + C)).
#' @param residual_name Benchmark residual name (additive/proportional/combined/log-additive).
#' @param sd Additive SD for `error(CEps = ...)`.
#' @param prop_cv Proportional component, required for `combined`.
#' @param iiv_params Structural parameters carrying an eta.
#' @param iiv_values Eta variances; layout as in `omega_sections()`.
#' @param iiv_block TRUE for a full block omega.
#' @param iiv_block_params Parameters sharing a block; the other etas stay diagonal.
#' @param n_transit Transit only. Number of TRANSIT compartments, as counted in Savic's paper;
#'   the emitted chain is one compartment longer, the extra one being the absorption
#'   compartment. Must be a whole number >= 1 -- the chain is emitted as explicit `deriv()`
#'   statements, so there is no representation for a fractional count.
#'   `Ktr = (n_transit + 1) / MeanDelayTime`.
#' @param estimate_n_transit Must be FALSE. The stage count is the number of emitted ODEs, so
#'   it is structural rather than estimable, and it appears in the PML only as a literal in
#'   `Ktr`. Compare `transit3` / `transit5` as separate candidates instead.
#' @param infusion_rate TRUE to take the infusion input from the data: emits
#'   `covariate(Rate)` + `dosepoint(..., rate = Rate)`, or the `duration` equivalent per
#'   `infusion_kind`. Not available on the zero-order and sequential routes, whose dose
#'   point already uses `duration` for an estimated parameter.
#' @param infusion_kind `"rate"` or `"duration"` -- which way the data codes the infusion.
#'   Ignored unless `infusion_rate` is TRUE.
#' @param bql TRUE for a censored (M3) likelihood: `observe(..., bql)`. The limit itself is
#'   not emitted -- it travels in the observation column on censored rows.
#' @param aql Upper quantification limit as a NUMBER, or NULL. Emitted as a literal
#'   (`observe(..., aql = <num>)`) because the engine exposes no per-record indicator for
#'   the upper limit; see `.residual_pml()`.
#' @return A single PML string.
build_absorption_pml <- function(absorption, n_cmt, elimination, residual_name, sd, prop_cv,
                                 iiv_params, iiv_values = NULL, iiv_block = FALSE,
                                 iiv_block_params = NULL,
                                 n_transit = 3, estimate_n_transit = FALSE,
                                 infusion_rate = FALSE, infusion_kind = "rate",
                                 bql = FALSE, aql = NULL, analytes = NULL) {
  absorption <- tolower(as.character(absorption))
  if (!absorption %in% GENERATED_ABSORPTION) {
    stop(sprintf("this generator handles %s, not '%s'",
                 paste(GENERATED_ABSORPTION, collapse = "/"), absorption), call. = FALSE)
  }
  elimination <- tolower(as.character(elimination))
  if (!elimination %in% GENERATED_ELIMINATION) {
    stop(sprintf("this generator handles elimination %s, not '%s'",
                 paste(GENERATED_ELIMINATION, collapse = "/"), elimination), call. = FALSE)
  }
  n_cmt <- as.integer(n_cmt)
  if (!n_cmt %in% 1:3) {
    stop(sprintf("the %s path supports n_cmt 1-3, got %s", absorption, n_cmt), call. = FALSE)
  }
  # The transit-chain checks apply to the transit route only; the other two have no stage
  # count to validate.
  #
  # The chain is written as explicit ODEs, so the stage count is STRUCTURAL: it must be a
  # whole number, and it cannot be estimated. The built-in transit() accepted a fractional
  # `n` via a log-interpolated outflow correction; that capability is given up deliberately
  # in exchange for a chain whose rate convention is auditable (and which fits faster).
  if (identical(absorption, "transit")) {
    if (is.na(n_transit) || n_transit < 1 ||
        !isTRUE(all.equal(n_transit, round(n_transit)))) {
      stop(sprintf(paste0("structure.n_transit must be a whole number >= 1 for absorption: ",
                          "transit, got %s. The chain is emitted as explicit ODEs, so a ",
                          "fractional stage count has no representation."), n_transit),
           call. = FALSE)
    }
    if (estimate_n_transit) {
      stop("structure.estimate_n_transit: true is not supported. The chain length is the ",
           "number of deriv() statements emitted, so it is structural, not estimable -- fit ",
           "separate candidates (transit3, transit5, ...) and compare them on OFV instead.",
           call. = FALSE)
    }
  }

  # ---- analytes ------------------------------------------------------------------------
  # One observe()/error() pair per analyte. NULL means the single-analyte model every other
  # candidate is, and the list below then has exactly one entry built from the scalar
  # residual arguments -- so the emitted PML is byte-identical to what it was before this
  # argument existed.
  if (is.null(analytes)) {
    analytes <- list(list(role = "parent", residual_name = residual_name, sd = sd,
                          prop_cv = prop_cv, bql = bql, aql = aql))
  }
  roles <- vapply(analytes, function(a) as.character(a$role), character(1))
  if (!all(roles %in% names(MULTIANALYTE_PREFIX))) {
    stop(sprintf("this generator emits the roles %s; got %s.",
                 paste(names(MULTIANALYTE_PREFIX), collapse = "/"),
                 paste(setdiff(roles, names(MULTIANALYTE_PREFIX)), collapse = ", ")),
         call. = FALSE)
  }
  if (anyDuplicated(roles) > 0) {
    stop("each analyte role may appear once; got: ", paste(roles, collapse = ", "),
         call. = FALSE)
  }
  if (!identical(roles[1], "parent")) {
    stop("the first analyte must be the parent -- it is the dosed species, and the ",
         "metabolite is formed from it. Got: ", roles[1], call. = FALSE)
  }
  has_metabolite <- "metabolite" %in% roles

  # LTBS is lost silently the moment a second error() exists. MEASURED: the same
  # log-additive text gives engineParams()@logtran = 1 with one error() and 0 with two,
  # whether or not the second observation is itself log-additive. So the PML still reads
  # `C * exp(CEps)` but the engine no longer log-transforms, and CEps -- which the label
  # map reports as `prop-err-log`, a CV on the log scale -- silently becomes an ordinary
  # multiplicative SD. Nothing downstream can detect that from the artifacts, so it is
  # refused rather than warned about.
  if (length(analytes) > 1) {
    bad <- vapply(analytes, function(a) identical(a$residual_name, "log-additive"), logical(1))
    if (any(bad)) {
      stop(sprintf(paste0("residual.model: log-additive is refused on a multi-analyte model ",
                          "(analyte%s %s). Log-Transform Both Sides applies only while the ",
                          "model has exactly ONE residual error; with a second error() the ",
                          "engine keeps the same PML text and stops log-transforming, with ",
                          "no warning, so the fitted SD would no longer mean what its label ",
                          "says. Use proportional or combined."),
                  if (sum(bad) > 1) "s" else "", paste(roles[bad], collapse = ", ")),
           call. = FALSE)
    }
  }

  params <- c(absorption_param_names(absorption, n_cmt, elimination),
              if (has_metabolite) .metabolite_param_names())

  # Caught before the generic "parameter this structure does not have" message, which would
  # be a confusing way to learn that the stage count is not a parameter at all.
  if ("NTransit" %in% iiv_params) {
    stop("iiv.params includes NTransit, which is not a parameter: the chain length is a ",
         "structural constant emitted into Ktr. Put the IIV on MeanDelayTime instead.",
         call. = FALSE)
  }

  unknown <- setdiff(iiv_params, params)
  if (length(unknown) > 0) {
    stop(sprintf("iiv.params names parameters this structure does not have: %s. It has: %s",
                 paste(unknown, collapse = ", "), paste(params, collapse = ", ")),
         call. = FALSE)
  }

  # The prediction each analyte is observed on: the parent's central concentration, and the
  # metabolite's own. Each gets its own epsilon -- two error() terms inside one observe() is
  # rejected at translation, so N analytes mean N error() statements.
  resids <- lapply(analytes, function(a) {
    role <- as.character(a$role)
    .residual_pml(a$residual_name, a$sd, a$prop_cv,
                  bql = isTRUE(a$bql), aql = a$aql,
                  prefix = unname(MULTIANALYTE_PREFIX[[role]]),
                  pred   = if (identical(role, "parent")) "C" else "Cm")
  })
  resid <- list(
    error        = unlist(lapply(resids, `[[`, "error")),
    observe      = unlist(lapply(resids, `[[`, "observe")),
    extra_stparm = unlist(lapply(resids, `[[`, "extra_stparm")),
    extra_fixef  = unlist(lapply(resids, `[[`, "extra_fixef"))
  )

  # stparm: an eta-carrying parameter gets exp(nP); the rest are fixed-effect only.
  stparms <- vapply(params, function(p) {
    if (p %in% iiv_params) {
      sprintf("stparm(%s = tv%s * exp(n%s))", p, p, p)
    } else {
      sprintf("stparm(%s = tv%s)", p, p)
    }
  }, character(1))

  # Vmax and Km are non-physical below zero, and an unbounded probe drifted Km negative.
  fixefs <- vapply(params, function(p) {
    sprintf("fixef(tv%s = c(%s, %s, ))", p, if (p %in% c("Vmax", "Km")) "0" else "",
            format(unname(.DEFAULT_INITS[[p]]), trim = TRUE))
  }, character(1))

  ranef_line <- ranef_pml(omega_sections(iiv_params, iiv_values, iiv_block, iiv_block_params))

  # The absorption block, and the only part that differs between the routes.
  #
  # intravenous: bolus into central.
  # first-order: a depot emptying at Ka.
  # transit:     an explicit Savic chain -- see .transit_pml() for why it is written out
  #              rather than using PML's built-in transit().
  # sequential:  the dose fills the depot at a constant rate over DurZero, and the depot
  #              empties first-order at Ka. The whole dose, no split.
  # zero-order:  the dose infuses straight into central over DurZero. No depot, hence no Aa
  #              and no Ka -- the dose point is A1 itself.
  absorb <- switch(
    absorption,
    "intravenous" = "dosepoint(A1)",
    "first-order" = c("deriv(Aa = -Ka * Aa)", "dosepoint(Aa)"),
    "transit"    = .transit_pml(n_transit),
    "sequential" = c(
      "deriv(Aa = -Ka * Aa)",
      "dosepoint(Aa, duration = DurZero)"
    ),
    "zero-order" = "dosepoint(A1, duration = DurZero)"
  )

  # A data-driven infusion input. The option needs an EXPRESSION -- bare `dosepoint(A1, rate)`
  # is a TDL5 syntax error ("Expected = or <-") -- and the expression has to be something the
  # column mapper can fill, which rules out a fixef. A covariate is what works: it becomes a
  # mappable term under its own name, which is why PML_INFUSION_COVARIATE is shared with
  # fit_candidate.R rather than spelled twice.
  #
  # zero-order and sequential are unreachable here: their dose point already carries
  # duration, and rate/duration are mutually exclusive, so fit_candidate.R refuses the
  # combination before calling this.
  if (isTRUE(infusion_rate)) {
    infusion_kind <- match.arg(tolower(infusion_kind), c("rate", "duration"))
    cov_name <- unname(PML_INFUSION_COVARIATE[[infusion_kind]])
    absorb <- c(sprintf("covariate(%s)", cov_name),
                sub("^dosepoint\\(([A-Za-z0-9]+)\\)$",
                    sprintf("dosepoint(\\1, %s = %s)", infusion_kind, cov_name), absorb))
  }
  inflow <- switch(
    absorption,
    "intravenous" = NULL,
    "first-order" = "Ka * Aa",
    "transit"    = .transit_inflow(n_transit),
    "sequential" = "Ka * Aa",
    "zero-order" = NULL
  )

  # Statement order follows the engine's own generatePMLModel() emission order -- structural,
  # error/observe, stparm, fixef, ranef -- so a generated model diffs cleanly against a
  # built-in one. The parser itself is order-insensitive here.
  body <- c(
    absorb,
    .disposition_pml(n_cmt, elimination, inflow,
                     extra_out = if (has_metabolite) "Clf * C" else NULL),
    if (has_metabolite) .metabolite_pml(),
    resid$error,
    resid$observe,
    stparms,
    resid$extra_stparm,
    fixefs,
    resid$extra_fixef,
    ranef_line
  )
  body <- body[!vapply(body, is.null, logical(1))]

  paste0("test(){\n  ", paste(body, collapse = "\n  "), "\n}\n")
}
