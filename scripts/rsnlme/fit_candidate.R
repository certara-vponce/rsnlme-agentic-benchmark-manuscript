#!/usr/bin/env Rscript

# fit_candidate.R -- build and fit one RsNLME candidate from a declarative spec.
#
# Invoked only by scripts/run_rsnlme.ps1, which owns the environment (which R, which
# library, how many MPI cores). Run it by hand and you will resolve the project's renv
# library, which has no Certara.RsNLME.
#
# The spec is the model definition: one file per candidate, declaring the
# structure in the benchmark's own vocabulary (n_cmt / absorption / elimination / residual)
# rather than in engine terms. The translation to pkmodel() arguments happens here, in one
# place, so that every architecture emits the same kind of artifact and a candidate's
# structure stays readable without knowing RsNLME.
#
# Spec schema (YAML):
#
#   tag: base-1cmt-oral-prop
#   data: dataset3.csv                  # relative to the run directory
#   columns: {id: ID, time: TIME, dose: AMT, dv: DV}
#            # rate: RATE            -> infusion; defaults to the RATE column when the data
#            #                          has one, because ignoring it fits boluses silently
#            # duration: DUR         -> the same infusion written as a length instead of a
#            #                          rate; defaults to DUR. One or the other, never both
#            # blq: BLQ              -> censoring indicator for M3; see `residual.bql`
#   structure:
#     n_cmt: 1                       # 1 | 2 | 3
#     absorption: first-order        # intravenous | first-order | transit | zero-order |
#                                    #   sequential
#     parameterization: clearance    # clearance | micro | macro | macro1
#     elimination: linear            # linear | michaelis-menten | linear-plus-mm
#     tlag: false
#     closed_form: true
#     elimination_comp: false
#   residual: {model: proportional, sd: 0.1}   # additive | proportional | combined |
#                                              #   log-additive | power
#             # bql: true            -> censored (M3) likelihood; implied by columns.blq.
#             #                         Non-Gaussian, so it forces a likelihood method
#             # aql: 150             -> upper quantification limit, as a NUMBER. Fixed only
#             #                         (the engine has no per-record upper indicator) and
#             #                         generated-PML routes only. Also forces a likelihood
#             #                         method
#   iiv: {params: [Cl, V, Ka], block: false, values: [0.09, 0.09, 0.09]}
#        # block_params: [Cl, V]  -> block over a subset, the rest diagonal (not with block:)
#        # values: one variance per params entry (see omega_sections() in pml_absorption.R)
#   initial_estimates: {tvCl: 10, tvV: 100, tvKa: 1}
#   engine: {method: FOCE-ELS, num_iterations: 1000, ode: MatrixExponent,
#            fast_optimization: InnerAD, std_err: Sandwich}
#
# Writes into the run directory: the engine's own output (dmp.txt, theta.csv, omega.csv,
# out.txt, ...) plus fit_summary.yaml, which is written LAST and is therefore the
# launcher's proof that the fit finished.

suppressPackageStartupMessages({
  library(Certara.RsNLME)
})

# ---------------------------------------------------------------------------
# Arguments
# ---------------------------------------------------------------------------

args <- commandArgs(trailingOnly = TRUE)

# Where this script lives, so a sibling can be sourced regardless of cwd -- the launcher runs
# with cwd = the run directory, not scripts/rsnlme/.
script_dir <- function() {
  fa <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
  if (length(fa) == 1) dirname(normalizePath(sub("^--file=", "", fa))) else "."
}

get_arg <- function(flag, default = NULL) {
  hit <- which(args == flag)
  if (length(hit) == 0) return(default)
  if (hit[1] == length(args)) return(default)
  args[hit[1] + 1]
}

spec_file      <- get_arg("--spec")
run_dir        <- get_arg("--rundir", getwd())
# Fallback matches the launcher's -cores default; the launcher always passes it.
n_cores        <- as.integer(get_arg("--cores", "4"))
parallel_method <- get_arg("--parallel", "LOCAL_MPI")
engine_version <- get_arg("--engine-version", as.character(utils::packageVersion("Certara.RsNLME")))
dry_run        <- "--dry-run" %in% args

if (is.null(spec_file)) stop("--spec is required", call. = FALSE)

# This run's own PID, so a session can stop only its own job:
# taskkill /PID <pid> /T /F also ends the NLME engine processes this R session spawns.
writeLines(as.character(Sys.getpid()), file.path(run_dir, ".rsnlme.pid"))

spec <- yaml::read_yaml(file.path(run_dir, spec_file))

req <- function(x, what) {
  if (is.null(x)) stop(sprintf("spec is missing required field: %s", what), call. = FALSE)
  x
}

tag <- req(spec$tag, "tag")

# ---------------------------------------------------------------------------
# Vocabulary translation. Benchmark terms in the spec, engine terms in pkmodel().
# Both maps are exhaustive on purpose: an unrecognised value stops the run rather than
# silently falling back to a default, because a candidate fitted as a structure nobody
# declared is worse than a candidate that failed to launch.
# ---------------------------------------------------------------------------

# "Transit", "ZeroOrder" and "Sequential" are NOT pkmodel() absorption values -- pkmodel()
# has no option for any of them. They are sentinels routing the candidate to the
# textualmodel() path in pml_absorption.R, which emits PML using the engine's native
# transit() statement and dosepoint(..., duration =). Kept in the same map so the spec
# vocabulary stays one list, and so an unknown value still stops the run.
ABSORPTION <- c(
  "intravenous"      = "Intravenous",
  "first-order"      = "FirstOrder",
  "transit"          = "Transit",
  "zero-order"       = "ZeroOrder",
  "sequential"       = "Sequential"
)

# Spec vocabulary -> the generator's own route names. Only the generated routes appear.
GENERATED_ROUTE <- c("Transit" = "transit", "ZeroOrder" = "zero-order",
                     "Sequential" = "sequential")

# Engine name -> the benchmark's absorption vocabulary
# (none | first_order | zero_order | sequential | transit).
#
# WHY THIS MAP EXISTS. Three vocabularies are in play and they do not agree: the spec says
# `zero-order`, the engine/constructor says `ZeroOrder`, and the truth files say `zero_order`.
# score_submission.R compares the absorption axis with identical(as.character(...)) -- a raw
# string match, no canonicalizer -- so an agent that copies this script's reported absorption
# into structure.yaml scores a MISS on an axis it got right. That applied to `Transit` vs
# `transit` too, so the trap predates the zero-order/sequential work. fit_summary.yaml
# therefore reports the CONTRACT spelling, with the engine name kept beside it for provenance.
CONTRACT_ABSORPTION <- c(
  "Intravenous"      = "none",
  "FirstOrder"       = "first_order",
  "Transit"          = "transit",
  "ZeroOrder"        = "zero_order",
  "Sequential"       = "sequential"
)

