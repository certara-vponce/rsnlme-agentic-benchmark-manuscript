#!/usr/bin/env Rscript

# vpc_candidate.R -- run a visual predictive check on an already-fitted RsNLME candidate.
#
# Usage (always via the launcher, which resolves R and the engine version):
#   powershell -File scripts\run_rsnlme.ps1 -Mode vpc -rundir <candidate-run-dir> `
#     [-replicates 1000] [-seed 1234] [-stratify DOSE] [-predCorrection none] [-bins 0]
#
# Writes vpc/<tag>_vpc_data.rds in prepare_vpc_data.R's format and renders it with the shared
# vpc_render.R (eqcut bins, TAD on multi-dose data), producing
# vpc_stats_*.csv, PNG and manifest.csv under the run's vpc/ folder.
#
# The engine exposes the simulation as Certara.RsNLME::vpcmodel(), so there is no second model to
# construct: the fitted model is re-simulated in place.
#
# ---------------------------------------------------------------------------
# The one thing this script exists to get right
# ---------------------------------------------------------------------------
# vpcmodel() simulates from the estimates the model object CARRIES, and a fitted model
# object does not carry its own results: the saved fit's `model` element still holds the
# INITIAL estimates. On a real benchmark candidate the saved model still reported its three
# starting values of 20, 70 and 1 where the fit had found 15.80, 52.58 and 0.483. Passing it
# straight to vpcmodel() produces a VPC of the starting guess -- which looks like a normal VPC, is
# plainly interpretable, and is wrong in a way no plot inspection reveals.
#
# So the fitted values are applied explicitly here and then READ BACK and compared, and the
# script refuses to simulate if any of them did not take. The applied values are recorded in
# vpc_summary.yaml so a reviewer can check the simulation used the fit without rerunning it.

suppressMessages(library(Certara.RsNLME))

for (pkg in c("tidyvpc", "ggplot2")) {
  if (!requireNamespace(pkg, quietly = TRUE)) {
    stop(sprintf("Package '%s' is required to compute VPC bands but is not installed.", pkg),
         call. = FALSE)
  }
}

args <- commandArgs(trailingOnly = TRUE)

get_arg <- function(flag, default = NULL) {
  hit <- which(args == flag)
  if (length(hit) == 0 || hit[1] == length(args)) return(default)
  args[hit[1] + 1]
}
has_flag <- function(flag) flag %in% args

# Where this script lives, so the shared renderer resolves regardless of cwd.
script_dir <- function() {
  fa <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
  if (length(fa) == 1) dirname(normalizePath(sub("^--file=", "", fa))) else "scripts/rsnlme"
}

run_dir         <- get_arg("--rundir", getwd())
n_replicates    <- as.integer(get_arg("--replicates", "200"))
seed            <- as.integer(get_arg("--seed", "1234"))
pred_correction <- get_arg("--pred-correction", "none")
stratify        <- get_arg("--stratify", "")
quantiles       <- as.numeric(strsplit(get_arg("--quantiles", "0.05,0.5,0.95"), ",")[[1]])
# eqcut bin count for the render; 0 = the design's observations per subject (vpc_render.R).
n_bins          <- as.integer(get_arg("--bins", "0"))

# The engine expects quantiles as PERCENTS (5, 50, 95); tidyvpc expects fractions. Accept
# either on the command line and convert, rather than silently asking the engine for the
# 0.05th percentile -- which it accepts, and which yields a band pinned to the minimum.
if (max(quantiles) <= 1) {
  quantiles_frac <- quantiles
  quantiles_pct  <- quantiles * 100
} else {
  quantiles_frac <- quantiles / 100
  quantiles_pct  <- quantiles
}
n_cores         <- as.integer(get_arg("--cores", "4"))  # = launcher default
parallel_method <- get_arg("--parallel", "LOCAL_MPI")
engine_version  <- get_arg("--engine-version", "unknown")
allow_unusable  <- has_flag("--allow-unusable-fit")

# The prediction interval drawn around each observed percentile. 2.5/97.5 is the 95% CI
# convention.
CI_QUANTILES_PCT <- c(2.5, 50, 97.5)

