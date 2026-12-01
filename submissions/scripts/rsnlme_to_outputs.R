#!/usr/bin/env Rscript
# submissions/scripts/rsnlme_to_outputs.R
#
# Convert a completed RsNLME run directory into the conformant submission output files:
# parameters.csv and run_meta.yaml. Refuses before writing anything when the
# instrument tag is invalid.
#
# Usage (from project root, PowerShell):
#   Rscript --no-init-file submissions/scripts/rsnlme_to_outputs.R \
#     --run   submissions/single-react/dataset1-r1/analysis/base-1cmt-oral-prop \
#     --out   submissions/single-react/dataset1-r1/output \
#     --rid   <run-id> \
#     --arch  single-react \
#     --model claude-opus-5 \
#     --methodology-version v7
#
# --no-init-file matters: the project's renv library has no Certara.RsNLME, and while this
# script does not load it, it reads yaml and must resolve the same library the fit used.
#
# Reads the engine's own CSV output (Overall.csv, theta.csv, omega.csv, omega_stderr.csv)
# plus fit_summary.yaml written by scripts/rsnlme/fit_candidate.R. It never reads a
# dataset's truth/ or code/.

suppressPackageStartupMessages({
  library(yaml)
})

script_dir <- function() {
  args <- commandArgs(trailingOnly = FALSE)
  hit <- grep("^--file=", args, value = TRUE)
  if (length(hit) == 1) return(dirname(normalizePath(sub("^--file=", "", hit))))
  getwd()
}
source(file.path(script_dir(), "provenance.R"))
source(file.path(script_dir(), "fit_count.R"))
source(file.path(script_dir(), "qpc.R"))

# ---- parse args ----

get_arg <- function(flag, default = NULL) {
  args <- commandArgs(trailingOnly = TRUE)
  hit <- which(args == flag)
  if (length(hit) == 0 || hit[1] == length(args)) return(default)
  args[hit[1] + 1]
}

run_dir <- get_arg("--run")
out_dir <- get_arg("--out")
run_id  <- get_arg("--rid")
arch    <- get_arg("--arch", "single-react")
model   <- get_arg("--model", "unknown")
methodology_version <- get_arg("--methodology-version")
# 1.20.0 / v7: replicate number of a repeated cell (directory suffix -r<N>); 1 if absent.
replicate <- as.integer(get_arg("--replicate", "1"))

if (is.null(run_dir) || is.null(out_dir) || is.null(run_id)) {
  stop("Usage: rsnlme_to_outputs.R --run <dir> --out <dir> --rid <run-id> ",
       "--methodology-version <tag> [--arch <arch>] [--model <model-id>] [--replicate <n>]", call. = FALSE)
}

# ---- instrument tag, resolved and validated BEFORE anything is written ----
# A bad tag is a refusal rather than a warning, checked here
# so a rejected run leaves no half-formed output/ behind.

git_commit <- repo_head_commit(run_dir)
problems <- instrument_tag_problems(methodology_version, git_commit)
if (length(problems) > 0) {
  stop(paste(c("cannot write output/ with an unusable instrument tag:", problems),
             collapse = "\n  "), call. = FALSE)
}

# ---- locate engine output ----

need <- function(file) {
  path <- file.path(run_dir, file)
  if (!file.exists(path)) {
    stop(sprintf("%s not found in %s - was the fit run through scripts/run_rsnlme.ps1?",
                 file, run_dir), call. = FALSE)
  }
  path
}

overall <- read.csv(need("Overall.csv"), stringsAsFactors = FALSE, check.names = FALSE)
theta   <- read.csv(need("theta.csv"), stringsAsFactors = FALSE, check.names = FALSE)
fit_sum <- yaml::read_yaml(need("fit_summary.yaml"))

# ---- refuse an unusable fit, before anything is written ----
# fit_candidate.R's plausibility gate exists because RetCode 1 does not mean the estimates
# are usable: a timing probe converged with a negative Michaelis constant, a 45,000 L
# central volume and no standard errors at all. Without this check that fit would be
# transcribed into parameters.csv and scored as a recovery attempt, which is worse than
# reporting nothing -- a wrong number that looks conformant.
#
# --allow-unusable-fit exists for the one legitimate case: deliberately submitting a
# documented failure so the leaderboard records that the architecture failed this rung. It
# has to be explicit, and the flags are carried into run_meta.yaml either way.
# Spelled out rather than using base R's %||%, which only exists from R 4.4.0: the
# launcher resolves whichever Rscript is installed, so this must not carry a quiet
# minimum-version requirement.
quality_flags <- if (is.null(fit_sum$quality_flags)) {
  character(0)
} else {
  unlist(fit_sum$quality_flags)
}
allow_unusable <- "--allow-unusable-fit" %in% commandArgs(trailingOnly = TRUE)