PARAMETERIZATION <- c(
  "clearance" = "Clearance",
  "micro"     = "Micro",
  "macro"     = "Macro",
  "macro1"    = "Macro1"
)

# "proportional" is the benchmark's name for Y = F*(1+EPS), which RsNLME calls Multiplicative.
# A residual variance and RsNLME's stdev (a standard deviation) differ in what the reported
# quantity IS. The conversion belongs to the output adapter, not here -- this only picks the error model.
RESIDUAL <- c(
  "additive"     = "Additive",
  "proportional" = "Multiplicative",
  "combined"     = "AdditiveMultiplicative",
  "log-additive" = "LogAdditive",
  "power"        = "Power"
)

lookup <- function(map, key, what) {
  key <- tolower(as.character(key))
  if (!key %in% names(map)) {
    stop(sprintf("unknown %s '%s'. Known: %s", what, key,
                 paste(names(map), collapse = ", ")), call. = FALSE)
  }
  unname(map[key])
}

st <- req(spec$structure, "structure")

absorption <- lookup(ABSORPTION, req(st$absorption, "structure.absorption"), "absorption")
# Fail fast if the two absorption maps ever drift apart: a missing key would otherwise make
# the reported contract absorption a silent NA, on a scored axis.
if (!absorption %in% names(CONTRACT_ABSORPTION)) {
  stop(sprintf("internal: no contract absorption name for engine value '%s'", absorption),
       call. = FALSE)
}
parameterization <- lookup(PARAMETERIZATION,
                           if (is.null(st$parameterization)) "clearance" else st$parameterization,
                           "parameterization")
# Spec elimination -> the benchmark spelling, which the scorer string-matches
# (same trap as CONTRACT_ABSORPTION).
CONTRACT_ELIMINATION <- c(
  "linear"           = "linear",
  "michaelis-menten" = "michaelis_menten",
  "linear-plus-mm"   = "mixed"
)
elimination <- tolower(if (is.null(st$elimination)) "linear" else st$elimination)
if (!elimination %in% names(CONTRACT_ELIMINATION)) {
  stop(sprintf("unknown structure.elimination '%s'. Known: %s", elimination,
               paste(names(CONTRACT_ELIMINATION), collapse = ", ")), call. = FALSE)
}

# ---------------------------------------------------------------------------
# Data
# ---------------------------------------------------------------------------

data_file <- req(spec$data, "data")
data_path <- if (file.exists(file.path(run_dir, data_file))) {
  file.path(run_dir, data_file)
} else {
  data_file
}
if (!file.exists(data_path)) {
  stop(sprintf("data file not found: %s", data_path), call. = FALSE)
}
dat <- read.csv(data_path, stringsAsFactors = FALSE, na.strings = c("NA", ".", ""))

# Same guard as the translator, for data that never went through it.
source(file.path(script_dir(), "nlme_data_guard.R"), local = TRUE)
stop_on_nlme_data_problems(dat, basename(data_path))

cols <- req(spec$columns, "columns")

# The dose column maps to a different model term depending on the absorption route, and
# getting it wrong is silent: an oral dose mapped to A1 fits as if it were given
# intravenously. Derived from the route rather than stated in the spec so the two cannot
# disagree.
# ZeroOrder is deliberately NOT in this list: it infuses straight into central and has no
# depot, so its dose point is A1 like the intravenous routes.
dose_term <- if (absorption %in% c("FirstOrder", "Transit", "Sequential")) "Aa" else "A1"

spec_cols <- c(id = req(cols$id, "columns.id"),
               time = req(cols$time, "columns.time"),
               dv = req(cols$dv, "columns.dv"),
               dose = req(cols$dose, "columns.dose"))

# ---------------------------------------------------------------------------
# Infusion. A positive RATE is a per-record infusion rate, and a dose term with no rate
# mapping is a BOLUS -- the whole amount at t = 0. Nothing downstream would say so: the
# fit converges and reports a plausible V and Cl for a regimen the study did not run.
#
# So it is derived from the DATA, not declared in the spec, for the same reason dose_term
# is derived from the route: a candidate that simply forgot to ask for the rate would not
# fail, it would quietly fit the wrong thing. `columns.rate` only renames the column.
# ---------------------------------------------------------------------------

# The same input can be written two ways, and the engine wants to be told which: a RATE
# column (amount per unit time) or a DUR column (how long the infusion
# ran). They are the same fact -- rate = amount / duration -- so a dataset carries one or
# the other, and pkmodel()'s isDuration picks which term it creates. Measured: isDuration
# FALSE gives A1_Rate, TRUE gives A1_Duration; only one of the two terms exists at a time.
dose_mask <- if ("EVID" %in% names(dat)) {
  !is.na(dat$EVID) & dat$EVID != 0
} else {
  !is.na(dat[[unname(spec_cols["dose"])]]) & dat[[unname(spec_cols["dose"])]] > 0
}

# Resolves one input column: the spec's name if given, else the conventional name if the
# column carries a usable value on at least one dose row. An all-zero / all-missing column
# is a bolus study that happens to carry the column -- turning infusion on there would
# demand a mapping for a column with nothing in it. Naming it in the spec forces it on.
resolve_infusion_col <- function(spec_name, default_name, field) {
  col <- if (!is.null(spec_name)) as.character(spec_name)
         else if (default_name %in% names(dat)) default_name
         else return(NULL)
  if (!col %in% names(dat)) {
    stop(sprintf("%s names '%s', which is not in %s", field, col,
                 basename(data_path)), call. = FALSE)
  }
  vals <- suppressWarnings(as.numeric(dat[[col]][dose_mask]))
  if (!any(!is.na(vals) & vals > 0) && is.null(spec_name)) return(NULL)
  col
}

# PML puts rate and duration in the SAME dose-point slot, so the engine takes one. Naming
# one in the spec therefore SELECTS it and suppresses the search for the other -- a dataset
# that carries both columns is normal (translators often emit both), and refusing it when
# the candidate has already said which to use would be refusing an answered question.
if (!is.null(cols$rate) && !is.null(cols$duration)) {
  stop("columns.rate and columns.duration are both set. A dose point takes one or the ",
       "other -- they are the same fact written two ways (rate = amount / duration).",
       call. = FALSE)
}