run_dir <- normalizePath(run_dir, winslash = "/", mustWork = TRUE)
# This run's own PID (see fit_candidate.R); taskkill /T also ends the engine processes.
writeLines(as.character(Sys.getpid()), file.path(run_dir, ".rsnlme.pid"))

stratify_cols <- if (nzchar(stratify)) trimws(strsplit(stratify, ",")[[1]]) else character(0)

# ---------------------------------------------------------------------------
# Locate the fit
# ---------------------------------------------------------------------------

fit_files <- list.files(run_dir, pattern = "^fitmodel_.*\\.rds$", full.names = TRUE)
if (length(fit_files) == 0) {
  stop(sprintf(paste0("no saved fit (fitmodel_*.rds) in %s. Run the fit first: a VPC is a ",
                      "post-fit diagnostic and there is nothing to simulate from."),
               run_dir), call. = FALSE)
}
fit_path <- fit_files[order(file.mtime(fit_files), decreasing = TRUE)][1]
fit <- readRDS(fit_path)

summary_path <- file.path(run_dir, "fit_summary.yaml")
fit_sum <- if (file.exists(summary_path)) yaml::read_yaml(summary_path) else list()
tag <- if (!is.null(fit_sum$tag)) fit_sum$tag else tools::file_path_sans_ext(basename(run_dir))

# A VPC of a fit the plausibility gate rejected is a picture of nonsense, and it is a
# particularly convincing one -- the bands are drawn from the same bad parameters as the
# predictions, so they agree with each other. Refused by default for the same reason the
# output adapter refuses to transcribe such a fit.
if (isFALSE(fit_sum$usable) && !allow_unusable) {
  stop(sprintf(paste0("fit_summary.yaml reports usable: no for '%s'. A VPC simulated from ",
                      "implausible estimates agrees with itself and tells you nothing. Fix ",
                      "the fit, or pass --allow-unusable-fit to document the failure."),
               tag), call. = FALSE)
}

model <- fit$model
if (!inherits(model, "NlmePmlModel")) {
  stop("the saved fit has no NlmePmlModel in its `model` element", call. = FALSE)
}

# ---------------------------------------------------------------------------
# Apply the fitted estimates to the model, then verify they took
# ---------------------------------------------------------------------------

theta_tbl <- as.data.frame(fit$theta)
theta_est <- stats::setNames(as.numeric(theta_tbl$Estimate), as.character(theta_tbl$Parameter))

initial_fixef <- Certara.RsNLME::initFixedEffects(model)
fixef_names <- intersect(names(initial_fixef), names(theta_est))
if (length(fixef_names) == 0) {
  stop("none of the fitted parameter names match the model's fixed effects; cannot apply the fit",
       call. = FALSE)
}
Certara.RsNLME::initFixedEffects(model) <- theta_est[fixef_names]

applied_fixef <- Certara.RsNLME::initFixedEffects(model)
mismatch <- fixef_names[
  abs(as.numeric(applied_fixef[fixef_names]) - theta_est[fixef_names]) >
    1e-8 * pmax(abs(theta_est[fixef_names]), 1)
]
if (length(mismatch) > 0) {
  stop(sprintf("fitted values did not take on: %s. Refusing to simulate from a model that is not the fitted one.",
               paste(mismatch, collapse = ", ")), call. = FALSE)
}

# Residual error. CEps is reported in theta.csv but is NOT a fixed effect, so the assignment
# above cannot reach it -- it has to go back through residualError(), or the simulation uses
# the residual SD the candidate STARTED at.
residual_type <- if (!is.null(fit_sum$structure$residual)) {
  fit_sum$structure$residual
} else {
  "Multiplicative"
}

# Censoring has to be re-declared with the error model, because residualError() REBUILDS
# the observation statement: called without isBQL on a model that was fitted with it, it
# quietly returns a plain observe() and the VPC then simulates an uncensored model against
# censored data. Read from the fit's own summary rather than re-derived, so the simulation
# cannot disagree with the fit about whether it was M3. (The textual branch below does not
# need this -- it edits the PML text, where `, bql` is already written.)
fitted_bql <- isTRUE(fit_sum$blq)