# A summary with no `usable` field was written by a fit_candidate.R predating the
# plausibility gate. Treated as unknown rather than passing, because "the field is absent"
# and "the fit was checked and is fine" are indistinguishable downstream, and the quiet
# reading of the two is the one that lets a bad fit through.
if (is.null(fit_sum$usable)) {
  stop("fit_summary.yaml has no 'usable' field: it predates the plausibility gate in ",
       "scripts/rsnlme/fit_candidate.R, so this fit was never checked for implausible ",
       "estimates. Re-run the candidate through scripts/run_rsnlme.ps1.", call. = FALSE)
}

if (isFALSE(fit_sum$usable) || length(quality_flags) > 0) {
  msg <- paste(c(
    "refusing to write output/ for an unusable fit:",
    sprintf("- %s", quality_flags),
    "Re-run the candidate, or pass --allow-unusable-fit to submit it as a documented failure."
  ), collapse = "\n  ")
  if (!allow_unusable) stop(msg, call. = FALSE)
  message("WARNING: ", msg)
  message("Proceeding under --allow-unusable-fit: this output/ records a FAILED fit.")
}

omega_path <- file.path(run_dir, "omega.csv")
omega_se_path <- file.path(run_dir, "omega_stderr.csv")

# ---------------------------------------------------------------------------
# Parameter naming. The scorer maps parameters label-first against truth's own
# fixed-effect names, so an RsNLME fixed-effect name has to be presented under the label the
# scorer expects. This map is the whole translation; a name absent
# from it is passed through verbatim and flagged, never silently renamed to something
# plausible.
# ---------------------------------------------------------------------------

# The tables (THETA, IIV, SIGMA) live in rsnlme_labels.R, tested against param_mapping.R.
source(file.path(script_dir(), "rsnlme_labels.R"))

# A residual-error fixed effect is reported in theta.csv alongside the structural ones,
# but it is a SIGMA in the submission's vocabulary, not a THETA. Matched on the engine's
# own "<pred>Eps" / "<pred>EpsA" spelling, plus a combined model's proportional SD.
is_residual <- function(nm) grepl("Eps[A-Za-z]*$", nm) | nm %in% RSNLME_SIGMA_THETAS

label_for <- function(nm) rsnlme_theta_label(nm)
residual_type <- if (is.null(fit_sum$structure$residual)) {
  NA_character_
} else {
  fit_sum$structure$residual
}

num <- function(x) suppressWarnings(as.numeric(x))

pick_col <- function(df, nms) {
  hit <- intersect(nms, names(df))
  if (length(hit) == 0) return(rep(NA_character_, nrow(df)))
  df[[hit[1]]]
}

theta_name <- pick_col(theta, c("Parameter", "Name"))
theta_est  <- num(pick_col(theta, "Estimate"))
theta_se   <- num(pick_col(theta, c("Stderr", "StdErr", "SE")))
theta_rse  <- num(pick_col(theta, c("CV%", "CV", "RSE%")))

structural <- !is_residual(theta_name)

unmapped <- theta_name[structural][is.na(vapply(theta_name[structural], label_for, ""))]

rows <- list()
add_row <- function(param_type, index, name, label, estimate, scale, se, rse_pct, fixed) {
  rows[[length(rows) + 1]] <<- data.frame(
    param_type = param_type,
    index      = index,
    name       = name,
    label      = label,
    estimate   = estimate,
    scale      = scale,
    se         = se,
    rse_pct    = rse_pct,
    fixed      = fixed,
    stringsAsFactors = FALSE
  )
}

# ---- THETA rows ----
# scale is `natural`, declared rather than assumed, and it is a property of how
# fit_candidate.R builds the model: RsNLME's default LogNormal structural-parameter style
# writes stparm(Cl = tvCl * exp(nCl)), so tvCl IS the natural-scale typical value and needs
# no exponentiation. A spec that ever selects a log-scale style must change this with it --
# the two cannot be allowed to drift, which is why the reason is written here and not
# inferred from the numbers.
theta_idx <- 0L
for (i in which(structural)) {
  theta_idx <- theta_idx + 1L
  lbl <- label_for(theta_name[i])
  add_row(
    "theta", theta_idx,
    name     = if (is.na(lbl)) theta_name[i] else lbl,
    label    = if (is.na(lbl)) theta_name[i] else lbl,
    estimate = theta_est[i],
    scale    = "natural",
    se       = theta_se[i],
    rse_pct  = theta_rse[i],
    fixed    = FALSE
  )
}