if (!is.null(cols$rate)) {
  rate_col <- resolve_infusion_col(cols$rate, "RATE", "columns.rate")
  duration_col <- NULL
} else if (!is.null(cols$duration)) {
  rate_col <- NULL
  duration_col <- resolve_infusion_col(cols$duration, "DUR", "columns.duration")
} else {
  # Neither named, so both conventional columns are looked for. Here an overlap IS
  # ambiguous: nothing has said which the study used, and picking one by precedence would
  # fit a regimen nobody chose on whichever rows the two disagree about.
  rate_col <- resolve_infusion_col(NULL, "RATE", "columns.rate")
  duration_col <- resolve_infusion_col(NULL, "DUR", "columns.duration")
  if (!is.null(rate_col) && !is.null(duration_col)) {
    stop(sprintf(paste0("both an infusion rate ('%s') and an infusion duration ('%s') carry ",
                        "values on dose rows, and the spec names neither. A dose point takes ",
                        "one or the other -- they are the same fact written two ways (rate = ",
                        "amount / duration). Set columns.rate or columns.duration to say ",
                        "which this study used."),
                 rate_col, duration_col), call. = FALSE)
  }
}

infusion_col <- if (!is.null(rate_col)) rate_col else duration_col
infusion_kind <- if (!is.null(rate_col)) "rate" else if (!is.null(duration_col)) "duration" else NA_character_
has_infusion <- !is.null(infusion_col)

# ---------------------------------------------------------------------------
# Censoring (M3). `observe(..., bql)` scores the probability that the true value lies
# below the limit, and it reads that limit from the OBSERVATION column on censored rows:
# RsNLME has no LLOQ mapping token, only the {Obs}BQL indicator. nm_to_nlme_data.R is what
# puts the LLOQ there; this end only maps the indicator.
#
# Not auto-detected from a column name, unlike the rate. The Certara guidance is explicit
# that censored handling is used only when warranted, and M3 costs the FOCE methods (see
# the interlock further down), so turning it on is a modelling choice the spec must state.
# ---------------------------------------------------------------------------

blq_col <- if (!is.null(cols$blq)) as.character(cols$blq) else NULL
resid_spec <- if (is.null(spec$residual)) list() else spec$residual
use_bql <- !is.null(blq_col) || isTRUE(resid_spec$bql)

if (isTRUE(resid_spec$bql) && is.null(blq_col)) {
  stop("residual.bql is true but columns.blq is not set. M3 needs the censoring indicator ",
       "mapped to the {Obs}BQL term; there is no way to infer which rows are censored.",
       call. = FALSE)
}
if (!is.null(blq_col) && !blq_col %in% names(dat)) {
  stop(sprintf(paste0("columns.blq names '%s', which is not in %s. nm_to_nlme_data.R ",
                      "writes the indicator as a 0/1 column named BLQ."),
               blq_col, basename(data_path)), call. = FALSE)
}

# ---------------------------------------------------------------------------
# Censoring from ABOVE (above the upper quantification limit). The engine spells this
# `aql`, not `uql`, and supports it in ONE form only: a fixed limit, `observe(..., aql =
# <num>)`. Measured, three ways:
#   - residualError() has no isAQL formal at all (isBQL, staticLLOQ and the per-endpoint
#     {Obs}BQL arguments are the whole censoring surface), so the built-in path cannot;
#   - a bare `observe(..., aql)` builds, but the model's mapping list stays
#     (CObs, A1, time, id) -- no indicator term under CObsAQL, CObsUQL, AQL or any other
#     spelling colMapping() would take, while the bql equivalent yields CObsBQL;
#   - yet bare `aql` DOES clear allowgaussianfit, exactly as bql does.
# That combination is the trap: writing `aql` with a per-record indicator in mind builds
# cleanly, silently costs the FOCE family, and censors nothing. So per-record AQL is
# refused rather than approximated, and the fixed-limit form is passed through.
# ---------------------------------------------------------------------------

if (!is.null(cols$aql)) {
  stop(sprintf(paste0("columns.aql ('%s') asks for a per-record above-limit indicator, ",
                      "which this engine does not expose: a model built with ",
                      "observe(..., aql) offers no mappable indicator term under any ",
                      "spelling, unlike bql's {Obs}BQL. Only a FIXED upper limit is ",
                      "supported -- state it as `residual.aql: <number>`."),
               as.character(cols$aql)), call. = FALSE)
}

aql_limit <- if (!is.null(resid_spec$aql)) {
  if (isTRUE(resid_spec$aql) || !is.numeric(suppressWarnings(as.numeric(resid_spec$aql))) ||
      is.na(suppressWarnings(as.numeric(resid_spec$aql)))) {
    stop("residual.aql must be the upper quantification limit as a NUMBER, not a flag. ",
         "The engine has no per-record above-limit indicator to switch on, so there is ",
         "nothing for `true` to mean.", call. = FALSE)
  }
  as.numeric(resid_spec$aql)
} else {
  NULL
}

named_cols <- c(unname(spec_cols), infusion_col, blq_col)
missing_cols <- setdiff(named_cols, names(dat))
if (length(missing_cols) > 0) {
  stop(sprintf("columns named in the spec are not in %s: %s",
               basename(data_path), paste(missing_cols, collapse = ", ")), call. = FALSE)
}

# ---------------------------------------------------------------------------
# Model
# ---------------------------------------------------------------------------

# Transit, zero-order and sequential absorption take a different constructor. pkmodel()
# cannot express any of them, but the ENGINE can -- PML has transit() natively and zero-order
# input is dosepoint(..., duration =) -- so these candidates are built from generated PML via
# textualmodel() instead. See scripts/rsnlme/pml_absorption.R for why this is a wrapper
# limitation rather than an engine one, and what it cost the benchmark.
# linear-plus-mm also goes there (pkmodel() has pure MM only).
# Sourced on both paths: omega_sections() resolves the iiv fields for either constructor.
source(file.path(script_dir(), "pml_absorption.R"), local = TRUE)

DIRECT_ROUTE <- c("Intravenous" = "intravenous", "FirstOrder" = "first-order")
if (identical(elimination, "linear-plus-mm") &&
    !absorption %in% c(names(GENERATED_ROUTE), names(DIRECT_ROUTE))) {
  stop(sprintf(paste0("elimination: linear-plus-mm is not available with absorption: %s. ",
                      "Supported: intravenous, first-order, transit, zero-order, sequential."),
               tolower(st$absorption)), call. = FALSE)
}
is_generated_pml <- absorption %in% names(GENERATED_ROUTE) ||
  identical(elimination, "linear-plus-mm")
generated_route <- if (absorption %in% names(GENERATED_ROUTE)) {
  unname(GENERATED_ROUTE[absorption])
} else if (is_generated_pml) {
  unname(DIRECT_ROUTE[absorption])
} else {
  NA_character_
}