# The UPPER limit needs no equivalent and must not grow one by analogy: it is only ever
# fitted on the textual branch (residualError() has no upper-limit argument at all), where
# it is already written into the PML text that branch edits and re-parses. Asserted at the
# branch below rather than assumed.

# Random effects. The diagonal of fit$omega is the fitted variances; an off-diagonal that is
# not zero means the candidate was fitted as a block and must be restored as one, or the
# simulation silently drops the correlation.
omega_df <- as.data.frame(fit$omega)
eta_names <- setdiff(names(omega_df), "Label")
omega_mat <- as.matrix(omega_df[, eta_names, drop = FALSE])
rownames(omega_mat) <- as.character(omega_df$Label)

is_block <- any(abs(omega_mat[upper.tri(omega_mat)]) > 0)

# Omega sections from the fitted matrix: etas linked by a non-zero covariance form a block,
# the rest stay diagonal, so a subset block (iiv.block_params) is restored as fitted.
source(file.path(script_dir(), "pml_absorption.R"), local = TRUE)  # ranef_pml()
linked <- abs(omega_mat) > 0
diag(linked) <- TRUE
component <- seq_along(eta_names)
repeat {
  updated <- vapply(seq_along(eta_names), function(i) min(component[linked[i, ]]), integer(1))
  if (identical(updated, component)) break
  component <- updated
}
omega_sections_fit <- lapply(unique(component), function(g) {
  idx <- which(component == g)
  if (length(idx) == 1) {
    list(etas = eta_names[idx], diagonal = TRUE, values = omega_mat[idx, idx])
  } else {
    sub_mat <- omega_mat[idx, idx, drop = FALSE]
    # Lower triangle including the diagonal, row-major: the order randomEffect() expects.
    list(etas = eta_names[idx], diagonal = FALSE,
         values = unlist(lapply(seq_along(idx), function(i) sub_mat[i, seq_len(i)])))
  }
})
# Diagonal etas are merged into one section so the PML stays one diag() term.
diag_secs <- Filter(function(s) s$diagonal, omega_sections_fit)
if (length(diag_secs) > 1) {
  omega_sections_fit <- c(Filter(function(s) !s$diagonal, omega_sections_fit),
                          list(list(etas = unlist(lapply(diag_secs, `[[`, "etas")),
                                    diagonal = TRUE,
                                    values = unlist(lapply(diag_secs, `[[`, "values")))))
}
omega_form <- if (!is_block) {
  "diagonal"
} else if (length(omega_sections_fit) == 1) {
  "block"
} else {
  sprintf("block(%s) + diagonal", paste(unlist(lapply(
    Filter(function(s) !s$diagonal, omega_sections_fit),
    function(s) paste(s$etas, collapse = ","))), collapse = "; "))
}

# Replace every ranef(...) statement in PML text with `replacement`. Paren-matched rather
# than a regex: a mixed ranef(block(...) = c(...), diag(...) = c(...)) nests too deep for one.
replace_ranef <- function(code, replacement) {
  starts <- gregexpr("ranef\\(", code)[[1]]
  if (starts[1] < 0) stop("no ranef() statement in the model PML", call. = FALSE)
  chars <- strsplit(code, "")[[1]]
  spans <- lapply(rev(as.integer(starts)), function(s) {
    depth <- 0L
    for (j in (s + 5L):length(chars)) {
      if (chars[j] == "(") depth <- depth + 1L
      if (chars[j] == ")") { depth <- depth - 1L; if (depth == 0L) return(c(s, j)) }
    }
    stop("unbalanced ranef() statement in the model PML", call. = FALSE)
  })
  for (k in seq_along(spans)) {
    sp <- spans[[k]]
    # The first statement (last in this reversed loop) takes the replacement; others go.
    new <- if (k == length(spans)) replacement else ""
    code <- paste0(substr(code, 1, sp[1] - 1), new, substr(code, sp[2] + 1, nchar(code)))
  }
  code
}