# ---- OMEGA rows ----
# omega.csv stacks three labelled blocks in one file: the variance/covariance matrix, then
# Correlation, then Shrinkage, each repeating the eta names as row labels. Reading past the
# Correlation marker silently turns correlations into variances, so the variance block is
# cut at the first non-variance label rather than by row count.
eta_names <- character(0)
if (file.exists(omega_path)) {
  om <- read.csv(omega_path, stringsAsFactors = FALSE, check.names = FALSE)
  lab <- trimws(as.character(pick_col(om, c("Label", "Parameter"))))
  eta_names <- setdiff(names(om), c("Scenario", "Label", "Parameter"))

  start <- which(lab == "Omega")
  if (length(start) == 1) {
    stop_at <- which(lab %in% c("Correlation", "Shrinkage", "Omega2", "StdDev"))
    stop_at <- stop_at[stop_at > start[1]]
    last <- if (length(stop_at) > 0) stop_at[1] - 1L else nrow(om)
    block <- om[seq(start[1] + 1L, last), , drop = FALSE]
    block_lab <- trimws(as.character(pick_col(block, c("Label", "Parameter"))))

    om_se <- NULL
    if (file.exists(omega_se_path)) {
      ose <- read.csv(omega_se_path, stringsAsFactors = FALSE, check.names = FALSE)
      ose_lab <- trimws(as.character(pick_col(ose, c("Label", "Parameter"))))
      om_se <- list(tab = ose, lab = ose_lab)
    }

    se_for <- function(row_eta, col_eta) {
      if (is.null(om_se)) return(NA_real_)
      r <- which(om_se$lab == row_eta)
      if (length(r) == 0 || !col_eta %in% names(om_se$tab)) return(NA_real_)
      num(om_se$tab[[col_eta]][r[1]])
    }

    for (r in seq_along(eta_names)) {
      for (cc in seq_len(r)) {
        row_eta <- eta_names[r]
        col_eta <- eta_names[cc]
        hit <- which(block_lab == row_eta)
        if (length(hit) == 0) next
        est <- num(block[[col_eta]][hit[1]])
        if (is.na(est)) next

        # A structural zero off-diagonal is reported as FIXED, and the scorer excludes
        # fixed rows, so a diagonal model carries no spurious off-diagonal estimates.
        off_diag <- r != cc
        is_fixed <- off_diag && isTRUE(all.equal(est, 0))

        se_val <- if (is_fixed) NA_real_ else se_for(row_eta, col_eta)
        add_row(
          "omega", length(rows) + 1L,
          name     = sprintf("OMEGA(%d,%d)", r, cc),
          label    = rsnlme_iiv_label(row_eta, col_eta),
          estimate = est,
          scale    = "natural",
          se       = se_val,
          rse_pct  = if (is.na(se_val) || est == 0) NA_real_ else abs(100 * se_val / est),
          fixed    = is_fixed
        )
      }
    }
  }
}

# ---- SIGMA rows ----
# RsNLME reports the residual error as a STANDARD DEVIATION (PML: error(CEps = 0.15)),
# while the scorer compares a proportional SIGMA (a VARIANCE) against truth's prop_cv^2. So the estimate is squared here, with the standard error
# carried through by the delta method: Var(sd^2) -> se(var) = 2 * sd * se(sd), i.e. the
# relative standard error simply doubles.
sigma_idx <- 0L
for (i in which(!structural)) {
  sigma_idx <- sigma_idx + 1L
  sd_est <- theta_est[i]
  sd_se  <- theta_se[i]
  var_est <- sd_est^2
  var_se  <- if (is.na(sd_se)) NA_real_ else 2 * abs(sd_est) * sd_se
  add_row(
    "sigma", sigma_idx,
    name     = sprintf("SIGMA(%d,%d)", sigma_idx, sigma_idx),
    label    = rsnlme_sigma_label(theta_name[i], residual_type),
    estimate = var_est,
    scale    = "natural",
    se       = var_se,
    rse_pct  = if (is.na(var_se) || var_est == 0) NA_real_ else abs(100 * var_se / var_est),
    fixed    = FALSE
  )
}

params <- do.call(rbind, rows)

# Re-index within type: add_row() used a running counter for omega rows so the name and the
# index could not disagree, but the contract wants 1-based position within each type.
for (ty in unique(params$param_type)) {
  params$index[params$param_type == ty] <- seq_len(sum(params$param_type == ty))
}

dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
write.csv(params, file.path(out_dir, "parameters.csv"), row.names = FALSE, na = "")