if (is_generated_pml) {
  if (!identical(parameterization, "Clearance")) {
    stop(sprintf(paste0("absorption: %s / elimination: %s is implemented in the clearance ",
                        "parameterization only; got '%s'. "),
                 generated_route, elimination, tolower(parameterization)), call. = FALSE)
  }
  # zero-order and sequential already spend the dose point's duration slot on an ESTIMATED
  # DurZero, and PML makes rate and duration mutually exclusive. Emitting both is a TDL5 error; emitting one and dropping the other would either
  # throw away the study's real infusion or throw away the candidate's hypothesis. Neither
  # is this script's call, so the combination is refused and named.
  if (has_infusion && generated_route %in% c("zero-order", "sequential")) {
    stop(sprintf(paste0("absorption: %s models the input duration as a parameter (DurZero), ",
                        "but the data carries a per-record infusion %s in '%s'. PML allows ",
                        "rate or duration on a dose point, not both. Fit this study's infusion ",
                        "with another route, or drop the %s column deliberately and say so."),
                 generated_route, infusion_kind, infusion_col, infusion_kind), call. = FALSE)
  }

  # The generator emits neither, so these flags would otherwise be dropped silently.
  for (flag_name in c("tlag", "elimination_comp")) {
    if (isTRUE(st[[flag_name]])) {
      stop(sprintf(paste0("structure.%s: true is not supported on the generated-PML path ",
                          "(absorption: %s, elimination: %s)."),
                   flag_name, generated_route, elimination), call. = FALSE)
    }
  }

  resid_pre <- if (is.null(spec$residual)) list() else spec$residual
  resid_name_pre <- if (is.null(resid_pre$model)) "proportional" else resid_pre$model
  iiv_pre <- if (is.null(spec$iiv)) list() else spec$iiv

  # The generated-PML path emits the whole model, including the error and random-effect
  # blocks, so the combined-error component has to be resolved BEFORE the PML is generated
  # rather than afterwards as on the pkmodel() path. Same refusal, same reason (see below).
  prop_cv_pre <- if (!is.null(resid_pre$prop_cv)) {
    as.numeric(resid_pre$prop_cv)
  } else if (!is.null(spec$initial_estimates$tvCMultStdev)) {
    as.numeric(spec$initial_estimates$tvCMultStdev)
  } else NULL
  if (identical(resid_name_pre, "combined") && is.null(prop_cv_pre)) {
    stop("residual.model: combined needs BOTH error components. Add `residual.prop_cv:`.",
         call. = FALSE)
  }

  n_cmt_t <- as.integer(if (is.null(st$n_cmt)) 1 else st$n_cmt)
  iiv_params_t <- if (is.null(iiv_pre$params)) {
    absorption_param_names(generated_route, n_cmt_t, elimination)
  } else {
    as.character(iiv_pre$params)
  }
  # Default: every structural parameter carries an eta EXCEPT the transit count, which is a
  # frozen structural constant. Matches the pkmodel() path's "all parameters unless the spec
  # narrows it" default without tripping the frozen-parameter refusal. (NTransit only exists
  # on the transit route; the setdiff is a no-op on the other two.)
  if (is.null(iiv_pre$params)) {
    iiv_params_t <- setdiff(iiv_params_t, "NTransit")
  }

  pml_code <- build_absorption_pml(
    absorption         = generated_route,
    n_cmt              = n_cmt_t,
    elimination        = elimination,
    residual_name      = resid_name_pre,
    sd                 = if (is.null(resid_pre$sd)) 0.1 else as.numeric(resid_pre$sd),
    prop_cv            = prop_cv_pre,
    iiv_params         = iiv_params_t,
    iiv_values         = iiv_pre$values,
    iiv_block          = isTRUE(iiv_pre$block),
    iiv_block_params   = iiv_pre$block_params,
    n_transit         = if (is.null(st$n_transit)) 3 else as.numeric(st$n_transit),
    estimate_n_transit = isTRUE(st$estimate_n_transit),
    infusion_rate      = has_infusion,
    infusion_kind      = infusion_kind,
    bql                = use_bql,
    aql                = aql_limit
  )

  model <- Certara.RsNLME::textualmodel(data = dat, pml = pml_code,
                                        modelName = tag, workingDir = run_dir)
} else {
  model <- Certara.RsNLME::pkmodel(
    isPopulation       = TRUE,
    parameterization   = parameterization,
    absorption         = absorption,
    numCompartments    = as.integer(if (is.null(st$n_cmt)) 1 else st$n_cmt),
    isClosedForm       = isTRUE(if (is.null(st$closed_form)) TRUE else st$closed_form),
    isTlag             = isTRUE(st$tlag),
    hasEliminationComp = isTRUE(st$elimination_comp),
    isSaturating       = identical(elimination, "michaelis-menten"),
    # Gates the rate/duration mapping term into existence; without it colMapping()
    # below fails with "this model has no 'A1_Rate' term".
    infusionAllowed    = has_infusion,
    # Picks WHICH term that is -- measured: FALSE creates A1_Rate, TRUE creates
    # A1_Duration, never both. A RATE column is a rate, so it lands on FALSE; a DUR column flips it.
    isDuration         = identical(infusion_kind, "duration"),
    data               = dat,
    columnMap          = FALSE,
    modelName          = tag,
    workingDir         = run_dir
  )
}

# colMapping() keys on the model's OWN variable names, which are not the names the
# pkmodel_MappingParameters help page lists: the subject and time terms come back
# lowercase ("id", "time") while the dose and observation terms keep their case ("A1",
# "Aa", "CObs"). The documented spelling fails with "names do not exist in the model
# variable names", so each term is resolved against the built model rather than
# hardcoding either convention.
model_terms <- unlist(Certara.RsNLME::modelVariableNames(model))

# On a textualmodel() the mappable terms are discovered by parsing the PML, and
# modelVariableNames() does NOT list the observation or dosepoint terms it found -- measured:
# it returns only id/time/Aa for a transit model whose PML plainly declares observe(CObs).
# The authoritative list for mapping purposes is the mapping itself, so the two are unioned.
# Without this the colMapping below fails with "this model has no 'CObs' term" on every
# transit candidate.
model_terms <- unique(c(model_terms,
                        tryCatch(names(model@columnMapping@mapping),
                                 error = function(e) character(0))))

resolve_term <- function(want) {
  hit <- model_terms[tolower(model_terms) == tolower(want)]
  if (length(hit) == 0) {
    stop(sprintf("this model has no '%s' term. It has: %s", want,
                 paste(model_terms, collapse = ", ")), call. = FALSE)
  }
  hit[1]
}

mappings <- stats::setNames(
  unname(spec_cols[c("id", "time", "dv", "dose")]),
  c(resolve_term("id"), resolve_term("time"), resolve_term("CObs"), resolve_term(dose_term))
)