# A transit candidate is built by textualmodel(), and BOTH residualError() and randomEffect()
# refuse on a textual model ("cannot be used for edited or textual models"). Without this
# branch a transit VPC dies at the first of those calls -- so the engine's only transit-
# capable constructor would have had no VPC at all, which is the acceptance gate.
#
# The equivalent operation on a textual model is to edit the PML it was built from and
# rebuild: `error(CEps = ...)` and the `ranef(...)` line are literal text there. The rebuild
# loses the parsed column mapping, so it is captured first and re-applied, and the result is
# read back and checked before anything is simulated.
is_textual <- isTRUE(tryCatch(model@isTextual, error = function(e) FALSE))

applied_residual <- NA_real_
if (is_textual) {
  old_map <- tryCatch(model@columnMapping@mapping, error = function(e) NULL)
  keep_map <- character(0)
  if (!is.null(old_map)) {
    for (nm in names(old_map)) {
      cn <- tryCatch(old_map[[nm]]@columnName, error = function(e) "?")
      if (!identical(cn, "?") && !is.na(cn)) keep_map[nm] <- cn
    }
  }

  code <- paste(unlist(model@statements), collapse = "\n")

  if ("CEps" %in% names(theta_est)) {
    applied_residual <- unname(theta_est[["CEps"]])
    code <- sub("error\\(CEps\\s*=\\s*[^)]*\\)",
                sprintf("error(CEps = %s)", format(applied_residual, digits = 10)), code)
  }

  # Same serializer as the fit, at simulation precision.
  code <- replace_ranef(code, ranef_pml(omega_sections_fit, digits = 10))

  model <- Certara.RsNLME::textualmodel(data = model@inputData, pml = code)
  if (length(keep_map) > 0) {
    model <- Certara.RsNLME::colMapping(model, keep_map)
  }

  # The fixed effects were applied to the OLD object; rebuilding from text carries whatever
  # the text said, so re-apply and let the shared read-back check below catch a failure.
  Certara.RsNLME::initFixedEffects(model) <- theta_est[fixef_names]

  rebuilt <- paste(unlist(model@statements), collapse = "\n")
  if (!is.na(applied_residual) &&
      !grepl(format(applied_residual, digits = 10), rebuilt, fixed = TRUE)) {
    stop("the fitted residual SD did not survive the PML rebuild; refusing to simulate from ",
         "a model that is not the fitted one.", call. = FALSE)
  }
  # Formatted per element, exactly as ranef_pml() wrote them.
  omega_lost <- vapply(unlist(lapply(omega_sections_fit, `[[`, "values")), function(v) {
    !grepl(format(v, digits = 10), rebuilt, fixed = TRUE)
  }, logical(1))
  if (any(omega_lost)) {
    stop("the fitted omegas did not survive the PML rebuild; refusing to simulate from a ",
         "model that is not the fitted one.", call. = FALSE)
  }
} else {
  # See the note beside fitted_bql: an upper limit cannot have been fitted here, and
  # residualError() below would silently rebuild the observation without it if it had.
  if (isTRUE(fit_sum$aql)) {
    stop("this fit reports an upper quantification limit but was built by pkmodel(), ",
         "which cannot express one. The fit summary and the model disagree; refusing to ",
         "simulate.", call. = FALSE)
  }
  if ("CEps" %in% names(theta_est)) {
    applied_residual <- unname(theta_est[["CEps"]])
    model <- Certara.RsNLME::residualError(
      model,
      predName  = "C",
      errorType = residual_type,
      SD        = applied_residual,
      isBQL     = fitted_bql
    )
  }

  for (s in omega_sections_fit) {
    model <- Certara.RsNLME::randomEffect(
      model,
      effect     = s$etas,
      value      = as.numeric(s$values),
      isDiagonal = s$diagonal
    )
  }
}