# ---- run_meta.yaml ----

ov <- function(nms, default = NULL) {
  hit <- intersect(nms, names(overall))
  if (length(hit) == 0) return(default)
  val <- overall[[hit[1]]][1]
  if (is.null(val) || is.na(val)) default else val
}

ret_code <- ov(c("RetCode", "ReturnCode"), NA)
# UNCMIN termination codes: the engine's log states "1,2,3 = probable success, 4 =
# maxiterations reached". Must match fit_candidate.R's CONVERGED_CODES -- if the two
# disagree, a fit accepted by the gate is written to output/ as `converged: no`.
converged <- !is.na(ret_code) && as.integer(ret_code) %in% 1:3

# No standard errors means the covariance step did not deliver, which is the same
# operational fact as an aborted covariance step.
cov_step <- if (all(is.na(theta_se))) "aborted" else "successful"

vpc_summary_path <- file.path(run_dir, "vpc_summary.yaml")
vpc_summary <- if (file.exists(vpc_summary_path)) {
  yaml::read_yaml(vpc_summary_path)
} else {
  NULL
}

# Fit budget used: counted from analysis/, not hand-filled (fit_count.R).
analysis_dir <- find_analysis_dir(run_dir)
fit_count <- if (is.null(analysis_dir)) NULL else count_rsnlme_fits(analysis_dir)

# as.integer throughout: yaml::write_yaml renders an R double as "1.0", and
# `schema_version: 1.0` is not the integer the schema specifies.
meta <- list(
  schema_version = 1L,
  run_id = run_id,
  architecture = arch,
  model = model,
  # The engine and its version. Part of the leaderboard dedup key.
  rsnlme_version = paste("RsNLME", fit_sum$nlme_version),
  methodology_version = methodology_version,
  git_commit = git_commit,
  # Lower-case engine id and the replicate number. The scorer keys its
  # canonical-engine check on version x engine.
  engine = "rsnlme",
  replicate = replicate,
  wall_clock_sec = 0L,
  # Estimation fits counted against the budget.
  n_rsnlme_runs = if (is.null(fit_count)) NULL else as.integer(fit_count$n),
  tokens_total = NULL,
  tokens_scope = "unrecorded",
  converged = converged,
  # The plausibility gate stands in for a minimization-problems caveat: a converged fit it
  # rejected (only writable under --allow-unusable-fit) is converged-with-problems.
  minimization_problems = !converged || isFALSE(fit_sum$usable) ||
    length(quality_flags) > 0,
  covariance_step = cov_step,
  condition_number = ov(c("Condition", "ConditionNumber")),
  # vpc_candidate.R writes vpc_summary.yaml into the run dir as its last act, so its
  # presence is the evidence that a VPC completed. Hardcoding FALSE here made every RsNLME
  # submission claim no VPC was done even when one had been.
  vpc_performed = !is.null(vpc_summary),
  n_vpc_candidates = if (is.null(vpc_summary)) NULL else 1L,
  final_ofv = ov(c("-2LL", "X.2LL")),
  # The NLME engine's -2LL includes the constant 2*pi term, so it is only comparable
  # with other RsNLME fits.
  final_ofv_definition = "neg2ll_rsnlme",
  engine_return_code = if (is.na(ret_code)) "unknown" else as.integer(ret_code),
  fit_tag = fit_sum$tag,
  # Carried into the deliverable rather than left in analysis/: if a fit was submitted
  # under --allow-unusable-fit, the reason has to travel with the submission, because
  # engine_return_code alone says 1 and reads as success.
  quality_flags = if (length(quality_flags) == 0) list() else as.list(quality_flags)
)

# Diagnostics that a reviewer otherwise has to recompute from the engine tables by hand.
# Shrinkage is the SD-scale definition -- the standard one;
# rsnlme_diagnostic_tables.R explains why the engine's own figure is not.
# Resolve the sibling script from --file=, which Rscript always sets, so this works from
# any cwd (the launcher runs with cwd = the run dir, not the project root).
script_dir <- {
  fa <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
  if (length(fa) == 1) dirname(normalizePath(sub("^--file=", "", fa))) else "."
}
diag_src <- file.path(script_dir, "rsnlme_diagnostic_tables.R")
if (file.exists(diag_src)) {
  source(diag_src, local = TRUE)

  shk <- tryCatch(read_rsnlme_eta_shrinkage(run_dir), error = function(e) NULL)
  if (!is.null(shk)) {
    labels <- attr(shk, "eta_labels")
    meta$eta_shrinkage_pct <- stats::setNames(
      as.list(round(unname(shk), 2)),
      if (is.null(labels)) names(shk) else unname(labels)
    )
    meta$eta_shrinkage_definition <- "sd_scale_1_minus_sd_eta_over_omega_sd"
  }

  dtab <- tryCatch(read_rsnlme_tab(run_dir), error = function(e) NULL)
  if (!is.null(dtab) && all(c("DV", "IPRED") %in% names(dtab))) {
    meta$dv_ipred_corr <- round(stats::cor(dtab$DV, dtab$IPRED,
                                           use = "complete.obs"), 4)
    meta$n_observations <- nrow(dtab)
    meta$n_subjects <- length(unique(dtab$ID))
  }
}