# The two construction paths spell the rate term differently, and neither spelling is a
# choice this script gets to make. pkmodel() creates `A1_Rate` / `Aa_Rate` off
# infusionAllowed. The generated-PML path cannot: `dosepoint(A1, rate)` with no expression
# is a TDL5 syntax error ("Expected = or <-"), so the rate arrives as a covariate and the
# term is the covariate's own name. Measured, not assumed.
if (has_infusion) {
  rate_term <- if (is_generated_pml) {
    PML_INFUSION_COVARIATE[[infusion_kind]]
  } else {
    paste0(dose_term, if (identical(infusion_kind, "duration")) "_Duration" else "_Rate")
  }
  mappings[resolve_term(rate_term)] <- infusion_col
}

model <- Certara.RsNLME::colMapping(model, mappings)

resid <- if (is.null(spec$residual)) list() else spec$residual
residual_name <- if (is.null(resid$model)) "proportional" else resid$model
residual_type <- lookup(RESIDUAL, residual_name, "residual.model")

# A combined error model has TWO components, and `sd:` only sets one of them. The engine
# builds it as
#   observe(CObs = C + CEps*sqrt(1 + C^2*(CMultStdev/sigma())^2))
# so `sd:` is the ADDITIVE SD (CEps) and the proportional component is the separate fixed
# effect tvCMultStdev -- which, left unset, initialises at 1.0, i.e. a 100% CV. A run can
# then fit, converge and report success from a starting point nobody chose, and the only
# place the 1.0 is visible is the generated .pml. That is the quiet-wrong-number failure
# mode, so it is a refusal rather than a default: on a combined model the proportional
# component must be stated.
#
# `residual.prop_cv` is the spec-level spelling (the engine's internal fixed-effect name
# should not be something a candidate author has to know), but an explicit
# initial_estimates.tvCMultStdev is honoured too.
prop_cv <- if (!is.null(resid$prop_cv)) {
  as.numeric(resid$prop_cv)
} else if (!is.null(spec$initial_estimates) &&
           !is.null(spec$initial_estimates$tvCMultStdev)) {
  as.numeric(spec$initial_estimates$tvCMultStdev)
} else {
  NULL
}

if (identical(residual_type, "AdditiveMultiplicative") && is.null(prop_cv)) {
  stop("residual.model: combined needs BOTH error components, and only the additive one ",
       "is set. `residual.sd` is the additive SD (CEps); the proportional CV is a separate ",
       "fixed effect (tvCMultStdev) that defaults to 1.0 = 100% CV if left unset, which ",
       "fits a model nobody chose. Add `residual.prop_cv: <value>` (e.g. 0.2 for 20% CV), ",
       "or set initial_estimates.tvCMultStdev explicitly.", call. = FALSE)
}

if (!identical(residual_type, "AdditiveMultiplicative") && !is.null(resid$prop_cv)) {
  stop(sprintf(paste0("residual.prop_cv is set but residual.model is '%s', which has no ",
                      "proportional component. Use residual.model: combined, or remove ",
                      "prop_cv."), residual_name), call. = FALSE)
}

# residualError() refuses on a textual model ("cannot be used for edited or textual models"),
# so on the transit path the error block is already in the generated PML -- built from the
# same spec fields, and validated above by the same two refusals.
if (!is_generated_pml) {
  # residualError() exposes isBQL, staticLLOQ and the per-endpoint {Obs}BQL arguments --
  # and nothing for the upper limit. An aql model therefore has to be written as PML,
  # which this path does not do. Refused rather than dropped, since dropping it would fit
  # an uncensored model and report success.
  if (!is.null(aql_limit)) {
    stop(sprintf(paste0("residual.aql (%g) needs the generated-PML path, but absorption ",
                        "'%s' / elimination '%s' is built with pkmodel(), whose ",
                        "residualError() has no upper-limit argument. Use a route that ",
                        "generates PML (transit, zero-order, sequential, or any route ",
                        "with elimination: linear-plus-mm), or drop residual.aql."),
                 aql_limit, tolower(st$absorption), elimination), call. = FALSE)
  }
  model <- Certara.RsNLME::residualError(
    model,
    predName  = "C",
    errorType = residual_type,
    SD        = if (is.null(resid$sd)) 0.1 else as.numeric(resid$sd),
    isBQL     = use_bql
  )
}

# The censoring indicator is mapped in a SECOND pass, because on the built-in path the
# CObsBQL term does not exist until residualError(isBQL = TRUE) has run -- measured: the
# model's terms go from (A1, CObs, id, time) to (A1, CObs, CObsBQL, id, time) across that
# call. A second colMapping() keeps the first pass intact, so this is the cheaper fix of
# the two; moving the whole mapping below residualError() would reorder the generated-PML
# path for no reason, since there observe(..., bql) exposes the term at build time.
if (use_bql) {
  model_terms <- unique(c(model_terms,
                          tryCatch(names(model@columnMapping@mapping),
                                   error = function(e) character(0))))
  model <- Certara.RsNLME::colMapping(
    model, stats::setNames(blq_col, resolve_term("CObsBQL"))
  )
}

# ---------------------------------------------------------------------------
# Random effects. The spec names the structural parameters that CARRY an eta; every other
# structural parameter has its random effect removed. Stated as an inclusion list because
# that is how the benchmark's structure.yaml declares it, and because dropping an eta is a
# deliberate parsimony choice that should be visible in the candidate's own file.
# ---------------------------------------------------------------------------

iiv <- if (is.null(spec$iiv)) list() else spec$iiv
all_params <- Certara.RsNLME::structuralParameterNames(model)
iiv_params <- if (is.null(iiv$params)) all_params else as.character(iiv$params)

unknown_iiv <- setdiff(iiv_params, all_params)
if (length(unknown_iiv) > 0) {
  stop(sprintf("iiv.params names parameters this model does not have: %s. Model has: %s",
               paste(unknown_iiv, collapse = ", "),
               paste(all_params, collapse = ", ")), call. = FALSE)
}

# structuralParameter() and randomEffect() both refuse on a textual model, so the transit
# path's eta structure is already baked into the generated PML (the inclusion list was
# resolved before generation, from the same iiv.params field). The validation above still
# runs on both paths -- it is the check that catches a typo'd parameter name.
if (!is_generated_pml) {
  for (p in setdiff(all_params, iiv_params)) {
    model <- Certara.RsNLME::structuralParameter(model, paramName = p, hasRandomEffect = FALSE)
  }

  # One randomEffect() call per omega section; every section is set explicitly, since an
  # eta left out of every call keeps the engine default variance of 1.0.
  for (s in omega_sections(iiv_params, iiv$values, isTRUE(iiv$block), iiv$block_params)) {
    re_args <- list(model, effect = s$etas, isDiagonal = s$diagonal)
    if (!is.null(s$values)) re_args$value <- s$values
    model <- do.call(Certara.RsNLME::randomEffect, re_args)
  }
}