# residualError() and randomEffect() rebuild the model and reset its fixed effects -- on a
# combined error model tvCMultStdev returns to 1.0 (a 100% CV), so the earlier read-back passed
# while the simulation used the wrong residual error. Re-apply the fit and check it again here,
# after the last rebuild, so the check covers what is actually simulated.
Certara.RsNLME::initFixedEffects(model) <- theta_est[fixef_names]
applied_fixef <- Certara.RsNLME::initFixedEffects(model)
mismatch <- fixef_names[
  abs(as.numeric(applied_fixef[fixef_names]) - theta_est[fixef_names]) >
    1e-8 * pmax(abs(theta_est[fixef_names]), 1)
]
if (length(mismatch) > 0) {
  stop(sprintf(paste0("fitted values did not survive the error/random-effect rebuild: %s. ",
                      "Refusing to simulate from a model that is not the fitted one."),
               paste(mismatch, collapse = ", ")), call. = FALSE)
}

cat("--- applying the fit to the model before simulating ---\n")
for (p in fixef_names) {
  cat(sprintf("  %-14s %12.6g  (was %s)\n", p, theta_est[[p]],
              format(initial_fixef[[p]])))
}
if (!is.na(applied_residual)) {
  cat(sprintf("  %-14s %12.6g  (residual SD, %s)\n", "CEps", applied_residual, residual_type))
}
cat(sprintf("  %-14s %s\n", "omega",
            paste(sprintf("%s=%.5g", eta_names, diag(omega_mat)), collapse = ", ")))
cat(sprintf("  %-14s %s\n", "omega form", omega_form))

# ---------------------------------------------------------------------------
# Simulate
# ---------------------------------------------------------------------------

# observationNames() returns an EMPTY LIST (not an error) for a textualmodel()-built model --
# measured on a transit candidate whose PML plainly declares observe(CObs). A tryCatch alone
# does not catch that, and `obs_names[1]` then becomes NULL, which NlmeObservationVar() takes
# as an unnamed observation variable. So an empty result is treated as a miss and the name is
# recovered from the column mapping, which textualmodel() does populate correctly.
obs_names <- tryCatch(unlist(Certara.RsNLME::observationNames(model)),
                      error = function(e) NULL)

if (length(obs_names) == 0) {
  obs_names <- tryCatch({
    mp <- model@columnMapping@mapping
    nm <- names(mp)[vapply(mp, function(x) identical(x@variableType$type, "observation"),
                           logical(1))]
    if (length(nm) == 0) NULL else nm
  }, error = function(e) NULL)
}

if (length(obs_names) == 0) {
  # "CObs" is the engine's own default observation name and every model this benchmark
  # builds uses it, but falling back silently is what hid the problem above -- so say so.
  cat("NOTE: could not read an observation name from the model; assuming 'CObs'.\n")
  obs_names <- "CObs"
}

# `binningMethod` defaults to "none", which makes every distinct observation time its own
# bin -- the first run of this driver returned Bin_Min == IVAR == Bin_Max over 593 bins.
# `quantilesSecondaryValues` defaults to empty, which returns QE = "--": the percentiles of
# the observed data with no simulated prediction interval around them, i.e. no VPC bands at
# all. Both have to be set explicitly for the engine's predcheck tables to mean anything.
# These engine-side bins only shape the predcheck cross-check tables. The VPC itself is
# binned, stratified and prediction-corrected at render time by vpc_render.R (eqcut), so
# the engine simulates unstratified and uncorrected.
obs_var <- Certara.RsNLME::NlmeObservationVar(
  name                     = obs_names[1],
  binningMethod            = "KMEANS",
  binningOption            = 10L,
  quantilesValues          = quantiles_pct,
  quantilesSecondaryValues = CI_QUANTILES_PCT
)

vpc_args <- list(
  numReplicates   = n_replicates,
  seed            = seed,
  predCorrection  = "none",
  # PRED and COR_FACTOR come back as "." unless this is on, which makes a
  # prediction-corrected VPC impossible to compute downstream.
  outputPRED      = TRUE,
  observationVars = list(obs_var)
)
vpc_params <- do.call(Certara.RsNLME::NlmeVpcParams, vpc_args)

host <- Certara.RsNLME::hostParams(
  sharedDirectory = run_dir,
  numCores        = n_cores,
  parallelMethod  = parallel_method
)