if (!is.null(vpc_summary)) {
  meta$vpc_replicates    <- vpc_summary$n_replicates
  meta$vpc_seed          <- vpc_summary$seed
  meta$vpc_pred_correction <- vpc_summary$pred_correction
  meta$vpc_band_estimator  <- vpc_summary$band_estimator

  # Promote the VPC artifacts into output/vpc/. This is required once a
  # VPC is performed, and it is also load-bearing for scoring: the
  # scorer's vpc_coverage() reads vpc_stats*.csv from output/vpc/ and nowhere else, so
  # leaving them in the run directory empties vpc_cov_p05/p50/p95 on the leaderboard --
  # a run that did produce coverage then reads as a run that never ran a VPC.
  # Only the render vpc_summary.yaml names is promoted with its manifest row.
  # vpc_candidate.R writes renders under <run>/vpc/; older runs wrote them beside the fit.
  vpc_out <- file.path(out_dir, "vpc")
  dir.create(vpc_out, recursive = TRUE, showWarnings = FALSE)
  render_dir <- file.path(run_dir, "vpc")
  if (!dir.exists(render_dir)) render_dir <- run_dir
  named <- unlist(vpc_summary$files)
  vpc_files <- c(file.path(run_dir, "vpc_summary.yaml"), file.path(render_dir, named))
  vpc_files <- vpc_files[file.exists(vpc_files)]
  file.copy(vpc_files, vpc_out, overwrite = TRUE)
  manifest_path <- file.path(render_dir, "manifest.csv")
  if (file.exists(manifest_path) && !is.null(vpc_summary$files$plot)) {
    mf <- read.csv(manifest_path, stringsAsFactors = FALSE)
    mf <- mf[mf$file == vpc_summary$files$plot, , drop = FALSE]
    if (nrow(mf) > 0) {
      write.csv(mf, file.path(vpc_out, "manifest.csv"), row.names = FALSE)
      vpc_files <- c(vpc_files, manifest_path)
    }
  }
  cat(sprintf("Promoted %d VPC artifact(s) to %s\n", length(vpc_files), vpc_out))
}

# Quote the hash always: yaml leaves one shaped like 12e45678
# bare, which a YAML 1.2 parser reads as a float.
if (is.character(meta$git_commit) && !is.na(meta$git_commit)) {
  attr(meta$git_commit, "quoted") <- TRUE
}
yaml::write_yaml(meta, file.path(out_dir, "run_meta.yaml"))

# ---- in-run QPC (step 4a): output/vpc/qpc_stats.csv from the final model's VPC ----
cat(qpc_for_submission(run_dir, fit_sum$tag, run_id, out_dir), "\n", sep = "")

cat(sprintf("Wrote %s (%d parameter rows)\n",
            file.path(out_dir, "parameters.csv"), nrow(params)))
cat(sprintf("Wrote %s\n", file.path(out_dir, "run_meta.yaml")))
cat(sprintf("  return code %s (converged: %s), covariance step %s\n",
            meta$engine_return_code, converged, cov_step))

if (length(unmapped) > 0) {
  cat("\nACTION REQUIRED: these RsNLME fixed effects have no benchmark label and were\n")
  cat("passed through verbatim. The scorer maps label-first, so an unlabelled parameter\n")
  cat("will not be matched to truth. Add them to RSNLME_THETA_LABEL in rsnlme_labels.R:\n")
  for (u in unique(unmapped)) cat("  - ", u, "\n", sep = "")
}

if (is.null(fit_count)) {
  cat("\nNOTE: --run is not under an analysis/ directory, so n_rsnlme_runs was not\n")
  cat("counted -- fill it in by hand.\n")
} else {
  cat(sprintf("Fit budget used: n_rsnlme_runs=%d (%s)\n", fit_count$n,
              paste(fit_count$dirs, collapse = ", ")))
}
cat("\nStill to be filled in by the workflow: wall_clock_sec, tokens_total/tokens_scope,\n")
cat("and vpc fields if a VPC was produced.\n")