init_list <- if (is.null(spec$initial_estimates)) list() else as.list(spec$initial_estimates)
if (!is.null(prop_cv)) init_list$tvCMultStdev <- prop_cv

if (length(init_list) > 0) {
  inits <- unlist(init_list)
  storage.mode(inits) <- "double"

  # initFixedEffects() silently ignores a name the model does not have, so a typo in
  # initial_estimates reads as "that parameter starts at the engine default" -- the same
  # class of silent wrong start as the combined-error default above.
  known_fixef <- tryCatch(names(Certara.RsNLME::initFixedEffects(model)),
                          error = function(e) NULL)
  if (!is.null(known_fixef)) {
    unknown_init <- setdiff(names(inits), known_fixef)
    if (length(unknown_init) > 0) {
      stop(sprintf("initial_estimates names fixed effects this model does not have: %s. Model has: %s",
                   paste(unknown_init, collapse = ", "),
                   paste(known_fixef, collapse = ", ")), call. = FALSE)
    }
    missing_init <- setdiff(known_fixef, names(inits))
    # tvNTransit is set from structure.n_transit, not from initial_estimates, so reporting it
    # as "using the engine default" would be simply untrue -- and on the frozen default it is
    # not an estimate at all.
    if (identical(generated_route, "transit")) {
      missing_init <- setdiff(missing_init, "tvNTransit")
    }
    if (length(missing_init) > 0) {
      # Not fatal: the engine default may genuinely be fine. But it is stated, because an
      # unstated start is what makes a bad one invisible.
      cat(sprintf("NOTE: no initial estimate given for %s; using the engine default.\n",
                  paste(missing_init, collapse = ", ")))
    }
  }

  Certara.RsNLME::initFixedEffects(model) <- inits
}

# Lower bound 0 where a negative value is non-physical: a probe drifted tvKm negative, and
# dataset1-r1 fitted Tlag = -0.002 h (B5). Generated PML writes the bound itself
# (pml_absorption.R); initFixedEffects<- keeps a bound once set.
if (!is_generated_pml) {
  cur_fixef <- Certara.RsNLME::initFixedEffects(model)
  positive <- intersect(c("tvVmax", "tvKm", "tvTlag"), names(cur_fixef))
  if (length(positive) > 0) {
    model <- Certara.RsNLME::fixedEffect(model, effect = positive,
                                         value = unname(cur_fixef[positive]),
                                         lowerBound = rep(0, length(positive)))
  }
}

# The built model is provenance: it is what output/control/ carries as the model file.
# Written before the fit so a failed fit still leaves the structure that was attempted.
pml_path <- file.path(run_dir, paste0(tag, ".pml"))
# `@statements` is a LIST holding the PML lines, so as.character() on it deparses the whole
# vector: the file then opens as `c("test(){", "  transit(Aa, ...")` instead of as a control
# stream. unlist() first. (Noticed on the transit path, but the deparse was never right on
# either -- it only went unnoticed because the pkmodel() path's slot happens to flatten.)
# Written AFTER the initial estimates are applied, so the file shows the values the fit
# actually started from rather than the generator's placeholders.
pml_text <- tryCatch(unlist(model@statements), error = function(e) NULL)
if (is.null(pml_text) || length(pml_text) == 0) {
  pml_text <- utils::capture.output(print(model))
}
writeLines(unlist(pml_text), pml_path)

if (dry_run) {
  cat("DRY RUN: model built and written to ", pml_path, "; no fit attempted.\n", sep = "")
  quit(status = 0)
}

# ---------------------------------------------------------------------------
# Fit
# ---------------------------------------------------------------------------

eng <- if (is.null(spec$engine)) list() else spec$engine
std_err <- if (is.null(eng$std_err)) "Sandwich" else eng$std_err

# ---------------------------------------------------------------------------
# Estimation method, and the one case where this script overrides the spec.
#
# `observe(..., bql)` contributes a censored normal CDF, which is not Gaussian, so the FO
# family cannot evaluate it: M3 requires Laplacian or an EM method (QRPEM, IT2S-EM). The
# default everywhere else in this benchmark is FOCE-ELS, so every M3 candidate would
# arrive here asking for a method that cannot score its own likelihood.
#
# Overridden rather than refused, on the maintainer's call -- but loudly, and recorded in
# fit_summary.yaml, because the consequence outlives the run: an M3 fit's -2LL is computed
# under a different approximation from an M1 fit's, so the two OFVs are NOT comparable and
# nothing further downstream can tell from the number alone.
# ---------------------------------------------------------------------------

# The Gaussian-only methods. NOT a list of "everything that isn't Laplacian": the engine's
# own refusal names Laplacian, QRPEM, IT2S-EM *and* Naive-Pooled as available under
# censoring, so Naive-Pooled is deliberately absent here -- a candidate that asked for it
# would otherwise be switched away from a method the engine was willing to run.
GAUSSIAN_ONLY <- c("FO", "FOCE-LB", "FOCE-ELS")
requested_method <- if (is.null(eng$method)) "FOCE-ELS" else as.character(eng$method)
method <- requested_method
method_override_reason <- NULL

# Either limit clears allowgaussianfit -- measured for both, including a bare `aql` that
# exposes no indicator term. So the interlock keys on censoring of any kind, not on M3.
censored <- use_bql || !is.null(aql_limit)
censor_desc <- (if (use_bql && !is.null(aql_limit)) "censored (M3, both limits)"
                else if (use_bql) "censored (M3)" else "upper-limit censored")

if (censored && requested_method %in% GAUSSIAN_ONLY) {
  method <- "Laplacian"
  method_override_reason <- sprintf(
    paste0("%s likelihood requested with method %s, which cannot evaluate it; ",
           "switched to Laplacian. This OFV is not comparable with an uncensored fit's."),
    censor_desc, requested_method)
  cat("\nNOTE: ", method_override_reason, "\n", sep = "")
}

host <- Certara.RsNLME::hostParams(
  sharedDirectory = run_dir,
  numCores        = n_cores,
  parallelMethod  = parallel_method
)

# fastOptimization takes the string "InnerAD"; the logical TRUE is accepted and migrated to
# it, so the string is passed explicitly.
params <- Certara.RsNLME::engineParams(
  model,
  method           = method,
  fastOptimization = if (is.null(eng$fast_optimization)) "InnerAD" else eng$fast_optimization,
  # MatrixExponent solves linear systems only; saturable elimination defaults to DVERK.
  ODE              = if (!is.null(eng$ode)) eng$ode else if (identical(elimination, "linear")) {
    "MatrixExponent"
  } else {
    "DVERK"
  },
  numIterations    = as.integer(if (is.null(eng$num_iterations)) 1000 else eng$num_iterations),
  # Standard-error step set explicitly, not left to the engine default. Sandwich is the FOCE-ELS default.
  stdErr           = std_err
)