cat(sprintf("\nVPC: %d replicates, seed %d, pred-correction '%s'%s\n",
            n_replicates, seed, pred_correction,
            if (length(stratify_cols) > 0)
              paste0(", stratified by ", paste(stratify_cols, collapse = "+")) else ""))

started <- Sys.time()
old_wd <- setwd(run_dir)
vpc <- tryCatch(
  Certara.RsNLME::vpcmodel(model = model, vpcParams = vpc_params, hostPlatform = host),
  error = function(e) {
    setwd(old_wd)
    stop(sprintf("vpcmodel() failed: %s", conditionMessage(e)), call. = FALSE)
  }
)
setwd(old_wd)
elapsed <- as.numeric(difftime(Sys.time(), started, units = "secs"))

# ---------------------------------------------------------------------------
# Percentile bands
# ---------------------------------------------------------------------------
# The engine returns the observed and simulated tables; the bands are computed here with
# tidyvpc, so every submission gets the same statistics from the same estimator.

vpc_tables <- names(vpc)
as_df <- function(nm) if (nm %in% vpc_tables) as.data.frame(vpc[[nm]]) else NULL

obstbl <- as_df("predcheck0")   # one row per observation
simtbl <- as_df("predout")      # n_replicates stacked copies of obstbl, carrying REPLICATE


if (is.null(obstbl) || is.null(simtbl)) {
  stop("vpcmodel() returned neither predcheck0 nor predout; cannot build VPC statistics.",
       call. = FALSE)
}

# The engine spreads the subject id across ID1..ID5 and leaves the unused ones NA, so the
# id lives in the last fully-populated ID column rather than in ID1.
id_col <- {
  cand <- intersect(sprintf("ID%d", 1:5), names(obstbl))
  full <- cand[vapply(cand, function(c) !anyNA(obstbl[[c]]), logical(1))]
  if (length(full) == 0) stop("No populated ID column in predcheck0.", call. = FALSE)
  utils::tail(full, 1)
}

n_rep_returned <- nrow(simtbl) / nrow(obstbl)
if (n_rep_returned != as.integer(n_rep_returned)) {
  stop(sprintf("predout (%d rows) is not a whole multiple of predcheck0 (%d rows).",
               nrow(simtbl), nrow(obstbl)), call. = FALSE)
}

# tidyvpc matches simulated to observed by POSITION, so the stacking order is load-bearing:
# a silent mismatch produces a VPC that looks fine and compares the wrong rows. The engine
# returns predout ordered by REPLICATE; sort on it rather than trusting the order, then
# assert that replicate 1 lines up with the observed records.
simtbl <- simtbl[order(simtbl$REPLICATE), , drop = FALSE]
first_rep <- simtbl[seq_len(nrow(obstbl)), , drop = FALSE]
if (!isTRUE(all.equal(as.numeric(first_rep$IVAR), as.numeric(obstbl$IVAR)))) {
  stop("predout replicate 1 does not align with predcheck0 by time; refusing to build a VPC ",
       "from rows that may not correspond.", call. = FALSE)
}

# ---------------------------------------------------------------------------
# Prepared data, then the shared renderer
# ---------------------------------------------------------------------------
# Long format (ID, TIME, REP, DV, DVSIM, PRED, DOSE, DOSE_TIME, TAD, covariates), so vpc_render.R
# bins, stratifies and prediction-corrects it, and qpc.R reads it.

input_data <- as.data.frame(model@inputData)
dose_col <- if ("AMT" %in% names(input_data)) "AMT" else NULL
if (is.null(dose_col)) stop("the fitted data has no AMT column; cannot derive TAD.", call. = FALSE)

is_dose <- !is.na(input_data[[dose_col]]) & input_data[[dose_col]] > 0
if ("EVID" %in% names(input_data)) is_dose <- is_dose & !is.na(input_data$EVID) & input_data$EVID != 0
doses <- input_data[is_dose, c("ID", "TIME", dose_col), drop = FALSE]
names(doses) <- c("ID", "DOSE_TIME", "DOSE")