started <- Sys.time()
fit <- Certara.RsNLME::fitmodel(
  model,
  hostPlatform    = host,
  params          = params,
  simpleTables    = list(),
  filesToReturn   = "*",
  runInBackground = FALSE,
  saveResult      = TRUE
)
elapsed <- as.numeric(difftime(Sys.time(), started, units = "secs"))

# ---------------------------------------------------------------------------
# Summary. The engine's own Overall.csv is the source, not the fitmodel() return value:
# the returned list's element names have varied across RsNLME releases, while the CSV the
# engine writes beside the fit is what every downstream reader (the output adapter, the
# fit report) uses. check.names = FALSE keeps the "-2LL" header spelled as the engine
# wrote it instead of R's "X.2LL".
# ---------------------------------------------------------------------------

overall_path <- file.path(run_dir, "Overall.csv")
overall <- if (file.exists(overall_path)) {
  read.csv(overall_path, stringsAsFactors = FALSE, check.names = FALSE)
} else {
  NULL
}

pick <- function(df, nms) {
  if (is.null(df) || nrow(df) == 0) return(NULL)
  hit <- intersect(nms, names(df))
  if (length(hit) == 0) return(NULL)
  val <- df[[hit[1]]][1]
  if (is.null(val) || is.na(val)) NULL else val
}

# Convergence. These are UNCMIN termination codes (ITRMCD), and the engine's own log spells
# the mapping out: "1,2,3 = probable success, 4 = maxiterations reached".
#
#   1  relative gradient ~ 0                      -- cleanest convergence
#   2  successive iterates within step tolerance  -- converged
#   3  last global step found nothing lower       -- converged, weakest form
#   4  iteration limit exceeded                   -- NOT converged
#   5+ diverging / unbounded                      -- NOT converged
#
# Testing `== 1` treats 2 and 3 as failures, which is wrong and not harmless. A fit with CV%
# of 3-6% on every theta, condition number 13 and the engine printing "Convergence achieved"
# was once reported as non-converged on this bug. Worse, a scored benchmark submission
# discarded a structural candidate outright because "neither attempt converged (RetCode 2
# then 3)" -- a structural decision changed by a return-code misreading. Do not reintroduce
# an `== 1` test here or in any other reader; `rsnlme_to_outputs.R` matches this constant.
CONVERGED_CODES <- 1:3
return_code <- pick(overall, c("RetCode", "ReturnCode"))
converged <- !is.null(return_code) && as.integer(return_code) %in% CONVERGED_CODES

# ---------------------------------------------------------------------------
# Plausibility gate. RetCode 1 does NOT mean the estimates are usable, and that is not a
# theoretical worry: a development timing probe returned RetCode 1 while reporting a
# NEGATIVE Michaelis constant (-1.38), a central volume of 45,325 L, a residual SD of
# 7.1e+59, a blank Stderr for every parameter and Condition = NA. Scored on RetCode alone,
# that fit is "converged" and the output adapter would write it into parameters.csv as a
# result.
#
# So the engine's verdict is recorded faithfully AND a separate usability verdict is
# computed from the estimates themselves. The flags are descriptive -- nothing is
# repaired, re-fitted or re-parameterised here, per CLAUDE.md "failed runs are reported,
# not silently fixed". Deciding what to do about an unusable candidate belongs to the
# architecture, which has the panel context this script does not.
# ---------------------------------------------------------------------------

ABSURD_MAGNITUDE <- 1e6

# The engine's default floors for error-model and structural fixed effects. An estimate
# landing exactly on one of these is a boundary hit, not an estimate.
RESIDUAL_BOUNDS <- c(0.001, 0.0001, 0)
BOUND_TOLERANCE <- 1e-6

quality_flags <- character(0)
flag <- function(...) quality_flags <<- c(quality_flags, sprintf(...))

theta_path <- file.path(run_dir, "theta.csv")
theta_tbl <- if (file.exists(theta_path)) {
  read.csv(theta_path, stringsAsFactors = FALSE, check.names = FALSE)
} else {
  NULL
}

if (is.null(theta_tbl) || nrow(theta_tbl) == 0) {
  flag("theta.csv is missing or empty: the fit produced no fixed-effect estimates")
} else {
  est <- suppressWarnings(as.numeric(theta_tbl$Estimate))
  nms <- as.character(theta_tbl$Parameter)

  bad <- !is.finite(est)
  if (any(bad)) flag("non-finite estimate(s): %s", paste(nms[bad], collapse = ", "))

  # Every structural fixed effect this driver can emit is a volume, a clearance, a rate,
  # a lag or a Michaelis constant -- all strictly positive on physiological grounds. A
  # non-positive value is not a borderline call.
  nonpos <- is.finite(est) & est <= 0
  if (any(nonpos)) {
    flag("non-positive structural estimate(s), physiologically impossible: %s",
         paste(sprintf("%s=%.4g", nms[nonpos], est[nonpos]), collapse = ", "))
  }

  huge <- is.finite(est) & abs(est) > ABSURD_MAGNITUDE
  if (any(huge)) {
    flag("implausible magnitude(s) (|estimate| > %g), the signature of a run drifting to a boundary: %s",
         ABSURD_MAGNITUDE, paste(sprintf("%s=%.4g", nms[huge], est[huge]), collapse = ", "))
  }

  # An all-blank Stderr column means the standard-error step did not produce anything --
  # a failed covariance step, and the reason the
  # RSE/precision columns downstream would otherwise be silently empty.
  if ("Stderr" %in% names(theta_tbl)) {
    se <- suppressWarnings(as.numeric(theta_tbl$Stderr))
    if (all(!is.finite(se))) {
      flag("no standard errors: Stderr is empty for every parameter (precision unassessable)")

      # Name the likely cause in the same breath. A parameter pinned to a bound makes the
      # Hessian singular, which is how the standard errors vanish -- and from the spec
      # alone a bound is invisible (the YAML carries a starting value, not a floor), so
      # without this line diagnosing it means reading theta.csv and recognising the
      # repeated digits of a default bound. That cost a real candidate 30 minutes.
      on_bound <- is.finite(est) & vapply(est, function(v) {
        any(abs(v - RESIDUAL_BOUNDS) <= BOUND_TOLERANCE * pmax(abs(RESIDUAL_BOUNDS), 1))
      }, logical(1))
      if (any(on_bound)) {
        flag("parameter(s) sitting on a default bound, the usual cause of a singular Hessian: %s",
             paste(sprintf("%s=%.5g", nms[on_bound], est[on_bound]), collapse = ", "))
      }
    }
  }
}