obs_df <- data.frame(
  ID   = as.numeric(obstbl[[id_col]]),
  TIME = as.numeric(obstbl$IVAR),
  DV   = as.numeric(obstbl$DV),
  OBS_ROW = seq_len(nrow(obstbl))  # merge() below reorders; restored before stacking
)
# PRED is the same in every replicate; replicate 1 is aligned with obstbl (checked above).
obs_df$PRED <- as.numeric(first_rep$PRED)
if (anyNA(obs_df$PRED)) {
  stop("predout carries no PRED for some observations; a pcVPC and QPC are impossible.",
       call. = FALSE)
}

# Most recent dose at or before each observation.
obs_df$DOSE <- NA_real_
obs_df$DOSE_TIME <- NA_real_
for (id in unique(obs_df$ID)) {
  ev <- doses[doses$ID == id, , drop = FALSE]
  ev <- ev[order(ev$DOSE_TIME), , drop = FALSE]
  rows <- which(obs_df$ID == id)
  k <- findInterval(obs_df$TIME[rows], ev$DOSE_TIME)
  obs_df$DOSE[rows] <- ifelse(k > 0L, ev$DOSE[pmax(k, 1L)], NA_real_)
  obs_df$DOSE_TIME[rows] <- ifelse(k > 0L, ev$DOSE_TIME[pmax(k, 1L)], NA_real_)
}
obs_df$TAD <- obs_df$TIME - obs_df$DOSE_TIME

# Time-constant covariates (one value per subject) are carried for --strat.
nm_cols <- c("C", "ID", "TIME", "DV", "AMT", "EVID", "MDV", "CMT", "DVID", "RATE", "ADDL", "II")
cov_cols <- setdiff(names(input_data), nm_cols)
cov_cols <- cov_cols[vapply(cov_cols, function(c) {
  all(tapply(input_data[[c]], input_data$ID, function(v) length(unique(stats::na.omit(v))) <= 1))
}, logical(1))]
if (length(cov_cols) > 0) {
  covs <- stats::aggregate(input_data[cov_cols], by = list(ID = input_data$ID),
                           FUN = function(v) stats::na.omit(v)[1])
  obs_df <- merge(obs_df, covs, by = "ID", all.x = TRUE, sort = FALSE)
}
missing_strat <- setdiff(stratify_cols, names(obs_df))
if (length(missing_strat) > 0) {
  stop(sprintf("cannot stratify on %s: not a time-constant column of the fitted data.",
               paste(missing_strat, collapse = ", ")), call. = FALSE)
}

obs_df <- obs_df[order(obs_df$OBS_ROW), , drop = FALSE]
prepared <- obs_df[rep(seq_len(nrow(obs_df)), n_rep_returned), , drop = FALSE]
prepared$REP <- as.integer(simtbl$REPLICATE)
prepared$DVSIM <- as.numeric(simtbl$DV)
prepared$OBS_ROW <- NULL
rownames(prepared) <- NULL

vpc_dir <- file.path(run_dir, "vpc")
dir.create(vpc_dir, showWarnings = FALSE)
rds_path <- file.path(vpc_dir, sprintf("%s_vpc_data.rds", tag))
saveRDS(prepared, rds_path)

pc <- !identical(pred_correction, "none")
renderer <- normalizePath(file.path(script_dir(), "..", "..", ".claude", "skills", "aw-vpc",
                                    "scripts", "vpc_render.R"), mustWork = TRUE)
render_args <- c("--no-init-file", renderer, "--data", rds_path, "--pc", toupper(pc),
                 "--xvar", "auto",  # TAD on multi-dose data, else TIME
                 "--title", sprintf("VPC - %s (RsNLME %s, %d replicates)", tag,
                                    engine_version, n_replicates))
if (length(stratify_cols) > 0) render_args <- c(render_args, "--strat",
                                                paste(stratify_cols, collapse = ","))
if (!is.na(n_bins) && n_bins > 0) render_args <- c(render_args, "--bin-count", n_bins)