# Non-convergence is itself a quality flag. Without this, a non-converged fit wrote
# `usable: no` with `quality_flags: []` -- an unusable verdict carrying no reason, which
# the caller then has to reconstruct from the return code it was not told to interpret.
# Every `usable: no` must say why.
if (!converged) {
  flag("engine did not converge (return code %s; 4 = iteration limit, 5+ = diverging)",
       if (is.null(return_code)) "unknown" else as.character(as.integer(return_code)))
}

# RetCode 1, 2 and 3 are all successful convergence in RsNLME (engine log: "1,2,3 = probable
# success"). RetCode 3 is recorded as an informational note only -- it is NOT a quality flag
# and never makes a fit unusable (ruling 2026-11-06; it previously forced exit 4).
fit_notes <- character(0)
if (converged && !is.null(return_code) && as.integer(return_code) == 3L) {
  fit_notes <- c(fit_notes,
                 "converged on return code 3 (last global step found no lower point); a successful convergence")
}

usable <- converged && length(quality_flags) == 0

summary_list <- list(
  tag                = tag,
  engine             = "RsNLME",
  engine_version     = engine_version,
  nlme_version       = as.character(utils::packageVersion("Certara.NLME8")),
  r_version          = paste(R.version$major, R.version$minor, sep = "."),
  fitted_at          = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"),
  elapsed_sec        = round(elapsed, 1),
  parallel_method    = parallel_method,
  num_cores          = n_cores,
  method             = method,
  # Both recorded, because `method` alone cannot say whether it was chosen or imposed.
  method_requested   = requested_method,
  method_override    = if (is.null(method_override_reason)) NULL else method_override_reason,
  std_err            = std_err,
  # The data features that change what the numbers above MEAN. Either censoring flag makes
  # this -2LL incomparable with an uncensored fit's; `infusion: true` says the doses were
  # not boluses, and the kind says whether the column held a rate or a duration.
  infusion           = has_infusion,
  infusion_kind      = if (has_infusion) infusion_kind else NULL,
  infusion_rate_col  = if (has_infusion) infusion_col else NULL,
  blq                = use_bql,
  blq_col            = if (use_bql) blq_col else NULL,
  aql                = !is.null(aql_limit),
  aql_limit          = aql_limit,
  return_code       = if (is.null(return_code)) "unknown" else as.integer(return_code),
  converged          = converged,
  usable             = usable,
  quality_flags      = if (length(quality_flags) == 0) list() else as.list(quality_flags),
  fit_notes          = if (length(fit_notes) == 0) list() else as.list(fit_notes),
  neg2ll             = pick(overall, c("-2LL", "X.2LL", "neg2LL")),
  log_lik            = pick(overall, "LogLik"),
  aic                = pick(overall, "AIC"),
  bic                = pick(overall, "BIC"),
  n_parm             = pick(overall, c("nParm", "nParms")),
  n_obs              = pick(overall, c("nObs", "nObservations")),
  n_sub              = pick(overall, c("nSub", "nSubjects")),
  condition_number   = pick(overall, c("Condition", "ConditionNumber")),
  eps_shrinkage      = pick(overall, "EpsShrinkage"),
  structure = list(
    n_cmt            = as.integer(if (is.null(st$n_cmt)) 1 else st$n_cmt),
    # The contract spelling, because this is the value that gets copied into structure.yaml
    # and compared against the sealed truth as a raw string. See CONTRACT_ABSORPTION.
    absorption       = unname(CONTRACT_ABSORPTION[absorption]),
    absorption_engine = absorption,
    # Only meaningful for absorption: transit, and it is required to be declared
    # alongside it, so it is carried through rather than left for the
    # author to remember.
    # Integer, not numeric: fractional stage counts are refused, so reporting `3.0` would
    # imply a precision the chain cannot represent.
    n_transit        = if (identical(generated_route, "transit")) {
      as.integer(if (is.null(st$n_transit)) 3 else st$n_transit)
    } else NULL,
    parameterization = parameterization,
    elimination      = unname(CONTRACT_ELIMINATION[elimination]),  # contract spelling
    elimination_engine = elimination,
    tlag             = isTRUE(st$tlag),
    residual         = residual_type,
    iiv_params       = iiv_params,
    omega_block      = isTRUE(iiv$block),
    omega_block_params = if (isTRUE(iiv$block)) iiv_params else iiv$block_params,
    # Contract iiv.structure (diagonal | block | mixed): the value to copy into structure.yaml.
    iiv_structure    = iiv_structure(omega_sections(iiv_params, iiv$values, isTRUE(iiv$block),
                                                    iiv$block_params))
  ),
  files = sort(basename(list.files(run_dir, pattern = "\\.(csv|txt|log|pml|mdl)$")))
)

yaml::write_yaml(summary_list, file.path(run_dir, "fit_summary.yaml"))

cat("\n--- RsNLME fit summary ---\n")
cat(sprintf("tag          : %s\n", tag))
cat(sprintf("return code  : %s (converged: %s)\n",
            summary_list$return_code, summary_list$converged))
cat(sprintf("-2LL         : %s\n", format(summary_list$neg2ll)))
cat(sprintf("elapsed      : %.1f s on %d core(s)\n", elapsed, n_cores))

if (length(quality_flags) > 0) {
  # The header used to assert "the engine returned success", which is false on a
  # non-converged fit and made the output read as if the gate had caught a silent failure.
  cat(if (converged) {
    "\nQUALITY FLAGS (the engine converged; the estimates say otherwise):\n"
  } else {
    "\nQUALITY FLAGS:\n"
  })
  for (f in quality_flags) cat(sprintf("  - %s\n", f))
}
for (n in fit_notes) cat(sprintf("note         : %s\n", n))

if (!converged) {
  cat("\nFAILED: non-converged return code. Report the failure mode; do not auto-edit the spec.\n")
  quit(status = 3)
}
if (!usable) {
  # Exit 4, distinct from 3: the engine converged but the estimates are not usable. The
  # caller needs to tell those apart -- a non-converged candidate may be worth re-running
  # from different initial estimates, whereas this one ran to completion and still
  # produced nonsense.
  cat("\nUNUSABLE: the engine converged but the estimates fail the plausibility gate.\n")
  cat("Report this candidate as unusable. Do not promote it to output/ and do not\n")
  cat("silently re-parameterise it here -- that is a modeling call.\n")
  quit(status = 4)
}
quit(status = 0)