# system2() does not quote its args: a path or title containing a space splits into
# several argv tokens and vpc_render.R exits 5. Quote every token for cmd.exe.
render_out <- system2(file.path(R.home("bin"), "Rscript"), shQuote(render_args, type = "cmd"),
                      stdout = TRUE, stderr = TRUE)
cat(render_out, sep = "\n")
if (!is.null(attr(render_out, "status")) && attr(render_out, "status") != 0) {
  stop("vpc_render.R failed; the prepared data is at ", rds_path, call. = FALSE)
}

manifest <- utils::read.csv(file.path(vpc_dir, "manifest.csv"), stringsAsFactors = FALSE)
render_row <- utils::tail(manifest[manifest$model == tag, , drop = FALSE], 1)
xvar <- render_row$xvar
coverage <- c(p05 = render_row$cov_p05, p50 = render_row$cov_p50, p95 = render_row$cov_p95)
stats_path <- file.path(vpc_dir, render_row$stats_file)
plot_path <- file.path(vpc_dir, render_row$file)
stats_written <- file.exists(stats_path)
plot_written <- file.exists(plot_path)

# Record the full returned structure so a follow-up can see exactly what the engine gave
# back without re-running a simulation that costs minutes.
writeLines(
  c(sprintf("vpcmodel() returned %d elements:", length(vpc_tables)),
    vapply(vpc_tables, function(n) {
      el <- vpc[[n]]
      sprintf("  %-18s %-22s %s", n, paste(class(el), collapse = "/"),
              if (is.data.frame(el)) paste0("nrow=", nrow(el), " cols=",
                                            paste(utils::head(names(el), 12), collapse = ","))
              else paste0("len=", length(el)))
    }, character(1))),
  file.path(run_dir, "vpc_return_structure.txt")
)

# ---------------------------------------------------------------------------
# Summary, written LAST so its presence means the VPC finished
# ---------------------------------------------------------------------------

yaml::write_yaml(
  list(
    tag             = tag,
    engine          = "RsNLME",
    engine_version  = engine_version,
    nlme_version    = as.character(utils::packageVersion("Certara.NLME8")),
    vpc_at          = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"),
    elapsed_sec     = round(elapsed, 1),
    n_replicates    = n_replicates,
    seed            = seed,
    pred_correction = pred_correction,
    stratify        = if (length(stratify_cols) == 0) list() else as.list(stratify_cols),
    quantiles       = as.list(quantiles_frac),
    ci_quantiles    = as.list(CI_QUANTILES_PCT / 100),
    binning_method  = render_row$bin_method,
    n_bins          = render_row$n_bins,
    xvar            = xvar,
    prepared_data   = file.path("vpc", basename(rds_path)),
    band_estimator  = "tidyvpc",
    # Coverage of this render. Selection reads QPC from qpc_stats.csv instead,
    # computed under fixed rules from the prepared .rds.
    coverage        = as.list(coverage),
    observation_var = obs_names[1],
    n_subjects      = length(unique(obs_df$ID)),
    n_observations  = nrow(obs_df),
    fit_source      = basename(fit_path),
    # The audit trail for the defect described at the top of this file.
    applied_fit     = list(
      fixed_effects = as.list(round(theta_est[fixef_names], 8)),
      residual_sd   = if (is.na(applied_residual)) NULL else round(applied_residual, 8),
      omega_diag    = as.list(round(stats::setNames(diag(omega_mat), eta_names), 8)),
      omega_form    = omega_form,
      verified      = TRUE
    ),
    returned_tables = as.list(vpc_tables),
    files = list(
      stats = if (stats_written) basename(stats_path) else NULL,
      plot  = if (plot_written) basename(plot_path) else NULL
    )
  ),
  file.path(run_dir, "vpc_summary.yaml")
)

cat(sprintf("\n--- VPC summary ---\ntag          : %s\nelapsed      : %.1f s\nreturned     : %s\n",
            tag, elapsed, paste(vpc_tables, collapse = ", ")))
cat(sprintf("summary      : %s\n", file.path(run_dir, "vpc_summary.yaml")))
quit(status = 0)
